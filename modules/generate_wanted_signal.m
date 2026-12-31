function [s, info] = generate_wanted_signal(cfg)
%GENERATE_WANTED_SIGNAL Generates synthetic complex-baseband FMCW chirp.
%   [S, INFO] = GENERATE_WANTED_SIGNAL(CFG) creates a linear FMCW-style
%   complex baseband waveform centered at f_center_norm with sweep bandwidth
%   bw_norm over duration T = N / fs.

t = cfg.t;
T = cfg.T;
A = cfg.signal.amplitude;
Bw = cfg.signal.bw_hz;
f0 = cfg.signal.f_center_norm * cfg.fs;
phi0 = cfg.signal.init_phase;

% Linear chirp rate (Hz/s)
mu = Bw / T;

% Instantaneous phase: integrates f(t) = f0 - Bw/2 + mu*t
phase = 2 * pi * ((f0 - Bw/2) .* t + 0.5 * mu .* (t.^2)) + phi0;
s = A * exp(1j * phase);

% Reference TX chirp (delayed copy simulates terrain echo beat tone for PSLR check)
d_samp = cfg.signal.sim_delay_samples;
s_tx = circshift(s, -d_samp);

info.power_lin = mean(abs(s).^2);
info.power_db = 10 * log10(info.power_lin + eps);
info.bw_hz = Bw;
info.bw_norm = cfg.signal.bw_norm;
info.chirp_rate_hz_s = mu;
info.s_tx_ref = s_tx;
info.expected_beat_norm = (mu * (d_samp / cfg.fs)) / cfg.fs;
end
