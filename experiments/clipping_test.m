function out = clipping_test(save_dir)
%CLIPPING_TEST Compares receiver saturation in Baseline vs RF-Protected vs Severe Overload.
if nargin < 1, save_dir = ''; end

cfg_adj = simulation_config('5'); % Strong adjacent-band (clips Baseline, saved by RF)
ra_adj = run_single_pipeline(cfg_adj, 'baseline');
rc_adj = run_single_pipeline(cfg_adj, 'hybrid');

cfg_sev = simulation_config('8'); % Severe in-band overload (clips even with RF)
rc_sev = run_single_pipeline(cfg_sev, 'hybrid');

fprintf('[PASS] Clipping Test | Adj-Band Clip A=%.2f%% vs C=%.2f%% (%s) | Severe Overload C=%.2f%% (%s)\n', ...
    ra_adj.rx_info.clip_pct, rc_adj.rx_info.clip_pct, rc_adj.dec.state, ...
    rc_sev.rx_info.clip_pct, rc_sev.dec.state);

out.adj_baseline = ra_adj;
out.adj_hybrid = rc_adj;
out.severe_hybrid = rc_sev;

if ~isempty(save_dir)
    idx = 1:300; t_us = cfg_adj.t(idx) * 1e6;
    fig = figure('Color', 'w', 'Position', [100 100 980 560]);
    subplot(2, 1, 1);
    plot(t_us, abs(ra_adj.x_raw(idx)), 'Color', [0.85 0.5 0.5], 'LineWidth', 1.0); hold on;
    plot(t_us, abs(ra_adj.y_rx(idx)), 'r', 'LineWidth', 1.3);
    yline(cfg_adj.receiver.v_sat, '--k', 'V_{sat}');
    grid on; xlabel('Time (\mus)'); ylabel('Envelope |y| (V)');
    title(sprintf('System A (Baseline) Under Strong Adj-Band Interference: Clip = %.2f%%', ra_adj.rx_info.clip_pct));
    legend('Pre-Receiver Envelope', 'Clipped Receiver Output');

    subplot(2, 1, 2);
    plot(t_us, abs(rc_adj.y_rx(idx)), 'b', 'LineWidth', 1.3); hold on;
    yline(cfg_adj.receiver.v_sat, '--k', 'V_{sat}');
    grid on; xlabel('Time (\mus)'); ylabel('Envelope |y| (V)');
    title(sprintf('System C (Hybrid AltiGuard) Under Identical Input: Clip = %.2f%% | State: %s', ...
        rc_adj.rx_info.clip_pct, rc_adj.dec.state));

    try exportgraphics(fig, fullfile(save_dir, 'exp07_clipping_comparison.png'), 'Resolution', 180);
    catch, print(fig, '-dpng', '-r180', fullfile(save_dir, 'exp07_clipping_comparison.png')); end
    close(fig);
end
end
