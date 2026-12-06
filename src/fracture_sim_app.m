function fracture_sim_app()
    % FRACTURE_SIM_APP Glavno sucelje za usporedbu Modela A i Modela B.
    % Oslanja se na funkcije simulateModelA, simulateModelB i buildSonificationSignal.

    fig = uifigure( ...
        'Name', 'Stohasticko sirenje pukotine - vizualizacija i sonifikacija', ...
        'Position', [90, 70, 1280, 760], ...
        'Color', [0.96, 0.97, 0.98]);

    mainGrid = uigridlayout(fig, [1, 2]);
    mainGrid.ColumnWidth = {320, '1x'};
    mainGrid.Padding = [12, 12, 12, 12];
    mainGrid.ColumnSpacing = 12;

    %% --- Lijevi panel: Kontrole ---
    ctrlPanel = uipanel(mainGrid, ...
        'Title', 'Upravljanje simulacijom', ...
        'FontWeight', 'bold', ...
        'FontSize', 13, ...
        'BackgroundColor', 'white');

    ctrlGrid = uigridlayout(ctrlPanel, [20, 1]);
    ctrlGrid.RowHeight = {19, 26, 19, 32, 19, 32, 19, 26, 19, 26, 19, 26, 19, 26, 36, 36, 19, 50, 110, '1x'};
    ctrlGrid.RowSpacing = 3;

    uilabel(ctrlGrid, 'Text', 'Broj realizacija (M):', 'FontWeight', 'bold');
    spnM = uispinner(ctrlGrid, 'Limits', [10, 1000], 'Step', 10, 'Value', 150);

    uilabel(ctrlGrid, 'Text', 'Intenzitet rasipanja / skokova (\sigma):', 'FontWeight', 'bold');
    sldSigma = uislider(ctrlGrid, 'Limits', [0.05, 0.90], 'Value', 0.35);

    uilabel(ctrlGrid, 'Text', 'Amplituda naprezanja \Delta\sigma (MPa):', 'FontWeight', 'bold');
    sldStress = uislider(ctrlGrid, 'Limits', [60, 160], 'Value', 100);

    uilabel(ctrlGrid, 'Text', 'Kriticna duljina a_c (mm):', 'FontWeight', 'bold');
    spnAc = uispinner(ctrlGrid, 'Limits', [15, 50], 'Step', 1, 'Value', 30);

    uilabel(ctrlGrid, 'Text', 'Prikazano putanja:', 'FontWeight', 'bold');
    spnShow = uispinner(ctrlGrid, 'Limits', [0, 100], 'Step', 5, 'Value', 35);

    uilabel(ctrlGrid, 'Text', 'Sjeme slucajnosti (RNG seed):', 'FontWeight', 'bold');
    spnSeed = uispinner(ctrlGrid, 'Limits', [1, 999999], 'Step', 1, 'Value', 42);

    uilabel(ctrlGrid, 'Text', 'Zvucni kanal (sonifikacija):', 'FontWeight', 'bold');
    ddAudio = uidropdown(ctrlGrid, ...
        'Items', {'Model A (Kontinuirani)', 'Model B (Skokoviti)', 'Iskljuceno'}, ...
        'Value', 'Model B (Skokoviti)');

    btnRun = uibutton(ctrlGrid, ...
        'Text', 'Pokreni simulaciju', ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.15, 0.45, 0.75], ...
        'FontColor', 'white');

    btnAnimate = uibutton(ctrlGrid, ...
        'Text', 'Animiraj i pusti zvuk', ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.18, 0.60, 0.42], ...
        'FontColor', 'white');

    uilabel(ctrlGrid, 'Text', 'Fiksni parametri:', 'FontWeight', 'bold');
    uilabel(ctrlGrid, ...
        'Text', sprintf('a_0 = 2.0 mm | \\DeltaN = 250 | 40 000 ciklusa\nE[\\Deltaa_A] = E[\\Deltaa_B] (uskladeni prosjek)'), ...
        'FontSize', 10.5, ...
        'FontColor', [0.25, 0.28, 0.32], ...
        'WordWrap', 'on');

    uilabel(ctrlGrid, 'Text', 'Statisticki sazetak:', 'FontWeight', 'bold');
    lblSummary = uilabel(ctrlGrid, ...
        'Text', 'Cekanje...', ...
        'FontSize', 11, ...
        'WordWrap', 'on', ...
        'VerticalAlignment', 'top');

    uilabel(ctrlGrid, ...
        'Text', 'Isti seed daje potpuno ponovljiv rezultat i zvuk.', ...
        'FontSize', 10, ...
        'FontColor', [0.4, 0.42, 0.45], ...
        'WordWrap', 'on');

    %% --- Desni panel: 2x2 grafovi ---
    plotGrid = uigridlayout(mainGrid, [2, 2]);
    plotGrid.RowHeight = {'1.2x', '1x'};
    plotGrid.ColumnWidth = {'1x', '1x'};
    plotGrid.RowSpacing = 10;
    plotGrid.ColumnSpacing = 10;

    axA = uiaxes(plotGrid); grid(axA, 'on');
    xlabel(axA, 'Broj ciklusa N'); ylabel(axA, 'Duljina pukotine a (mm)');

    axB = uiaxes(plotGrid); grid(axB, 'on');
    xlabel(axB, 'Broj ciklusa N'); ylabel(axB, 'Duljina pukotine a (mm)');

    axFail = uiaxes(plotGrid); grid(axFail, 'on');
    xlabel(axFail, 'Broj ciklusa N'); ylabel(axFail, 'Vjerojatnost loma P_f(N)');
    ylim(axFail, [0, 1.05]);

    axFront = uiaxes(plotGrid); grid(axFront, 'on');
    xlabel(axFront, 'Duljina pukotine a (mm)');
    yticks(axFront, [1, 2]);
    yticklabels(axFront, {'Model B (Skokovi)', 'Model A (Kontinuirani)'});
    ylim(axFront, [0.3, 2.7]);

    simData = struct();
    audioObj = [];
    isAnimating = false;

    btnRun.ButtonPushedFcn = @(~, ~) runSimulation();
    btnAnimate.ButtonPushedFcn = @(~, ~) animateAndSonify();
    fig.CloseRequestFcn = @(~, ~) closeApp();

    runSimulation();

    function closeApp()
        isAnimating = false;
        stopAudio();
        delete(fig);
    end

    function stopAudio()
        if ~isempty(audioObj) && isvalid(audioObj)
            stop(audioObj);
        end
    end

    function runSimulation()
        isAnimating = false;
        stopAudio();

        M = round(spnM.Value);
        sigma = sldSigma.Value;
        dSigma = sldStress.Value;
        ac = spnAc.Value;
        nShow = round(spnShow.Value);
        seedVal = round(spnSeed.Value);

        rng(seedVal, 'twister');

        a0 = 2.0; C = 1.5e-11; m = 3.0;
        dN = 250; nSteps = 160;
        N = (0:nSteps) * dN;

        [aA, failN_A] = simulateModelA(M, nSteps, dN, a0, ac, C, m, dSigma, sigma);
        [aB, failN_B] = simulateModelB(M, nSteps, dN, a0, ac, C, m, dSigma, sigma);

        simData.N = N; simData.aA = aA; simData.aB = aB;
        simData.failN_A = failN_A; simData.failN_B = failN_B;
        simData.ac = ac; simData.nShow = nShow;

        meanA = mean(aA, 1);

        plotEnsemble(axA, N, aA, ac, nShow, [0.12, 0.45, 0.78], ...
            'Model A: Kontinuirani rast (log-normalni sum)', []);
        plotEnsemble(axB, N, aB, ac, nShow, [0.82, 0.33, 0.18], ...
            'Model B: Skokoviti / rafalni rast (uskladeni prosjek)', meanA);
        plotFailureCurves(axFail, N, failN_A, failN_B);
        plotCrackFront(axFront, aA(:, end), aB(:, end), ac, N(end));

        pfA = mean(~isnan(failN_A)) * 100;
        pfB = mean(~isnan(failN_B)) * 100;
        medA = median(failN_A, 'omitnan');
        medB = median(failN_B, 'omitnan');
        iqrA = iqr(failN_A);
        iqrB = iqr(failN_B);

        lblSummary.Text = sprintf([ ...
            'Model A: lom %.0f%% | med N_f = %s | IQR = %s\n' ...
            'Model B: lom %.0f%% | med N_f = %s | IQR = %s'], ...
            pfA, formatMetric(medA), formatMetric(iqrA), ...
            pfB, formatMetric(medB), formatMetric(iqrB));
    end

    function animateAndSonify()
        if isempty(simData) || ~isfield(simData, 'N')
            runSimulation();
        end

        stopAudio();
        isAnimating = true;
        btnAnimate.Enable = 'off';
        btnRun.Enable = 'off';

        N = simData.N; aA = simData.aA; aB = simData.aB; ac = simData.ac;
        nSteps = length(N) - 1;
        durationSec = 4.5;
        fs = 22050;
        choice = ddAudio.Value;

        if strcmp(choice, 'Model A (Kontinuirani)')
            sigAudio = buildSonificationSignal(aA, ac, durationSec, fs, false);
            audioObj = audioplayer(sigAudio, fs);
            play(audioObj);
        elseif strcmp(choice, 'Model B (Skokoviti)')
            sigAudio = buildSonificationSignal(aB, ac, durationSec, fs, true);
            audioObj = audioplayer(sigAudio, fs);
            play(audioObj);
        end

        tStart = tic;
        while isvalid(fig) && isAnimating
            frac = min(1.0, toc(tStart) / durationSec);
            idx = max(1, min(nSteps + 1, round(frac * nSteps) + 1));
            plotCrackFront(axFront, aA(:, idx), aB(:, idx), ac, N(idx));
            drawnow limitrate;
            if frac >= 1.0, break; end
            pause(0.02);
        end

        if isvalid(fig)
            plotCrackFront(axFront, aA(:, end), aB(:, end), ac, N(end));
            drawnow;
            btnAnimate.Enable = 'on';
            btnRun.Enable = 'on';
        end
        isAnimating = false;
    end
