function fig = plot_performance(summary_tbl, save_path)
%PLOT_PERFORMANCE Generates 3-system (A, B, C) benchmark charts across all 12 scenarios.
if nargin < 2, save_path = ''; end

n_sc = height(summary_tbl);
x_idx = 1:n_sc;
labels = arrayfun(@(k) sprintf('S%02d', k), x_idx, 'UniformOutput', false);

fig = figure('Name', 'HYBRID ALTIGUARD Performance Comparison (A vs B vs C)', ...
    'Color', 'w', 'Position', [60 60 1280 760]);

% 1. Ground-Truth SINR Comparison
subplot(2, 2, 1);
sinr_mat = [summary_tbl.SINR_A_dB, summary_tbl.SINR_B_dB, summary_tbl.SINR_C_dB];
b1 = bar(x_idx, sinr_mat, 'grouped');
b1(1).FaceColor = [0.80 0.25 0.25];
b1(2).FaceColor = [0.90 0.60 0.15];
b1(3).FaceColor = [0.10 0.45 0.80];
set(gca, 'XTick', x_idx, 'XTickLabel', labels);
ylabel('Ground-Truth SINR (dB)');
title('Output SINR Across 12 Scenarios');
legend('System A (Baseline)', 'System B (RF-Only)', 'System C (Hybrid)', 'Location', 'southoutside', 'Orientation', 'horizontal');
grid on;

% 2. Normalized RMSE Comparison
subplot(2, 2, 2);
rmse_mat = [summary_tbl.RMSE_A, summary_tbl.RMSE_B, summary_tbl.RMSE_C];
b2 = bar(x_idx, rmse_mat, 'grouped');
b2(1).FaceColor = [0.80 0.25 0.25];
b2(2).FaceColor = [0.90 0.60 0.15];
b2(3).FaceColor = [0.10 0.45 0.80];
set(gca, 'XTick', x_idx, 'XTickLabel', labels);
ylabel('Normalized Waveform RMSE');
title('Waveform Distortion RMSE (Lower is Better)');
grid on;

% 3. Correlation Coefficient
subplot(2, 2, 3);
corr_mat = [summary_tbl.Corr_A, summary_tbl.Corr_B, summary_tbl.Corr_C];
b3 = bar(x_idx, corr_mat, 'grouped');
b3(1).FaceColor = [0.80 0.25 0.25];
b3(2).FaceColor = [0.90 0.60 0.15];
b3(3).FaceColor = [0.10 0.45 0.80];
set(gca, 'XTick', x_idx, 'XTickLabel', labels);
ylim([0 1.05]);
ylabel('Correlation |\rho|');
title('Signal Correlation with Clean Ground Truth');
grid on;

% 4. Clipping Percentage (Baseline vs RF/Hybrid)
subplot(2, 2, 4);
clip_mat = [summary_tbl.Clip_A_Pct, summary_tbl.Clip_C_Pct];
b4 = bar(x_idx, clip_mat, 'grouped');
b4(1).FaceColor = [0.80 0.25 0.25];
b4(2).FaceColor = [0.10 0.45 0.80];
set(gca, 'XTick', x_idx, 'XTickLabel', labels);
ylabel('Clipping (%)');
title('Receiver/ADC Clipping: Baseline vs Protected');
legend('System A (Baseline)', 'System B/C (RF Protected)', 'Location', 'northwest');
grid on;

if ~isempty(save_path)
    try
        exportgraphics(fig, save_path, 'Resolution', 200);
    catch
        print(fig, '-dpng', '-r200', save_path);
    end
end
end
