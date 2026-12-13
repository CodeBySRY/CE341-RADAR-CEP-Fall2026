function sim = simulate_channel(cfg, pulse_type, t_frame)
% SIMULATE_CHANNEL Simulates M transmitted pulses reflecting off 3 moving aircraft.
%   Includes round-trip delay, 1/R^2 path-loss scaling, Doppler frequency shift,
%   background complex AWGN, and external narrowband CW interference.

    if nargin < 2 || isempty(pulse_type)
        pulse_type = 'lfm';
    end
    if nargin < 3 || isempty(t_frame)
        t_frame = 0;
    end

    num_targets = length(cfg.targets.R0);
    t_fast      = (0 : cfg.N_fast - 1) * cfg.Ts;

    % Update true aircraft ranges for the current scan frame time t_frame
    R_true  = cfg.targets.R0 + cfg.targets.vr * t_frame;
    vr_true = cfg.targets.vr;
    tau_k   = 2 * R_true / cfg.c;
    fd_k    = -2 * vr_true / cfg.lambda;
    amp_k   = cfg.gain_scale * sqrt(cfg.targets.rcs) ./ (R_true .^ 2);

    % Allocate 2D fast-time / slow-time matrices (M pulses x N_fast samples)
    R_clean      = zeros(cfg.M, cfg.N_fast);
    R_rx         = zeros(cfg.M, cfg.N_fast);
    echoes_pulse1 = zeros(num_targets, cfg.N_fast);

    % Compute AWGN noise power from input SNR (referenced to Aircraft 1 unit power)
    snr_lin     = 10 ^ (cfg.snr_in_dB / 10);
    noise_power = 1.0 / snr_lin;

    % Loop across all M pulses in one Coherent Processing Interval (CPI)
    for m = 1:cfg.M
        t_pulse_start = (m - 1) * cfg.T_pri;
        t_abs         = t_pulse_start + t_fast;

        pulse_clean = zeros(1, cfg.N_fast);

        % Build and sum the reflected echo from each aircraft
        for k = 1:num_targets
            % Active samples where the delayed echo arrives: tau_k <= t_fast < tau_k + Tp
            in_echo = (t_fast >= tau_k(k)) & (t_fast < tau_k(k) + cfg.Tp);
            t_local = t_fast(in_echo) - tau_k(k) - cfg.Tp / 2;

            if strcmpi(pulse_type, 'rect')
                env = ones(size(t_local));
            else
                env = exp(1j * pi * cfg.mu * (t_local .^ 2));
            end

            % Apply amplitude scaling A_k and Doppler phase rotation exp(j*2*pi*fd*t)
            echo_k = zeros(1, cfg.N_fast);
            echo_k(in_echo) = amp_k(k) * env .* exp(1j * 2 * pi * fd_k(k) * t_abs(in_echo));

            pulse_clean = pulse_clean + echo_k;

            % Save individual echoes from Pulse 1 for plotting
            if m == 1
                echoes_pulse1(k, :) = echo_k;
            end
        end

        % Add complex white Gaussian background noise (AWGN)
        noise = sqrt(noise_power / 2) * (randn(1, cfg.N_fast) + 1j * randn(1, cfg.N_fast));

        % Add narrowband external CW interference (if enabled)
        if cfg.int_enable
            jammer = cfg.int_amp * cos(2 * pi * cfg.int_freq * t_abs);
        else
            jammer = zeros(1, cfg.N_fast);
        end

        R_clean(m, :) = pulse_clean;
        R_rx(m, :)    = pulse_clean + noise + jammer;
    end

    % Package outputs cleanly into a struct
    sim.t_fast        = t_fast;
    sim.R_axis        = cfg.c * t_fast / 2;
    sim.R_true        = R_true;
    sim.vr_true       = vr_true;
    sim.amp_k         = amp_k;
    sim.echoes_pulse1 = echoes_pulse1;
    sim.R_clean       = R_clean;
    sim.R_rx          = R_rx;
end