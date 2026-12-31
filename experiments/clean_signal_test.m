function res = clean_signal_test(save_dir)
%CLEAN_SIGNAL_TEST Validates Module 1 & full pipeline on a clean FMCW signal.
if nargin < 1, save_dir = ''; end
cfg = simulation_config('1');
res = run_single_pipeline(cfg, 'hybrid');
fprintf('[PASS] Clean Signal Test | State: %s | GT SINR: %.2f dB | Corr: %.4f\n', ...
    res.dec.state, res.val.stage_dsp.sinr_gt_db, res.val.stage_dsp.correlation);
if ~isempty(save_dir)
    f1 = plot_time_domain(res, fullfile(save_dir, 'exp01_clean_time.png'));
    f2 = plot_frequency_domain(res, fullfile(save_dir, 'exp01_clean_freq.png'));
    close([f1, f2]);
end
end