end

function plotEnsemble(ax, N, aPaths, ac, nShow, colorRGB, plotTitle, refMean)
    cla(ax); hold(ax, 'on');
    mActual = min(nShow, size(aPaths, 1));
    for i = 1:mActual
        plot(ax, N, aPaths(i, :), 'Color', [colorRGB, 0.18], 'LineWidth', 0.9);
    end
    p10 = prctile(aPaths, 10, 1);
    p90 = prctile(aPaths, 90, 1);
    fill(ax, [N, fliplr(N)], [p10, fliplr(p90)], colorRGB, 'FaceAlpha', 0.20, 'EdgeColor', 'none');
    plot(ax, N, mean(aPaths, 1), 'Color', colorRGB, 'LineWidth', 2.4);
    if ~isempty(refMean)
        plot(ax, N, refMean, ':', 'Color', [0.12, 0.45, 0.78], 'LineWidth', 2.0);
    end
    yline(ax, ac, '--k', sprintf('a_c = %.0f mm', ac), 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'left');
    xlim(ax, [0, max(N)]); ylim(ax, [0, ac * 1.4]);
    title(ax, plotTitle); hold(ax, 'off');
end

function plotFailureCurves(ax, N, failN_A, failN_B)
    cla(ax); hold(ax, 'on');
    pfA = arrayfun(@(n) mean(failN_A <= n, 'omitnan'), N);
    pfB = arrayfun(@(n) mean(failN_B <= n, 'omitnan'), N);
    plot(ax, N, pfA, 'Color', [0.12, 0.45, 0.78], 'LineWidth', 2.4, 'DisplayName', 'Model A (Kontinuirani)');
    plot(ax, N, pfB, 'Color', [0.82, 0.33, 0.18], 'LineWidth', 2.4, 'DisplayName', 'Model B (Skokoviti)');
    legend(ax, 'Location', 'southeast');
    xlim(ax, [0, max(N)]); ylim(ax, [0, 1.05]);
    title(ax, 'Kumulativna vjerojatnost prelaska praga P_f(N)'); hold(ax, 'off');
