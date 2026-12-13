function cfg = config_params()
% CONFIG_PARAMS Central configuration for the CE-341 Multi-Aircraft RADAR CEP.
%   Modify aircraft positions, velocities, SNR, or interference here for live demos.

    %% 1. Physical Constants & Carrier Settings
    cfg.c      = 3e8;                  % Speed of light (m/s)
    cfg.fc     = 3e9;                  % S-band carrier frequency (3 GHz)
    cfg.lambda = cfg.c / cfg.fc;       % Wavelength = 0.1 m

    %% 2. Pulsed-Doppler Waveform & Sampling Parameters
    cfg.T_pri  = 100e-6;               % Pulse Repetition Interval (100 us)
    cfg.prf    = 1 / cfg.T_pri;        % Pulse Repetition Frequency (10 kHz)
    cfg.Tp     = 10e-6;                % Pulse width (10 us, 10% duty cycle)
    cfg.B      = 2e6;                  % LFM chirp bandwidth (2 MHz)
    cfg.mu     = cfg.B / cfg.Tp;       % Chirp slope (Hz/s)
    cfg.fs     = 5e6;                  % Baseband sampling frequency (5 MHz)
    cfg.Ts     = 1 / cfg.fs;           % Sampling interval (0.2 us)

    cfg.N_fast = round(cfg.T_pri * cfg.fs);  % Fast-time samples per pulse (500)
    cfg.N_p    = round(cfg.Tp * cfg.fs);     % Samples inside one pulse (50)
    cfg.M      = 64;                         % Pulses per Coherent Processing Interval (CPI)

    %% 3. Derived RADAR Performance Limits
    cfg.R_max     = cfg.c * cfg.T_pri / 2;       % Max unambiguous range (15,000 m)
    cfg.v_max     = cfg.lambda * cfg.prf / 4;    % Max unambiguous speed (+/- 250 m/s)
    cfg.dR_rect   = cfg.c * cfg.Tp / 2;          % Unmodulated pulse resolution (1,500 m)
    cfg.dR_lfm    = cfg.c / (2 * cfg.B);         % LFM chirp range resolution (75 m)
    cfg.dv_cpi    = cfg.lambda * cfg.prf / (2 * cfg.M); % Raw Doppler velocity bin (7.81 m/s)

    %% 4. Three Independently Moving Aircraft
    % Sign convention: vr > 0 is receding (fd < 0), vr < 0 is approaching (fd > 0)
    cfg.targets.names = {'Aircraft 1 (Airliner)', 'Aircraft 2 (Regional Jet)', 'Aircraft 3 (Light Craft)'};
    cfg.targets.R0    = [4200,  5000,  9500];    % Initial ranges at t = 0 s (m)
    cfg.targets.vr    = [ 120,  -150,   -70];    % Radial velocities (m/s)
    cfg.targets.rcs   = [   8,     5,     4];    % Radar Cross Section, sigma (m^2)

    % Normalize path-loss amplitudes so Aircraft 1 has unit amplitude (1.0) at t = 0
    raw_amp           = sqrt(cfg.targets.rcs) ./ (cfg.targets.R0 .^ 2);
    cfg.gain_scale    = 1 / raw_amp(1);
    cfg.targets.amp0  = cfg.gain_scale * raw_amp;

    % Analytical initial delays and Doppler shifts
    cfg.targets.tau0  = 2 * cfg.targets.R0 / cfg.c;
    cfg.targets.fd    = -2 * cfg.targets.vr / cfg.lambda;

    %% 5. Noise, External Interference, Detection, and Tracking Settings
    cfg.snr_in_dB     = 3;             % Input SNR relative to Aircraft 1 (A3 starts at -14.2 dB!)
    cfg.int_enable    = true;          % Enable narrowband external interference
    cfg.int_freq      = 1.5e6;         % Jammer frequency (1.5 MHz, inside fs/2 = 2.5 MHz)
    cfg.int_amp       = 1.5;           % Strong jammer amplitude (1.5x Aircraft 1 echo)
    cfg.notch_r       = 0.92;          % Z-domain notch pole radius (0 < r < 1 for stability)

    cfg.N_dopp        = 256;           % Zero-padded Doppler FFT length (1.95 m/s velocity grid)
    cfg.thresh_dB     = 13.5;          % Detection threshold above mean noise floor (dB)
    cfg.num_frames    = 11;            % Tracking frames (t = 0 s to 10 s)
    cfg.dt_frame      = 1.0;           % Time between radar scans (1 s)
end






end