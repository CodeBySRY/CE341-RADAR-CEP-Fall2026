%% run_transforms_demo.m
% Phase 2 Verification: Demonstrates Scaling, Shifting, Even/Odd Decomposition,
% Fourier Series, Fourier Transform, Laplace Transform, and Z-Transform
% applied directly to our CE-341 RADAR system.

clear; clc; close all;

% Locate folders automatically regardless of current working directory
script_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(script_dir, '..'));
fig_dir = fullfile(script_dir, '..', '..', 'figures');
if ~exist(fig_dir, 'dir')
    mkdir(fig_dir);
end

cfg = config_params();

fprintf('=== CE-341 RADAR Signals & Systems Transform Analysis ===\n');
fprintf('Max Unambiguous Range : %.0f m\n', cfg.R_max);
fprintf('Max Unambiguous Speed : +/- %.0f m/s\n', cfg.v_max);
fprintf('Range Res (Rect vs LFM): %.0f m vs %.0f m\n\n', cfg.dR_rect, cfg.dR_lfm);

%% 1. Signal Scaling, Time Shifting, and Even/Odd Decomposition
% Build a symmetric time axis from -50 us to +50 us (odd length -> exact reversal)
t_sym = -50e-6 : cfg.Ts : 50e-6;
t_us  = t_sym * 1e6;

% Centered transmitted rectangular envelope (purely even)
x_tx = double(abs(t_sym) <= (cfg.Tp/2 + 1e-12));

% Aircraft 1 echo: shifted by tau1 = 28 us and scaled by A1 = 0.65 (for clear viewing)
tau1 = cfg.targets.tau0(1);
A1   = 0.65;
x_echo = A1 * double(abs(t_sym - tau1) <= (cfg.Tp/2 + 1e-12));

% Textbook Even & Odd decomposition using fliplr:
% xe(t) = 0.5*(x(t) + x(-t)),  xo(t) = 0.5*(x(t) - x(-t))
x_tx_even   = 0.5 * (x_tx + fliplr(x_tx));
x_tx_odd    = 0.5 * (x_tx - fliplr(x_tx));

x_echo_even = 0.5 * (x_echo + fliplr(x_echo));
x_echo_odd  = 0.5 * (x_echo - fliplr(x_echo));

% Check reconstruction error: xe + xo should equal x_echo
recon_err = max(abs((x_echo_even + x_echo_odd) - x_echo));
fprintf('[1] Even/Odd Decomposition:\n');
fprintf('    Centered Tx pulse max |odd part| : %.2e (purely even)\n', max(abs(x_tx_odd)));
fprintf('    Delayed echo max |odd part|      : %.3f (symmetry broken by delay tau1 = %.1f us)\n', ...
        max(abs(x_echo_odd)), tau1*1e6);
fprintf('    Reconstruction error |xe+xo-x|   : %.2e\n\n', recon_err);

fig1 = figure('Name', 'Fig 1: Shifting, Scaling & Even-Odd', 'Color', 'w', 'Position', [100 100 900 580]);
subplot(3,1,1);
plot(t_us, x_tx, 'b', 'LineWidth', 1.5); hold on;
plot(t_us, x_echo, 'r', 'LineWidth', 1.5); grid on;
title('Transmitted Pulse vs. Time-Shifted & Scaled Aircraft 1 Echo');
xlabel('Time (\mus)'); ylabel('Amplitude');
legend('Centered Tx Pulse s(t)', sprintf('Echo A_1 s(t - %.0f \\mus)', tau1*1e6));
ylim([-0.1 1.2]);

subplot(3,1,2);
plot(t_us, x_echo_even, 'Color', [0 0.5 0], 'LineWidth', 1.5); grid on;
title('Even Component of Delayed Echo: x_e(t) = 0.5[x(t) + x(-t)]');
xlabel('Time (\mus)'); ylabel('Amplitude'); ylim([-0.5 0.5]);

subplot(3,1,3);
plot(t_us, x_echo_odd, 'm', 'LineWidth', 1.5); grid on;
title('Odd Component of Delayed Echo: x_o(t) = 0.5[x(t) - x(-t)]');
xlabel('Time (\mus)'); ylabel('Amplitude'); ylim([-0.5 0.5]);

