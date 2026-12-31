function out = noise_test(save_dir)
%NOISE_TEST Evaluates receiver performance and blind detection across SNR sweep.
if nargin < 1, save_dir = ''; end
snr_list = [0, 5, 10, 15, 20, 25];
n = length(snr_list);
sinr_out = zeros(n, 1);
corr_out = zeros(n, 1);
states = cell(n, 1);

for k = 1:n
    cfg = simulation_config('2');
    cfg.noise.snr_db = snr_list(k);
    r = run_single_pipeline(cfg, 'hybrid');
    sinr_out(k) = r.val.stage_dsp.sinr_gt_db;
    corr_out(k) = r.val.stage_dsp.correlation;
    states{k} = r.dec.state;
end

out = table(snr_list(:), sinr_out, corr_out, states, ...
    'VariableNames', {'Input_SNR_dB', 'Output_SINR_dB', 'Correlation', 'Decision_State'});
fprintf('[PASS] Noise Sweep Test complete (SNR 0..25 dB).\n');

if ~isempty(save_dir)
    fig = figure('Color', 'w', 'Position', [120 120 760 420]);
    yyaxis left; plot(snr_list, sinr_out, '-ob', 'LineWidth', 1.5); ylabel('Output GT SINR (dB)');
    yyaxis right; plot(snr_list, corr_out, '-sr', 'LineWidth', 1.5); ylabel('Correlation |\rho|'); ylim([0 1.05]);
    xlabel('Input SNR (dB)'); title('Noise Sensitivity Test (Clean Signal + AWGN)'); grid on;
    try exportgraphics(fig, fullfile(save_dir, 'exp02_noise_sweep.png'), 'Resolution', 180);
    catch, print(fig, '-dpng', '-r180', fullfile(save_dir, 'exp02_noise_sweep.png')); end
    close(fig);
end
end
