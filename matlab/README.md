# MATLAB Codebase Guide (`matlab/`)

This guide explains the structure, design logic, and non-lab MATLAB syntax used across our CE-341 & CE-341L RADAR Signal Processing project. It is written as a plain-English reference so every file and line of code is easy to trace and defend during the live demonstration.

---

## 1. `config_params.m` (Central Configuration File)

### What It Does
`config_params.m` is a zero-input MATLAB function that stores every physical constant, RADAR waveform parameter, aircraft scenario, noise level, and filter setting in one central place. It bundles all of these values into a single MATLAB **struct** (structure) variable called `cfg`.

### How It Automatically Updates Every Script
Every analysis script in `matlab/analysis/` begins with the line:
```matlab
cfg = config_params();
```
When you run any script, MATLAB executes `config_params.m` on the spot and loads the latest saved values into `cfg`. Because all scripts read from `cfg` instead of hardcoding their own numbers:
- **Single Source of Truth:** Changing one number (such as `cfg.snr_in_dB` or `cfg.targets.vr`) instantly propagates to every script the next time you run it.
- **No Inconsistency:** All plots, transform analyses, filters, and tracking results are guaranteed to come from the exact same RADAR setup.
- **Live Demo Adaptability:** During the evaluation, aircraft ranges, velocities, noise, or interference levels can be modified in seconds from one file without touching the processing code.

### Key Parameter Groups Inside `cfg`
- **Physical & Carrier** (`cfg.c`, `cfg.fc`, `cfg.lambda`): Speed of light ($3 \times 10^8$ m/s), 3 GHz S-band carrier, and 0.1 m wavelength.
- **Waveform & Sampling** (`cfg.T_pri`, `cfg.Tp`, `cfg.B`, `cfg.fs`, `cfg.M`): 100 $\mu$s pulse repetition interval, 10 $\mu$s pulse width, 2 MHz LFM chirp bandwidth, 5 MHz sampling frequency, and 64 pulses per coherent processing interval (CPI).
- **Derived Limits** (`cfg.R_max`, `cfg.v_max`, `cfg.dR_rect`, `cfg.dR_lfm`): Automatically computed maximum unambiguous range (15 km), maximum unambiguous velocity ($\pm 250$ m/s), and range resolutions for rectangular (1,500 m) vs. LFM chirp (75 m) pulses.
- **Targets** (`cfg.targets.*`): Initial ranges (R0), radial velocities (vr), radar cross sections (rcs), normalized path-loss amplitudes (amp0), round-trip delays (tau0), and Doppler shifts (fd) for all three aircraft.
- **Impairments & Filter** (`cfg.snr_in_dB`, `cfg.int_freq`, `cfg.int_amp`, `cfg.notch_r`): AWGN noise level, 1.5 MHz narrowband jammer settings, and Z-domain notch filter pole radius.

## 2. `analysis/run_transforms_demo.m` (Phase 2 Theory Verification Script)
### Significance of This File
Before simulating all three moving aircraft together, this script proves and visualizes how every core Signals and Systems topic from CE-341 connects directly to a real stage of our RADAR system. Running it prints quantitative verification checks to the Command Window and generates **Figures 1 through 5** in the `figures/` folder for our IEEE conference paper.
### Section-by-Section Walkthrough
1. **Section 1: Scaling, Time Shifting, and Even/Odd Decomposition (`fig1_even_odd_shift.png`)**
   * Creates a centered transmitted pulse $s(t)$ on a symmetric time grid (`-50 us` to `+50 us`) and compares it to a delayed, scaled echo from Aircraft 1 ($\tau_1 = 28\ \mu\text{s}$).
   * Splits both signals into even and odd parts using $x_e(t) = \frac{1}{2}[x(t) + x(-t)]$ and $x_o(t) = \frac{1}{2}[x(t) - x(-t)]$.
   * **Key Takeaway:** The centered transmitted pulse is purely even (`|odd part| = 0`). Once delayed by travel time $\tau_1$, symmetry breaks and energy shifts into the odd part. Checking `max(abs((xe + xo) - x))` confirms exact reconstruction.
2. **Section 2: Fourier Series of the Periodic Pulse Train (`fig2_fourier_series.png`)**
   * Computes the exact analytical Fourier Series coefficients $a_k = D\,\text{sinc}(kD)$ for the periodic RADAR pulse train (duty cycle $D = T_p / T_{\text{PRI}} = 0.1$, spacing $f_{\text{PRF}} = 10$ kHz).
   * Reconstructs two periods of the pulse train using 5, 25, and 100 harmonics to show how adding higher harmonics sharpens the pulse edges (and displays the classic Gibbs overshoot near sharp transitions).
3. **Section 3: Fourier Transform of Rectangular Pulse vs. LFM Chirp (`fig3_fourier_transform.png`)**
   * Generates a plain rectangular pulse and a baseband Linear Frequency Modulated (LFM) chirp $s_{\text{LFM}}(t) = e^{j\pi \mu t^2}$ of the exact same duration ($10\ \mu\text{s}$).
   * Computes and compares their normalized magnitude spectra in dB using `fft` and `fftshift`.
   * **Key Takeaway:** The rectangular pulse has a narrow mainlobe (~100 kHz), limiting range resolution to 1,500 m. The LFM chirp spreads its energy cleanly across 2 MHz, compressing range resolution to 75 m (a 20x improvement).