saveas(fig1, fullfile(fig_dir, 'fig1_even_odd_shift.png'));

%% 2. Fourier Series of the Periodic Transmitted Pulse Train
D  = cfg.Tp / cfg.T_pri;            % Duty cycle = 0.1
w0 = 2 * pi * cfg.prf;              % Fundamental angular frequency (rad/s)
k_vals = -30 : 30;                  % Harmonic indices

% Exact analytical Fourier Series coefficients a_k = D * sinc(k * D)
ak = zeros(size(k_vals));
for idx = 1:length(k_vals)
    k = k_vals(idx);
    if k == 0
        ak(idx) = D;
    else
        ak(idx) = D * sin(pi * k * D) / (pi * k * D);
    end
end

% Reconstruct two periods of the pulse train using N = 5, 25, 100 harmonics
t_fs = linspace(-cfg.T_pri, cfg.T_pri, 2000);
harm_counts = [5, 25, 100];
x_rec = zeros(length(harm_counts), length(t_fs));

for m = 1:length(harm_counts)
    N_h = harm_counts(m);
    sig = D * ones(size(t_fs));  % DC term a_0
    for k = 1:N_h
        ak_val = D * sin(pi * k * D) / (pi * k * D);
        sig = sig + 2 * ak_val * cos(k * w0 * t_fs);
    end
    x_rec(m, :) = sig;
end

fprintf('[2] Fourier Series (Periodic Pulse Train, D = %.2f):\n', D);
fprintf('    DC component a_0         : %.3f\n', D);
fprintf('    First spectral null at   : k = %.0f (f = %.0f kHz = 1/Tp)\n\n', 1/D, (1/cfg.Tp)/1e3);

fig2 = figure('Name', 'Fig 2: Fourier Series', 'Color', 'w', 'Position', [120 120 900 540]);
subplot(2,1,1);
stem(k_vals * cfg.prf / 1e3, abs(ak), 'b', 'filled', 'MarkerSize', 4); grid on;
title('Fourier Series Magnitude Spectrum |a_k| of Periodic RADAR Pulse Train');
xlabel('Frequency (kHz)'); ylabel('|a_k|');

subplot(2,1,2);
plot(t_fs*1e6, x_rec(1,:), '--', 'LineWidth', 1.1); hold on;
plot(t_fs*1e6, x_rec(2,:), '-.', 'LineWidth', 1.2);
plot(t_fs*1e6, x_rec(3,:), 'k',  'LineWidth', 1.4); grid on;
title('Fourier Series Reconstruction of Periodic Pulse Train (Gibbs Effect)');
xlabel('Time (\mus)'); ylabel('Amplitude');
legend('N = 5 harmonics', 'N = 25 harmonics', 'N = 100 harmonics');
ylim([-0.2 1.25]);

saveas(fig2, fullfile(fig_dir, 'fig2_fourier_series.png'));

%% 3. Fourier Transform: Unmodulated Rectangular Pulse vs. LFM Chirp
t_p = (-cfg.Tp/2) : cfg.Ts : (cfg.Tp/2 - cfg.Ts);   % 50 samples across 10 us
s_rect = ones(size(t_p));                           % Plain rectangular pulse
s_lfm  = exp(1j * pi * cfg.mu * (t_p .^ 2));        % Baseband LFM chirp

N_fft = 2048;                                       % Zero-padded FFT for smooth curves
f_axis = (-N_fft/2 : N_fft/2 - 1) * (cfg.fs / N_fft) / 1e6;  % Frequency in MHz

S_rect = abs(fftshift(fft(s_rect, N_fft)));
S_lfm  = abs(fftshift(fft(s_lfm,  N_fft)));

% Normalize each spectrum to 0 dB peak for direct bandwidth comparison
S_rect_dB = 20 * log10(S_rect / max(S_rect) + 1e-12);
S_lfm_dB  = 20 * log10(S_lfm  / max(S_lfm)  + 1e-12);

