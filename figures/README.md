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

  ---
## Figure 11: Method Comparison of 4 Receiver Pipelines (`fig11_method_comparison.jpg`)

This 2x2 grid compares four different receiver setups on the **exact same noisy, jammed signal** at `t = 0 s` so we can see why every stage of our RADAR system is necessary.

### How to Read the Colors and Symbols on Every Map
Think of each box as a heat map of the sky, where **Distance (Range)** goes left-to-right and **Speed (Radial Velocity)** goes bottom-to-top:

* **Dark Blue Background:** Low-level random background noise (empty sky with nothing bright there).
* **Brighter Cyan, Green, or Yellow Spots:** High signal energy (either a real aircraft echo, a leftover jamming wave, or fake ripples/sidelobes). The color bar on the right shows how many `dB` stronger each spot is compared to the average noise floor.
* **White Plus Sign (`+`):** **Ground Truth** (the exact real location and speed of each of our 3 simulated aircraft).
* **Hollow Red Circle (`o`):** **RADAR Detection** (every spot where our automatic detector *guessed* an aircraft exists).
* **Red Circle with a White Plus Inside (`o` around `+`):** **True Hit (Correct Detection).** Our RADAR guessed right on top of a real aircraft.
* **Red Circle with NO White Plus Inside:** **False Alarm (FA).** The RADAR got fooled by the jammer, random noise, or fake ripples and reported a ghost aircraft where nothing actually exists.
* **White Plus with NO Red Circle Around It:** **Missed Aircraft.** A real aircraft is flying there, but our RADAR failed to spot it.

### What Happens in Each of the 4 Boxes
1. **Top-Left: 1. Raw Signal (No Filter) — `Hits: 0/3, FA: 15`**
   * Because we did not remove the `1.5 MHz` jammer, a bright horizontal stripe runs straight across the entire map at `0 m/s`.
   * The detector wastes all 15 of its guesses placing red circles along that fake horizontal jammer stripe, completely missing all 3 real aircraft (all 3 white plus signs have no red circles).
2. **Top-Right: 2. Z-Notch Filter Only — `Hits: 2/3, FA: 13`**
   * Turning on the Z-domain IIR notch filter completely erases the horizontal jammer stripe.
   * However, because there is no Matched Filter to compress the pulses, Aircraft 1 (`4.2 km`) and Aircraft 2 (`5.0 km`) appear as **wide horizontal smears** instead of tight dots. The detector places a whole chain of overlapping red circles across each smear (`13` false alarms), and weak Aircraft 3 (`9.5 km`, white `+` on the right) stays invisible in the dark blue noise.
3. **Bottom-Left: 3. MF Only (No Notch / No Window) — `Hits: 3/3, FA: 12`**
   * Turning on the Matched Filter compresses the pulses and boosts SNR enough to spot all 3 aircraft (`3/3` hits).
   * However, two big problems remain: without the **Z-Notch filter**, a faint horizontal jammer line still triggers red circles at `0 m/s`; and without the **Hamming window**, bright vertical ripples (sidelobes) spill above and below loud Aircraft 1 and Aircraft 2, causing `12` false alarms total.
4. **Bottom-Right: 4. Proposed Full Pipeline — `Hits: 3/3, FA: 0`**
   * Combining the **Z-Notch Filter + Hamming-Windowed Matched Filter + 64-Pulse Doppler FFT** solves every problem at once.
   * All 3 white plus signs sit neatly inside hollow red circles, and there is not a single stray red circle anywhere else in the dark blue sky (`3/3` hits, `0` false alarms, `6.7 m` average range error, `0.52 m/s` average velocity error).

---
## Figure 12: Sensitivity and Trade-Off Analysis (`fig12_sensitivity_analysis.png`)

This 2x2 figure stress-tests our proposed RADAR system by changing two critical knobs: **how loud the background noise is (Input SNR)** and **how strict our detector is (Detection Threshold)**. Every point is averaged over 5 independent random noise trials.

