%% run_sensitivity.m
% Phase 4 (Part B): Quantitative Sensitivity & Parametric Analysis.
%   Sweep 1: Input SNR from -10 dB to +10 dB (Detection Accuracy, Range/Vel Error, A3 SNR)
%   Sweep 2: Detection Threshold from 9 dB to 19 dB (Detection vs. False Alarm Trade-off)
% Saves Figure 12 and two CSV tables in matlab/data/.

clear; clc; close all;
rng(2026);

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
addpath(fullfile(script_dir, '..', 'radar_modules'));
fig_dir  = fullfile(script_dir, '..', '..', 'figures');
data_dir = fullfile(script_dir, '..', 'data');
if ~exist(fig_dir, 'dir'),  mkdir(fig_dir);  end
if ~exist(data_dir, 'dir'), mkdir(data_dir); end

cfg_base = config_params();
[s_lfm, ~] = generate_tx_pulse(cfg_base, 'lfm');

num_trials = 5;   % 5 independent noise trials per setting (keeps runtime fast)

%% ========================================================================
%  SWEEP 1: Input SNR Sweep (-10 dB to +10 dB)
%  ========================================================================
snr_list   = [-10, -6, -3, 0, 3, 6, 10];
N_snr      = length(snr_list);

pd_all_snr = zeros(N_snr, 1);
pd_a3_snr  = zeros(N_snr, 1);
fa_avg_snr = zeros(N_snr, 1);
r_err_snr  = zeros(N_snr, 1);
v_err_snr  = zeros(N_snr, 1);
out_snr_a3 = zeros(N_snr, 1);

fprintf('=== Sweep 1: Performance vs. Input SNR (%d trials per level) ===\n\n', num_trials);
fprintf('%8s | %10s | %10s | %9s | %10s | %10s\n', ...
        'In SNR', 'Total Pd', 'Weak A3 Pd', 'Avg FA', 'Range Err', 'Vel Err');
fprintf('%s\n', repmat('-', 1, 72));

for i = 1:N_snr
    cfg = cfg_base;
    cfg.snr_in_dB = snr_list(i);

    total_hits = 0;
    a3_hits    = 0;
    total_fa   = 0;
    r_errors   = [];
    v_errors   = [];
    a3_snrs    = [];

    for tr = 1:num_trials
        sim  = simulate_channel(cfg, 'lfm', 0);
        proc = process_radar_cpi(cfg, sim.R_rx, s_lfm, true, true);
        det  = detect_targets(cfg, proc.RD_map, proc.R_axis, proc.vr_axis);

        used_det = zeros(1, det.num_detected);

        % Match detections to each of the 3 true targets
        for k = 1:3
            best_idx = 0;
            best_r   = 1e9;
            for d = 1:det.num_detected
                r_diff = abs(det.R_est(d)  - sim.R_true(k));
                v_diff = abs(det.vr_est(d) - sim.vr_true(k));
                if r_diff <= 150 && v_diff <= 15 && r_diff < best_r
                    best_r   = r_diff;
                    best_idx = d;
                end
            end

            if best_idx > 0
                total_hits = total_hits + 1;
                used_det(best_idx) = 1;
                r_errors(end + 1) = abs(det.R_est(best_idx)  - sim.R_true(k));
                v_errors(end + 1) = abs(det.vr_est(best_idx) - sim.vr_true(k));
                if k == 3
                    a3_hits = a3_hits + 1;
                    a3_snrs(end + 1) = det.snr_out_dB(best_idx);
                end
            end
        end

        total_fa = total_fa + sum(used_det == 0);
    end

    pd_all_snr(i) = 100 * total_hits / (3 * num_trials);
    pd_a3_snr(i)  = 100 * a3_hits / num_trials;
    fa_avg_snr(i) = total_fa / num_trials;
    r_err_snr(i)  = mean(r_errors);
    v_err_snr(i)  = mean(v_errors);
    if ~isempty(a3_snrs)
        out_snr_a3(i) = mean(a3_snrs);
    else
        out_snr_a3(i) = NaN;
    end

    fprintf('%+5d dB | %8.1f %% | %8.1f %% | %9.2f | %8.2f m | %6.2f m/s\n', ...
            snr_list(i), pd_all_snr(i), pd_a3_snr(i), fa_avg_snr(i), r_err_snr(i), v_err_snr(i));
end

T_snr = table(snr_list', pd_all_snr, pd_a3_snr, fa_avg_snr, r_err_snr, v_err_snr, out_snr_a3, ...
              'VariableNames', {'InputSNR_dB', 'TotalPd_pct', 'A3_Pd_pct', 'AvgFalseAlarms', 'MeanRangeErr_m', 'MeanVelErr_ms', 'A3_OutSNR_dB'});
writetable(T_snr, fullfile(data_dir, 'snr_sweep_results.csv'));

%% ========================================================================
%  SWEEP 2: Threshold Trade-Off (Detection Sensitivity vs. False Alarms)
%  ========================================================================
thresh_list = [9.0, 10.5, 12.0, 13.5, 15.0, 17.0, 19.0];
N_th        = length(thresh_list);

