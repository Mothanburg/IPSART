function plan = buildfile
plan = buildplan(localfunctions);
plan.DefaultTasks = "test";
plan("package").Dependencies = "test";
end

function testTask(~)
% Run the portable numerical suite and any configured scene experiment.
addpath('toolbox','tests');
regression();
file = getenv('IPSART_SCENE');
if ~isempty(file), realScene(file); end
end

function cpuTask(~)
% Configure and test the isolated CPU MEX.
nativeBuild(false);
end

function vulkanTask(~)
% Build and exercise both MEX modules on a Vulkan system.
nativeBuild(true);
end

function compileVulkanTask(~)
% Compile on Windows CI hosts without a GPU. Test only the CPU target.
nativeBuild(true,true);
end

function nativeBuild(gpu,cross)
if nargin<2, cross = false; end
variant = 'cpu';
if gpu, variant = 'vulkan'; end
folder = fullfile(pwd,'build',variant);
prefix = fullfile(folder,'install');
clear ipsart_cpu ipsart_vulkan
command(sprintf(['cmake -S . -B "%s" -DMatlab_ROOT_DIR="%s" -DIPSART_MEX=ON ' ...
    '-DIPSART_VULKAN=%d -DCMAKE_BUILD_TYPE=Release'],folder,matlabroot,gpu));
command(sprintf('cmake --build "%s" --config Release --parallel',folder));
filter = '';
if cross, filter = ' -R ^cpu$'; end
command(sprintf('ctest --test-dir "%s" -C Release --output-on-failure%s',folder,filter));
command(sprintf('cmake --install "%s" --config Release --prefix "%s"',folder,prefix));
if cross, return; end
old = path;
cleanup = onCleanup(@() path(old));
addpath('toolbox','tests',fullfile(prefix,'bin'));
assert(exist('ipsart_cpu','file')==3);
if gpu, assert(exist('ipsart_vulkan','file')==3); end
regression();
if isunix && ~ismac
    command(sprintf('bash native/tests/check-linkage.sh "%s" "%s"', ...
        fullfile(prefix,'bin'),matlabroot));
end
end

function command(cmd)
[status,out] = system(cmd);
fprintf('%s',out);
assert(status==0,'Native build failed.');
end

function packageTask(~)
% Build a portable File Exchange archive from a clean source-only stage.
dest = fullfile(pwd,'dist');
if ~isfolder(dest), mkdir(dest); end
stage = tempname;
mkdir(stage);
cleanup = onCleanup(@() rmdir(stage,'s'));
copyfile('toolbox',fullfile(stage,'toolbox'));
copyfile('docs',fullfile(stage,'docs'));
copyfile('README.md',stage);
copyfile('LICENSE',stage);
copyfile('CITATION.cff',stage);
assert(isempty(dir(fullfile(stage,'**','*.mex*'))),'Portable archive must exclude MEX.');
opts = matlab.addons.toolbox.ToolboxOptions(stage,'be659880-fbe6-47ce-a928-7e55eb58c85b');
opts.ToolboxName = 'IPSART';
opts.ToolboxVersion = '0.1.0';
opts.MinimumMatlabRelease = 'R2024b';
opts.AuthorName = 'Yinghao Hu';
opts.Summary = 'Composable InSAR and PolSAR research functions';
opts.ToolboxMatlabPath = fullfile(stage,'toolbox');
opts.OutputFile = fullfile(dest,'IPSART-0.1.0.mltbx');
matlab.addons.toolbox.packageToolbox(opts);
end

function nativePackageTask(~)
% Zip a platform extension for use alongside the portable toolbox.
prefix = fullfile('build','vulkan','install');
files = {['ipsart_cpu.' mexext],['ipsart_vulkan.' mexext]};
for k = 1:numel(files)
    assert(isfile(fullfile(prefix,'bin',files{k})),'Build both MEX modules first.');
end
if ~isfolder('dist'), mkdir('dist'); end
copyfile('LICENSE',prefix);
copyfile(fullfile('docs','native.md'),prefix);
zip(fullfile('dist',['IPSART-0.1.0-' computer('arch') '.zip']), ...
    {'bin','LICENSE','native.md'},prefix);
end
