function [s_tx, t_p] = generate_tx_pulse(cfg, pulse_type)
% GENERATE_TX_PULSE Generates the discrete-time baseband RADAR pulse.
%   pulse_type : 'lfm' (Linear Frequency Modulated chirp) or 'rect' (unmodulated)

    if nargin < 2 || isempty(pulse_type)
        pulse_type = 'lfm';
    end

    % Pulse time axis centered around 0 (length N_p = 50 samples across 10 us)
    t_p = (0 : cfg.N_p - 1) * cfg.Ts - cfg.Tp / 2;

    if strcmpi(pulse_type, 'rect')
        s_tx = ones(1, cfg.N_p);
    else
        % Baseband LFM chirp sweeping linearly from -B/2 to +B/2
        s_tx = exp(1j * pi * cfg.mu * (t_p .^ 2));
    end
end