pd_all_th   = zeros(N_th, 1);
pd_a3_th    = zeros(N_th, 1);
fa_avg_th   = zeros(N_th, 1);

fprintf('\n=== Sweep 2: Detection Threshold Trade-Off (at Baseline SNR = %+d dB) ===\n\n', cfg_base.snr_in_dB);
fprintf('%10s | %10s | %10s | %15s\n', 'Threshold', 'Total Pd', 'Weak A3 Pd', 'Avg False Alarms');
fprintf('%s\n', repmat('-', 1, 56));

for i = 1:N_th
    th_val     = thresh_list(i);
    total_hits = 0;
    a3_hits    = 0;
    total_fa   = 0;

    for tr = 1:num_trials
        sim  = simulate_channel(cfg_base, 'lfm', 0);
        proc = process_radar_cpi(cfg_base, sim.R_rx, s_lfm, true, true);
        det  = detect_targets(cfg_base, proc.RD_map, proc.R_axis, proc.vr_axis, th_val);

        used_det = zeros(1, det.num_detected);

        for k = 1:3
            best_idx = 0;
            best_r   = 1e9;
            for d = 1:det.num_detected
                r_diff = abs(det.R_est(d)  - sim.R_true(k));
                v_diff = abs(det.vr_est(d) - sim.vr_true(k));
                if r_diff <= 150 && v_diff <= 15 && r_diff < best_r
                    best_r   = r_diff;
                    best_idx = d;
                end
            end

            if best_idx > 0
                total_hits = total_hits + 1;
                used_det(best_idx) = 1;
                if k == 3
                    a3_hits = a3_hits + 1;
                end
            end
        end

        total_fa = total_fa + sum(used_det == 0);
    end

    pd_all_th(i) = 100 * total_hits / (3 * num_trials);
    pd_a3_th(i)  = 100 * a3_hits / num_trials;
    fa_avg_th(i) = total_fa / num_trials;

    fprintf('%7.1f dB | %8.1f %% | %8.1f %% | %15.2f\n', ...
            th_val, pd_all_th(i), pd_a3_th(i), fa_avg_th(i));
end

T_th = table(thresh_list', pd_all_th, pd_a3_th, fa_avg_th, ...
             'VariableNames', {'Threshold_dB', 'TotalPd_pct', 'A3_Pd_pct', 'AvgFalseAlarms'});
writetable(T_th, fullfile(data_dir, 'threshold_tradeoff_results.csv'));

%% ========================================================================
%  Figure 12: 2x2 Quantitative Sensitivity & Trade-Off Summary
%  ========================================================================
fig12 = figure('Name', 'Fig 12: Sensitivity & Trade-Off Analysis', 'Color', 'w', 'Position', [80 60 980 640]);
try theme(fig12, 'light'); catch; end

% Subplot 1: Detection Accuracy vs. Input SNR
subplot(2,2,1);
plot(snr_list, pd_all_snr, 'b-o', 'LineWidth', 1.6, 'MarkerSize', 6); hold on;
plot(snr_list, pd_a3_snr,  'r--s', 'LineWidth', 1.6, 'MarkerSize', 6); grid on;
title('Detection Rate vs. Input SNR');
xlabel('Input SNR relative to A1 (dB)'); ylabel('Detection Accuracy (%)');
legend('All 3 Aircraft Combined', 'Weak Far Target (A3)', 'Location', 'southeast');
ylim([0 110]);

% Subplot 2: Mean Range Estimation Error vs. Input SNR
subplot(2,2,2);
plot(snr_list, r_err_snr, 'b-o', 'LineWidth', 1.6, 'MarkerSize', 6); grid on;
title('Mean Range Estimation Error vs. Input SNR');
xlabel('Input SNR relative to A1 (dB)'); ylabel('Mean Range Error (m)');

% Subplot 3: Mean Velocity Estimation Error vs. Input SNR
subplot(2,2,3);
plot(snr_list, v_err_snr, 'Color', [0 0.55 0], 'Marker', '^', 'LineWidth', 1.6, 'MarkerSize', 6); grid on;
title('Mean Radial Velocity Error vs. Input SNR');
xlabel('Input SNR relative to A1 (dB)'); ylabel('Mean Velocity Error (m/s)');

% Subplot 4: Threshold Trade-Off (Detection Accuracy vs. False Alarms)
subplot(2,2,4);
yyaxis left;
plot(thresh_list, pd_a3_th, 'b-o', 'LineWidth', 1.6, 'MarkerSize', 6);
ylabel('Weak Target (A3) Detection (%)'); ylim([0 110]);
yyaxis right;
plot(thresh_list, fa_avg_th, 'r--s', 'LineWidth', 1.6, 'MarkerSize', 6);
ylabel('Average False Alarms per Scan');
xline(cfg_base.thresh_dB, 'k:', 'LineWidth', 1.4); grid on;
title('Trade-Off: Sensitivity vs. False Alarms (Chosen = 13.5 dB)');
xlabel('Detection Threshold Above Noise Floor (dB)');

saveas(fig12, fullfile(fig_dir, 'fig12_sensitivity_analysis.png'));
fprintf('\nFigure 12 and CSV tables saved successfully.\n');