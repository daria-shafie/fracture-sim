function [aPaths, failCycle] = simulateModelB(M, nSteps, dN, a0, ac, C, m, dSigma, sigma)
    % SIMULATEMODELB Uskladeni skokoviti (rafalni) rast pukotine.
    % Kombinira sporo pozadinsko puzanje (creepShare) i diskretne skokove
    % (slozeni Poisson-Gama proces), uz ocuvalo ocekivanje E[Z_B] = 1.

    aPaths = zeros(M, nSteps + 1);
    aPaths(:, 1) = a0;
    failCycle = nan(M, 1);

    creepShare = 0.25;
    jumpShare  = 1.0 - creepShare;

    lambdaJump = max(0.12, 0.55 - 0.45 * sigma);
    alphaGamma = 2.0;
    betaGamma  = jumpShare / (lambdaJump * alphaGamma);

    for k = 1:nSteps
        aCurr = aPaths(:, k);
        dK = 1.12 * dSigma * sqrt(pi * max(aCurr, 1e-6));
        daDet = C * (dK .^ m) * dN;

        nJumps = poissrnd(lambdaJump, M, 1);
        jumpContribution = zeros(M, 1);

        hasJumps = nJumps > 0;
        if any(hasJumps)
            jumpContribution(hasJumps) = gamrnd(alphaGamma * nJumps(hasJumps), betaGamma);
        end

        Z_B = creepShare + jumpContribution;
        aNext = aCurr + daDet .* Z_B;
        aPaths(:, k + 1) = aNext;

        newlyReached = isnan(failCycle) & (aNext >= ac);
        failCycle(newlyReached) = k * dN;
    end
end