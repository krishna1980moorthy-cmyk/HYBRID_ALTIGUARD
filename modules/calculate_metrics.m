function m = calculate_metrics(s_clean, x_eval, cfg, s_tx_ref)
%CALCULATE_METRICS Delay-aligned ground-truth validation metrics (Simulation Only).
%   M = CALCULATE_METRICS(S_CLEAN, X_EVAL, CFG, S_TX_REF) aligns deterministic
%   filter group delay (lag) and constant carrier phase before computing
%   ground-truth SINR, RMSE, correlation, and FMCW dechirp PSLR.
%
%   NOTE: Ground-truth s_clean is NEVER available in an operational aircraft
%   receiver and is used strictly for simulation benchmarking.

if nargin < 4, s_tx_ref = []; end

s = s_clean(:);
y = x_eval(:);
N = min(length(s), length(y));
s = s(1:N);
y = y(1:N);

% --- Deterministic Integer Group-Delay Alignment via FFT Cross-Correlation ---
max_lag = min(128, floor(N / 8));
nfft_xc = 2^nextpow2(2 * N - 1);
xc_full = ifft(fft(y, nfft_xc) .* conj(fft(s, nfft_xc)));
% Positive lags: y delayed relative to s
pos_lags = 0:max_lag;
neg_lags = -max_lag:-1;
xc_pos = xc_full(1:max_lag+1);
xc_neg = xc_full(end-max_lag+1:end);
lags = [neg_lags, pos_lags];
xc_vec = [xc_neg; xc_pos];

[~, idx_max] = max(abs(xc_vec));
best_lag = lags(idx_max);

% Extract overlapping interior window (excluding filter edge transients)
edge_trim = max(abs(best_lag), 64);
if best_lag >= 0
    s_seg = s(edge_trim+1 : N-edge_trim);
    y_seg = y(edge_trim+1+best_lag : N-edge_trim+best_lag);
else
    al = abs(best_lag);
    s_seg = s(edge_trim+1+al : N-edge_trim+al);
    y_seg = y(edge_trim+1 : N-edge_trim);
end

% Align constant phase offset (preserving amplitude attenuation in raw RMSE)
inner = sum(conj(s_seg) .* y_seg);
phase_est = angle(inner);
y_phase_aligned = y_seg * exp(-1j * phase_est);

% Unscaled RMSE (includes insertion loss) and gain-normalized RMSE (pure distortion)
err_raw = y_phase_aligned - s_seg;
rmse_raw = sqrt(mean(abs(err_raw).^2));

% Complex correlation coefficient magnitude (0..1)
corr_coeff = abs(inner) / (norm(s_seg) * norm(y_seg) + eps);

% Best-fit complex amplitude scale alpha for pure waveform distortion SINR
alpha_fit = inner / (sum(abs(s_seg).^2) + eps);
s_scaled = alpha_fit * s_seg;
err_dist = y_seg - s_scaled;
sinr_gt_db = 10 * log10((mean(abs(s_scaled).^2) + eps) / (mean(abs(err_dist).^2) + eps));
rmse_norm = sqrt(mean(abs(err_dist).^2));
wanted_gain_db = 20 * log10(abs(alpha_fit) + eps);

% Optional FMCW Dechirp Beat-Spectrum Peak-to-Sidelobe Ratio (PSLR)
pslr_db = NaN;
if ~isempty(s_tx_ref) && length(s_tx_ref) >= N
    stx = s_tx_ref(1:N);
    if best_lag >= 0
        beat = y(1+best_lag:end) .* conj(stx(1:end-best_lag));
    else
        al = abs(best_lag);
        beat = y(1:end-al) .* conj(stx(1+al:end));
    end
    Nb = length(beat);
    win = 0.5 * (1 - cos(2 * pi * (0:Nb-1).' / (Nb - 1)));
    B_spec = abs(fftshift(fft(beat .* win, 4096))).^2;
    [pk_val, pk_idx] = max(B_spec);
    guard = 12;
    mask = true(size(B_spec));
    mask(max(1, pk_idx-guard):min(numel(B_spec), pk_idx+guard)) = false;
    med_floor = median(B_spec(mask));
    pslr_db = 10 * log10((pk_val + eps) / (med_floor + eps));
end

m.lag_samples = best_lag;
m.phase_rad = phase_est;
m.sinr_gt_db = sinr_gt_db;
m.rmse_raw = rmse_raw;
m.rmse_norm = rmse_norm;
m.correlation = corr_coeff;
m.wanted_gain_db = wanted_gain_db;
m.dechirp_pslr_db = pslr_db;
end
