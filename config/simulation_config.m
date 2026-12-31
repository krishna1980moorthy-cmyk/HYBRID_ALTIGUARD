function cfg = simulation_config(scenario_name)
%SIMULATION_CONFIG Master configuration for HYBRID ALTIGUARD simulation.
%   CFG = SIMULATION_CONFIG() returns the default illustrative configuration.
%   CFG = SIMULATION_CONFIG(SCENARIO_NAME) applies a predefined scenario
%   preset (1..12 or string name).
%
%   NOTE: All RF, filter, ADC, and threshold parameters are ILLUSTRATIVE
%   educational complex-baseband simulation values, NOT certified avionics
%   specifications.

if nargin < 1 || isempty(scenario_name)
    scenario_name = 'default';
end

% --- General / Reproducibility ---
cfg.project_name = 'HYBRID ALTIGUARD';
cfg.scenario_name = char(string(scenario_name));
cfg.seed = 42;
cfg.fs = 1.0e6;              % Illustrative complex-baseband sample rate (Hz)
cfg.N = 4096;                % Number of samples (power of 2)
cfg.T = cfg.N / cfg.fs;      % Observation duration (s)
cfg.t = (0:cfg.N-1).' / cfg.fs;

% Toolbox availability detection (defaults to Base MATLAB compatible path)
cfg.use_signal_toolbox = false;
try
    cfg.use_signal_toolbox = license('test', 'Signal_Toolbox') && ~isempty(ver('signal'));
catch
    cfg.use_signal_toolbox = false;
end

% --- Module 1: Wanted FMCW Signal (Illustrative) ---
cfg.signal.amplitude = 0.25;         % Linear amplitude (V), ~12 dB below V_FS
cfg.signal.bw_norm = 0.20;           % Normalized bandwidth ([-0.10, +0.10]*fs)
cfg.signal.bw_hz = cfg.signal.bw_norm * cfg.fs;
cfg.signal.f_center_norm = 0.0;      % Centered at complex baseband DC
cfg.signal.init_phase = 0.25;        % Initial phase (rad)
cfg.signal.sim_delay_samples = 40;   % Synthetic round-trip delay for dechirp PSLR check

% --- Module 1: Interference Signal (Illustrative) ---
cfg.interference.enabled = true;
cfg.interference.type = 'modulated'; % 'none', 'cw', 'modulated', 'swept'
cfg.interference.isr_db = 15.0;      % Interference-to-Signal Ratio (dB)
cfg.interference.f_offset_norm = -0.36; % Normalized center frequency offset (-0.5..0.5)
cfg.interference.bw_norm = 0.14;     % Modulated bandwidth (normalized to fs)
cfg.interference.init_phase = 0.7;   % Initial phase (rad)
cfg.interference.sweep_bw_norm = 0.08; % Used only if type == 'swept'

% --- Module 1: AWGN Noise ---
cfg.noise.snr_db = 20.0;             % Wanted Signal-to-Noise Ratio (dB)

% --- Module 2: RF Front-End Protection (Illustrative) ---
cfg.rf.filter_enabled = true;
cfg.rf.filter_type = 'butterworth';  % 'butterworth' or 'cheby1'
cfg.rf.filter_order = 6;             % Illustrative analogue equivalent order
cfg.rf.cutoff_norm = 0.12;           % Normalized lowpass-equivalent cutoff (passband [-fc, +fc])
cfg.rf.passband_ripple_db = 0.5;     % Used for Chebyshev-I only
cfg.rf.insertion_loss_db = 1.5;      % Illustrative passband insertion loss (dB)

% Receiver Dynamic Range & Saturation / Clipping Model
cfg.receiver.v_sat = 1.0;            % Front-end saturation amplitude (V)
cfg.receiver.rapp_p = 3.0;           % Rapp smoothness factor (lower = softer, higher = harder)
cfg.receiver.hard_clip_enabled = true; % Also enforce hard rail ceiling at v_sat
cfg.receiver.front_end_gain_db = 0.0;  % Nominal LNA gain before ADC (dB)

