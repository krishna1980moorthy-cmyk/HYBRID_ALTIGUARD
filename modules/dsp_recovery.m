function [x_dsp, dsp_info] = dsp_recovery(x_adc, det, cfg, aux_ref)
%DSP_RECOVERY Option 2: Conditional DSP residual interference mitigation.
%   [X_DSP, DSP_INFO] = DSP_RECOVERY(X_ADC, DET, CFG, AUX_REF)
%   evaluates whether DSP mitigation is physically feasible before selecting
%   and applying a method (FIR, complex IIR notch, spectral excision, or NLMS).
%   Explicitly refuses/bypasses recovery when saturated or heavily overlapped.

if nargin < 4, aux_ref = []; end

dsp_info.applied = false;
dsp_info.method_used = 'none';
dsp_info.feasible = true;
dsp_info.reason = 'No residual interference requiring DSP mitigation.';

if ~cfg.dsp.enabled || strcmpi(cfg.dsp.method, 'bypass')
    x_dsp = x_adc;
    dsp_info.method_used = 'bypass';
    dsp_info.reason = 'DSP mitigation disabled in configuration.';
    return;
end

% --- Feasibility Gate 1: Severe Saturation / Clipping ---
if det.clip_pct > cfg.dsp.max_clip_for_dsp_pct
    x_dsp = x_adc;
    dsp_info.feasible = false;
    dsp_info.method_used = 'bypass_saturated';
    dsp_info.reason = sprintf('Bypassed: irreversible receiver/ADC clipping (%.2f%% > %.2f%%).', ...
        det.clip_pct, cfg.dsp.max_clip_for_dsp_pct);
    return;
end

% --- Feasibility Gate 2: Wideband Co-Channel Overlap without Reference ---
if det.flag_wideband_overlap && ~cfg.dsp.has_aux_reference
    x_dsp = x_adc;
    dsp_info.feasible = false;
    dsp_info.method_used = 'bypass_overlap';
    dsp_info.reason = 'Bypassed: wideband co-channel overlap with no auxiliary reference.';
    return;
end

% If no residual interference is detected, do not distort a clean signal
if ~det.interference_detected && strcmpi(cfg.dsp.method, 'auto')
    x_dsp = x_adc;
    dsp_info.method_used = 'none';
    dsp_info.reason = 'Signal clean/protected; no DSP filtering needed.';
    return;
end

% --- Select DSP Method ---
method = lower(cfg.dsp.method);
if strcmp(method, 'auto')
    if cfg.dsp.has_aux_reference && ~isempty(aux_ref) && mean(abs(aux_ref).^2) > 0
        method = 'nlms';
    elseif det.flag_inband_cw && ~det.flag_oob
        method = 'iir_notch';
    elseif det.flag_oob && ~det.flag_inband_cw
        method = 'fir';
    elseif det.flag_inband_cw && det.flag_oob
        method = 'fir_plus_notch';
    else
        method = 'spectral_excision';
    end
end

% --- Execute Selected Mitigation ---
switch method
    case 'fir'
        x_dsp = apply_windowed_sinc_fir(x_adc, cfg.dsp.fir_order, cfg.dsp.fir_cutoff_norm);
        dsp_info.applied = true;
        dsp_info.method_used = 'fir_bandpass';
        dsp_info.reason = 'Windowed-sinc FIR removed residual out-of-band/transition-band energy.';

    case 'iir_notch'
        x_dsp = apply_complex_iir_notch(x_adc, det.peak_inband_freq_norm, cfg.dsp.notch_radius);
        dsp_info.applied = true;
        dsp_info.method_used = 'iir_complex_notch';
        dsp_info.reason = sprintf('Complex IIR notch excised narrowband spur at f_norm = %+.4f.', ...
            det.peak_inband_freq_norm);

    case 'fir_plus_notch'
        x_tmp = apply_windowed_sinc_fir(x_adc, cfg.dsp.fir_order, cfg.dsp.fir_cutoff_norm);
        x_dsp = apply_complex_iir_notch(x_tmp, det.peak_inband_freq_norm, cfg.dsp.notch_radius);
        dsp_info.applied = true;
        dsp_info.method_used = 'fir_plus_iir_notch';
        dsp_info.reason = 'Cascaded FIR + complex IIR notch removed OOB and in-band CW residuals.';

    case 'spectral_excision'
        x_dsp = apply_spectral_excision(x_adc, cfg);
        dsp_info.applied = true;
        dsp_info.method_used = 'spectral_excision';
        dsp_info.reason = 'Frequency-domain narrowband spur excision applied.';

    case 'nlms'
        if isempty(aux_ref) || mean(abs(aux_ref).^2) == 0
            x_dsp = x_adc;
            dsp_info.feasible = false;
            dsp_info.method_used = 'bypass_no_ref';
            dsp_info.reason = 'NLMS requested but no valid auxiliary reference provided.';
        else
            x_dsp = apply_nlms_canceller(x_adc, aux_ref, cfg.dsp.nlms_taps, cfg.dsp.nlms_mu);
            dsp_info.applied = true;
            dsp_info.method_used = 'nlms_adaptive';
            dsp_info.reason = 'NLMS adaptive interference cancellation using auxiliary reference.';
        end

    otherwise
        error('HYBRID_ALTIGUARD:InvalidDSPMethod', 'Unknown DSP method: %s', method);
end
end

% --- Helper: Base-MATLAB Windowed-Sinc Linear-Phase FIR Lowpass ---
function y = apply_windowed_sinc_fir(x, M, fc_norm)
M = 2 * round(M / 2); % Ensure even order (integer group delay M/2)
n = (-M/2 : M/2).';
h = 2 * fc_norm * sinc_base(2 * fc_norm * n);
% Hann window
w = 0.5 * (1 - cos(2 * pi * (0:M).' / M));
h = h .* w;
h = h / sum(h);
% Zero-phase-compensated causal shift via conv('same')
y = conv(x, h, 'same');
end

function y = sinc_base(u)
y = ones(size(u));
nz = abs(u) > 1e-12;
y(nz) = sin(pi * u(nz)) ./ (pi * u(nz));
end

% --- Helper: Complex Single-Frequency IIR Notch Filter ---
function y = apply_complex_iir_notch(x, f0_norm, r)
w0 = 2 * pi * f0_norm;
b = [1, -exp(1j * w0)] * ((1 + r) / 2);
a = [1, -r * exp(1j * w0)];
y = filter(b, a, x);
end

% --- Helper: Frequency-Domain Narrowband Spur Excision ---
function y = apply_spectral_excision(x, cfg)
N = length(x);
X = fft(x);
mag2 = abs(X).^2;
med_p = median(mag2);
thresh = med_p * 10^(cfg.dsp.spectral_excision_thresh_db / 10);
spurs = mag2 > thresh;
% Cap excised bins to prevent wiping out wideband signal
if mean(spurs) < 0.08
    X(spurs) = X(spurs) .* sqrt(med_p ./ (mag2(spurs) + eps));
end
y = ifft(X);
end

% --- Helper: Normalized LMS Adaptive Canceller ---
function e = apply_nlms_canceller(d, ref, L, mu)
N = length(d);
w = complex(zeros(L, 1));
e = complex(zeros(N, 1));
buf = complex(zeros(L, 1));
reg = 1e-6;
for n = 1:N
    buf = [ref(n); buf(1:L-1)];
    y_hat = w' * buf;
    e(n) = d(n) - y_hat;
    w = w + (mu / (reg + (buf' * buf))) * buf * conj(e(n));
end
end
