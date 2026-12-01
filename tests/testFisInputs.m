classdef testFisInputs < matlab.unittest.TestCase
    %TESTFISINPUTS Bulanık CFAR giriş üyelik fonksiyonlarının testleri.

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
        function membershipsSumToOneEverywhere(testCase)
            fis = addCfarInputs(mamfis);
            for k = 1:numel(fis.Inputs)
                input = fis.Inputs(k);
                x = linspace(input.Range(1), input.Range(2), 2001);
                total = zeros(size(x));
                for j = 1:numel(input.MembershipFunctions)
                    total = total + evalmf(input.MembershipFunctions(j), x);
                end
                testCase.verifyEqual(total, ones(size(x)), ...
                    char(input.Name), AbsTol=1e-12);
            end
        end

        function representativeValuesFallInExpectedSets(testCase)
            fis = addCfarInputs(mamfis);
            ratio = fis.Inputs(1).MembershipFunctions;
            variance = fis.Inputs(2).MembershipFunctions;
            testCase.verifyEqual(evalmf(ratio(1), 1.4), 1);    % homojen
            testCase.verifyEqual(evalmf(ratio(2), 13), 1);     % hedef
            testCase.verifyEqual(evalmf(variance(1), 0.8), 1); % homojen
            testCase.verifyEqual(evalmf(variance(2), 2.7), 1); % kenar
            testCase.verifyEqual(evalmf(variance(3), 8.9), 1); % hedef
            % Geçiş bölgesinin ortası iki kümeye yarı yarıya ait
            testCase.verifyEqual(evalmf(ratio(1), 4), 0.5, AbsTol=1e-12);
            testCase.verifyEqual(evalmf(variance(3), 4.95), 0.5, AbsTol=1e-12);
        end

        function sameInputsWorkForSugeno(testCase)
            mamdani = addCfarInputs(mamfis);
            sugeno = addCfarInputs(sugfis);
            testCase.verifyEqual([sugeno.Inputs.Name], [mamdani.Inputs.Name]);
        end

        function varianceRangeCoversTheoreticalMaximum(testCase)
            % Tek hücre dolu, diğerleri sıfır: normalize varyans N - 1
            features = cfarFeatures([1, zeros(1, 31)], 32);
            fis = addCfarInputs(mamfis);
            testCase.verifyEqual(features.normVariance, ...
                fis.Inputs(2).Range(2), RelTol=1e-12);
        end
    end
end
