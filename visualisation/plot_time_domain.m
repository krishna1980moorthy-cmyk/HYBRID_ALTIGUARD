function fig = plot_time_domain(res, save_path)
%PLOT_TIME_DOMAIN Plots wanted, interference, noise, combined, RF, and DSP waveforms.
if nargin < 2, save_path = ''; end

t_us = res.cfg.t * 1e6;
idx_show = 1:min(400, length(t_us)); % Zoomed window for readability

fig = figure('Name', ['Time Domain - ' res.cfg.scenario_name], ...
    'Color', 'w', 'Position', [80 80 1100 720]);

subplot(3, 2, 1);
plot(t_us(idx_show), real(res.s(idx_show)), 'b', 'LineWidth', 1.1);
title('1. Wanted FMCW Signal (Re\{s[n]\})');
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

subplot(3, 2, 2);
plot(t_us(idx_show), real(res.interf(idx_show)), 'r', 'LineWidth', 1.0);
title(sprintf('2. Interference (%s, ISR=%.1f dB)', res.i_info.type, res.cfg.interference.isr_db));
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

subplot(3, 2, 3);
plot(t_us(idx_show), real(res.w(idx_show)), 'Color', [0.4 0.4 0.4], 'LineWidth', 0.9);
title(sprintf('3. AWGN Noise (SNR=%.1f dB)', res.cfg.noise.snr_db));
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

subplot(3, 2, 4);
plot(t_us(idx_show), real(res.x_raw(idx_show)), 'k', 'LineWidth', 1.0);
title(sprintf('4. Combined Input x[n] (Peak=%.2f V)', res.env_info.peak_amp));
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

subplot(3, 2, 5);
plot(t_us(idx_show), real(res.y_rx(idx_show)), 'Color', [0 0.5 0.2], 'LineWidth', 1.1);
title(sprintf('5. Protected Analogue Output (Clip=%.2f%%)', res.rx_info.clip_pct));
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

subplot(3, 2, 6);
plot(t_us(idx_show), real(res.x_dsp(idx_show)), 'Color', [0.1 0.3 0.8], 'LineWidth', 1.1);
title(sprintf('6. Final Digital Output [%s | %s]', res.dec.state, res.dsp_info.method_used));
xlabel('Time (\mus)'); ylabel('Amplitude (V)'); grid on;

if ~isempty(save_path)
    save_fig_safe(fig, save_path);
end
end

function save_fig_safe(fig, save_path)
try
    exportgraphics(fig, save_path, 'Resolution', 180);
catch
    print(fig, '-dpng', '-r180', save_path);
end
end
