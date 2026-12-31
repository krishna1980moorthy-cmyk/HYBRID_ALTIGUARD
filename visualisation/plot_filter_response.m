function fig = plot_filter_response(rf_info, cfg, save_path)
%PLOT_FILTER_RESPONSE Plots RF filter magnitude response (with IL) and group delay.
if nargin < 3, save_path = ''; end

flt = rf_info.filter;
mag_with_il = flt.mag_db - rf_info.insertion_loss_db;

fig = figure('Name', 'RF Front-End Filter Response', 'Color', 'w', 'Position', [120 120 960 560]);

subplot(2, 1, 1);
plot(flt.f_norm, mag_with_il, 'b', 'LineWidth', 1.5); hold on;
xline(-cfg.signal.bw_norm/2, '--g', 'LineWidth', 1.1);
xline( cfg.signal.bw_norm/2, '--g', 'LineWidth', 1.1);
xline(-cfg.rf.cutoff_norm, ':r', 'LineWidth', 1.1);
xline( cfg.rf.cutoff_norm, ':r', 'LineWidth', 1.1);
ylim([-80 5]); grid on;
xlabel('Normalized Frequency (f / f_s)');
ylabel('Magnitude (dB)');
title(sprintf('Illustrative RF Filter (%s, Order=%d, f_c=%.3f f_s, IL=%.1f dB)', ...
    upper(flt.filter_type), flt.order, flt.cutoff_norm, rf_info.insertion_loss_db));
legend('Filter Response (incl. IL)', 'Wanted Band Edge', '', 'RF Cutoff Edge', 'Location', 'southwest');

subplot(2, 1, 2);
plot(flt.f_norm, flt.group_delay_samples, 'Color', [0.6 0.2 0.7], 'LineWidth', 1.3);
grid on;
xlabel('Normalized Frequency (f / f_s)');
ylabel('Group Delay (samples)');
title(sprintf('Group Delay (Mean Passband Delay = %.2f samples)', flt.passband_group_delay));

if ~isempty(save_path)
    try
        exportgraphics(fig, save_path, 'Resolution', 180);
    catch
        print(fig, '-dpng', '-r180', save_path);
    end
end
end