fprintf('[3] Fourier Transform (Single Pulse Spectrum):\n');
fprintf('    Rect pulse mainlobe null : +/- %.2f MHz (Delta R = %.0f m)\n', (1/cfg.Tp)/1e6, cfg.dR_rect);
fprintf('    LFM chirp occupied band  : +/- %.2f MHz (Delta R = %.0f m)\n\n', (cfg.B/2)/1e6, cfg.dR_lfm);

fig3 = figure('Name', 'Fig 3: Fourier Transform', 'Color', 'w', 'Position', [140 140 900 520]);
subplot(2,1,1);
plot(t_p*1e6, real(s_lfm), 'b', 'LineWidth', 1.4); hold on;
plot(t_p*1e6, imag(s_lfm), 'r--', 'LineWidth', 1.2); grid on;
title('Baseband LFM Chirp Waveform in Time Domain (Real I & Imag Q)');
xlabel('Time (\mus)'); ylabel('Amplitude');
legend('In-Phase Re\{s(t)\}', 'Quadrature Im\{s(t)\}');

subplot(2,1,2);
plot(f_axis, S_rect_dB, 'b--', 'LineWidth', 1.4); hold on;
plot(f_axis, S_lfm_dB,  'r',   'LineWidth', 1.6); grid on;
title('Fourier Transform Comparison: Rectangular Pulse vs. LFM Chirp');
xlabel('Baseband Frequency (MHz)'); ylabel('Normalized Magnitude (dB)');
legend('Rectangular Pulse (Narrow Band)', 'LFM Chirp (2 MHz Bandwidth)');
xlim([-2.5 2.5]); ylim([-45 3]);

saveas(fig3, fullfile(fig_dir, 'fig3_fourier_transform.png'));

%% 4. Laplace Transform (s-Domain Analog Anti-Aliasing Front-End LPF)
% Use normalized MHz / us units so numbers stay clean (1 MHz <-> 2*pi rad/us)
fc_lpf = 2.0;                  % Analog cutoff = 2.0 MHz (< fs/2 = 2.5 MHz)
wc_lpf = 2 * pi * fc_lpf;      % Cutoff in rad/us

num_s = wc_lpf^2;
den_s = [1, sqrt(2)*wc_lpf, wc_lpf^2];
H_s   = tf(num_s, den_s);      % Transfer function H(s)

poles_s = pole(H_s);
fprintf('[4] Laplace Transform (2nd-Order Butterworth Analog LPF, fc = %.1f MHz):\n', fc_lpf);
fprintf('    Poles (rad/us) : %.3f + %.3fj  and  %.3f - %.3fj\n', ...
        real(poles_s(1)), abs(imag(poles_s(1))), real(poles_s(2)), abs(imag(poles_s(2))));
fprintf('    Stability      : All Re(s) < 0 (Open LHP) -> Causal & BIBO Stable\n\n');

% Evaluate magnitude response |H(j*2*pi*f)| across 0 to 5 MHz
f_mhz = linspace(0, 5, 500);
s_jw  = 1j * 2 * pi * f_mhz;
H_jw  = num_s ./ (s_jw.^2 + sqrt(2)*wc_lpf*s_jw + wc_lpf^2);

fig4 = figure('Name', 'Fig 4: Laplace s-Domain Front-End', 'Color', 'w', 'Position', [160 160 920 420]);
subplot(1,2,1);
pzmap(H_s); grid on;
title('s-Plane Pole-Zero Map of Analog LPF H(s) (rad/\mus)');

subplot(1,2,2);
plot(f_mhz, 20*log10(abs(H_jw)), 'b', 'LineWidth', 1.6); hold on;
xline(cfg.B/2/1e6, 'g--', 'LineWidth', 1.2);
xline(fc_lpf, 'r--', 'LineWidth', 1.2);
xline(cfg.fs/2/1e6, 'k:', 'LineWidth', 1.4); grid on;
title('Analog Front-End Magnitude Response |H(j\omega)|');
xlabel('Frequency (MHz)'); ylabel('Magnitude (dB)');
legend('|H(j\omega)|', 'Chirp Edge (1.0 MHz)', 'Cutoff f_c (2.0 MHz)', 'Nyquist f_s/2 (2.5 MHz)', ...
       'Location', 'southwest');
