function sigOut = buildSonificationSignal(aPaths, ac, durationSec, fs, enableJumpClicks)
    % BUILDSONIFICATIONSIGNAL Pretvara dinamiku ansambla u zvucni signal.
    %   - Srednja duljina pukotine (a / ac) -> visina osnovnog tona
    %   - Raspon 10.-90. percentila -> blago rasimavanje i amplitudni puls
    %   - Model B (enableJumpClicks = true) -> kratki klikovi na naglim skokovima

    nSamples = round(durationSec * fs);
    t = (0:nSamples-1)' / fs;
    nSteps = size(aPaths, 2);

    meanPath = mean(aPaths, 1);
    spreadPath = prctile(aPaths, 90, 1) - prctile(aPaths, 10, 1);

    stepAxis = linspace(1, nSteps, nSamples)';
    normLength = min(1.25, max(0, interp1(1:nSteps, meanPath / max(ac, 1e-6), stepAxis, 'linear')));
    normSpread = min(1.0,  max(0, interp1(1:nSteps, spreadPath / max(0.5 * ac, 1e-6), stepAxis, 'linear')));

    fBase = 180 + 340 * (normLength .^ 1.15);
    fDetune = fBase .* (1 + 0.025 * normSpread);

    tremoloDepth = 0.18 * normSpread;
    tremolo = 1 - tremoloDepth .* (0.5 * (1 - cos(2 * pi * 4.5 * t)));

    phase1 = 2 * pi * cumsum(fBase) / fs;
    phase2 = 2 * pi * cumsum(fDetune) / fs;
    baseSound = tremolo .* (0.65 * sin(phase1) + 0.25 * sin(phase2) + 0.10 * sin(2 * phase1));

    clickSound = zeros(nSamples, 1);
    if enableJumpClicks
        repIdx = min(2, size(aPaths, 1));
        daRep = diff(aPaths(repIdx, :));
        daMean = max(diff(meanPath), 1e-9);

        jumpSteps = find((daRep ./ daMean) > 1.75);

        clickLen = round(0.012 * fs);
        tClick = (0:clickLen-1)' / fs;
        envClick = exp(-tClick / 0.003);
        waveClick = envClick .* sin(2 * pi * 1350 * tClick);

        for idxStep = jumpSteps
            pos = round(((idxStep + 0.5) / nSteps) * (nSamples - clickLen - 1)) + 1;
            pos = max(1, min(nSamples - clickLen, pos));
            clickSound(pos:pos+clickLen-1) = clickSound(pos:pos+clickLen-1) + 0.55 * waveClick;
        end
    end

    sigOut = baseSound + clickSound;

    fadeN = min(round(0.025 * fs), floor(nSamples / 4));
    if fadeN > 1
        sigOut(1:fadeN) = sigOut(1:fadeN) .* linspace(0, 1, fadeN)';
        sigOut(end-fadeN+1:end) = sigOut(end-fadeN+1:end) .* linspace(1, 0, fadeN)';
    end

    peakVal = max(abs(sigOut));
    if peakVal > 0
        sigOut = 0.85 * (sigOut / peakVal);
    end
end