% --- Module 3: ADC Model (Illustrative) ---
cfg.adc.bits = 12;                   % Quantisation bit depth
cfg.adc.v_fs = 1.0;                  % ADC full-scale peak amplitude (V)
cfg.adc.decimation = 1;              % Optional integer decimation factor (>=1)

% --- Module 4: Spectral Analysis & Blind Detection ---
cfg.fft.nfft = 4096;
cfg.fft.window = 'hann';
cfg.detect.passband_norm = 0.11;     % Nominal wanted passband half-width
cfg.detect.oob_ratio_thresh_db = -3.0; % Out-of-band to in-band power ratio threshold (dB)
cfg.detect.inband_pmr_thresh_db = 10.5; % In-band peak-to-median PSD ratio for narrowband spur (dB)
cfg.detect.clip_alert_pct = 0.5;     % Clipping percentage alert threshold (%)
cfg.detect.rf_activity_delta_db = 3.0; % Excess RF attenuation above IL indicating RF blocked interference

% --- Module 5: DSP Residual Interference Mitigation ---
cfg.dsp.enabled = true;
cfg.dsp.method = 'auto';             % 'auto', 'fir', 'iir_notch', 'spectral_excision', 'nlms', 'bypass'
cfg.dsp.fir_order = 64;              % Windowed-sinc FIR order (even)
cfg.dsp.fir_cutoff_norm = 0.115;     % Digital FIR bandpass cutoff
cfg.dsp.notch_radius = 0.96;         % Complex IIR notch pole radius (0.90..0.99)
cfg.dsp.spectral_excision_thresh_db = 9.0; % Excess above local median PSD to excise
cfg.dsp.has_aux_reference = false;   % Explicit flag: auxiliary correlated reference channel
cfg.dsp.nlms_taps = 16;              % NLMS filter length
cfg.dsp.nlms_mu = 0.15;              % NLMS step size
cfg.dsp.max_clip_for_dsp_pct = 2.0;  % Above this clipping %, DSP is bypassed as unrecoverable
cfg.dsp.max_overlap_frac = 0.45;     % Above this in-band fractional corruption, DSP bypasses (no ref)

% --- Module 7: Blind Decision Engine Thresholds ---
cfg.decision.min_reliable_sinr_db = 6.0;    % Minimum blind SINR for trustworthy state
cfg.decision.max_reliable_clip_pct = 1.0;   % Maximum acceptable clipping (%)
cfg.decision.min_dsp_gain_db = 1.5;         % Minimum blind SINR gain to declare RECOVERED
cfg.decision.max_passband_loss_db = 6.0;    % Excessive filter passband attenuation flag

% --- Apply Scenario Preset if Requested ---
cfg = apply_scenario_preset(cfg, scenario_name);

% --- Input Validation ---
validate_config(cfg);
end