ylim([-30 3]);

saveas(fig4, fullfile(fig_dir, 'fig4_laplace_frontend.png'));

%% 5. Z-Transform (z-Domain Digital IIR Notch Filter for Jammer Removal)
w0_z = 2 * pi * cfg.int_freq / cfg.fs;    % Normalized notch frequency (0.6*pi rad/sample)
r_z  = cfg.notch_r;                       % Pole radius = 0.92 < 1

% Transfer function H(z) = K * (1 - 2*cos(w0)*z^-1 + z^-2) / (1 - 2*r*cos(w0)*z^-1 + r^2*z^-2)
K_z = (1 - 2*r_z*cos(w0_z) + r_z^2) / (2 - 2*cos(w0_z));
b_notch = K_z * [1, -2*cos(w0_z), 1];
a_notch = [1, -2*r_z*cos(w0_z), r_z^2];

poles_z = roots(a_notch);
zeros_z = roots(b_notch);
fprintf('[5] Z-Transform (2nd-Order Digital IIR Notch Filter, f_int = %.2f MHz):\n', cfg.int_freq/1e6);
fprintf('    Normalized freq w0 : %.2f*pi rad/sample\n', w0_z/pi);
fprintf('    Zero magnitudes    : %.4f, %.4f (on unit circle)\n', abs(zeros_z(1)), abs(zeros_z(2)));
fprintf('    Pole magnitudes    : %.4f, %.4f (strictly inside unit circle -> BIBO Stable)\n', ...
        abs(poles_z(1)), abs(poles_z(2)));

% Quick sanity test: feed LFM chirp + strong 1.5 MHz jammer through filter(b, a, x)
t_test  = (0 : cfg.N_fast - 1) * cfg.Ts;
jammer  = cfg.int_amp * cos(2 * pi * cfg.int_freq * t_test);
x_in    = zeros(1, cfg.N_fast);
x_in(141 : 140 + cfg.N_p) = s_lfm;        % Place LFM echo at sample 141 (28 us)
x_dirty = x_in + jammer;
x_clean = filter(b_notch, a_notch, x_dirty);

% Evaluate H(e^jw) across [-fs/2, +fs/2) using FFT of numerator and denominator
N_z = 1024;
f_z = (-N_z/2 : N_z/2 - 1) * (cfg.fs / N_z) / 1e6;
H_ejw = fftshift(fft(b_notch, N_z) ./ fft(a_notch, N_z));
X_dirty_f = 20*log10(abs(fftshift(fft(x_dirty, N_z))) + 1e-12);
X_clean_f = 20*log10(abs(fftshift(fft(x_clean, N_z))) + 1e-12);

fig5 = figure('Name', 'Fig 5: Z-Domain Digital Notch Filter', 'Color', 'w', 'Position', [180 180 960 440]);
subplot(1,3,1);
zplane(b_notch, a_notch); grid on;
title('z-Plane Pole-Zero Plot of H(z)');

subplot(1,3,2);
plot(f_z, 20*log10(abs(H_ejw) + 1e-12), 'b', 'LineWidth', 1.5); grid on;
title('Notch Filter Response |H(e^{j\omega})|');
xlabel('Frequency (MHz)'); ylabel('Magnitude (dB)');
xlim([-2.5 2.5]); ylim([-60 5]);

subplot(1,3,3);
plot(f_z, X_dirty_f, 'r--', 'LineWidth', 1.1); hold on;
plot(f_z, X_clean_f, 'b',   'LineWidth', 1.4); grid on;
title('Signal Spectrum: Before vs. After H(z)');
xlabel('Frequency (MHz)'); ylabel('Magnitude (dB)');
legend('With 1.5 MHz Jammer', 'After Z-Notch Filter', 'Location', 'south');
xlim([-2.5 2.5]);

saveas(fig5, fullfile(fig_dir, 'fig5_ztransform_notch.png'));

fprintf('\nDone! All 5 Phase 2 figures saved to: %s\n', fig_dir);