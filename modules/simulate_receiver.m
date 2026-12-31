function [y_rx, rx_info] = simulate_receiver(x_in, cfg)
%SIMULATE_RECEIVER Receiver front-end dynamic range, Rapp compression & clipping.
%   [Y_RX, RX_INFO] = SIMULATE_RECEIVER(X_IN, CFG) models front-end LNA gain,
%   nonlinear envelope compression (Rapp model, which naturally introduces
%   odd-order intermodulation), and hard rail clipping at V_sat.

gain_lin = 10^(cfg.receiver.front_end_gain_db / 20);
x_g = gain_lin * x_in;

v_sat = cfg.receiver.v_sat;
p = cfg.receiver.rapp_p;

mag = abs(x_g);
% Rapp AM/AM envelope compression model
gain_comp = 1 ./ ((1 + (mag ./ v_sat).^(2 * p)).^(1 / (2 * p)));
y_comp = x_g .* gain_comp;

% Flag samples exceeding saturation threshold (or entering >1 dB compression)
clip_mask = mag > v_sat;
comp_1db_mask = (20 * log10(gain_comp + eps)) < -1.0;

if cfg.receiver.hard_clip_enabled
    y_rx = y_comp;
    over = abs(y_rx) > v_sat;
    y_rx(over) = v_sat * exp(1j * angle(y_rx(over)));
else
    y_rx = y_comp;
end

rx_info.peak_input_v = max(mag);
rx_info.peak_output_v = max(abs(y_rx));
rx_info.v_sat = v_sat;
rx_info.clip_mask = clip_mask;
rx_info.clip_pct = 100 * mean(clip_mask);
rx_info.compression_1db_pct = 100 * mean(comp_1db_mask);
rx_info.is_saturated = rx_info.clip_pct > cfg.detect.clip_alert_pct;
end
