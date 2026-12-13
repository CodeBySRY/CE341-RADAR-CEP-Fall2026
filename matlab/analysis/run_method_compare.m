%% run_method_compare.m
% Phase 4 (Part A): Compares waveforms (Rectangular vs. LFM Chirp) and
% compares 4 receiver processing methods on the exact same noisy/jammed signal.
% Saves Figures 10 and 11, plus a summary CSV table in matlab/data/.

clear; clc; close all;
rng(42);  % Fixed seed so every method sees the exact same noise

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
addpath(fullfile(script_dir, '..', 'radar_modules'));
fig_dir  = fullfile(script_dir, '..', '..', 'figures');
data_dir = fullfile(script_dir, '..', 'data');
if ~exist(fig_dir, 'dir'),  mkdir(fig_dir);  end
if ~exist(data_dir, 'dir'), mkdir(data_dir); end

cfg = config_params();
R_km = (0 : cfg.N_fast - 1) * cfg.Ts * cfg.c / 2 / 1e3;

%% ========================================================================
%  PART A: Waveform Comparison (Rectangular Pulse vs. LFM Chirp)
%  ========================================================================
[s_rect, ~] = generate_tx_pulse(cfg, 'rect');
[s_lfm,  ~] = generate_tx_pulse(cfg, 'lfm');

rng(42); sim_rect = simulate_channel(cfg, 'rect', 0);
rng(42); sim_lfm  = simulate_channel(cfg, 'lfm',  0);

proc_rect = process_radar_cpi(cfg, sim_rect.R_rx, s_rect, true, true);
proc_lfm  = process_radar_cpi(cfg, sim_lfm.R_rx,  s_lfm,  true, true);

% Figure 10: Single-Pulse Matched Filter Range Profile (Rect vs. LFM)
fig10 = figure('Name', 'Fig 10: Rect vs LFM Resolution', 'Color', 'w', 'Position', [80 80 900 540]);
try theme(fig10, 'light'); catch; end

subplot(2,1,1);
plot(R_km, abs(proc_rect.R_mf(1,:)), 'r', 'LineWidth', 1.5); hold on;
xline(cfg.targets.R0(1)/1e3, 'k--', 'LineWidth', 1.1);
xline(cfg.targets.R0(2)/1e3, 'b--', 'LineWidth', 1.1);
xline(cfg.targets.R0(3)/1e3, 'g--', 'LineWidth', 1.1); grid on;
title('Unmodulated Rectangular Pulse Matched Filter: A1 (4.2 km) & A2 (5.0 km) Blur Together');
xlabel('Range (km)'); ylabel('Magnitude');
legend('Rect MF Output', 'True A1 (4.2 km)', 'True A2 (5.0 km)', 'True A3 (9.5 km)');
xlim([1.5 12]);

subplot(2,1,2);
plot(R_km, abs(proc_lfm.R_mf(1,:)), 'b', 'LineWidth', 1.5); hold on;
xline(cfg.targets.R0(1)/1e3, 'k--', 'LineWidth', 1.1);
xline(cfg.targets.R0(2)/1e3, 'r--', 'LineWidth', 1.1);
xline(cfg.targets.R0(3)/1e3, 'g--', 'LineWidth', 1.1); grid on;
title('LFM Chirp Matched Filter (2 MHz Bandwidth): Clean 75 m Pulse Compression');
xlabel('Range (km)'); ylabel('Magnitude');
legend('LFM MF Output', 'True A1 (4.2 km)', 'True A2 (5.0 km)', 'True A3 (9.5 km)');
xlim([1.5 12]);

saveas(fig10, fullfile(fig_dir, 'fig10_rect_vs_lfm.png'));

%% ========================================================================
%  PART B: Receiver Method Comparison (4 Processing Pipelines)
%  ========================================================================
% Method 1: Raw Received Signal (No Notch, No Matched Filter - Doppler FFT only)
RD_raw = flipud(fftshift(fft(sim_lfm.R_rx, cfg.N_dopp, 1), 1) / cfg.M);

% Method 2: Z-Notch LTI Filter Only (Jammer removed, No Matched Filter)
RD_notch_only = flipud(fftshift(fft(proc_lfm.R_notched, cfg.N_dopp, 1), 1) / cfg.M);

% Method 3: Matched Filter Only (No Notch Filter, No Hamming Window)
proc_mf_only = process_radar_cpi(cfg, sim_lfm.R_rx, s_lfm, false, false);

% Method 4: Full Proposed System (Z-Notch + Hamming Matched Filter + Doppler FFT)
proc_full = proc_lfm;

