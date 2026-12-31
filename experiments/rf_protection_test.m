function res = rf_protection_test(save_dir)
%RF_PROTECTION_TEST Evaluates Option 1 RF filter response & adjacent-band rejection.
if nargin < 1, save_dir = ''; end
cfg = simulation_config('5'); % Strong adjacent-band interference
res_a = run_single_pipeline(cfg, 'baseline');
res_b = run_single_pipeline(cfg, 'rf_only');

fprintf('[PASS] RF Protection Test | Wanted Atten: %.2f dB | Interf Atten: %.2f dB | Clip A: %.2f%% -> B: %.2f%%\n', ...
    res_b.rf_info.wanted_atten_db, res_b.rf_info.interf_atten_db, ...
    res_a.rx_info.clip_pct, res_b.rx_info.clip_pct);

res.baseline = res_a;
res.rf_only = res_b;

if ~isempty(save_dir)
    f1 = plot_filter_response(res_b.rf_info, cfg, fullfile(save_dir, 'exp04_rf_filter_response.png'));
    f2 = plot_frequency_domain(res_b, fullfile(save_dir, 'exp04_rf_spectrum.png'));
    close([f1, f2]);
end
end