end

function plotCrackFront(ax, sliceA, sliceB, ac, currentCycle)
    cla(ax); hold(ax, 'on');
    xMax = ac * 1.35;
    barh(ax, [2, 1], [xMax, xMax], 0.45, 'FaceColor', [0.92, 0.93, 0.95], 'EdgeColor', [0.75, 0.76, 0.78]);
    barh(ax, 2, min(mean(sliceA), xMax), 0.45, 'FaceColor', [0.12, 0.45, 0.78], 'EdgeColor', 'none');
    barh(ax, 1, min(mean(sliceB), xMax), 0.45, 'FaceColor', [0.82, 0.33, 0.18], 'EdgeColor', 'none');
    qA = min(prctile(sliceA, [10, 90]), xMax);
    qB = min(prctile(sliceB, [10, 90]), xMax);
    plot(ax, qA, [2, 2], 'k-', 'LineWidth', 2.5);
    plot(ax, qB, [1, 1], 'k-', 'LineWidth', 2.5);
    xline(ax, ac, '--r', 'a_c', 'LineWidth', 1.8);
    xlim(ax, [0, xMax]);
    title(ax, sprintf('Fronta pukotine u ciklusu N = %d', currentCycle)); hold(ax, 'off');
end

function outStr = formatMetric(val)
    if isnan(val), outStr = '>40k'; else, outStr = sprintf('%d', round(val)); end
end