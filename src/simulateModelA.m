function [aPaths, failCycle] = simulateModelA(M, nSteps, dN, a0, ac, C, m, dSigma, sigma)
    % SIMULATEMODELA Kontinuirani stohasticki rast pukotine (log-normalni sum).
    % Vraca matricu putanja aPaths (M x (nSteps+1)) i vektor ciklusa prvog
    % prelaska praga failCycle (M x 1), pri cemu je NaN ako prag nije dosegnut.

    aPaths = zeros(M, nSteps + 1);
    aPaths(:, 1) = a0;
    failCycle = nan(M, 1);

    % Parametri log-normalne distribucije tako da vrijedi E[Z_A] = 1
    s2 = log(1 + sigma^2);
    muLog = -0.5 * s2;
    sigLog = sqrt(s2);

    for k = 1:nSteps
        aCurr = aPaths(:, k);
        dK = 1.12 * dSigma * sqrt(pi * max(aCurr, 1e-6));
        daDet = C * (dK .^ m) * dN;

        Z_A = exp(muLog + sigLog * randn(M, 1));
        aNext = aCurr + daDet .* Z_A;
        aPaths(:, k + 1) = aNext;

        newlyReached = isnan(failCycle) & (aNext >= ac);
        failCycle(newlyReached) = k * dN;
    end
end