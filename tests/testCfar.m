classdef testCfar < matlab.unittest.TestCase
    %TESTCFAR CA-CFAR, OS-CFAR ve pencere yardımcılarının testleri.

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root, 'src'), IncludingSubfolders=true));
        end
    end

    methods (TestMethodSetup)
        function setSeed(~)
            rng(1, 'twister');
        end
    end

    methods (Test)
        function oneDimensionalWindowPicksCorrectCells(testCase)
            power = (1:20).';
            [training, cutIndex] = cfarTrainingCells(power, 3, 1);
            testCase.verifyEqual(cutIndex, (5:16).');
            % Test hücresi 10: ön pencere 6-8, arka pencere 12-14
            testCase.verifyEqual(training(cutIndex == 10, :), [6 7 8 12 13 14]);
        end

        function twoDimensionalWindowWrapsInDoppler(testCase)
            power = reshape(1:48, 8, 6);
            [training, cutIndex] = cfarTrainingCells(power, [1 1], [1 0]);
            % N = 5x3 pencere - 3x1 koruma bloğu
            testCase.verifySize(training, [numel(cutIndex) 12]);
            row = training(cutIndex == sub2ind(size(power), 4, 1), :);
            expectedCols = [6 1 2];   % Doppler sütunu 1'in komşuları sarılır
            expected = [reshape(power([2 6], expectedCols), 1, []), ...
                        reshape(power(3:5, [6 2]), 1, [])];
            testCase.verifyEqual(sort(row), sort(expected));
        end

        function thresholdFactorsInvertPfa(testCase)
            testCase.verifyEqual(caThresholdFactor(8, 1e-3), ...
                8*(1000^(1/8) - 1), RelTol=1e-12);
            for pfa = [1e-2 1e-4 1e-6]
                testCase.verifyEqual(caPfa(caThresholdFactor(32, pfa), 32), ...
                    pfa, RelTol=1e-9);
                testCase.verifyEqual(osPfa(osThresholdFactor(32, 24, pfa), ...
                    32, 24), pfa, RelTol=1e-6);
            end
        end

        function knownTargetIsDetected(testCase)
            power = abs(complexNoise(200, 16)).^2;
            power(100, 8) = 10^(30/10);
            for detector = {@caCfar, @osCfar}
                det1 = detector{1}(power, 1e-6);
                det2 = detector{1}(power, 1e-6, numTrain=[8 4], numGuard=[2 1]);
                testCase.verifyTrue(det1(100, 8));
                testCase.verifyTrue(det2(100, 8));
            end
        end

        function falseAlarmRateMatchesDesignInHomogeneousNoise(testCase)
            % Bağımsız örnekler; Pfa = 1e-3, yaklaşık 4e5 hücre
            pfa = 1e-3;
            power = abs(complexNoise(2048, 200)).^2;
            windows = {{}, {'numTrain', [8 4], 'numGuard', [2 1]}};
            for detector = {@caCfar, @osCfar}
                for w = 1:numel(windows)
                    [det, threshold] = detector{1}(power, pfa, windows{w}{:});
                    measured = nnz(det) / nnz(~isnan(threshold));
                    testCase.verifyEqual(measured, pfa, ...
                        sprintf('%s, pencere %d', func2str(detector{1}), w), ...
                        RelTol=0.2);
                end
            end
        end

        function detectionsDoNotDependOnNoiseLevel(testCase)
            % CFAR özelliği: tüm güçler aynı katsayıyla ölçeklenirse karar aynı
            power = abs(complexNoise(500, 8)).^2;
            for detector = {@caCfar, @osCfar}
                testCase.verifyEqual(detector{1}(power, 1e-2), ...
                    detector{1}(1000*power, 1e-2));
            end
        end

        function strongNeighbourMasksWeakTargetOnlyForCa(testCase)
            power = ones(101, 1);          % belirlenimci arka plan
            power(50) = 10^(20/10);        % zayıf hedef
            power(58) = 10^(30/10);        % eğitim penceresindeki güçlü hedef
            caDet = caCfar(power, 1e-6);
            osDet = osCfar(power, 1e-6);
            testCase.verifyFalse(caDet(50));
            testCase.verifyTrue(osDet(50));
            testCase.verifyTrue(caDet(58) && osDet(58));
        end

        function edgeCellsAreNotTested(testCase)
            [det, threshold] = caCfar(1e6*ones(60, 2), 1e-3);
            testCase.verifyTrue(all(isnan(threshold([1:18, 43:60], :)), 'all'));
            testCase.verifyFalse(any(isnan(threshold(19:42, :)), 'all'));
            testCase.verifyFalse(any(det([1:18, 43:60], :), 'all'));
        end

        function givenThresholdFactorOverridesAnalyticOne(testCase)
            power = abs(complexNoise(200, 4)).^2;
            for detector = {@caCfar, @osCfar}
                [~, threshold, info] = detector{1}(power, 1e-3, thresholdFactor=7);
                testCase.verifyEqual(info.alpha, 7);
                testCase.verifyEqual(threshold, 7*info.noiseEstimate);
            end
        end

        function calibrationMatchesAnalyticFactorForIndependentNoise(testCase)
            % Varsayımların sağlandığı veride ampirik çarpan analitikle aynı
            pfa = [1e-2 1e-3];
            factor = calibrateThresholdFactor(@independentCaStatistic, 100, pfa);
            testCase.verifyEqual(factor, caThresholdFactor(32, pfa), RelTol=0.03);
        end

        function calibrationYieldsRequestedAlarmCount(testCase)
            data = reshape(randperm(10000), 1000, 10);
            [factor, info] = calibrateThresholdFactor( ...
                @(m) data(:, m), 10, [0.05 0.02]);
            testCase.verifyEqual(info.alarmCount, [500 200]);
            testCase.verifyEqual(sum(data(:) > factor, 1), info.alarmCount);
        end

        function calibrationRejectsTooFewSamples(testCase)
            testCase.verifyError(@() calibrateThresholdFactor( ...
                @(m) rand(100, 1), 2, 1e-3), ...
                'calibrateThresholdFactor:tooFewSamples');
        end

        function featuresHaveExpectedValuesAndAreScaleFree(testCase)
            % Ön pencere 1'ler, arka pencere 10'lar: oran 10 dB
            training = [ones(1, 4), 10*ones(1, 4)];
            f = cfarFeatures(training, 6);
            testCase.verifyEqual(f.halfRatioDb, 10, AbsTol=1e-12);
            testCase.verifyEqual(f.normVariance, 4.5^2/5.5^2, RelTol=1e-12);
            testCase.verifyEqual(f.meanToOsDb, 10*log10(5.5/10), RelTol=1e-12);
            testCase.verifyEqual(f.maxHalfVar, 0, AbsTol=1e-12);
            scaled = cfarFeatures(1000*training, 6);
            testCase.verifyEqual(struct2array(scaled), struct2array(f), ...
                AbsTol=1e-10);
        end

        function oversizedWindowIsRejected(testCase)
            testCase.verifyError(@() caCfar(ones(20, 1), 1e-3), ...
                'cfarTrainingCells:windowTooLarge');
        end

        function matchesPhasedDetector1D(testCase)
            pfa = 1e-3;
            power = abs(complexNoise(300, 4)).^2;
            cut = (19:282).';
            for method = ["CA", "OS"]
                reference = phased.CFARDetector(Method=char(method), ...
                    NumTrainingCells=32, NumGuardCells=4, ...
                    ProbabilityFalseAlarm=pfa, ThresholdFactor='Auto', ...
                    ThresholdOutputPort=true);
                if method == "CA"
                    [det, threshold] = caCfar(power, pfa);
                else
                    reference.Rank = 24;
                    [det, threshold] = osCfar(power, pfa);
                end
                [refDet, refThreshold] = reference(power, cut);
                testCase.verifyEqual(threshold(cut, :), refThreshold, ...
                    char(method), RelTol=1e-3);
                testCase.verifyEqual(det(cut, :), logical(refDet), char(method));
            end
        end

        function matchesPhasedDetector2D(testCase)
            pfa = 1e-3;
            power = abs(complexNoise(60, 32)).^2;
            numTrain = [6 3];
            numGuard = [2 1];
            % phased sarma yapmaz: yalnız pencerenin sığdığı hücreleri kıyasla
            [col, row] = meshgrid(5:28, 9:52);
            cut = [row(:).'; col(:).'];
            for method = ["CA", "OS"]
                reference = phased.CFARDetector2D(Method=char(method), ...
                    TrainingBandSize=numTrain, GuardBandSize=numGuard, ...
                    ProbabilityFalseAlarm=pfa, ThresholdFactor='Auto', ...
                    ThresholdOutputPort=true);
                if method == "CA"
                    [det, threshold] = caCfar(power, pfa, ...
                        numTrain=numTrain, numGuard=numGuard);
                else
                    [det, threshold, info] = osCfar(power, pfa, ...
                        numTrain=numTrain, numGuard=numGuard);
                    reference.Rank = info.rank;
                end
                [refDet, refThreshold] = reference(power, cut);
                index = sub2ind(size(power), cut(1,:), cut(2,:)).';
                testCase.verifyEqual(threshold(index), refThreshold(:), ...
                    char(method), RelTol=1e-3);
                testCase.verifyEqual(det(index), logical(refDet(:)), char(method));
            end
        end
    end
end

function statistic = independentCaStatistic(~)
% Bağımsız üstel gürültüde CA-CFAR test istatistiği (güç / ortalama)
power = abs(complexNoise(1024, 64)).^2;
[~, ~, info] = caCfar(power, 1e-3);
tested = ~isnan(info.noiseEstimate);
statistic = power(tested) ./ info.noiseEstimate(tested);
end