function cfg = apply_scenario_preset(cfg, scenario_name)
key = lower(strtrim(char(string(scenario_name))));
switch key
    case {'default', '0'}
        % Keep defaults
    case {'1', 'clean', 'clean_signal'}
        cfg.scenario_name = 'S01_Clean_Signal';
        cfg.interference.enabled = false;
        cfg.interference.type = 'none';
        cfg.interference.isr_db = -Inf;
        cfg.noise.snr_db = 25.0;
    case {'2', 'noise', 'background_noise'}
        cfg.scenario_name = 'S02_Clean_Background_Noise';
        cfg.interference.enabled = false;
        cfg.interference.type = 'none';
        cfg.interference.isr_db = -Inf;
        cfg.noise.snr_db = 8.0;
    case {'3', 'weak_interference'}
        cfg.scenario_name = 'S03_Weak_Interference';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 0.0;
        cfg.interference.f_offset_norm = -0.36;
        cfg.interference.bw_norm = 0.14;
        cfg.noise.snr_db = 20.0;
    case {'4', 'moderate_interference'}
        cfg.scenario_name = 'S04_Moderate_Interference';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 15.0;
        cfg.interference.f_offset_norm = -0.36;
        cfg.interference.bw_norm = 0.14;
        cfg.noise.snr_db = 20.0;
    case {'5', 'strong_interference'}
        cfg.scenario_name = 'S05_Strong_Interference';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 28.0;
        cfg.interference.f_offset_norm = -0.36;
        cfg.interference.bw_norm = 0.14;
        cfg.noise.snr_db = 20.0;
    case {'6', 'adjacent_band'}
        cfg.scenario_name = 'S06_Adjacent_Band_5G_Like';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 22.0;
        cfg.interference.f_offset_norm = -0.24;
        cfg.interference.bw_norm = 0.12;
        cfg.noise.snr_db = 20.0;
    case {'7', 'residual_interference'}
        cfg.scenario_name = 'S07_Residual_InBand_CW';
        cfg.interference.enabled = true;
        cfg.interference.type = 'cw';
        cfg.interference.isr_db = 12.0;
        cfg.interference.f_offset_norm = 0.045;
        cfg.noise.snr_db = 20.0;
    case {'8', 'receiver_clipping'}
        cfg.scenario_name = 'S08_Severe_Receiver_Clipping';
        cfg.interference.enabled = true;
        cfg.interference.type = 'cw';
        cfg.interference.isr_db = 32.0;
        cfg.interference.f_offset_norm = 0.05;
        cfg.noise.snr_db = 20.0;
    case {'9', 'low_snr_interference'}
        cfg.scenario_name = 'S09_High_Noise_Plus_Interference';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 16.0;
        cfg.interference.f_offset_norm = -0.34;
        cfg.interference.bw_norm = 0.12;
        cfg.noise.snr_db = 4.0;
    case {'10', 'frequency_offset'}
        cfg.scenario_name = 'S10_Transition_Band_Offset';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 18.0;
        cfg.interference.f_offset_norm = -0.15;
        cfg.interference.bw_norm = 0.08;
        cfg.noise.snr_db = 20.0;
    case {'11', 'filter_attenuation'}
        cfg.scenario_name = 'S11_OverTight_RF_Filter_Loss';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 12.0;
        cfg.interference.f_offset_norm = -0.32;
        cfg.interference.bw_norm = 0.12;
        cfg.rf.cutoff_norm = 0.055;  % Intentionally tighter than wanted signal half-BW (0.10)
        cfg.rf.insertion_loss_db = 3.5;
        cfg.noise.snr_db = 20.0;
    case {'12', 'unrecoverable_overlap'}
        cfg.scenario_name = 'S12_CoChannel_Overlap_Unrecoverable';
        cfg.interference.enabled = true;
        cfg.interference.type = 'modulated';
        cfg.interference.isr_db = 12.0;
        cfg.interference.f_offset_norm = 0.0;
        cfg.interference.bw_norm = 0.18; % Covers 90% of wanted chirp band
        cfg.dsp.has_aux_reference = false;
        cfg.noise.snr_db = 20.0;
    otherwise
        error('HYBRID_ALTIGUARD:InvalidScenario', ...
            'Unknown scenario preset: %s', scenario_name);
end
end

function validate_config(cfg)
assert(cfg.fs > 0, 'Sample rate fs must be positive.');
assert(cfg.N >= 256 && mod(cfg.N, 2) == 0, 'Sample count N must be even and >= 256.');
assert(cfg.signal.amplitude > 0, 'Wanted signal amplitude must be positive.');
assert(cfg.signal.bw_norm > 0 && cfg.signal.bw_norm < 0.9, 'Wanted BW must be in (0, 0.9).');
assert(cfg.rf.cutoff_norm > 0 && cfg.rf.cutoff_norm < 0.49, 'RF cutoff must be in (0, 0.49).');
assert(cfg.rf.filter_order >= 1 && cfg.rf.filter_order <= 10, 'RF filter order must be 1..10.');
assert(cfg.receiver.v_sat > 0, 'Receiver saturation voltage must be positive.');
assert(cfg.adc.bits >= 2 && cfg.adc.bits <= 24, 'ADC bits must be in 2..24.');
assert(cfg.adc.v_fs > 0, 'ADC full-scale voltage must be positive.');
end
