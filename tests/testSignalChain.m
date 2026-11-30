classdef testSignalChain < matlab.unittest.TestCase
    %TESTSIGNALCHAIN Sinyal zinciri testleri.

    properties
        params
    end

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root, 'src'), IncludingSubfolders=true));
        end
    end

    methods (TestMethodSetup)
        function setUp(testCase)
            testCase.params = radarParams();
            rng(1, 'twister');
        end
    end

    methods (Test)
        function pulseHasExpectedLengthAndBandwidth(testCase)
            p = testCase.params;
            s = lfmPulse(p);
            testCase.verifyNumElements(s, round(p.Tp*p.fs));
            testCase.verifyEqual(abs(s), ones(size(s)), AbsTol=1e-12);
            freq = diff(unwrap(angle(s))) * p.fs / (2*pi);
            testCase.verifyEqual(freq(end) - freq(1), p.B, RelTol=0.02);
        end

        function targetAppearsAtTrueRangeAndVelocity(testCase)
            p = testCase.params;
            target = struct('range', 4321, 'velocity', -27, 'snrDb', 0);
            rx = simulateEchoes(p, targets=target);
            [y, rangeAxis] = pulseCompress(rx, p);
            [rd, velocityAxis] = rangeDoppler(y, p);
            [~, idx] = max(abs(rd(:)));
            [r, d] = ind2sub(size(rd), idx);
            testCase.verifyEqual(rangeAxis(r), target.range, ...
                AbsTol=p.c/(2*p.fs));
            testCase.verifyEqual(velocityAxis(d), target.velocity, ...
                AbsTol=velocityAxis(2) - velocityAxis(1));
        end

        function processingGainMatchesTheory(testCase)
            % Menzil ve Doppler hücresine tam oturan hedef: kazanç N*numPulses
            p = testCase.params;
            velocity = 8 * p.PRF/p.numPulses * p.lambda/2;
            target = struct('range', 500*p.c/(2*p.fs), ...
                'velocity', velocity, 'snrDb', 0);
            rx = simulateEchoes(p, targets=target, noisePower=0);
            rd = rangeDoppler(pulseCompress(rx, p), p);
            gain = max(abs(rd(:)).^2);
            expected = round(p.Tp*p.fs) * p.numPulses;
            testCase.verifyEqual(gain, expected, RelTol=0.01);
        end

        function noisePowerIsPreserved(testCase)
            p = testCase.params;
            y = pulseCompress(simulateEchoes(p), p);
            rd = rangeDoppler(y, p);
            testCase.verifyEqual(mean(abs(y(:)).^2), 1, RelTol=0.03);
            testCase.verifyEqual(mean(abs(rd(:)).^2), 1, RelTol=0.03);
        end

        function clutterModelsHaveUnitPower(testCase)
            p = testCase.params;
            for dist = ["rayleigh", "weibull", "k"]
                for velocityStd = [0, 1, Inf]
                    c = generateClutter(20000, p, distribution=dist, ...
                        shape=1.5, velocityStd=velocityStd);
                    testCase.verifyEqual(mean(abs(c(:)).^2), 1, ...
                        sprintf('%s, velocityStd=%g', dist, velocityStd), ...
                        RelTol=0.05);
                end
            end
        end

        function weibullAmplitudeHasRequestedShape(testCase)
            c = generateClutter(5000, testCase.params, ...
                distribution="weibull", shape=1.2, velocityStd=Inf);
            fitted = wblfit(abs(c(:)));
            testCase.verifyEqual(fitted(2), 1.2, RelTol=0.02);
        end

        function clutterLevelAndEdgeMatchRequest(testCase)
            p = testCase.params;
            cnrDb = 20;
            clutter = struct('rangeInterval', [7000, Inf], 'cnrDb', cnrDb, ...
                'velocityStd', Inf);
            rx = simulateEchoes(p, clutter=clutter, noisePower=0);
            [y, rangeAxis] = pulseCompress(rx, p);
            inside = rangeAxis > 7200;
            outside = rangeAxis < 6800;
            insideDb = 10*log10(mean(abs(y(inside,:)).^2, 'all'));
            outsideDb = 10*log10(mean(abs(y(outside,:)).^2, 'all'));
            testCase.verifyEqual(insideDb, cnrDb, AbsTol=0.5);
            testCase.verifyLessThan(outsideDb, cnrDb - 20);
        end

        function outOfRangeTargetIsRejected(testCase)
            target = struct('range', 20e3, 'velocity', 0, 'snrDb', 0);
            testCase.verifyError(@() simulateEchoes(testCase.params, ...
                targets=target), 'simulateEchoes:targetRange');
        end
    end
end
