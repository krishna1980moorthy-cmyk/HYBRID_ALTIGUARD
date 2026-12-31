function val = validate_signal(s_clean, s_info, x_raw, x_rf, x_adc, x_dsp, cfg)
%VALIDATE_SIGNAL Full-stage simulation ground-truth validation (Module 6).
%   Compares clean ground-truth s[n] against:
%   1) Before RF protection (x_raw)
%   2) After RF protection (x_rf)
%   3) After ADC (x_adc)
%   4) After DSP mitigation (x_dsp)

val.stage_raw = calculate_metrics(s_clean, x_raw, cfg, s_info.s_tx_ref);
val.stage_rf  = calculate_metrics(s_clean, x_rf,  cfg, s_info.s_tx_ref);
val.stage_adc = calculate_metrics(s_clean, x_adc, cfg, s_info.s_tx_ref);
val.stage_dsp = calculate_metrics(s_clean, x_dsp, cfg, s_info.s_tx_ref);

val.sinr_improvement_rf_db  = val.stage_rf.sinr_gt_db  - val.stage_raw.sinr_gt_db;
val.sinr_improvement_dsp_db = val.stage_dsp.sinr_gt_db - val.stage_adc.sinr_gt_db;
val.sinr_improvement_tot_db = val.stage_dsp.sinr_gt_db - val.stage_raw.sinr_gt_db;
end
