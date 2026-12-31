function dec = decision_engine(det_pre, det_post, dsp_info, cfg)
%DECISION_ENGINE Module 7: Blind signal integrity classification engine.
%   DEC = DECISION_ENGINE(DET_PRE, DET_POST, DSP_INFO, CFG) classifies the
%   receiver output strictly from BLIND observables (no ground truth) into:
%     - CLEAN      : No significant interference or integrity issue detected.
%     - PROTECTED  : RF protection attenuated interference; output meets criteria.
%     - RECOVERED  : DSP mitigation measurably improved quality; criteria met.
%     - UNRELIABLE : Saturated, unrecoverable overlap, excess loss, or low SINR.

clip_pct = det_pre.clip_pct;
sinr_pre = det_pre.est_sinr_db;
sinr_post = det_post.est_sinr_db;
sinr_gain = sinr_post - sinr_pre;

% Rule 1: Irreversible saturation / clipping -> always UNRELIABLE
if clip_pct > cfg.decision.max_reliable_clip_pct
    state = 'UNRELIABLE';
    reason = sprintf('Receiver/ADC clipping %.2f%% exceeds %.2f%% limit.', ...
        clip_pct, cfg.decision.max_reliable_clip_pct);

% Rule 2: Excessive RF filter passband attenuation -> UNRELIABLE
elseif det_pre.flag_excess_filter_loss
    state = 'UNRELIABLE';
    reason = sprintf('Excessive RF passband loss (%.1f dB below nominal).', ...
        -det_pre.excess_ib_pwr_db);

% Rule 3: Unrecoverable DSP bypass with active interference -> UNRELIABLE
elseif ~dsp_info.feasible && det_pre.interference_detected
    state = 'UNRELIABLE';
    reason = dsp_info.reason;

% Rule 4: Post-processing blind SINR below reliability floor -> UNRELIABLE
elseif sinr_post < cfg.decision.min_reliable_sinr_db
    state = 'UNRELIABLE';
    reason = sprintf('Blind estimated SINR (%.1f dB) below %.1f dB threshold.', ...
        sinr_post, cfg.decision.min_reliable_sinr_db);

% Rule 5: DSP applied and measurably improved signal quality -> RECOVERED
elseif dsp_info.applied && (sinr_gain >= cfg.decision.min_dsp_gain_db) && (~det_post.interference_detected || sinr_post >= cfg.decision.min_reliable_sinr_db + 3.0)
    state = 'RECOVERED';
    reason = sprintf('DSP (%s) improved blind SINR by +%.1f dB (to %.1f dB).', ...
        dsp_info.method_used, sinr_gain, sinr_post);

% Rule 6: RF front-end actively suppressed interference & residual is clean -> PROTECTED
elseif det_pre.flag_rf_active && ~det_post.interference_detected
    state = 'PROTECTED';
    reason = sprintf('RF front-end suppressed interference; blind SINR = %.1f dB.', sinr_post);

% Rule 7: No interference detected and blind SINR meets threshold -> CLEAN
elseif ~det_pre.interference_detected && ~det_post.interference_detected
    state = 'CLEAN';
    reason = sprintf('No interference detected; blind SINR = %.1f dB.', sinr_post);

% Fallback: Residual interference still present despite DSP -> UNRELIABLE
else
    state = 'UNRELIABLE';
    reason = sprintf('Residual interference persists after processing (blind SINR = %.1f dB).', sinr_post);
end

dec.state = state;
dec.reason = reason;
dec.blind_sinr_pre_db = sinr_pre;
dec.blind_sinr_post_db = sinr_post;
dec.blind_sinr_gain_db = sinr_gain;
dec.clip_pct = clip_pct;
dec.is_trustworthy = ~strcmp(state, 'UNRELIABLE');
end
