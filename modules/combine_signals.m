function [x, env_info] = combine_signals(s, interf, w)
%COMBINE_SIGNALS Combines wanted signal, interference, and AWGN: x = s + i + w.
%   Also computes exact ground-truth input SINR for simulation benchmarking.

assert(isequal(size(s), size(interf)) && isequal(size(s), size(w)), ...
    'Signal, interference, and noise vectors must have identical dimensions.');

x = s + interf + w;

p_s = mean(abs(s).^2);
p_i = mean(abs(interf).^2);
p_w = mean(abs(w).^2);
p_x = mean(abs(x).^2);

env_info.p_signal_lin = p_s;
env_info.p_interf_lin = p_i;
env_info.p_noise_lin = p_w;
env_info.p_total_lin = p_x;
env_info.input_snr_db = 10 * log10(p_s / (p_w + eps));
env_info.input_sir_db = 10 * log10(p_s / (p_i + eps));
env_info.input_sinr_db = 10 * log10(p_s / (p_i + p_w + eps));
env_info.peak_amp = max(abs(x));
end
