function fig = plot_frequency_domain(res, save_path)
%PLOT_FREQUENCY_DOMAIN Compares spectra across raw, RF-protected, ADC, and DSP stages.
if nargin < 2, save_path = ''; end

spec_raw = calculate_fft(res.x_raw, res.cfg);
spec_rf  = calculate_fft(res.y_rx,  res.cfg);
spec_dsp = calculate_fft(res.x_dsp, res.cfg);

fig = figure('Name', ['Frequency Domain - ' res.cfg.scenario_name], ...
    'Color', 'w', 'Position', [100 100 1000 540]);

plot(spec_raw.f_norm, spec_raw.psd_db, 'Color', [0.85 0.2 0.2], 'LineWidth', 1.1); hold on;
plot(spec_rf.f_norm,  spec_rf.psd_db,  'Color', [0.1 0.6 0.2],  'LineWidth', 1.2);
plot(spec_dsp.f_norm, spec_dsp.psd_db, 'Color', [0.05 0.25 0.75], 'LineWidth', 1.3);

% Highlight nominal wanted passband
pb = res.cfg.signal.bw_norm / 2;
yl = ylim;
xline(-pb, '--k', 'LineWidth', 0.9);
xline( pb, '--k', 'LineWidth', 0.9);
ylim(yl);

grid on;
xlabel('Normalized Frequency (f / f_s)');
ylabel('Power Spectral Density (dB/bin)');
title(sprintf('Spectral Evolution: %s | Decision: %s | GT SINR: %.1f dB', ...
    strrep(res.cfg.scenario_name, '_', ' '), res.dec.state, res.val.stage_dsp.sinr_gt_db));
legend('Combined Input x[n]', 'After RF Protection + Receiver', 'After ADC + DSP Mitigation', ...
    'Wanted Passband Bounds', 'Location', 'southoutside', 'Orientation', 'horizontal');

if ~isempty(save_path)
    try
        exportgraphics(fig, save_path, 'Resolution', 180);
    catch
        print(fig, '-dpng', '-r180', save_path);
    end
end
end
