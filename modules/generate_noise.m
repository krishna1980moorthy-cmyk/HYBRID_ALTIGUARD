function [w, info] = generate_noise(cfg, s_power_lin)
%GENERATE_NOISE Generates circularly symmetric complex AWGN.
%   [W, INFO] = GENERATE_NOISE(CFG, S_POWER_LIN) creates complex Gaussian
%   noise with variance set by CFG.noise.snr_db relative to S_POWER_LIN.

N = cfg.N;
noise_power = s_power_lin / (10^(cfg.noise.snr_db / 10));
sigma_per_dim = sqrt(noise_power / 2);
w = sigma_per_dim * (randn(N, 1) + 1j * randn(N, 1));

info.target_power_lin = noise_power;
info.power_lin = mean(abs(w).^2);
info.power_db = 10 * log10(info.power_lin + eps);
info.snr_db_configured = cfg.noise.snr_db;
end
