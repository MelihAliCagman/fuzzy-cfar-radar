classdef testSugenoCfar < matlab.unittest.TestCase
    %TESTSUGENOCFAR Sugeno sürümü ve karşılaştırma sürümlerinin testleri.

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
        function sugenoUsesSameRulesAsMamdani(testCase)
            for type = ["weight", "correction"]
                mamdani = buildMamdaniCfar(type);
                sugeno = buildSugenoCfar(type);
                testCase.verifyEqual(vertcat(sugeno.Rules.Antecedent), ...
                    vertcat(mamdani.Rules.Antecedent));
                testCase.verifyEqual(vertcat(sugeno.Rules.Consequent), ...
                    vertcat(mamdani.Rules.Consequent));
            end
        end

        function singleActiveOutputGivesSameResult(testCase)
            % Yalnız bir çıkış kümesinin etkin olduğu noktalar
            points = {[1 0.5; 1 3; 13 9], [1 0.5; 13 3; 13 9]};
            types = ["weight", "correction"];
            for k = 1:2
                testCase.verifyEqual( ...
                    evalfis(buildSugenoCfar(types(k)), points{k}), ...
                    evalfis(buildMamdaniCfar(types(k)), points{k}), ...
                    AbsTol=1e-6);
            end
        end

        function sugenoStaysBetweenConstants(testCase)
            [d, v] = meshgrid(linspace(0, 40, 81), linspace(0, 31, 125));
            delta = evalfis(buildSugenoCfar("correction"), [d(:) v(:)]);
            testCase.verifyGreaterThanOrEqual(min(delta), -1e-9);
            testCase.verifyLessThanOrEqual(max(delta), 3 + 1e-9);
        end

        function allVariantsAgreeInHomogeneousAndEdgeRegions(testCase)
            [systems, names] = cfarVariants();
            testCase.verifyEqual(numel(systems), numel(names));
            for k = 1:numel(systems)
                testCase.verifyEqual(evalfis(systems{k}, [1 0.5; 13 3]), ...
                    [0; 3], char(names(k)), AbsTol=1e-6);
            end
        end

        function sugenoModelDetectsStrongTarget(testCase)
            rng(2, 'twister');
            power = abs(complexNoise(300, 8)).^2;
            power(150, 4) = 10^(30/10);
            model = fuzzyCfarModel(buildSugenoCfar("correction"));
            detections = fuzzyCfar(power, 1e-6, model);
            testCase.verifyTrue(detections(150, 4));
        end
    end
end
