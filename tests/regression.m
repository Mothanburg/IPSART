function regression()
    % Deterministic MATLAB-language checks. Also runnable under Octave.
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    metadataChecks();
    matrixChecks();
    powerChecks();
    decompositionChecks();
    geometryChecks();
    registrationChecks();
    precisionChecks();
    ioChecks();
    sceneSmoke();
    backendChecks();
    leeChecks();
    utilityChecks();
    exampleChecks();
    fprintf('IPSART regression checks passed.\n');
end
