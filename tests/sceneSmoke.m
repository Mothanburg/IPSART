function sceneSmoke()
    % Exercise the user-fixture experiment with known synthetic data.
    old = rng(75);
    restore = onCleanup(@() rng(old));
    scene.ref = randn(80) + 1i * randn(80);
    scene.sec = circshift(scene.ref, [2 -1]);
    scene.hh = scene.ref(1:21, 1:24);
    scene.hv = scene.sec(1:21, 1:24);
    scene.vv = conj(scene.hv);
    scene.t1 = [100; 165; 230];
    scene.t2 = scene.t1;
    scene.p1 = [7e6 + 0 * scene.t1 7500 * (scene.t1 - 165) 0 * scene.t1];
    scene.p2 = scene.p1;
    scene.v1 = [0 * scene.t1 7500 + 0 * scene.t1 0 * scene.t1];
    scene.v2 = scene.v1;
    scene.t0 = 165;
    scene.prf = 1000;
    scene.seed = [6378137 * cos(0.06) 0 6356752.314245179 * sin(0.06)];
    scene.nearRange = norm(scene.seed - [7e6 0 0]);
    scene.fs = 3e7;
    scene.lambda = 0.056;
    scene.rows = 22:24;
    scene.cols = 23:26;
    file = [tempname '.mat'];
    save(file, '-struct', 'scene');
    cleanup = onCleanup(@() delete(file));
    result = realScene(file);
    assert(max(abs(result.phase(:))) < 1e-5);
    assert(min(abs(result.gamma(:))) > 0.99);
end
