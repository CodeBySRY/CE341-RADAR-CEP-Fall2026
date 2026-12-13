%% run_tracking_demo.m
% Phase 3 Tracking Demonstration: Simulates and tracks 3 independently moving
% aircraft across 11 radar scans (t = 0 s to 10 s), including the range crossing
% between Aircraft 1 and Aircraft 2 at t = 3 s. Saves Figure 9.

clear; clc; close all;
rng(100);

script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
addpath(fullfile(script_dir, '..', 'radar_modules'));
fig_dir = fullfile(script_dir, '..', '..', 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

cfg = config_params();
[s_tx, ~] = generate_tx_pulse(cfg, 'lfm');

num_frames  = cfg.num_frames;
num_targets = length(cfg.targets.R0);
t_frames    = (0 : num_frames - 1) * cfg.dt_frame;

% Arrays to store ground truth and estimated tracks
R_true_trk = zeros(num_frames, num_targets);
v_true_trk = zeros(num_frames, num_targets);
R_est_trk  = nan(num_frames, num_targets);
v_est_trk  = nan(num_frames, num_targets);
false_alarms = 0;

fprintf('=== Multi-Frame Tracking Simulation (%d Frames, t = 0..%.0f s) ===\n', ...
        num_frames, t_frames(end));

for f = 1:num_frames
    t_now = t_frames(f);

    sim  = simulate_channel(cfg, 'lfm', t_now);
    proc = process_radar_cpi(cfg, sim.R_rx, s_tx, true, true);
    det  = detect_targets(cfg, proc.RD_map, proc.R_axis, proc.vr_axis);

    R_true_trk(f, :) = sim.R_true;
    v_true_trk(f, :) = sim.vr_true;

    % Associate detected peaks to each true target using 2D Range-Doppler proximity
    matched_mask = false(1, det.num_detected);
    for k = 1:num_targets
        if det.num_detected == 0, break; end
        dist = abs(det.R_est - sim.R_true(k))/300 + abs(det.vr_est - sim.vr_true(k))/20;
        [min_d, idx] = min(dist);
        if min_d < 3.0
            R_est_trk(f, k) = det.R_est(idx);
            v_est_trk(f, k) = det.vr_est(idx);
            matched_mask(idx) = true;
        end
    end
    false_alarms = false_alarms + sum(~matched_mask);
end

%% Print Tracking Performance Metrics
fprintf('\n%-26s | %10s | %12s | %13s\n', 'Target', 'Det. Rate', 'Range RMSE', 'Velocity RMSE');
fprintf('%s\n', repmat('-', 1, 70));

for k = 1:num_targets
    valid  = ~isnan(R_est_trk(:, k));
    pd_pct = 100 * mean(valid);
    r_rmse = sqrt(mean((R_est_trk(valid, k) - R_true_trk(valid, k)).^2));
    v_rmse = sqrt(mean((v_est_trk(valid, k) - v_true_trk(valid, k)).^2));
    fprintf('%-26s | %8.1f %% | %9.2f m | %9.2f m/s\n', ...
            cfg.targets.names{k}, pd_pct, r_rmse, v_rmse);
end
fprintf('Total False Alarms across all %d frames: %d\n', num_frames, false_alarms);

%% Figure 9: Multi-Aircraft Range and Radial Velocity Tracking Plots
colors = {'b', 'r', [0 0.55 0]};
markers = {'o', 's', '^'};

fig9 = figure('Name', 'Fig 9: Multi-Aircraft Tracking', 'Color', 'w', 'Position', [100 100 920 580]);
try theme(fig9, 'light'); catch; end

subplot(2,1,1); hold on; grid on;
for k = 1:num_targets
    plot(t_frames, R_true_trk(:, k)/1e3, '-',  'Color', colors{k}, 'LineWidth', 1.6);
    plot(t_frames, R_est_trk(:, k)/1e3,  markers{k}, 'Color', colors{k}, ...
         'MarkerSize', 7, 'LineWidth', 1.4, 'HandleVisibility', 'off');
end
xline(3.0, 'k:', 'LineWidth', 1.3);
text(3.15, 5.8, 'Range Crossing (t = 3 s): Resolved via Doppler', 'FontSize', 9, 'FontWeight', 'bold');
title('Multi-Aircraft Range Tracking (Solid = Ground Truth, Markers = RADAR Estimates)');
xlabel('Scan Time (s)'); ylabel('Range (km)');
legend('Aircraft 1 (+120 m/s)', 'Aircraft 2 (-150 m/s)', 'Aircraft 3 (-70 m/s)', 'Location', 'east');
ylim([3 10.5]);

subplot(2,1,2); hold on; grid on;
for k = 1:num_targets
    plot(t_frames, v_true_trk(:, k), '-', 'Color', colors{k}, 'LineWidth', 1.6);
    plot(t_frames, v_est_trk(:, k),  markers{k}, 'Color', colors{k}, ...
         'MarkerSize', 7, 'LineWidth', 1.4, 'HandleVisibility', 'off');
end
title('Multi-Aircraft Radial Velocity Tracking (Solid = Ground Truth, Markers = RADAR Estimates)');
xlabel('Scan Time (s)'); ylabel('Radial Velocity (m/s)');
legend('Aircraft 1 (Receding)', 'Aircraft 2 (Approaching)', 'Aircraft 3 (Approaching)', 'Location', 'east');
ylim([-200 180]);

saveas(fig9, fullfile(fig_dir, 'fig9_tracking_trajectories.png'));

fprintf('\nFigure 9 saved to: %s\n', fig_dir);