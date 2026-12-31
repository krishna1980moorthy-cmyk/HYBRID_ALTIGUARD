function [interf, info] = generate_interference(cfg, s_power_lin)
%GENERATE_INTERFERENCE Generates configurable unwanted RF interference.
%   [INTERF, INFO] = GENERATE_INTERFERENCE(CFG, S_POWER_LIN) generates CW,
%   bandlimited modulated (5G-like multi-carrier/filtered noise block), or
%   swept interference scaled to CFG.interference.isr_db relative to S_POWER_LIN.

N = cfg.N;
t = cfg.t;
fs = cfg.fs;

if ~cfg.interference.enabled || strcmpi(cfg.interference.type, 'none') || isinf(cfg.interference.isr_db)
    interf = complex(zeros(N, 1));
    info.enabled = false;
    info.type = 'none';
    info.power_lin = 0;
    info.power_db = -Inf;
    info.f_offset_norm = NaN;
    info.bw_norm = 0;
    info.aux_ref = complex(zeros(N, 1));
    return;
end

% Target interference power from ISR (dB)
target_power = s_power_lin * 10^(cfg.interference.isr_db / 10);
f_off_hz = cfg.interference.f_offset_norm * fs;
phi0 = cfg.interference.init_phase;

switch lower(cfg.interference.type)
    case 'cw'
        raw = exp(1j * (2 * pi * f_off_hz * t + phi0));
        eff_bw_norm = 1 / N;

    case 'modulated'
        % Generate bandlimited complex baseband envelope via FFT brickwall/raised-cosine shaping
        % (100% Base MATLAB compatible, mimics wideband OFDM/5G C-band block)
        raw_bb = (randn(N, 1) + 1j * randn(N, 1)) / sqrt(2);
        F_bb = fft(raw_bb);
        f_axis = (0:N-1).' / N;
        f_axis(f_axis >= 0.5) = f_axis(f_axis >= 0.5) - 1.0; % [-0.5, 0.5)
        half_bw = max(cfg.interference.bw_norm / 2, 2 / N);
        rolloff = 0.15 * half_bw;

        % Smooth raised-cosine spectral mask to avoid artificial time-domain ringing
        abs_f = abs(f_axis);
        mask = zeros(N, 1);
        pass_idx = abs_f <= (half_bw - rolloff);
        trans_idx = (abs_f > (half_bw - rolloff)) & (abs_f <= (half_bw + rolloff));
        mask(pass_idx) = 1.0;
        mask(trans_idx) = 0.5 * (1 + cos(pi * (abs_f(trans_idx) - (half_bw - rolloff)) / (2 * rolloff + eps)));

        bb_filt = ifft(F_bb .* mask);
        raw = bb_filt .* exp(1j * (2 * pi * f_off_hz * t + phi0));
        eff_bw_norm = cfg.interference.bw_norm;

    case 'swept'
        B_sw = cfg.interference.sweep_bw_norm * fs;
        mu_sw = B_sw / cfg.T;
        phase = 2 * pi * ((f_off_hz - B_sw/2) .* t + 0.5 * mu_sw .* (t.^2)) + phi0;
        raw = exp(1j * phase);
        eff_bw_norm = cfg.interference.sweep_bw_norm;

    otherwise
        error('HYBRID_ALTIGUARD:InvalidInterferenceType', ...
            'Unsupported interference type: %s', cfg.interference.type);
end

% Normalize to exact target power
raw_pwr = mean(abs(raw).^2);
interf = raw * sqrt(target_power / (raw_pwr + eps));

% Optional noisy auxiliary sense-channel reference (only used if cfg.dsp.has_aux_reference == true)
aux_noise = (randn(N, 1) + 1j * randn(N, 1)) * sqrt(0.005 * target_power / 2);
aux_ref = 0.85 * interf + aux_noise;

info.enabled = true;
info.type = lower(cfg.interference.type);
info.power_lin = mean(abs(interf).^2);
info.power_db = 10 * log10(info.power_lin + eps);
info.f_offset_norm = cfg.interference.f_offset_norm;
info.bw_norm = eff_bw_norm;
info.aux_ref = aux_ref;
end
