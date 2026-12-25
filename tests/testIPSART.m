function tests = testIPSART
    tests = functiontests(localfunctions);
end

function setup(testCase)
    state = rng(42);
    testCase.addTeardown(@() rng(state));
end

function testMatrixChecks(~)
    matrixChecks();
end

function testPowerChecks(~)
    powerChecks();
end

function testGeometryChecks(~)
    geometryChecks();
end

function testRegistrationChecks(~)
    registrationChecks();
end

function testIoChecks(~)
    ioChecks();
end

function testBackendChecks(~)
    backendChecks();
end

function testMetadataChecks(~)
    metadataChecks();
end

function testDecompositionChecks(~)
    decompositionChecks();
end

function testPrecisionChecks(~)
    precisionChecks();
end

function testLeeChecks(~)
    leeChecks();
end

function testUtilityChecks(~)
    utilityChecks();
end

function testExampleChecks(~)
    exampleChecks();
end

function testSceneSmoke(~)
    sceneSmoke();
end

function testUserScene(testCase)
    file = getenv('IPSART_SCENE');
    testCase.assumeFalse(isempty(file), 'Set IPSART_SCENE to run the real-data experiment.');
    realScene(file);
end
