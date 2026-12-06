# fracture-sim
Stochastic Fracture Propagation: Visualization &amp; Sonification in MATLAB
# Description

An interactive MATLAB prototype for exploring crack growth in a macroscopically homogeneous material as a stochastic process. The application compares two models matched for expected step growth—a **continuous (log-normal)** model and a **jump/burst (compound Poisson-Gamma)** model—combining ensemble visualization, failure probability curves $P_f(N)$, and synchronized sonification.

> **Scope Note:** This is a simplified phenomenological and multimodal research/educational prototype (developed in the context of a bachelor's thesis), rather than a full physical simulation of a real structural component.

## Key Features

- **Matched Stochastic Crack-Growth Models:**
  - **Model A (Continuous):** Multiplicative log-normal modulation around a deterministic growth increment ($\mathbb{E}[Z_A] = 1$).
  - **Model B (Jump / Burst):** Slow background creep combined with discrete random jumps ($\mathbb{E}[Z_B] = 1$).
- **Interactive `uifigure` Interface:** Adjust the number of Monte Carlo realizations $M$, volatility/jump intensity $\sigma$, applied stress amplitude $\Delta\sigma$, critical crack length $a_c$, displayed sample paths, and RNG seed for reproducibility.
- **Linked Visualizations:** Sample trajectories, 10th–90th percentile spread bands, cumulative failure probability $P_f(N)$, and an animated crack-front comparison bar.
- **Sonification:** Base pitch tracks progression toward $a_c$, subtle detuning/tremor reflects ensemble spread, and short transient clicks in Model B highlight pronounced jump events.

## Repository Structure

```text
.
├── README.md
├── .gitignore
└── src/
    ├── simulateModelA.m
    ├── simulateModelB.m
    ├── buildSonificationSignal.m
    └── fracture_sim_app.m
