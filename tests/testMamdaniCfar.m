classdef testMamdaniCfar < matlab.unittest.TestCase
    %TESTMAMDANICFAR Mamdani kural tabanı ve çıkışlarının testleri.

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            for folder = ["src", "fis"]
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                    fullfile(root, folder), IncludingSubfolders=true));
            end
        end
    end

    methods (Test)
        function ruleBaseCoversAllInputCombinations(testCase)
            for type = ["weight", "correction"]
                fis = buildMamdaniCfar(type);
                antecedents = vertcat(fis.Rules.Antecedent);
                testCase.verifySize(unique(antecedents, 'rows'), [6 2]);
            end
        end

        function weightReachesExactEndpoints(testCase)
            fis = buildMamdaniCfar("weight");
            % Yalnız bir kuralın tam ateşlendiği noktalar
            homogeneous = evalfis(fis, [1 0.5]);
            interferer = evalfis(fis, [13 9]);
            ambiguous = evalfis(fis, [1 3]);
            testCase.verifyEqual(homogeneous, 1, AbsTol=1e-6);
            testCase.verifyEqual(interferer, 0, AbsTol=1e-6);
            testCase.verifyEqual(ambiguous, 0.5, AbsTol=1e-6);
        end

        function correctionHasExpectedSigns(testCase)
            fis = buildMamdaniCfar("correction");
            testCase.verifyEqual(evalfis(fis, [1 0.5]), 0, AbsTol=1e-6);
            testCase.verifyEqual(evalfis(fis, [13 3]), 3, AbsTol=1e-6);
            testCase.verifyEqual(evalfis(fis, [13 9]), 0, AbsTol=1e-6);
        end

        function firstRevisionLowersOnlyHomogeneousThreshold(testCase)
            first = buildMamdaniCfar("correction", revision=1);
            testCase.verifyEqual(evalfis(first, [1 0.5]), -1.5, AbsTol=1e-6);
            testCase.verifyEqual(evalfis(first, [13 3]), 3, AbsTol=1e-6);
            testCase.verifyEqual(evalfis(first, [13 9]), 0, AbsTol=1e-6);
        end

        function outputsStayInsideDesignLimits(testCase)
            [d, v] = meshgrid(linspace(0, 40, 81), linspace(0, 31, 125));
            weight = evalfis(buildMamdaniCfar("weight"), [d(:) v(:)]);
            correction = evalfis(buildMamdaniCfar("correction"), [d(:) v(:)]);
            testCase.verifyGreaterThanOrEqual(min(weight), -1e-6);
            testCase.verifyLessThanOrEqual(max(weight), 1 + 1e-6);
            testCase.verifyGreaterThanOrEqual(min(correction), -1e-6);
            testCase.verifyLessThanOrEqual(max(correction), 3 + 1e-6);
        end
    end
end
