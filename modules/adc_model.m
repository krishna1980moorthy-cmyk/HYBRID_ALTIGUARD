function [x_adc, adc_info] = adc_model(x_analog, cfg)
%ADC_MODEL Uniform mid-tread I/Q quantiser with full-scale saturation tracking.
%   [X_ADC, ADC_INFO] = ADC_MODEL(X_ANALOG, CFG) digitises the analogue
%   complex baseband signal using CFG.adc.bits and CFG.adc.v_fs.

% Optional integer decimation
dec = max(1, round(cfg.adc.decimation));
x_s = x_analog(1:dec:end);

B = cfg.adc.bits;
Vfs = cfg.adc.v_fs;
levels = 2^B - 1;
delta = (2 * Vfs) / levels;

re_in = real(x_s);
im_in = imag(x_s);

% Track I or Q full-scale saturation
clip_mask = (abs(re_in) >= Vfs) | (abs(im_in) >= Vfs);

% Clamp to [-Vfs, Vfs] and quantise
re_clamped = min(max(re_in, -Vfs), Vfs);
im_clamped = min(max(im_in, -Vfs), Vfs);

re_q = delta * round(re_clamped / delta);
im_q = delta * round(im_clamped / delta);

x_adc = complex(re_q, im_q);
q_err = x_adc - x_s;

sig_pwr = mean(abs(x_s).^2);
err_pwr = mean(abs(q_err).^2);

adc_info.bits = B;
adc_info.v_fs = Vfs;
adc_info.lsb_step = delta;
adc_info.quant_error = q_err;
adc_info.quant_noise_power_lin = err_pwr;
adc_info.sqnr_db = 10 * log10((sig_pwr + eps) / (err_pwr + eps));
adc_info.theoretical_max_sqnr_db = 6.02 * B + 1.76;
adc_info.clip_mask = clip_mask;
adc_info.clip_pct = 100 * mean(clip_mask);
adc_info.is_clipped = adc_info.clip_pct > cfg.detect.clip_alert_pct;
end
