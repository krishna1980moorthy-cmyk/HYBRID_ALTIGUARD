function [y_filt, rf_info] = rf_protection_model(x, cfg, s_ref, i_ref)
%RF_PROTECTION_MODEL Option 1: Analogue RF front-end bandpass filter + insertion loss.
%   [Y_FILT, RF_INFO] = RF_PROTECTION_MODEL(X, CFG, S_REF, I_REF)
%   applies the configurable lowpass-equivalent RF filter and insertion loss.
%   Optional S_REF and I_REF (simulation ground truth only) are filtered
%   through the identical LTI transfer function to quantify exact wanted-signal
%   attenuation and interference rejection in dB.

if nargin < 3, s_ref = []; end
if nargin < 4, i_ref = []; end

flt = design_rf_filter_base(cfg.rf.filter_order, cfg.rf.cutoff_norm, ...
    cfg.rf.filter_type, cfg.rf.passband_ripple_db, 2048);

alpha_il = 10^(-cfg.rf.insertion_loss_db / 20);

if cfg.rf.filter_enabled
    y_filt = alpha_il * filter(flt.b, flt.a, x);
else
    y_filt = x;
end

% Blind hardware power-sensor observables (before vs after RF filter)
p_in_total = mean(abs(x).^2);
p_out_total = mean(abs(y_filt).^2);
rf_total_atten_db = 10 * log10((p_in_total + eps) / (p_out_total + eps));

rf_info.filter = flt;
rf_info.filter_enabled = cfg.rf.filter_enabled;
rf_info.insertion_loss_db = cfg.rf.insertion_loss_db * double(cfg.rf.filter_enabled);
rf_info.p_in_total_lin = p_in_total;
rf_info.p_out_total_lin = p_out_total;
rf_info.total_power_drop_db = rf_total_atten_db;
rf_info.excess_rejection_db = rf_total_atten_db - rf_info.insertion_loss_db;

% Simulation-only component attenuation (not used by blind Decision Engine)
if ~isempty(s_ref)
    if cfg.rf.filter_enabled
        s_out = alpha_il * filter(flt.b, flt.a, s_ref);
    else
        s_out = s_ref;
    end
    rf_info.wanted_atten_db = 10 * log10((mean(abs(s_ref).^2) + eps) / (mean(abs(s_out).^2) + eps));
else
    rf_info.wanted_atten_db = NaN;
end

if ~isempty(i_ref) && mean(abs(i_ref).^2) > 0
    if cfg.rf.filter_enabled
        i_out = alpha_il * filter(flt.b, flt.a, i_ref);
    else
        i_out = i_ref;
    end
    rf_info.interf_atten_db = 10 * log10((mean(abs(i_ref).^2) + eps) / (mean(abs(i_out).^2) + eps));
else
    rf_info.interf_atten_db = NaN;
end
end
