# Simulation Figures Guide (`figures/`)
Plain-English explanations of our key RADAR simulation plots, linking what we see visually directly back to CE-341 Signals and Systems theory.

---
## Figure 7: Receiver Processing Stages & Matched Filter Output (`fig7_matched_filter_output.png`)
This 3-panel plot tracks a **single RADAR pulse (Pulse 1)** as it travels step-by-step through our receiver, proving why raw signals cannot detect aircraft and why each Signals and Systems filter is necessary.

### Panel 1: Stage 0 — Raw Received Envelope `|r(t)|`
* **What you see:** A jagged wall of noise and interference bouncing randomly between `0` and `3.5` across the entire `0` to `15 km` range.
* **Why:** The aircraft echoes are completely buried under two separate problems: random white Gaussian background noise (AWGN) and a strong `1.5 MHz` external jamming cosine wave. Looking at the raw antenna signal, it is impossible to tell how many aircraft exist or where they are.

### Panel 2: Stage 1 — After Z-Domain IIR Notch Filter
* **What you see:** The overall signal amplitude drops sharply (down from `3.5` to around `1.5` to `2.3`), and a slightly raised bump becomes faintly visible between `4 km` and `6 km`.
* **Connection to CE-341 concepts (Z-Transform & LTI Filtering):** Passing the raw signal through our 2nd-order digital IIR notch filter $H(z)$ (using `filter(b, a, r)`) places zeros directly at `1.5 MHz`, completely deleting the external jammer while letting our `[-1, +1] MHz` LFM chirp pass through. However, random background noise still spreads across all frequencies, and the echoes from Aircraft 1 (`4.2 km`) and Aircraft 2 (`5.0 km`) still overlap into one blurry hump because each raw pulse is `1.5 km` wide.

### Panel 3: Stage 2 — After Fast-Time Matched Filter
* **What you see:** Two razor-sharp blue spikes rise cleanly above the background noise, landing directly on the dashed vertical truth lines at **`4.2 km` (Aircraft 1)** and **`5.0 km` (Aircraft 2)**. Meanwhile, at the green dashed line (**`9.5 km`, Aircraft 3**), the echo is still too weak to see in a single pulse.
* **Connection to CE-341 concepts (Convolution, Correlation & Matched Filtering):**
  * We convolved the signal (`conv`) with the flipped, conjugated transmitted pulse $h_{\text{MF}}[n] = s^*[-n]$ multiplied by a `hamming` window.
  * **Pulse Compression (Solves Overlap):** Because our pulse is an LFM chirp, matched filtering compresses each `1.5 km`-wide overlapping echo into a narrow `75 m` spike. That is why Aircraft 1 and Aircraft 2 suddenly split into two separate, crystal-clear peaks!
  * **SNR Gain (Fights Noise):** Correlating against the known pulse shape adds up signal energy constructively while random noise cancels out.
  * **Why Stage 3 Is Still Needed:** Because Aircraft 3 is more than twice as far away (`9.5 km`), its echo amplitude drops by $1/R^2$, leaving it buried in a single pulse. Combining **64 pulses together** with the slow-time Doppler FFT (Figure 8) gives another `+17 dB` boost that pulls Aircraft 3 cleanly out of the noise at `18.7 dB` SNR!

---
## Figure 9: Multi-Aircraft Range and Radial Velocity Tracking (`fig9_tracking_trajectories.png`)
This 2-panel plot proves that our RADAR does not just take one frozen snapshot; it continuously **detects and tracks all three independently moving aircraft** over `10 seconds` (`11` separate radar scans taken once per second).

* **How to read the plot:**
  * **Solid lines** show the true physical path of each aircraft (Ground Truth).
  * **Shapes (circles, squares, triangles)** show what our RADAR actually estimated from noisy signals at each second.
  * Because every single marker lands right on top of its solid line with zero missed scans (`100%` detection rate and `0` false alarms), the tracker is working accurately.

### Top Panel: Multi-Aircraft Range Tracking (Distance vs. Time)
* **Blue line & circles (Aircraft 1, `+120 m/s`):** Slopes **upward** from `4.2 km` to `5.4 km` because a positive radial velocity means the aircraft is flying **away (receding)** from the RADAR.
* **Red line & squares (Aircraft 2, `-150 m/s`):** Slopes **downward** steeply from `5.0 km` to `3.5 km` because a negative radial velocity means it is flying **toward (approaching)** the RADAR rapidly.
* **Green line & triangles (Aircraft 3, `-70 m/s`):** Slopes **downward** gently from `9.5 km` to `8.8 km` as the weaker far-range aircraft slowly approaches.
* **The Critical Moment at `t = 3 s` (Vertical Dotted Line):** At `t = 3 seconds`, the blue and red lines physically **cross** (`Aircraft 1` and `Aircraft 2` are both at `4.55 km` at the exact same instant!). A simple range-only RADAR would merge them into one blob and lose track. Our system easily keeps both markers separate because even when their **ranges match**, their **Doppler velocities** sit far apart (`+120 m/s` vs. `-150 m/s`).

### Bottom Panel: Multi-Aircraft Radial Velocity Tracking (Speed vs. Time)
* Shows three flat horizontal tracks confirming that our slow-time Doppler FFT consistently measures the exact signed radial velocity of every aircraft across all 11 scans:
  * **Aircraft 1 (Blue):** steady at `+120 m/s` (receding, RMSE `0.91 m/s`).
  * **Aircraft 3 (Green):** steady at `-70 m/s` (approaching, RMSE `0.75 m/s`).
  * **Aircraft 2 (Red):** steady at `-150 m/s` (approaching, RMSE `0.39 m/s`).