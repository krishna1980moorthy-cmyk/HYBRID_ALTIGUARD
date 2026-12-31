function res = run_single_pipeline(cfg, mode_name)
%RUN_SINGLE_PIPELINE Executes System A (Baseline), B (RF-Only), or C (Hybrid).
%   RES = RUN_SINGLE_PIPELINE(CFG, MODE_NAME) runs the identical seeded
%   signal environment through one of:
%     - 'baseline' : No RF filter, direct receiver overload + ADC, no DSP.
%     - 'rf_only'  : RF front-end protection + receiver overload + ADC, no DSP.
%     - 'hybrid'   : RF protection + receiver + ADC + blind detection + DSP + decision.

if nargin < 2 || isempty(mode_name)
    mode_name = 'hybrid';
end

% Reproducible seed for identical source conditions across A, B, and C
rng(cfg.seed, 'twister');

% --- Module 1: Signal Environment ---
[s, s_info] = generate_wanted_signal(cfg);
[interf, i_info] = generate_interference(cfg, s_info.power_lin);
[w, w_info] = generate_noise(cfg, s_info.power_lin);
[x_raw, env_info] = combine_signals(s, interf, w);

% Configure stage switches per architecture
cfg_run = cfg;
switch lower(mode_name)
    case {'baseline', 'a', 'system_a'}
        cfg_run.rf.filter_enabled = false;
        cfg_run.dsp.enabled = false;
        arch_label = 'System A (Baseline)';
    case {'rf_only', 'b', 'system_b'}
        cfg_run.rf.filter_enabled = true;
        cfg_run.dsp.enabled = false;
        arch_label = 'System B (RF-Only)';
    case {'hybrid', 'c', 'system_c'}
        cfg_run.rf.filter_enabled = true;
        cfg_run.dsp.enabled = true;
        arch_label = 'System C (Hybrid AltiGuard)';
    otherwise
        error('HYBRID_ALTIGUARD:InvalidMode', 'Unknown mode: %s', mode_name);
end

% --- Module 2: RF Front-End Protection & Receiver Overload ---
[y_filt, rf_info] = rf_protection_model(x_raw, cfg_run, s, interf);
[y_rx, rx_info] = simulate_receiver(y_filt, cfg_run);

% --- Module 3: ADC Model ---
[x_adc, adc_info] = adc_model(y_rx, cfg_run);

% --- Module 4: Blind Detection (Pre-DSP) ---
det_pre = detect_interference(x_adc, cfg_run, rx_info, adc_info, rf_info);

% --- Module 5: Conditional DSP Residual Mitigation ---
[x_dsp, dsp_info] = dsp_recovery(x_adc, det_pre, cfg_run, i_info.aux_ref);

% --- Module 4 (Re-evaluation Post-DSP) ---
det_post = detect_interference(x_dsp, cfg_run, rx_info, adc_info, rf_info);

% --- Module 7: Blind Decision Engine ---
dec = decision_engine(det_pre, det_post, dsp_info, cfg_run);

% --- Module 6: Ground-Truth Validation (Simulation Benchmarking Only) ---
val = validate_signal(s, s_info, x_raw, y_rx, x_adc, x_dsp, cfg_run);

% Package all outputs
res.arch_label = arch_label;
res.mode = lower(mode_name);
res.cfg = cfg_run;
res.s = s;
res.interf = interf;
res.w = w;
res.x_raw = x_raw;
res.y_filt = y_filt;
res.y_rx = y_rx;
res.x_adc = x_adc;
res.x_dsp = x_dsp;
res.s_info = s_info;
res.i_info = i_info;
res.w_info = w_info;
res.env_info = env_info;
res.rf_info = rf_info;
res.rx_info = rx_info;
res.adc_info = adc_info;
res.det_pre = det_pre;
res.det_post = det_post;
res.dsp_info = dsp_info;
res.dec = dec;
res.val = val;
end
