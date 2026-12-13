function proc = process_radar_cpi(cfg, R_rx, s_tx, use_notch, use_window)
% PROCESS_RADAR_CPI Runs the 3-stage RADAR receiver on one CPI matrix (M x N_fast):
%   Stage 1: Z-domain IIR notch filter (removes external CW jammer)
%   Stage 2: Fast-time Matched Filter via conv() (compresses pulses & boosts SNR)
%   Stage 3: Slow-time Doppler FFT via fft()/fftshift() (builds 2D Range-Doppler Map)

    if nargin < 4 || isempty(use_notch),  use_notch  = true; end
    if nargin < 5 || isempty(use_window), use_window = true; end

    [M, N_fast] = size(R_rx);
    N_p = length(s_tx);

    %% Stage 1: Z-Domain Digital IIR Notch Filter
    if use_notch
        w0 = 2 * pi * cfg.int_freq / cfg.fs;
        r  = cfg.notch_r;
        K  = (1 - 2*r*cos(w0) + r^2) / (2 - 2*cos(w0));
        b_notch = K * [1, -2*cos(w0), 1];
        a_notch = [1, -2*r*cos(w0), r^2];

        R_notched = zeros(M, N_fast);
        for m = 1:M
            R_notched(m, :) = filter(b_notch, a_notch, R_rx(m, :));
        end
    else
        R_notched = R_rx;
    end

    %% Stage 2: Fast-Time Matched Filter (LTI Convolution)
    % Optional Hamming window suppresses strong-target sidelobes below weak echoes
    if use_window
        w_fast = hamming(N_p).';
    else
        w_fast = ones(1, N_p);
    end

    % Matched filter impulse response: h_MF[n] = conj(s_tx[-n])
    h_mf = conj(fliplr(s_tx .* w_fast)) / sum(w_fast);

    R_mf = zeros(M, N_fast);
    for m = 1:M
        y_full = conv(R_notched(m, :), h_mf);
        % Slice starting at N_p so peak aligns exactly with target arrival delay
        R_mf(m, :) = y_full(N_p : N_p + N_fast - 1);
    end

    %% Stage 3: Slow-Time Doppler Processing (Fourier Transform across M pulses)
    if use_window
        w_slow = hamming(M);
    else
        w_slow = ones(M, 1);
    end

    R_mf_win = zeros(M, N_fast);
    for m = 1:M
        R_mf_win(m, :) = R_mf(m, :) * w_slow(m);
    end

    % Zero-padded FFT down each range column (dimension 1)
    RD_raw = fftshift(fft(R_mf_win, cfg.N_dopp, 1), 1) / sum(w_slow);

    % Build frequency and radial velocity axes (flip so vr goes from -v_max to +v_max)
    fd_axis = (-cfg.N_dopp/2 : cfg.N_dopp/2 - 1) * (cfg.prf / cfg.N_dopp);
    vr_raw  = -cfg.lambda * fd_axis / 2;

    proc.R_notched = R_notched;
    proc.R_mf      = R_mf;
    proc.RD_map    = flipud(RD_raw);
    proc.R_axis    = cfg.c * (0 : N_fast - 1) * cfg.Ts / 2;
    proc.vr_axis   = flipud(vr_raw(:)).';
    proc.fd_axis   = -2 * proc.vr_axis / cfg.lambda;
end