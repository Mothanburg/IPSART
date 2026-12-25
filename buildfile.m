function plan = buildfile
    plan = buildplan(localfunctions);
    plan.DefaultTasks = "test";
    plan("package").Dependencies = "test";
    plan("nativePackage").Dependencies = "cpu";
end

function testTask(~)
    % Run the portable numerical suite and any configured scene experiment.
    old = path;
    cleanup = onCleanup(@() path(old));
    addpath('toolbox', 'tests', 'examples');
    runSuite('portable');
end

function runSuite(name)
    if ~isfolder('build')
        mkdir('build');
    end
    runner = testrunner("textoutput");
    report = fullfile(pwd, 'build', [name '-junit.xml']);
    runner.addPlugin(matlab.unittest.plugins.XMLPlugin.producingJUnitFormat(report));
    suite = testsuite(fullfile(pwd, 'tests', 'testIPSART.m'));
    if isempty(getenv('IPSART_SCENE'))
        suite = suite(~endsWith({suite.Name}, '/testUserScene'));
    end
    results = runner.run(suite);
    assert(~isempty(results) && all([results.Passed]), 'Regression failures in %s.', name);
end

function cpuTask(~)
    % Configure and test the isolated CPU MEX.
    nativeBuild(false);
end

function vulkanTask(~)
    % Build and exercise both MEX modules on a Vulkan system.
    nativeBuild(true);
end

function nativeBuild(gpu)
    variant = 'cpu';
    if gpu
        variant = 'vulkan';
    end
    folder = fullfile(pwd, 'build', variant);
    prefix = fullfile(folder, 'install');
    clear ipsart_cpu ipsart_vulkan;
    command(sprintf(['cmake -S . -B "%s" -DMatlab_ROOT_DIR="%s" -DIPSART_MEX=ON ' ...
                     '-DIPSART_VULKAN=%d -DCMAKE_BUILD_TYPE=Release'], folder, matlabroot, gpu));
    command(sprintf('cmake --build "%s" --config Release --parallel', folder));
    command(sprintf('ctest --test-dir "%s" -C Release --output-on-failure', folder));
    command(sprintf('cmake --install "%s" --config Release --prefix "%s"', folder, prefix));
    old = path;
    cleanup = onCleanup(@() path(old));
    addpath('toolbox', 'tests', 'examples', fullfile(prefix, 'bin'));
    assert(exist('ipsart_cpu', 'file') == 3);
    if gpu
        assert(exist('ipsart_vulkan', 'file') == 3);
    end
    runSuite(variant);
    if isunix && ~ismac
        command(sprintf('bash native/tests/check-linkage.sh "%s" "%s"', ...
                        fullfile(prefix, 'bin'), matlabroot));
    end
end

function command(cmd)
    if isunix && ~ismac
        cmd = ['LD_LIBRARY_PATH= ' cmd];
    end
    [status, out] = system(cmd);
    fprintf('%s', out);
    assert(status == 0, 'Native build failed.');
end

function packageTask(~)
    % Build a portable File Exchange archive from a clean source-only stage.
    old = path;
    cleanupPath = onCleanup(@() path(old));
    addpath('toolbox');
    v = ipsart.version();
    dest = fullfile(pwd, 'dist');
    if ~isfolder(dest)
        mkdir(dest);
    end
    stage = tempname;
    mkdir(stage);
    cleanup = onCleanup(@() rmdir(stage, 's'));
    copyfile('toolbox', fullfile(stage, 'toolbox'));
    copyfile('docs', fullfile(stage, 'docs'));
    copyfile('examples', fullfile(stage, 'examples'));
    copyfile('README.md', stage);
    copyfile('README.zh-CN.md', stage);
    copyfile('THIRD_PARTY.md', stage);
    copyfile('CHANGELOG.md', stage);
    copyfile('CONTRIBUTING.md', stage);
    copyfile('LICENSE', stage);
    copyfile('CITATION.cff', stage);
    assert(isempty(dir(fullfile(stage, '**', '*.mex*'))), 'Portable archive must exclude MEX.');
    opts = matlab.addons.toolbox.ToolboxOptions(stage, 'be659880-fbe6-47ce-a928-7e55eb58c85b');
    opts.ToolboxName = 'IPSART';
    opts.ToolboxVersion = strtok(v, '-');
    opts.MinimumMatlabRelease = 'R2024b';
    opts.AuthorName = 'Yinghao Hu';
    opts.Summary = 'Composable InSAR and PolSAR research functions';
    opts.ToolboxMatlabPath = fullfile(stage, 'toolbox');
    opts.OutputFile = fullfile(dest, ['IPSART-' v '.mltbx']);
    matlab.addons.toolbox.packageToolbox(opts);
end

function nativePackageTask(~)
    % Package only the independently exercised CPU extension.
    old = path;
    cleanup = onCleanup(@() path(old));
    addpath('toolbox');
    prefix = fullfile('build', 'cpu', 'install');
    binary = fullfile('bin', ['ipsart_cpu.' mexext]);
    assert(isfile(fullfile(prefix, binary)));
    if ~isfolder('dist')
        mkdir('dist');
    end
    copyfile('LICENSE', prefix);
    copyfile('THIRD_PARTY.md', prefix);
    copyfile(fullfile('docs', 'native.md'), prefix);
    zip(fullfile('dist', ['IPSART-' ipsart.version() '-' computer('arch') '.zip']), ...
        {binary, 'LICENSE', 'THIRD_PARTY.md', 'native.md'}, prefix);
end

function installTestTask(~)
    % Run in a fresh session with no checkout paths or previous IPSART installation.
    assert(isempty(which('ipsart.version')) && isempty(which('ipsart_cpu')) && ...
           isempty(which('ipsart_vulkan')), 'Use a clean MATLAB session without IPSART.');
    old = path;
    restore = onCleanup(@() path(old));
    addpath('toolbox');
    v = ipsart.version();
    path(old);
    clear ipsart.version;
    file = fullfile(pwd, 'dist', ['IPSART-' v '.mltbx']);
    installed = matlab.addons.toolbox.installToolbox(file);
    remove = onCleanup(@() matlab.addons.toolbox.uninstallToolbox(installed));
    rehash;
    assert(~startsWith(which('ipsart.version'), fullfile(pwd, 'toolbox')) && ...
           strcmp(ipsart.version(), v) && isempty(which('ipsart_cpu')) && ...
           isempty(which('ipsart_vulkan')));
    addpath('tests', 'examples');
    runSuite('installed');
    archive = fullfile(pwd, 'dist', ['IPSART-' v '-' computer('arch') '.zip']);
    if isfile(archive)
        stage = tempname;
        mkdir(stage);
        cleanup = onCleanup(@() cleanExtension(stage));
        unzip(archive, stage);
        addpath(fullfile(stage, 'bin'));
        assert(exist('ipsart_cpu', 'file') == 3 && startsWith(which('ipsart_cpu'), stage));
        runSuite('installed-cpu');
    end
end

function cleanExtension(stage)
    clear ipsart_cpu;
    if isfolder(fullfile(stage, 'bin'))
        rmpath(fullfile(stage, 'bin'));
    end
    rmdir(stage, 's');
end
