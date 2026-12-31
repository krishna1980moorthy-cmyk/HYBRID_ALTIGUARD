function out = adc_test(save_dir)
%ADC_TEST Evaluates Module 3 quantisation error & SQNR across ADC bit depths.
if nargin < 1, save_dir = ''; end
bit_list = [4, 6, 8, 10, 12, 14, 16];
n = length(bit_list);
sqnr_meas = zeros(n, 1);
sinr_out = zeros(n, 1);

for k = 1:n
    cfg = simulation_config('1');
    cfg.adc.bits = bit_list(k);
    r = run_single_pipeline(cfg, 'hybrid');
    sqnr_meas(k) = r.adc_info.sqnr_db;
    sinr_out(k) = r.val.stage_adc.sinr_gt_db;
end

out = table(bit_list(:), sqnr_meas, sinr_out, ...
    'VariableNames', {'ADC_Bits', 'Measured_SQNR_dB', 'Post_ADC_SINR_dB'});
fprintf('[PASS] ADC Bit-Depth Sweep complete (4..16 bits).\n');

if ~isempty(save_dir)
    cfg8 = simulation_config('1'); cfg8.adc.bits = 6;
    r6 = run_single_pipeline(cfg8, 'hybrid');
    idx = 1:200; t_us = cfg8.t(idx) * 1e6;

    fig = figure('Color', 'w', 'Position', [100 100 980 540]);
    subplot(2, 1, 1);
    plot(t_us, real(r6.y_rx(idx)), 'b', 'LineWidth', 1.1); hold on;
    stairs(t_us, real(r6.x_adc(idx)), 'r', 'LineWidth', 1.0);
    plot(t_us, real(r6.adc_info.quant_error(idx)) * 5, 'k:', 'LineWidth', 0.9);
    grid on; xlabel('Time (\mus)'); ylabel('Amplitude (V)');
    title('6-Bit ADC Quantisation Demonstration (Error Scaled 5x for Visibility)');
    legend('Analogue Input', '6-Bit Digitised Output', '5x Quantisation Error');

    subplot(2, 1, 2);
    plot(bit_list, sqnr_meas, '-ob', 'LineWidth', 1.5); hold on;
    plot(bit_list, sinr_out, '-sg', 'LineWidth', 1.5);
    grid on; xlabel('ADC Bit Depth (bits)'); ylabel('dB');
    title('Measured ADC SQNR vs End-to-End Post-ADC SINR');
    legend('Measured ADC SQNR', 'Post-ADC Signal SINR (Noise-Limited Ceiling)', 'Location', 'southeast');

    try exportgraphics(fig, fullfile(save_dir, 'exp05_adc_analysis.png'), 'Resolution', 180);
    catch, print(fig, '-dpng', '-r180', fullfile(save_dir, 'exp05_adc_analysis.png')); end
    close(fig);
end
end
