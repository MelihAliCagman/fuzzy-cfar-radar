classdef testEvaluateDetectors < matlab.unittest.TestCase
    %TESTEVALUATEDETECTORS Senaryo motorunun boyut ve tutarlılık testleri.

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
        function perCpiCountsMatchTotals(testCase)
            thresholdFcn = @(t) 20*[mean(t, 2), median(t, 2), 2*median(t, 2)];
            result = evaluateDetectors(thresholdFcn, 3, seed=5, ...
                numCpiPd=2, numCpiEdge=6, snrDb=[10 20]);
            testCase.verifySize(result.pd, [3 3 2]);
            testCase.verifySize(result.pdCpi, [2 3 3 2]);
            total = squeeze(sum(result.pdCpi, 1));          % [senaryo x det x SNR]
            testCase.verifyEqual(total ./ (2*result.trialsPerCpi), ...
                result.pd, AbsTol=1e-12);
            testCase.verifySize(result.edgeAlarmCpi, [6 3 2]);
            testCase.verifyEqual(sum(result.edgeHitMask), 6);
        end

        function sameSeedGivesSameResult(testCase)
            thresholdFcn = @(t) 20*[mean(t, 2), median(t, 2)];
            options = {2, 'seed', 9, 'numCpiPd', 1, 'numCpiEdge', 2, 'snrDb', 15};
            first = evaluateDetectors(thresholdFcn, options{:});
            second = evaluateDetectors(thresholdFcn, options{:});
            testCase.verifyEqual(first.pd, second.pd);
            testCase.verifyEqual(first.edgeAlarmCpi, second.edgeAlarmCpi);
        end

        function detectorCountDoesNotChangeRandomStream(testCase)
            one = @(t) 20*median(t, 2);
            two = @(t) 20*[median(t, 2), 3*median(t, 2)];
            a = evaluateDetectors(one, 1, seed=3, numCpiPd=1, ...
                numCpiEdge=2, snrDb=[10 25]);
            b = evaluateDetectors(two, 2, seed=3, numCpiPd=1, ...
                numCpiEdge=2, snrDb=[10 25]);
            testCase.verifyEqual(a.pd(:, 1, :), b.pd(:, 1, :));
        end
    end
end