### Top-Left: Detection Rate vs. Input SNR
* **What it shows:** As we move left-to-right, the input signal gets cleaner (from heavy noise at `-10 dB` to very clean at `+10 dB`). The vertical axis shows what percentage of aircraft our RADAR successfully detects.
* **Blue Solid Line (All 3 Aircraft Combined) vs. Red Dashed Line (Weak Far Target A3):**
  * At very heavy noise (`-10 dB` and `-6 dB`), close-range Aircraft 1 and Aircraft 2 are still detected (`66.7%` = 2 out of 3 planes), but far-away weak Aircraft 3 drops to `0%` because its faint echo disappears under the noise.
  * At `-3 dB`, Aircraft 3 starts appearing (`40%` detection, `80%` overall).
  * From `0 dB` all the way to `+10 dB`, **both lines reach `100%`**, meaning all three aircraft (including weak Aircraft 3) are reliably detected on every scan.

### Top-Right: Mean Range Estimation Error vs. Input SNR
* **What it shows:** The average distance error (in meters) between our RADAR's range estimate and the true aircraft range across different noise levels.
* **Key Takeaway:** Across the entire SNR range, the error stays tiny (between **`5.0 m` and `7.3 m`**), which is much finer than our theoretical `75 m` pulse resolution and is limited mainly by the discrete `30 m` sampling grid spacing (`c / (2 * fs)`).
* *(Why does the curve dip down to `5.0 m` at `-6 dB`? Because at `-6 dB`, far-away Aircraft 3 is missed, so the average only includes Aircraft 1 (`0 m` error) and Aircraft 2 (`10 m` error), giving `(0 + 10) / 2 = 5.0 m`. Once Aircraft 3 is detected again at `0 dB` and above, all 3 planes average cleanly to `6.67 m`.)*

### Bottom-Left: Mean Radial Velocity Error vs. Input SNR
* **What it shows:** The average speed error (in `m/s`) between our RADAR's velocity estimate and the true speed of the aircraft.
* **Key Takeaway:** Even in extreme `-10 dB` noise, the velocity error is under **`0.79 m/s`**. As input SNR improves to `0 dB` and higher, the error drops smoothly and settles around **`0.52 m/s`**, which is simply the small rounding limit of our 256-point Doppler FFT grid (`1.95 m/s` per bin).

### Bottom-Right: Trade-Off — Sensitivity vs. False Alarms (Chosen = 13.5 dB)
First, what do **Sensitivity** and **False Alarms** mean in plain English?
* **Detection Sensitivity (Blue Solid Line, Left Axis):** How willing the RADAR is to shout *"I see a plane!"* High sensitivity catches very faint, far-away aircraft like Aircraft 3.
* **False Alarms (Red Dashed Line, Right Axis):** How often random noise spikes trick the RADAR into shouting *"Plane!"* when the sky is actually empty.
* **Detection Threshold (Horizontal Axis):** The strictness bar (in `dB` above the average noise floor) that a bright spot must cross before the RADAR calls it a real aircraft. Think of it like adjusting the volume trigger on a smoke detector:
  * **Too Low (`9.0 dB` to `12.0 dB`):** The detector is way too eager. It catches Aircraft 3 (`100%`), but random noise bumps constantly cross the low bar, triggering up to **`11.2` false alarms per scan** at `9.0 dB` (dropping to `1.4` at `10.5 dB` and `0.2` at `12.0 dB`).
  * **Too High (`19.0 dB`):** The detector is way too strict. False alarms stay at `0`, **but** weak Aircraft 3 (whose output peak sits around `18.2–18.7 dB`) fails to cross the bar, causing its detection rate to crash to **`40%`**.
  * **Why `13.5 dB` Was Chosen (Vertical Dotted Line):** Between `13.5 dB` and `17.0 dB`, we hit the sweet spot where **false alarms drop completely to `0.00`** while **weak Aircraft 3 stays at `100%` detection**. Choosing **`13.5 dB`** right at the safe start of that zero-false-alarm zone gives maximum safety margin to keep catching weak or slightly noisier far-range aircraft without getting flooded by false alarms.