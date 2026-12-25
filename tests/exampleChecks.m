function exampleChecks()
    % Verify all shipped examples execute cleanly with valid outputs.
    if isempty(which('polsarExample'))
        root = fileparts(fileparts(mfilename('fullpath')));
        addpath(fullfile(root, 'examples'));
    end
    pol = polsarExample();
    assert(all(isfinite(pol.H(:))) && all(isfinite(pol.surface(:))));
    pair = insarExample();
    assert(any(isfinite(pair.gamma(:))) && any(isfinite(pair.filtered(:))));
    fit = geometryExample();
    assert(fit.validation.maxAbs < 0.01);
    timing = accelerationExample();
    assert(timing.info.matlab && timing.matlab.error == 0);
end
