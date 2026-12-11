# Multi-Aircraft RADAR Signal Processing System (CE-341 & CE-341L CEP)

MATLAB-based simulation and signal-processing analysis of a pulsed-Doppler RADAR system capable of detecting and tracking three independently moving aircraft under noise, external interference, and overlapping echoes.

## Author & Course Details
* **Name:** Shayan Rizwan Yazdanie
* **Email:** u2024585@giki.edu.pk
* **Department:** Computer Engineering, FCSE, GIKI (Batch 34)
* **Course:** CE-341 & CE-341L [Signals and Systems] (Fall 2026)

## Repository Structure
* `matlab/core_dsp/` : Manual implementations of convolution, correlation, DFT, even/odd decomposition, and difference-equation filtering.
* `matlab/radar_modules/` : Modular RADAR transmitter, channel propagation model, Laplace/Z-domain filters, matched filter, and Range-Doppler tracker.
* `matlab/analysis/` : Main demonstration scripts, method comparisons, and sensitivity sweeps.
* `matlab/data/` : Saved simulation metrics and CSV tables.
* `figures/` : High-resolution plots generated from MATLAB for analysis and reporting.
* `report/` : IEEE conference format LaTeX source (`IEEEtran`) and bibliography.
* `presentation/` : Technical presentation slides and live demonstration notes.

## Planned Signals & Systems Coverage
1. Continuous-time and discrete-time RADAR waveform modeling (Sampling Theory)
2. Signal scaling, time shifting, and even/odd decomposition
3. LTI systems, manual convolution, cross-correlation, and matched filtering
4. Fourier Series, Fourier Transform, Laplace Transform, and Z-Transform analysis
5. Multi-aircraft range estimation, radial velocity estimation, and tracking under AWGN and CW interference.
