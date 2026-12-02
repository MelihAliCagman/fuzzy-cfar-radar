classdef FuzzyCfarDemo < handle
    %FUZZYCFARDEMO Bulanık CFAR canlı demo uygulaması (kodla yazılmış uifigure).
    %   app = FuzzyCfarDemo;   % önce repo kökünde "startup" çalıştırılmalıdır
    %
    %   Sol: senaryo düğmeleri ve kaydırıcılar. Orta: range-Doppler haritası
    %   (beyaz daire: gerçek hedef, kırmızı nokta: seçili dedektörün tespiti)
    %   ve dedektör tablosu. Sağ: haritada tıklanan hücrenin menzil kesiti,
    %   eşikler ve bulanık sistemin çıkışları.
    %
    %   SNR, grafiklerdeki gibi range-Doppler hücresindeki hedef SNR'ıdır.
    %   Her güncelleme TEK bir deneme üretir; sonuçlar rastgeledir. Yanlış
    %   alarm gibi seyrek olaylar için "30 deneme" düğmesi kullanılır.
    %   Eşik çarpanları fis/demoFactors.mat dosyasından (tasarım Pfa = 1e-6).

    properties (Access = public)
        Figure
    end
    properties (Access = private)
        Detectors
        Scene
        Result
        Selected = [1 1]          % [satır sütun]
        Seed = 1
        Accumulated
        Handles = struct()
        DetectorColors = [0.84 0.38 0.30; 0.13 0.40 0.67; 0.20 0.60 0.30; ...
                          0.55 0.25 0.65; 0.95 0.60 0.10];
    end

    methods
        function app = FuzzyCfarDemo()
            app.Detectors = demoDetectors();
            app.buildInterface();
            app.loadScenario(1);
        end

        function delete(app)
            if ~isempty(app.Figure) && isvalid(app.Figure)
                delete(app.Figure);
            end
        end
    end

    methods (Access = private)
        function buildInterface(app)
            h = struct();
            fig = uifigure('Name', 'Bulanık CFAR canlı demo', ...
                'Position', [40 40 1560 880], 'Color', [0.96 0.96 0.97]);
            app.Figure = fig;
            root = uigridlayout(fig, [1 3], 'ColumnWidth', {310, '1.7x', '1x'}, ...
                'Padding', [8 8 8 8], 'ColumnSpacing', 10);

            % ---------------- sol panel
            left = uigridlayout(root, [19 1], 'Padding', [4 4 4 4], 'RowSpacing', 4, ...
                'RowHeight', {28, 30, 30, 8, 22, 34, 22, 34, 22, 34, 22, 34, 24, 24, 24, 22, 30, 32, 38});
            h.left = left;
            uilabel(left, 'Text', 'Senaryo', 'FontWeight', 'bold', 'FontSize', 15);
            scenarioGrid = uigridlayout(left, [1 2], 'Padding', [0 0 0 0], 'ColumnSpacing', 6);
            uibutton(scenarioGrid, 'Text', '1 Yalnız gürültü', 'FontSize', 12, ...
                'ButtonPushedFcn', @(~, ~) app.loadScenario(1));
            uibutton(scenarioGrid, 'Text', '2 Clutter kenarı', 'FontSize', 12, ...
                'ButtonPushedFcn', @(~, ~) app.loadScenario(2));
            scenarioGrid2 = uigridlayout(left, [1 2], 'Padding', [0 0 0 0], 'ColumnSpacing', 6);
            uibutton(scenarioGrid2, 'Text', '3 Karışan hedef', 'FontSize', 12, ...
                'ButtonPushedFcn', @(~, ~) app.loadScenario(3));
            uibutton(scenarioGrid2, 'Text', '4 Kenar yanında hedef', 'FontSize', 12, ...
                'ButtonPushedFcn', @(~, ~) app.loadScenario(4));
            uilabel(left, 'Text', '');

            h.snrLabel = uilabel(left, 'Text', '', 'FontSize', 13);
            h.snr = uislider(left, 'Limits', [0 45], 'Value', 20, ...
                'MajorTicks', 0:15:45, 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) app.previewLabel(h.snrLabel, 'Hedef SNR', e.Value, 'dB'), ...
                'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.cnrLabel = uilabel(left, 'Text', '', 'FontSize', 13);
            h.cnr = uislider(left, 'Limits', [0 30], 'Value', 20, ...
                'MajorTicks', 0:10:30, 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) app.previewLabel(h.cnrLabel, 'Clutter gücü (CNR)', e.Value, 'dB'), ...
                'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.edgeLabel = uilabel(left, 'Text', '', 'FontSize', 13);
            h.edge = uislider(left, 'Limits', [4 12], 'Value', 7.5, ...
                'MajorTicks', 4:2:12, 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) app.previewLabel(h.edgeLabel, 'Clutter kenarı konumu', e.Value, 'km'), ...
                'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.targetsLabel = uilabel(left, 'Text', '', 'FontSize', 13);
            h.targets = uislider(left, 'Limits', [0 4], 'Value', 1, ...
                'MajorTicks', 0:4, 'MinorTicks', [], ...
                'ValueChangingFcn', @(~, e) app.previewLabel(h.targetsLabel, 'Hedef sayısı', round(e.Value), ''), ...
                'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.clutterCheck = uicheckbox(left, 'Text', 'Clutter var', 'Value', false, 'FontSize', 13, ...
                'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.nearEdge = uicheckbox(left, 'Text', 'Ana hedef kenarın yanında', 'Value', false, ...
                'FontSize', 13, 'ValueChangedFcn', @(~, ~) app.parametersChanged());
            h.zoom = uicheckbox(left, 'Text', 'Seçili hücrenin çevresini yakınlaştır', 'Value', true, ...
                'FontSize', 13, 'ValueChangedFcn', @(~, ~) app.refreshDisplays());
            uilabel(left, 'Text', 'Haritada gösterilen dedektör', 'FontSize', 13);
            h.detector = uidropdown(left, 'Items', cellstr(app.Detectors.names), ...
                'Value', char(app.Detectors.names(4)), 'FontSize', 13, ...
                'ValueChangedFcn', @(~, ~) app.refreshDisplays());
            uibutton(left, 'Text', 'Yeni rastgele veri', 'FontSize', 13, ...
                'ButtonPushedFcn', @(~, ~) app.newRandomData());
            h.trialsButton = uibutton(left, 'Text', '30 deneme çalıştır', 'FontSize', 13, ...
                'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) app.runTrials(30));
            app.Handles = h;

            % ---------------- orta panel
            center = uigridlayout(root, [3 1], 'Padding', [0 0 0 0], ...
                'RowHeight', {'1.9x', 190, 56}, 'RowSpacing', 6);
            h.mapAxes = uiaxes(center);
            h.table = uitable(center, 'FontSize', 12, ...
                'ColumnName', {'Dedektör', 'Hedef', 'Yanlış alarm', ...
                    'Hedef (N)', 'Kenar alarmı (N)', 'Toplam alarm (N)'}, ...
                'ColumnWidth', 'auto', 'RowName', {});
            h.status = uilabel(center, 'Text', '', 'FontSize', 13, 'WordWrap', 'on', ...
                'VerticalAlignment', 'top');

            % ---------------- sağ panel
            right = uigridlayout(root, [2 1], 'Padding', [0 0 0 0], ...
                'RowHeight', {'1x', '1.15x'}, 'RowSpacing', 6);
            h.cutAxes = uiaxes(right);
            h.inspector = uitextarea(right, 'Editable', 'off', 'FontSize', 13, ...
                'FontName', 'Consolas');
            app.Handles = h;
        end

        function previewLabel(~, label, name, value, unit)
            if isempty(unit)
                label.Text = sprintf('%s: %d', name, round(value));
            else
                label.Text = sprintf('%s: %.1f %s', name, value, unit);
            end
        end

    end

    methods (Access = public)
        function loadScenario(app, index)
            h = app.Handles;
            presets = struct( ...
                'snr',     {20, 25, 24, 32}, ...
                'cnr',     {20, 20, 20, 20}, ...
                'edge',    {7.5, 7.5, 7.5, 7.5}, ...
                'targets', {1, 1, 2, 1}, ...
                'clutter', {false, true, false, true}, ...
                'near',    {false, false, false, true}, ...
                'zoom',    {true, false, true, true}, ...
                'seed',    {2, 1, 1, 1});
            p = presets(index);
            h.snr.Value = p.snr;
            h.cnr.Value = p.cnr;
            h.edge.Value = p.edge;
            h.targets.Value = p.targets;
            h.clutterCheck.Value = p.clutter;
            h.nearEdge.Value = p.near;
            h.zoom.Value = p.zoom;
            app.Seed = p.seed;
            app.parametersChanged();
        end

        function newRandomData(app)
            app.Seed = app.Seed + 1;
            app.update();
        end

        function parametersChanged(app)
            app.Handles.targets.Value = round(app.Handles.targets.Value);
            app.resetAccumulated();
            app.update();
        end

        function resetAccumulated(app)
            app.Accumulated = struct('trials', 0, 'found', zeros(1, 5), ...
                'edge', zeros(1, 5), 'false', zeros(1, 5), 'possible', 0);
        end

        function options = sceneOptions(app)
            h = app.Handles;
            cnr = -Inf;
            if h.clutterCheck.Value
                cnr = h.cnr.Value;
            end
            options = {'snrDb', h.snr.Value, 'cnrDb', cnr, ...
                'edgeRange', 1000*h.edge.Value, ...
                'numTargets', round(h.targets.Value), ...
                'nearEdge', logical(h.nearEdge.Value)};
        end

        function update(app)
            h = app.Handles;
            previewAll(app);
            h.status.Text = 'Hesaplanıyor...';
            drawnow limitrate;
            app.Scene = demoScene(app.sceneOptions{:}, 'seed', app.Seed);
            app.Result = demoEvaluate(app.Scene, app.Detectors);
            if ~isempty(app.Scene.rows)
                app.Selected = [app.Scene.rows(1), app.Scene.cols(1)];
            else
                app.Selected = [round(numel(app.Scene.rangeAxis)/3), ...
                    round(numel(app.Scene.velocityAxis)/2)];
            end
            app.refreshDisplays();
        end

        function previewAll(app)
            h = app.Handles;
            app.previewLabel(h.snrLabel, 'Hedef SNR', h.snr.Value, 'dB');
            app.previewLabel(h.cnrLabel, 'Clutter gücü (CNR)', h.cnr.Value, 'dB');
            app.previewLabel(h.edgeLabel, 'Clutter kenarı konumu', h.edge.Value, 'km');
            app.previewLabel(h.targetsLabel, 'Hedef sayısı', h.targets.Value, '');
        end

        function index = detectorIndex(app)
            index = find(app.Detectors.names == string(app.Handles.detector.Value), 1);
        end

        function refreshDisplays(app)
            app.drawMap();
            app.drawCut();
            app.fillTable();
            app.fillInspector();
            app.Handles.status.Text = app.statusText();
            drawnow limitrate;
        end

        function drawMap(app)
            h = app.Handles;
            ax = h.mapAxes;
            cla(ax); hold(ax, 'on');
            scene = app.Scene;
            imagesc(ax, scene.velocityAxis, scene.rangeAxis/1000, ...
                10*log10(scene.power + eps), 'HitTest', 'on', ...
                'ButtonDownFcn', @(~, ~) app.mapClicked());
            ax.YDir = 'normal'; ax.CLim = [-5 40];
            colormap(ax, 'parula'); box(ax, 'on');
            ax.XLim = [min(scene.velocityAxis) max(scene.velocityAxis)];
            rangeMax = max(scene.rangeAxis)/1000;
            if h.zoom.Value
                center = scene.rangeAxis(app.Selected(1))/1000;
                ax.YLim = [max(0, center - 0.6), min(rangeMax, center + 0.6)];
            else
                ax.YLim = [0 rangeMax];
            end
            xlabel(ax, 'Radyal hız (m/s)'); ylabel(ax, 'Menzil (km)');
            ax.FontSize = 13;
            d = app.detectorIndex();
            % Sıra: seçili hücre en altta, gerçek hedef halkası, tespitler en üstte
            plot(ax, scene.velocityAxis(app.Selected(2)), ...
                scene.rangeAxis(app.Selected(1))/1000, 'y+', 'MarkerSize', 26, ...
                'LineWidth', 1.6, 'HitTest', 'off');
            for j = 1:numel(scene.rows)
                plot(ax, scene.velocityAxis(scene.cols(j)), ...
                    scene.rangeAxis(scene.rows(j))/1000, 'wo', 'MarkerSize', 24, ...
                    'LineWidth', 2, 'HitTest', 'off');
            end
            if ~isnan(scene.edgeRow)
                yline(ax, scene.rangeAxis(scene.edgeRow)/1000, 'w--', 'LineWidth', 1.2, ...
                    'HitTest', 'off');
            end
            [rows, cols] = find(app.Result.detections(:, :, d));
            plot(ax, scene.velocityAxis(cols), scene.rangeAxis(rows)/1000, 'd', ...
                'MarkerSize', 10, 'MarkerFaceColor', [1 0.1 0.1], ...
                'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HitTest', 'off');
            title(ax, sprintf('Range-Doppler haritası, tespitler: %s', app.Detectors.names(d)), ...
                'FontSize', 14);
            colorbar(ax);
        end

        function mapClicked(app)
            ax = app.Handles.mapAxes;
            point = ax.CurrentPoint;
            [~, col] = min(abs(app.Scene.velocityAxis - point(1, 1)));
            [~, row] = min(abs(app.Scene.rangeAxis/1000 - point(1, 2)));
            window = app.Detectors.window;
            margin = window.numTrain + window.numGuard;
            row = min(max(row, margin + 1), numel(app.Scene.rangeAxis) - margin);
            app.Selected = [row, col];
            app.drawMap(); app.drawCut(); app.fillInspector();
        end

        function [threshold, fisOutput, cutRows, training] = columnThresholds(app, col)
            window = app.Detectors.window;
            power = app.Scene.power(:, col);
            [training, cutIndex] = cfarTrainingCells(power, window.numTrain, window.numGuard);
            [thr, fisOutput] = app.Detectors.thresholds(training);
            threshold = nan(numel(power), 5);
            threshold(cutIndex, :) = thr;
            cutRows = cutIndex;
        end

        function drawCut(app)
            ax = app.Handles.cutAxes;
            cla(ax); hold(ax, 'on');
            scene = app.Scene;
            row = app.Selected(1); col = app.Selected(2);
            threshold = app.columnThresholds(col);
            rowWindow = max(1, row-60) : min(numel(scene.rangeAxis), row+60);
            x = scene.rangeAxis(rowWindow) / 1000;
            d = app.detectorIndex();
            plot(ax, x, 10*log10(scene.power(rowWindow, col) + eps), '-', ...
                'Color', [0.55 0.55 0.55], 'LineWidth', 1);
            plot(ax, x, 10*log10(threshold(rowWindow, 1)), '-', 'Color', app.DetectorColors(1, :), 'LineWidth', 1.8);
            plot(ax, x, 10*log10(threshold(rowWindow, 2)), '-', 'Color', app.DetectorColors(2, :), 'LineWidth', 1.8);
            fuzzyLine = plot(ax, x, 10*log10(threshold(rowWindow, d)), '-', ...
                'Color', app.DetectorColors(d, :), 'LineWidth', 3);
            if d <= 2
                fuzzyLine.LineStyle = ':';
            end
            for j = 1:numel(scene.rows)
                if scene.cols(j) == col && ismember(scene.rows(j), rowWindow)
                    plot(ax, scene.rangeAxis(scene.rows(j))/1000, ...
                        10*log10(scene.power(scene.rows(j), col)), 'kv', ...
                        'MarkerFaceColor', 'k', 'MarkerSize', 7);
                end
            end
            xline(ax, scene.rangeAxis(row)/1000, '-', 'Color', [1 0.75 0], 'LineWidth', 1.5);
            if ~isnan(scene.edgeRow) && ismember(scene.edgeRow, rowWindow)
                xline(ax, scene.rangeAxis(scene.edgeRow)/1000, 'k--');
            end
            ax.FontSize = 12; grid(ax, 'on'); box(ax, 'on');
            xlabel(ax, 'Menzil (km)'); ylabel(ax, 'Güç (dB)');
            title(ax, sprintf('Seçili hız sütunu: %.1f m/s', scene.velocityAxis(col)), 'FontSize', 13);
            legend(ax, [{'Güç', 'CA eşiği', 'OS eşiği'}, {char(app.Detectors.names(d) + " eşiği")}], ...
                'Location', 'best', 'FontSize', 10);
            ax.XLim = [x(1) x(end)];
        end

        function fillTable(app)
            res = app.Result; acc = app.Accumulated;
            names = cellstr(app.Detectors.names);
            numTargets = size(res.found, 1);
            data = cell(5, 6);
            for d = 1:5
                data{d, 1} = names{d};
                if numTargets == 0
                    data{d, 2} = '-';
                else
                    data{d, 2} = sprintf('%d / %d', sum(res.found(:, d)), numTargets);
                end
                data{d, 3} = res.falseAlarms(d);
                if acc.trials > 0
                    if acc.possible > 0
                        data{d, 4} = sprintf('%d / %d', acc.found(d), acc.possible);
                    else
                        data{d, 4} = '-';
                    end
                    data{d, 5} = acc.edge(d);
                    data{d, 6} = acc.false(d);
                else
                    data{d, 4} = ''; data{d, 5} = ''; data{d, 6} = '';
                end
            end
            app.Handles.table.Data = data;
            names = app.Handles.table.ColumnName;
            names{4} = sprintf('Hedef (N=%d)', acc.trials);
            app.Handles.table.ColumnName = names;
        end

        function fillInspector(app)
            scene = app.Scene; det = app.Detectors;
            row = app.Selected(1); col = app.Selected(2);
            window = det.window;
            [training, cutIndex] = cfarTrainingCells(scene.power(:, col), ...
                window.numTrain, window.numGuard);
            k = find(cutIndex == row, 1);
            lines = {};
            lines{end+1} = sprintf('Seçili hücre: %.2f km, %.1f m/s', ...
                scene.rangeAxis(row)/1000, scene.velocityAxis(col));
            lines{end+1} = sprintf('Hücre gücü: %.1f dB', 10*log10(scene.power(row, col)));
            if isempty(k)
                lines{end+1} = 'Bu hücre pencere dışında; karar verilmez.';
            else
                features = cfarFeatures(training(k, :), det.rank);
                [thr, fis] = det.thresholds(training(k, :));
                lines{end+1} = '';
                lines{end+1} = 'Bulanık sistemin girişleri:';
                lines{end+1} = sprintf('  D (ön/arka farkı) = %5.2f dB', features.halfRatioDb);
                lines{end+1} = sprintf('  V (normalize varyans) = %5.2f', features.normVariance);
                lines{end+1} = '';
                lines{end+1} = 'Bulanık sistemin çıkışları:';
                lines{end+1} = sprintf('  A (ağırlık)  w  = %5.2f   (1 = CA, 0 = OS)', fis(1));
                lines{end+1} = sprintf('  B Mamdani    Δ  = %+5.2f dB (OS eşiğine ekleme)', fis(2));
                lines{end+1} = sprintf('  B Sugeno     Δ  = %+5.2f dB', fis(3));
                lines{end+1} = '';
                lines{end+1} = 'Eşikler (dB) ve karar:';
                power = scene.power(row, col);
                for d = 1:5
                    mark = 'yok';
                    if power > thr(d)
                        mark = 'TESPİT';
                    end
                    lines{end+1} = sprintf('  %-21s %5.1f   %s', det.names(d), ...
                        10*log10(thr(d)), mark); %#ok<AGROW>
                end
                lines{end+1} = '';
                lines{end+1} = app.interpretation(features, fis);
            end
            app.Handles.inspector.Value = lines;
        end

        function text = interpretation(~, features, fis)
            D = features.halfRatioDb; V = features.normVariance;
            if D < 3 && V < 1.5
                text = 'Yorum: komşular benzer ve düzenli: homojen ortam.';
            elseif V > 5
                text = 'Yorum: komşular çok düzensiz: karışan hedef belirtisi, OS''ye güvenilir.';
            elseif D > 5
                text = 'Yorum: ön ve arka taraf çok farklı: clutter kenarı belirtisi.';
            else
                text = 'Yorum: belirsiz bölge; kurallar kısmen birlikte çalışıyor.';
            end
            text = [text sprintf('  (B Δ = %+.1f dB)', fis(2))];
        end

        function text = statusText(app)
            scene = app.Scene;
            text = sprintf(['Kırmızı baklava: tespit · beyaz daire: gerçek hedef · sarı +: seçili hücre · ', ...
                'kesikli çizgi: clutter kenarı. Tek deneme (tohum %d); seyrek olaylar için "30 deneme ', ...
                'çalıştır". Haritada bir hücreye tıklayarak eşikleri ve bulanık çıkışı görürsün. ', ...
                'Tablo: "Hedef" ve "Yanlış alarm" bu denemeyi, (N) sütunları denemelerin toplamını gösterir.'], ...
                app.Seed);
        end

        function runTrials(app, count)
            h = app.Handles;
            h.trialsButton.Enable = 'off';
            cleanup = onCleanup(@() set(h.trialsButton, 'Enable', 'on')); %#ok<NASGU>
            app.resetAccumulated();
            options = app.sceneOptions;
            for i = 1:count
                scene = demoScene(options{:}, 'seed', 1000*app.Seed + i);
                res = demoEvaluate(scene, app.Detectors);
                acc = app.Accumulated;
                acc.trials = acc.trials + 1;
                acc.found = acc.found + sum(res.found, 1);
                acc.possible = acc.possible + size(res.found, 1);
                acc.edge = acc.edge + res.edgeAlarms;
                acc.false = acc.false + res.falseAlarms;
                app.Accumulated = acc;
                h.status.Text = sprintf('%d / %d deneme tamamlandı...', i, count);
                app.fillTable();
                drawnow;
            end
            h.status.Text = app.statusText();
            app.fillTable();
            drawnow;
            pause(0.2);
        end
    end
end
