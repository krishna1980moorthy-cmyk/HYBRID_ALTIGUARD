function det = detect_interference(x_adc, cfg, rx_info, adc_info, rf_info)
%DETECT_INTERFERENCE Blind digital interference detection & quality estimator.
%   DET = DETECT_INTERFERENCE(X_ADC, CFG, RX_INFO, ADC_INFO, RF_INFO)
%   computes strictly BLIND receiver observables (zero ground-truth access)
%   to detect residual out-of-band or in-band interference, estimate SINR,
%   and assess spectral distortion.

spec = calculate_fft(x_adc, cfg);
f_norm = spec.f_norm;
psd_lin = spec.psd_lin;
psd_db = spec.psd_db;

pb_half = cfg.detect.passband_norm;
ib_mask = abs(f_norm) <= pb_half;
oob_mask = abs(f_norm) > (pb_half + 0.02);

% Power breakdown in passband vs out-of-band
p_ib_total = sum(psd_lin(ib_mask));
p_oob_total = sum(psd_lin(oob_mask));
oob_ratio_db = 10 * log10((p_oob_total + eps) / (p_ib_total + eps));

% Robust noise-floor estimate from lower 30th percentile of OOB bins
oob_sorted = sort(psd_lin(oob_mask));
noise_bin_est = median(oob_sorted(1:max(1, round(0.35 * numel(oob_sorted)))));
p_noise_ib_est = noise_bin_est * sum(ib_mask);

% In-band spectral flatness / narrowband spur detection
% Clean FMCW chirp has a flat passband plateau; CW spur creates a high PMR
ib_psd_lin = psd_lin(ib_mask);
ib_psd_db = psd_db(ib_mask);
ib_f_norm = f_norm(ib_mask);

ib_median_lin = median(ib_psd_lin);
[ib_peak_lin, peak_local_idx] = max(ib_psd_lin);
inband_pmr_db = 10 * log10((ib_peak_lin + eps) / (ib_median_lin + eps));
peak_freq_norm = ib_f_norm(peak_local_idx);

% Estimate narrowband in-band spur power (bins > 8 dB above passband median)
spur_mask_ib = ib_psd_lin > (ib_median_lin * 10^(8.0 / 10));
p_spur_ib_est = sum(max(0, ib_psd_lin(spur_mask_ib) - ib_median_lin));
corrupted_ib_frac = mean(spur_mask_ib);

% Spectral flatness measure (SFM) inside passband: geometric mean / arithmetic mean
sfm_ib = exp(mean(log(ib_psd_lin + 1e-15))) / (mean(ib_psd_lin) + 1e-15);

% Detect wideband co-channel overlap (excess in-band variance / elevated power
% compared to expected nominal wanted signal power when unclipped)
expected_s_pwr = (cfg.signal.amplitude^2) * 10^(-rf_info.insertion_loss_db / 10);
ib_time_pwr_est = p_ib_total * (spec.nfft / length(x_adc));
excess_ib_pwr_db = 10 * log10((ib_time_pwr_est + eps) / (expected_s_pwr + eps));

% Blind interference flags
flag_oob = oob_ratio_db > cfg.detect.oob_ratio_thresh_db;
flag_inband_cw = inband_pmr_db > cfg.detect.inband_pmr_thresh_db;
flag_clipping = max(rx_info.clip_pct, adc_info.clip_pct) > cfg.detect.clip_alert_pct;

% Co-channel wideband overlap heuristic: passband power far above nominal wanted
% level AND not explained by a narrowband CW spur AND low OOB ratio
flag_wideband_overlap = (excess_ib_pwr_db > 4.5) && (~flag_inband_cw) && (corrupted_ib_frac < 0.05) && (sfm_ib < 0.72);

% Check if RF front-end attenuated strong out-of-band energy
flag_rf_active = rf_info.filter_enabled && (rf_info.excess_rejection_db > cfg.detect.rf_activity_delta_db);

% Check if RF filter severely attenuated the wanted signal itself (over-tight cutoff)
flag_excess_filter_loss = (excess_ib_pwr_db < -cfg.decision.max_passband_loss_db) && (~flag_clipping);

% Blind estimated SINR (dB)
p_wanted_est = max(p_ib_total - p_spur_ib_est - p_noise_ib_est, 1e-12);
p_impair_est = p_oob_total + p_spur_ib_est + p_noise_ib_est;
if flag_wideband_overlap
    % Excess broadband in-band power is interference overlapping the wanted signal
    scale_excess = max(10^(excess_ib_pwr_db / 10) - 1, 0.5);
    p_wanted_est = p_ib_total / (1 + scale_excess);
    p_impair_est = p_impair_est + (p_ib_total - p_wanted_est);
end
est_sinr_db = 10 * log10((p_wanted_est + eps) / (p_impair_est + eps));

% Output struct
det.spec = spec;
det.oob_ratio_db = oob_ratio_db;
det.inband_pmr_db = inband_pmr_db;
det.peak_inband_freq_norm = peak_freq_norm;
det.corrupted_ib_frac = corrupted_ib_frac;
det.sfm_ib = sfm_ib;
det.excess_ib_pwr_db = excess_ib_pwr_db;
det.est_sinr_db = est_sinr_db;
det.clip_pct = max(rx_info.clip_pct, adc_info.clip_pct);

det.flag_oob = flag_oob;
det.flag_inband_cw = flag_inband_cw;
det.flag_wideband_overlap = flag_wideband_overlap;
det.flag_clipping = flag_clipping;
det.flag_rf_active = flag_rf_active;
det.flag_excess_filter_loss = flag_excess_filter_loss;
det.interference_detected = flag_oob || flag_inband_cw || flag_wideband_overlap;
end
