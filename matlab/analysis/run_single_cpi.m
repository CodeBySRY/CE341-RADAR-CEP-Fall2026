%% run_single_cpi.m
% Phase 3 Main Demonstration: Simulates 3 independently moving aircraft at t = 0 s
% with AWGN noise and a 1.5 MHz jammer, runs the full receiver pipeline, and
% saves Figures 6, 7, and 8.

clear; clc; close all;
rng(42);  % Fixed random seed for reproducible report results

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
addpath(fullfile(script_dir, '..', 'radar_modules'));
fig_dir = fullfile(script_dir, '..', '..', 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

cfg = config_params();

%% 1. Generate Pulse, Simulate Channel, Process Receiver, Detect Aircraft
[s_tx, ~] = generate_tx_pulse(cfg, 'lfm');
sim       = simulate_channel(cfg, 'lfm', 0);
proc      = process_radar_cpi(cfg, sim.R_rx, s_tx, true, true);
det       = detect_targets(cfg, proc.RD_map, proc.R_axis, proc.vr_axis);

%% 2. Print Quantitative Detection & Estimation Results
fprintf('=== Single-CPI RADAR Detection Summary (t = 0 s) ===\n');
fprintf('Total targets detected: %d (True targets: %d)\n\n', det.num_detected, length(sim.R_true));
fprintf('%-26s | %8s | %8s | %7s | %8s | %8s | %7s | %8s\n', ...
        'Target', 'R_true', 'R_est', 'R_err', 'v_true', 'v_est', 'v_err', 'Out SNR');
fprintf('%s\n', repmat('-', 1, 102));

for k = 1:length(sim.R_true)
    % Match each true aircraft to the closest detected peak
    dist = abs(det.R_est - sim.R_true(k))/300 + abs(det.vr_est - sim.vr_true(k))/20;
    [min_d, idx] = min(dist);
    if ~isempty(idx) && min_d < 3.0
        r_err = abs(det.R_est(idx) - sim.R_true(k));
        v_err = abs(det.vr_est(idx) - sim.vr_true(k));
        fprintf('%-26s | %6.0f m | %6.0f m | %5.1f m | %+6.1f | %+6.1f | %5.2f | %5.1f dB\n', ...
                cfg.targets.names{k}, sim.R_true(k), det.R_est(idx), r_err, ...
                sim.vr_true(k), det.vr_est(idx), v_err, det.snr_out_dB(idx));
    else
        fprintf('%-26s | %6.0f m |   MISSED |     --- | %+6.1f | MISSED |   --- |      ---\n', ...
                cfg.targets.names{k}, sim.R_true(k), sim.vr_true(k));
    end
end

%% 3. Figure 6: Individual Echoes (Overlapping A1 & A2), Combined Echo, and Noisy Rx
R_km = sim.R_axis / 1e3;

fig6 = figure('Name', 'Fig 6: Individual vs Combined & Noisy Echoes', 'Color', 'w', 'Position', [80 80 920 620]);
try theme(fig6, 'light'); catch; end

subplot(3,1,1);
plot(R_km, abs(sim.echoes_pulse1(1,:)), 'b', 'LineWidth', 1.4); hold on;
plot(R_km, abs(sim.echoes_pulse1(2,:)), 'r--', 'LineWidth', 1.4);
plot(R_km, abs(sim.echoes_pulse1(3,:)), 'Color', [0 0.55 0], 'LineWidth', 1.6); grid on;
title('Individual Clean Aircraft Echo Envelopes (Pulse 1) — Note A1 & A2 Overlap');
xlabel('Range (km)'); ylabel('Amplitude');
legend('Aircraft 1 (4.2 km)', 'Aircraft 2 (5.0 km)', 'Aircraft 3 (9.5 km, weak)');
xlim([0 15]);

subplot(3,1,2);
plot(R_km, real(sim.R_clean(1,:)), 'k', 'LineWidth', 1.2); grid on;
title('Combined Clean Received Signal Re\{r_{clean}(t)\} (Overlapping A1 + A2)');
xlabel('Range (km)'); ylabel('Amplitude'); xlim([0 15]);

subplot(3,1,3);
plot(R_km, real(sim.R_rx(1,:)), 'Color', [0.75 0.2 0.2], 'LineWidth', 1.0); grid on;
title(sprintf('Corrupted Received Signal Re\\{r(t)\\} (SNR_{A1} = %d dB + 1.5 MHz Jammer)', cfg.snr_in_dB));
xlabel('Range (km)'); ylabel('Amplitude'); xlim([0 15]);

saveas(fig6, fullfile(fig_dir, 'fig6_echoes_and_rx.png'));

%% 4. Figure 7: Stage-by-Stage Receiver Output (Pulse 1)
fig7 = figure('Name', 'Fig 7: Receiver Processing Stages', 'Color', 'w', 'Position', [100 100 920 620]);
try theme(fig7, 'light'); catch; end

subplot(3,1,1);
plot(R_km, abs(sim.R_rx(1,:)), 'Color', [0.65 0.2 0.2], 'LineWidth', 1.0); grid on;
title('Stage 0: Raw Received Envelope |r(t)| (Echoes Hidden in Noise & Jammer)');
xlabel('Range (km)'); ylabel('Magnitude'); xlim([0 15]);

subplot(3,1,2);
plot(R_km, abs(proc.R_notched(1,:)), 'Color', [0.1 0.45 0.75], 'LineWidth', 1.1); grid on;
title('Stage 1: After Z-Domain IIR Notch Filter (1.5 MHz Jammer Removed)');
xlabel('Range (km)'); ylabel('Magnitude'); xlim([0 15]);

subplot(3,1,3);
plot(R_km, abs(proc.R_mf(1,:)), 'b', 'LineWidth', 1.5); hold on;
xline(sim.R_true(1)/1e3, 'k--', 'LineWidth', 1.0);
xline(sim.R_true(2)/1e3, 'r--', 'LineWidth', 1.0);
xline(sim.R_true(3)/1e3, 'g--', 'LineWidth', 1.0); grid on;
title('Stage 2: After Fast-Time Matched Filter (Pulse Compression Resolves A1 & A2)');
xlabel('Range (km)'); ylabel('Magnitude');
legend('|y_{MF}(t)|', 'True A1 (4.2 km)', 'True A2 (5.0 km)', 'True A3 (9.5 km)');
xlim([0 15]);

saveas(fig7, fullfile(fig_dir, 'fig7_matched_filter_output.png'));

%% 5. Figure 8: 2D Range-Doppler Map with Detected Aircraft
RD_dB = 10 * log10(abs(proc.RD_map).^2 / det.noise_mean_pow + 1e-12);

fig8 = figure('Name', 'Fig 8: 2D Range-Doppler Map', 'Color', 'w', 'Position', [120 120 880 520]);
try theme(fig8, 'light'); catch; end

imagesc(R_km, proc.vr_axis, RD_dB);
axis xy; colormap('parula'); cb = colorbar;
ylabel(cb, 'Output SNR Above Mean Noise Floor (dB)');
clim([0 38]); hold on;

% Overlay red circles on detected aircraft peaks
plot(det.R_est/1e3, det.vr_est, 'ro', 'MarkerSize', 12, 'LineWidth', 2.0);
for i = 1:det.num_detected
    text(det.R_est(i)/1e3 + 0.35, det.vr_est(i) + 12, ...
         sprintf('Det %d (%.2f km, %+.0f m/s)', i, det.R_est(i)/1e3, det.vr_est(i)), ...
         'Color', 'w', 'FontWeight', 'bold', 'FontSize', 9, 'BackgroundColor', [0 0 0 0.55]);
end

title('2D Range-Doppler Map After Notch + Matched Filter + 64-Pulse Doppler FFT');
xlabel('Range (km)'); ylabel('Radial Velocity (m/s)');
xlim([1.5 15]); ylim([-250 250]); grid on;

saveas(fig8, fullfile(fig_dir, 'fig8_range_doppler_map.png'));

fprintf('\nFigures 6, 7, and 8 saved to: %s\n', fig_dir);