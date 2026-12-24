function tests = testIPSART
tests = functiontests(localfunctions);
end

function testRegression(~)
regression();
end

function testUserScene(testCase)
file = getenv('IPSART_SCENE');
testCase.assumeFalse(isempty(file),'Set IPSART_SCENE to run the real-data experiment.');
realScene(file);
end
