# Core DSP Primitives (`matlab/core_dsp/`)

This folder contains five manual, from-scratch MATLAB implementations of fundamental Signals and Systems operations. Rather than relying on MATLAB's black-box built-in DSP functions (`conv`, `xcorr`, `fft`, `filter`), every function here translates its textbook equation directly into simple loops so the underlying math is completely transparent.

## Common Helper Pattern Used in All Files
At the top of each function, input vectors are converted into 1-row horizontal vectors using either `x = reshape(x, 1, length(x))` or `x = x(:).'`.
* **Why:** Prevents dimension mismatch errors if a user accidentally passes a vertical column vector instead of a horizontal row vector.
* **Important note on complex signals:** In MATLAB, a plain transpose (`'`) takes the complex conjugate (flipping the sign of imaginary parts). Both `reshape` and the dot-transpose (`. '`) rearrange shape without modifying complex phase values.

---

## File-by-File Breakdown

### 1. `my_even_odd.m` (Even and Odd Decomposition)
* **Equation:**
  * $x_e[n] = \frac{1}{2}(x[n] + x[-n])$
  * $x_o[n] = \frac{1}{2}(x[n] - x[-n])$
* **Role in RADAR:** Shows how a centered pulse is purely even (symmetric), whereas a time-shifted aircraft echo loses symmetry and gains an odd component that creates phase shift in the frequency domain.
* **How the code works:**
  1. Finds the largest index distance from zero (`n_max`) and creates a symmetric index axis `n_sym` running from `-n_max` to `+n_max`.
  2. Places the input signal `x` onto that symmetric grid (`x_pos`), filling unused positions with zeros.
  3. Reverses `x_pos` backward (`x_pos(end:-1:1)`) to form the time-reversed signal `x[-n]` (`x_neg`).
  4. Adds and subtracts `x_pos` and `x_neg` divided by 2 to produce `x_even` and `x_odd`.

### 2. `my_conv.m` (Manual Linear Convolution)
* **Equation:** $y[n] = \sum_{j} x[n - j]\, h[j]$
* **Role in RADAR:** Computes the output of any Finite Impulse Response (FIR) LTI system, including matched filtering when convolved with the time-reversed conjugate pulse.
* **How the code works:**
  1. Sets the output length to `Ny = Nx + Nh - 1`, which is the exact length of linear convolution.
  2. Uses an outer loop `n = 1:Ny` to calculate each output sample one by one.
  3. Uses an inner loop `j = 1:Nh` over the filter taps, calculates the matching index in `x` (`x_idx = n - j + 1`), checks with an `if` statement that `x_idx` is within `1..Nx`, and accumulates `x(x_idx) * h(j)`.

### 3. `my_corr.m` (Manual Cross-Correlation)
* **Equation:** $r_{xs}[m] = \sum_{k} x[k + m]\, s^*[k]$
* **What Cross-Correlation Actually Is (The Template-Matching Scanner):**
  Think of cross-correlation as a pattern-matching scanner built for RADAR:
  * **`s` is the known transmitted pulse** (the exact signal shape the RADAR sent out).
  * **`x` is the noisy received signal** (a long recording where faint copies of `s` are buried inside noise).
  * **The sliding-sheet idea:** Imagine printing `s` on a clear sheet of plastic and sliding it left-to-right across `x`, one sample at a time. That shift amount is called the **lag (`m`)**.
  * At every lag `m`, we multiply each sample of the template `s(k)` by whichever sample of `x` sits right above it (`x(k + m)`), and add all those products into a running sum (`acc`).
  * When `s` is **not** lined up with a real aircraft echo, positive and negative noise values cancel each other out, so `acc` stays small.
  * The exact moment `m` equals an aircraft's round-trip delay (in samples), the template lands directly on top of the hidden echo. Every single product reinforces constructively, creating a **sharp spike** in `r` that tells us the aircraft's exact arrival time.

* **Why `conj(s(k))` Is Essential:**
  Our baseband RADAR pulses are complex numbers ($a + jb$). If you multiply a complex number by its own complex conjugate, $(a + jb)(a - jb) = a^2 + b^2$, the imaginary phase cancels out completely and gives pure positive energy. Without `conj()`, the complex phases could rotate and cancel each other out even when the template is perfectly lined up with the echo.

* **How the Code Works (Step by Step):**
  1. **Define all possible shifts (`lags`):** Creates `lags = -(Ns - 1) : (Nx - 1)`, covering every integer shift `m` where the template `s` overlaps with `x` by at least one sample.
     * `m < 0`: `s` is shifted to the left of `x`.
     * `m = 0`: the starts of `s` and `x` are aligned.
     * `m > 0`: `s` is shifted `m` samples to the right. A peak at `m = 140` means the echo arrived 140 samples after transmission.
  2. **Slide by lag `m`:** The outer loop picks one shift `m` at a time and resets the running sum `acc = 0`.
  3. **Align and multiply:** The inner loop walks through every sample `k = 1:Ns` of the template `s`. Because `s` is shifted right by `m`, template sample `s(k)` lines up with received sample `x(k + m)`.
  4. **Bounds check:** The `if x_idx >= 1 && x_idx <= Nx` check skips any part of the sliding template that hangs off the left or right edge of `x` (treating out-of-bounds values as zero).
  5. **Accumulate energy:** Adds `x(x_idx) * conj(s(k))` into `acc` and saves the total into `r(idx)`.

### 4. `my_dft.m` (Manual Discrete Fourier Transform)
* **Equation:** $X[k] = \sum_{n=0}^{N-1} x[n]\, e^{-j\frac{2\pi}{N}kn}$
* **Role in RADAR:** Converts time-domain pulses and slow-time pulse sequences into the frequency domain so we can measure pulse bandwidth, inspect interference tones, and extract aircraft Doppler frequencies.
* **How the code works:**
  1. Copies `x` into a zero-padded array `x_pad` of length `N_fft` (zero-padding gives a smoother, finer frequency grid).
  2. For each frequency bin `k = 0 : (N_fft - 1)`, builds the complex exponential basis wave `exp(-1j * 2 * pi * k * n / N_fft)`.
  3. Multiplies `x_pad` element-by-element with that basis wave and sums the results to get the frequency coefficient `X(k + 1)`.

### 5. `my_iir_filter.m` (Manual Difference-Equation LTI Filter)
* **Equation:** $y[n] = \frac{1}{a_0}\left(\sum_{m=0}^{M} b_m x[n - m] - \sum_{k=1}^{P} a_k y[n - k]\right)$
* **Role in RADAR:** Implements our Z-domain digital IIR notch filter (`H(z) = B(z)/A(z)`) to eliminate narrowband external interference before matched filtering.
* **How the code works:**
  1. Normalizes `b` and `a` by `a(1)` so the coefficient on `y[n]` is `1`.
  2. For each sample `n = 1:Nx`, computes the **feedforward sum** using current and past inputs `x(n - m + 1)` weighted by `b(m)` (filter zeros).
  3. Subtracts the **feedback sum** using previously computed outputs `y(n - k + 1)` weighted by `a(k)` (filter poles).
  4. Stores the result in `y(n)` so future iterations can feed it back in.

---

## Verification Script
All five functions in this folder are automatically tested against MATLAB's built-in references (`conv`, `fft`, `filter`) and theoretical identities (even/odd reconstruction and the matched-filter equivalence `corr(x, s) == conv(x, conj(s[-n]))`) using:

* **`matlab/analysis/test_core_dsp.m`**

Running `test_core_dsp.m` confirms numerical agreement to machine precision ($\approx 10^{-14}$ or better).