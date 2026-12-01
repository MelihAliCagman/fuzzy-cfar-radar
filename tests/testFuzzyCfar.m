classdef testFuzzyCfar < matlab.unittest.TestCase
    %TESTFUZZYCFAR Bulanık CFAR dedektörü ve hızlı tablo testleri.

    properties
        weightModel
        correctionModel
    end

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            for folder = ["src", "fis"]
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                    fullfile(root, folder), IncludingSubfolders=true));
            end
            testCase.weightModel = fuzzyCfarModel(buildMamdaniCfar("weight"));
            testCase.correctionModel = ...
                fuzzyCfarModel(buildMamdaniCfar("correction"));
        end
    end

    methods (TestMethodSetup)
        function setSeed(~)
            rng(1, 'twister');
        end
    end

    methods (Test)
        function lookupTableMatchesEvalfis(testCase)
            points = [40*rand(20000, 1), 31*rand(20000, 1)];
            % Geçiş bölgelerini yoğun örnekle
            points = [points; 7*rand(20000, 2)];
            models = {testCase.weightModel, testCase.correctionModel};
            types = ["weight", "correction"];
            tolerance = [0.01, 0.05];     % w birimi ve dB
            for k = 1:2
                exact = evalfis(buildMamdaniCfar(types(k)), points);
                clipped = min(points, models{k}.upperLimit);
                fast = models{k}.lookup(clipped(:,1), clipped(:,2));
                testCase.verifyLessThan(max(abs(fast - exact)), ...
                    tolerance(k), char(types(k)));
            end
        end

        function weightEndpointsReproduceCaAndOs(testCase)
            % Homojen eğitim hücreleri: w = 1, taban = analitik CA eşiği
            homogeneous = ones(1, 32);
            [base, w] = fuzzyThresholdBase(homogeneous, 24, 1e-6, ...
                testCase.weightModel);
            testCase.verifyEqual(w, 1, AbsTol=1e-6);
            testCase.verifyEqual(base, caThresholdFactor(32, 1e-6), RelTol=1e-6);
            % Tek güçlü aykırı değer: w = 0, taban = analitik OS eşiği
            withInterferer = [ones(1, 31), 1000];
            [base, w] = fuzzyThresholdBase(withInterferer, 24, 1e-6, ...
                testCase.weightModel);
            testCase.verifyEqual(w, 0, AbsTol=1e-6);
            testCase.verifyEqual(base, osThresholdFactor(32, 24, 1e-6), ...
                RelTol=1e-6);
        end

        function correctionShiftsOsThreshold(testCase)
            % Homojen: düzeltme yok, taban = analitik OS eşiği
            [base, delta] = fuzzyThresholdBase(ones(1, 32), 24, 1e-6, ...
                testCase.correctionModel);
            testCase.verifyEqual(delta, 0, AbsTol=1e-6);
            testCase.verifyEqual(base, osThresholdFactor(32, 24, 1e-6), ...
                RelTol=1e-6);
            % Clutter kenarı (yarılar arası 13 dB): eşik 3 dB yükselir
            edge = [ones(1, 16), 20*ones(1, 16)];
            [base, delta] = fuzzyThresholdBase(edge, 24, 1e-6, ...
                testCase.correctionModel);
            testCase.verifyEqual(delta, 3, AbsTol=1e-6);
            testCase.verifyEqual(base, ...
                20*osThresholdFactor(32, 24, 1e-6)*10^0.3, RelTol=1e-6);
        end

        function knownTargetIsDetectedAndDecisionIsScaleFree(testCase)
            power = abs(complexNoise(300, 8)).^2;
            power(150, 4) = 10^(30/10);
            for model = {testCase.weightModel, testCase.correctionModel}
                det = fuzzyCfar(power, 1e-6, model{1});
                testCase.verifyTrue(det(150, 4));
                testCase.verifyEqual(fuzzyCfar(power, 1e-3, model{1}), ...
                    fuzzyCfar(1000*power, 1e-3, model{1}));
            end
        end

        function edgesAreNotTestedAndFactorScalesThreshold(testCase)
            power = abs(complexNoise(100, 2)).^2;
            [~, t1] = fuzzyCfar(power, 1e-3, testCase.weightModel);
            [~, t2] = fuzzyCfar(power, 1e-3, testCase.weightModel, ...
                thresholdFactor=2);
            testCase.verifyTrue(all(isnan(t1([1:18, 83:100], :)), 'all'));
            testCase.verifyEqual(t2(19:82, :), 2*t1(19:82, :), RelTol=1e-12);
        end

        function allZeroInputGivesNoDetection(testCase)
            det = fuzzyCfar(zeros(60, 1), 1e-3, testCase.weightModel);
            testCase.verifyFalse(any(det));
        end
    end
end
