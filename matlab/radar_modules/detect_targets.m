function det = detect_targets(cfg, RD_map, R_axis, vr_axis, thresh_dB)
% DETECT_TARGETS Automatically detects aircraft peaks in the 2D Range-Doppler Map.
%   Estimates the background noise floor from the map median and extracts peaks
%   exceeding thresh_dB above the mean noise power.

    if nargin < 5 || isempty(thresh_dB)
        thresh_dB = cfg.thresh_dB;
    end

    [N_dopp, N_fast] = size(RD_map);
    RD_pow = abs(RD_map) .^ 2;

    % Blank the transmitter blind zone (R < 1,500 m, first N_p samples)
    blind_bins = cfg.N_p;
    valid_pow  = RD_pow(:, blind_bins + 1 : end);

    % Estimate mean noise power cleanly from median (unaffected by target peaks)
    noise_mean_pow = median(valid_pow(:)) / log(2);
    thresh_pow     = noise_mean_pow * (10 ^ (thresh_dB / 10));

    % Copy power map and zero out blind zone for iterative peak extraction
    work_pow = RD_pow;
    work_pow(:, 1:blind_bins) = 0;

    R_est      = [];
    vr_est     = [];
    snr_out_dB = [];

    max_detections = 15;   % Safety cap if threshold is set very low
    d_guard = 8;           % Velocity exclusion half-width (+/- 15.6 m/s)
    r_guard = 4;           % Range exclusion half-width (+/- 120 m)

    for iter = 1:max_detections
        [pk_pow, lin_idx] = max(work_pow(:));
        if pk_pow <= thresh_pow
            break;
        end

        [d_idx, r_idx] = ind2sub([N_dopp, N_fast], lin_idx);

        R_est(end + 1)      = R_axis(r_idx);
        vr_est(end + 1)     = vr_axis(d_idx);
        snr_out_dB(end + 1) = 10 * log10(pk_pow / noise_mean_pow);

        % Clear the immediate mainlobe box around this detected target
        d1 = max(1, d_idx - d_guard);
        d2 = min(N_dopp, d_idx + d_guard);
        r1 = max(1, r_idx - r_guard);
        r2 = min(N_fast, r_idx + r_guard);
        work_pow(d1:d2, r1:r2) = 0;
    end

    % Sort detections by range for clean display
    [R_est, order] = sort(R_est);
    det.R_est          = R_est;
    det.vr_est         = vr_est(order);
    det.snr_out_dB     = snr_out_dB(order);
    det.num_detected   = length(R_est);
    det.noise_mean_pow = noise_mean_pow;
    det.thresh_dB      = thresh_dB;
end