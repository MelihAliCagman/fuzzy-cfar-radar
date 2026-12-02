classdef testDemoCore < matlab.unittest.TestCase
    %TESTDEMOCORE Demo çekirdeği (senaryo, dedektörler, ölçütler) testleri.

    properties
        Detectors
    end

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            for folder = ["src", "fis"]
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                    fullfile(root, folder), IncludingSubfolders=true));
            end
            testCase.Detectors = demoDetectors();
        end
    end

    methods (Test)
        function sameSeedGivesSameScene(testCase)
            a = demoScene(snrDb=20, numTargets=2, seed=7);
            b = demoScene(snrDb=20, numTargets=2, seed=7);
            testCase.verifyEqual(a.power, b.power);
            c = demoScene(snrDb=20, numTargets=2, seed=8);
            testCase.verifyNotEqual(a.power, c.power);
        end

        function targetsAreAtRequestedCellsAndSnr(testCase)
            scene = demoScene(snrDb=30, numTargets=3, seed=1);
            testCase.verifyEqual(numel(scene.targets), 3);
            testCase.verifyEqual(scene.targets(1).snrDb, 30, AbsTol=1e-9);
            testCase.verifyEqual(scene.targets(2).snrDb, 40, AbsTol=1e-9);
            % Hedefler aynı hız sütununda
            testCase.verifyEqual(numel(unique(scene.cols)), 1);
            % Hücre gücü hedef SNR'ına yakın (gürültü birkaç dB oynatır)
            power = 10*log10(scene.power(scene.rows(1), scene.cols(1)));
            testCase.verifyEqual(power, 30, AbsTol=4);
            noTarget = demoScene(numTargets=0, seed=1);
            testCase.verifyEmpty(noTarget.rows);
        end

        function clutterRaisesPowerOnlyBeyondEdge(testCase)
            scene = demoScene(cnrDb=20, edgeRange=7500, numTargets=0, seed=1);
            below = mean(scene.power(scene.edgeRow-200:scene.edgeRow-10, :), 'all');
            above = mean(scene.power(scene.edgeRow+10:scene.edgeRow+200, :), 'all');
            testCase.verifyEqual(10*log10(above/below), 20, AbsTol=2);
        end

        function everyDetectorFindsStrongTargetInNoise(testCase)
            scene = demoScene(snrDb=35, numTargets=1, seed=3);
            result = demoEvaluate(scene, testCase.Detectors);
            testCase.verifyTrue(all(result.found(1, :)));
            testCase.verifySize(result.detections, [size(scene.power) 5]);
        end

        function presetScenariosGiveShowcaseOutcome(testCase)
            % Demo senaryoları belirli tohumla tekrarlanabilir. Bu test,
            % sunumdaki beklenen sonuçların bozulmadığını denetler.
            two = demoScene(snrDb=24, numTargets=2, seed=1);
            r = demoEvaluate(two, testCase.Detectors);
            testCase.verifyFalse(r.found(1, 1), 'CA karışan hedefte ana hedefi kaçırmalı');
            testCase.verifyTrue(all(r.found(1, 2:5)));
            nearEdge = demoScene(snrDb=32, cnrDb=20, edgeRange=7500, ...
                numTargets=1, nearEdge=true, seed=1);
            r = demoEvaluate(nearEdge, testCase.Detectors);
            testCase.verifyTrue(all(r.found(1, 1:3)));
            testCase.verifyFalse(any(r.found(1, 4:5)), ...
                'Bulanık B kenar yanındaki hedefi bu tohumda kaçırmalı');
        end

        function thresholdsHaveExpectedShape(testCase)
            training = abs(complexNoise(10, 32)).^2;
            [threshold, fisOutput] = testCase.Detectors.thresholds(training);
            testCase.verifySize(threshold, [10 5]);
            testCase.verifySize(fisOutput, [10 3]);
            testCase.verifyGreaterThan(min(threshold, [], 'all'), 0);
        end
    end
end