% Run the exact same detector on all 4 Range-Doppler maps
det_list{1} = detect_targets(cfg, RD_raw,              proc_full.R_axis, proc_full.vr_axis);
det_list{2} = detect_targets(cfg, RD_notch_only,       proc_full.R_axis, proc_full.vr_axis);
det_list{3} = detect_targets(cfg, proc_mf_only.RD_map, proc_full.R_axis, proc_full.vr_axis);
det_list{4} = detect_targets(cfg, proc_full.RD_map,    proc_full.R_axis, proc_full.vr_axis);

method_names = { ...
    '1. Raw Signal (No Filter)', ...
    '2. Z-Notch Filter Only', ...
    '3. MF Only (No Notch/Win)', ...
    '4. Proposed Full Pipeline'};

true_hits   = zeros(4, 1);
false_alarm = zeros(4, 1);
avg_r_err   = nan(4, 1);
avg_v_err   = nan(4, 1);
a3_snr_dB   = nan(4, 1);

fprintf('=== Comparative Analysis of 4 Receiver Processing Methods ===\n\n');
fprintf('%-27s | %9s | %6s | %11s | %11s | %8s\n', ...
        'Processing Method', 'True Hits', 'False', 'Mean R Err', 'Mean v Err', 'A3 SNR');
fprintf('%s\n', repmat('-', 1, 86));

for m = 1:4
    det = det_list{m};
    used_det = zeros(1, det.num_detected);
    r_err_list = [];
    v_err_list = [];

    % Check each of the 3 true aircraft against detections (within 150 m & 15 m/s)
    for k = 1:3
        best_idx = 0;
        best_r   = 1e9;
        for d = 1:det.num_detected
            r_diff = abs(det.R_est(d)  - sim_lfm.R_true(k));
            v_diff = abs(det.vr_est(d) - sim_lfm.vr_true(k));
            if r_diff <= 150 && v_diff <= 15 && r_diff < best_r
                best_r   = r_diff;
                best_idx = d;
            end
        end

        if best_idx > 0
            true_hits(m) = true_hits(m) + 1;
            used_det(best_idx) = 1;
            r_err_list(end + 1) = abs(det.R_est(best_idx)  - sim_lfm.R_true(k));
            v_err_list(end + 1) = abs(det.vr_est(best_idx) - sim_lfm.vr_true(k));
            if k == 3
                a3_snr_dB(m) = det.snr_out_dB(best_idx);
            end
        end
    end

    false_alarm(m) = sum(used_det == 0);
    if ~isempty(r_err_list)
        avg_r_err(m) = mean(r_err_list);
        avg_v_err(m) = mean(v_err_list);
    end

    fprintf('%-27s |   %d / 3   | %6d | %9.1f m | %7.2f m/s | %5.1f dB\n', ...
            method_names{m}, true_hits(m), false_alarm(m), avg_r_err(m), avg_v_err(m), a3_snr_dB(m));
end

% Save table to CSV for the IEEE report
T_comp = table(method_names', true_hits, false_alarm, avg_r_err, avg_v_err, a3_snr_dB, ...
               'VariableNames', {'Method', 'TrueHits_of_3', 'FalseAlarms', 'MeanRangeErr_m', 'MeanVelErr_ms', 'A3_OutputSNR_dB'});
writetable(T_comp, fullfile(data_dir, 'method_comparison.csv'));

% Figure 11: Visual 2x2 Comparison of the 4 Range-Doppler Maps
maps_to_plot = {RD_raw, RD_notch_only, proc_mf_only.RD_map, proc_full.RD_map};

fig11 = figure('Name', 'Fig 11: Method Comparison Maps', 'Color', 'w', 'Position', [90 60 980 640]);
try theme(fig11, 'light'); catch; end

for m = 1:4
    subplot(2,2,m);
    RD_dB = 10 * log10(abs(maps_to_plot{m}).^2 / det_list{m}.noise_mean_pow + 1e-12);
    imagesc(R_km, proc_full.vr_axis, RD_dB);
    axis xy; colormap('parula'); colorbar; clim([0 38]); hold on;

    % Mark true aircraft positions with white '+' and detections with red 'o'
    plot(sim_lfm.R_true/1e3, sim_lfm.vr_true, 'w+', 'MarkerSize', 10, 'LineWidth', 1.6);
    if det_list{m}.num_detected > 0
        plot(det_list{m}.R_est/1e3, det_list{m}.vr_est, 'ro', 'MarkerSize', 9, 'LineWidth', 1.4);
    end

    title(sprintf('%s (Hits: %d/3, FA: %d)', method_names{m}, true_hits(m), false_alarm(m)));
    xlabel('Range (km)'); ylabel('Radial Velocity (m/s)');
    xlim([1.5 15]); ylim([-250 250]);
end

saveas(fig11, fullfile(fig_dir, 'fig11_method_comparison.png'));
fprintf('\nFigures 10 & 11 saved, and CSV exported to matlab/data/method_comparison.csv\n');