4. **Section 4: Laplace Transform Analog Front-End Filter (`fig4_laplace_frontend.png`)**
   * Models a causal 2nd-order Butterworth analog low-pass anti-aliasing filter $H(s)$ with cutoff $f_c = 2.0$ MHz (sits comfortably between our 1.0 MHz chirp edge and the 2.5 MHz Nyquist frequency).
   * Uses `tf`, `pole`, and `pzmap` to verify that both poles lie strictly in the Left Half-Plane ($\text{Re}\{s\} < 0$), proving causal BIBO stability, and plots $\vert{}H(j\omega)\vert{}$ in dB.
5. **Section 5: Z-Transform Digital Notch Filter (`fig5_ztransform_notch.png`)**
   * Designs a 2nd-order digital IIR notch filter $H(z)$ targeting the external jammer at $f_{\text{int}} = 1.5$ MHz ($\omega_0 = 0.6\pi$ rad/sample).
   * Places two zeros directly on the unit circle ($\vert{}z\vert{} = 1$) to force zero gain at 1.5 MHz, and two poles just inside the unit circle ($\vert{}z\vert{} = r = 0.92 < 1$) for a narrow notch and guaranteed BIBO stability.
   * Plots the z-plane pole-zero diagram (`zplane`), evaluates $\vert{}H(e^{j\omega})\vert{}$, and tests the filter on a real LFM echo corrupted by the strong 1.5 MHz jammer using `filter(b_notch, a_notch, x_dirty)`.
---
## 3. New MATLAB Functions & Concepts Used (Beyond Standard Labs)
Several clean utility commands appear in `config_params.m` and `run_transforms_demo.m` that are usually not covered in introductory lab handouts. Here is exactly what each one does:
### `fftshift(...)`
* **What `fft` normally gives you:** By default, MATLAB's `fft(x, N)` orders frequencies starting from `0` Hz up to `fs`, putting the positive frequencies (`0` to `+fs/2`) in the first half of the array and wrapping the negative frequencies (`-fs/2` to `0`) into the second half.
* **What `fftshift` does:** It simply swaps the left half and right half of the FFT vector so that `0` Hz sits right in the middle, running smoothly from `-fs/2` to `+fs/2`.
* **Why we use it:** Textbook Fourier Transform plots always put DC (`0` Hz) in the center so you can see symmetric positive and negative frequencies clearly. Because our LFM chirp and Doppler shifts have both positive and negative baseband frequencies, `fftshift` makes the plots readable and matches `f_axis = (-N/2 : N/2 - 1) * (fs / N)`.
### Structs & Dot Notation (`cfg.fs`, `cfg.targets.R0`)
* A **struct** is a container variable that holds named fields. Writing `cfg.fs = 5e6;` creates a field called `fs` inside `cfg`. You can even nest structs inside structs, such as `cfg.targets.R0`, to keep target settings cleanly grouped.
### `fliplr(x)`
* Short for **Flip Left-to-Right**. It reverses the order of a horizontal row vector (`[1, 2, 3, 4]` becomes `[4, 3, 2, 1]`).
* **Why it works for Even/Odd Decomposition:** Because `t_sym` runs symmetrically from `-50 us` to `+50 us` with `0` right in the center, reversing the vector left-to-right maps every sample at `+t` to `-t`. That means `fliplr(x)` is literally $x(-t)$ in one clean command.
### Automatic Path Helpers (`mfilename`, `fileparts`, `fullfile`, `addpath`)
In `run_transforms_demo.m`, you will see:
```matlab
script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
fig_dir = fullfile(script_dir, '..', '..', 'figures');
```
* `mfilename('fullpath')` asks MATLAB: *"Where on the computer is this exact script file saved?"*
* `fileparts(...)` strips off the filename to leave just the folder path (`matlab/analysis`).
* `fullfile(..., '..')` steps up one folder level safely on both Windows (`\`) and Linux/MATLAB Online (`/`).
* `addpath(...)` tells MATLAB to look inside `matlab/` so it can always find `config_params.m` even if your current working folder is somewhere else.
### `double(abs(t_sym) <= ...)`
* In MATLAB, a comparison like `abs(t_sym) <= 5e-6` produces a logical vector of `true` (`1`) and `false` (`0`) values. Wrapping it in `double(...)` converts those true/false flags into standard decimal numbers (`1.0` and `0.0`), giving us an exact rectangular pulse without writing a `for` loop.
### The `+ 1e-12` Guard Inside `log10(...)`
* In lines like `20 * log10(abs(H_ejw) + 1e-12)`, adding a tiny number ($10^{-12}$) prevents MATLAB from trying to compute $\log_{10}(0) = -\infty$ at exact spectral nulls (such as the notch filter's zero at 1.5 MHz). It changes non-zero values by nothing noticeable while keeping dB plots clean and warning-free.
### `roots(...)` and `pole(...)`
* `pole(H_s)` extracts the exact numerical roots of the denominator of a continuous-time transfer function `H_s` so we can verify $\text{Re}\{s\} < 0$.
* `roots(a_notch)` finds the exact polynomial roots of the digital denominator $A(z)$ (and `roots(b_notch)` finds the zeros of $B(z)$) so we can print their magnitudes and verify $|z_{\text{pole}}| < 1$.
### `xline(...)` and `saveas(...)`
* `xline(val, style)` draws a vertical reference line across a plot (used in Figure 4 to mark the 1.0 MHz chirp edge, 2.0 MHz filter cutoff, and 2.5 MHz Nyquist limit).
* `saveas(fig, path)` automatically exports each figure window as a `.png` image directly into the `figures/` folder so our report figures stay updated whenever we re-run the script.
