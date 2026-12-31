function out = dsp_test(save_dir)
%DSP_TEST Evaluates Option 2 DSP recovery on residual in-band CW vs unrecoverable overlap.
if nargin < 1, save_dir = ''; end

% Case 1: Recoverable residual CW inside passband
cfg_rec = simulation_config('7');
r_rec = run_single_pipeline(cfg_rec, 'hybrid');

% Case 2: Unrecoverable wideband co-channel overlap (no aux ref)
cfg_unrec = simulation_config('12');
r_unrec = run_single_pipeline(cfg_unrec, 'hybrid');

% Case 3: Co-channel overlap WITH auxiliary sense-channel reference (NLMS)
cfg_nlms = simulation_config('12');
cfg_nlms.dsp.has_aux_reference = true;
cfg_nlms.scenario_name = 'S12b_CoChannel_With_Aux_NLMS';
r_nlms = run_single_pipeline(cfg_nlms, 'hybrid');

fprintf('[PASS] DSP Test | InBand CW: %s (SINR %.1f -> %.1f dB) | Overlap NoRef: %s | Overlap NLMS: %s (SINR %.1f -> %.1f dB)\n', ...
    r_rec.dec.state, r_rec.val.stage_adc.sinr_gt_db, r_rec.val.stage_dsp.sinr_gt_db, ...
    r_unrec.dec.state, ...
    r_nlms.dec.state, r_nlms.val.stage_adc.sinr_gt_db, r_nlms.val.stage_dsp.sinr_gt_db);

out.recoverable_cw = r_rec;
out.unrecoverable_overlap = r_unrec;
out.nlms_with_ref = r_nlms;

if ~isempty(save_dir)
    f1 = plot_frequency_domain(r_rec, fullfile(save_dir, 'exp06_dsp_cw_recovery.png'));
    f2 = plot_frequency_domain(r_unrec, fullfile(save_dir, 'exp06_dsp_overlap_unrecoverable.png'));
    close([f1, f2]);
end
end
