function monitoring_dashboard()
%MONITORING_DASHBOARD Interactive MATLAB Online engineering dashboard for HYBRID ALTIGUARD.
%   Uses programmatic uifigure + uigridlayout (100% MATLAB Online compatible).
%   Displays live calculated waveforms, spectra, RF filter response, and
%   blind/ground-truth signal integrity metrics.

% Ensure project paths are loaded
this_dir = fileparts(mfilename('fullpath'));
proj_root = fileparts(this_dir);
addpath(fullfile(proj_root, 'config'));
addpath(fullfile(proj_root, 'modules'));

scenarios = { ...
    '1: Clean Signal', ...
    '2: Clean + Background Noise', ...
    '3: Weak Adjacent-Band Interference', ...
    '4: Moderate Adjacent-Band Interference', ...
    '5: Strong Adjacent-Band Interference', ...
    '6: Adjacent-Band 5G-Like Modulated', ...
    '7: Residual In-Band CW After RF', ...
    '8: Severe Receiver Clipping', ...
    '9: High Noise + Interference', ...
    '10: Transition-Band Offset', ...
    '11: Over-Tight RF Filter Loss', ...
    '12: Co-Channel Overlap (Unrecoverable)'};

fig = uifigure('Name', 'HYBRID ALTIGUARD - Signal Integrity Monitoring Dashboard', ...
    'Position', [60 60 1320 780], 'Color', [0.96 0.97 0.98]);

gl = uigridlayout(fig, [3, 4]);
gl.RowHeight = {60, '1x', '1x'};
gl.ColumnWidth = {290, '1x', '1x', '1x'};
gl.Padding = [10 10 10 10];
gl.RowSpacing = 8;
gl.ColumnSpacing = 8;

% --- Header Bar ---
hdr = uipanel(gl, 'BackgroundColor', [0.08 0.16 0.28], 'BorderType', 'none');
hdr.Layout.Row = 1;
hdr.Layout.Column = [1 4];
hgl = uigridlayout(hdr, [1, 2]);
hgl.ColumnWidth = {'1x', 260};
uilabel(hgl, 'Text', 'HYBRID ALTIGUARD  |  RF Protection & Digital Signal Integrity Monitor', ...
    'FontSize', 16, 'FontWeight', 'bold', 'FontColor', 'w');
lbl_status_badge = uilabel(hgl, 'Text', 'STATUS: READY', 'FontSize', 14, ...
    'FontWeight', 'bold', 'FontColor', 'w', 'HorizontalAlignment', 'center', ...
    'BackgroundColor', [0.2 0.45 0.7]);

% --- Left Control & Metrics Panel ---
ctrl = uipanel(gl, 'Title', 'Simulation Controls & Live Metrics', 'FontWeight', 'bold', 'BackgroundColor', 'w');
ctrl.Layout.Row = [2 3];
ctrl.Layout.Column = 1;
cgl = uigridlayout(ctrl, [14, 2]);
cgl.RowHeight = repmat({26}, 1, 14);
cgl.RowHeight{14} = '1x';
cgl.ColumnWidth = {130, '1x'};

uilabel(cgl, 'Text', 'Scenario:', 'FontWeight', 'bold');
dd_scen = uidropdown(cgl, 'Items', scenarios, 'Value', scenarios{5});

uilabel(cgl, 'Text', 'ISR (dB):');
ef_isr = uieditfield(cgl, 'numeric', 'Value', 28);

uilabel(cgl, 'Text', 'SNR (dB):');
ef_snr = uieditfield(cgl, 'numeric', 'Value', 20);

uilabel(cgl, 'Text', 'RF Order:');
ef_ord = uieditfield(cgl, 'numeric', 'Value', 6, 'Limits', [1 10], 'RoundFractionalValues', 'on');

uilabel(cgl, 'Text', 'RF Cutoff (f/fs):');
ef_fc = uieditfield(cgl, 'numeric', 'Value', 0.12, 'Limits', [0.02 0.45]);

uilabel(cgl, 'Text', 'ADC Bits:');
ef_bits = uieditfield(cgl, 'numeric', 'Value', 12, 'Limits', [4 16], 'RoundFractionalValues', 'on');

cb_aux = uicheckbox(cgl, 'Text', 'Enable Aux Ref (NLMS)', 'Value', false);
cb_aux.Layout.Column = [1 2];

btn_run = uibutton(cgl, 'Text', 'Run Simulation', 'BackgroundColor', [0.08 0.45 0.80], ...
    'FontColor', 'w', 'FontWeight', 'bold');
btn_run.Layout.Column = [1 2];

% Live Metric Readouts
uilabel(cgl, 'Text', 'Interference Det:', 'FontWeight', 'bold');
m_det = uilabel(cgl, 'Text', '-');

uilabel(cgl, 'Text', 'Blind / GT SINR:', 'FontWeight', 'bold');
m_sinr = uilabel(cgl, 'Text', '-');

uilabel(cgl, 'Text', 'RMSE / Corr:', 'FontWeight', 'bold');
m_rmse = uilabel(cgl, 'Text', '-');

uilabel(cgl, 'Text', 'Clipping (%):', 'FontWeight', 'bold');
m_clip = uilabel(cgl, 'Text', '-');

uilabel(cgl, 'Text', 'DSP Method:', 'FontWeight', 'bold');
m_dsp = uilabel(cgl, 'Text', '-');

txt_reason = uitextarea(cgl, 'Editable', 'off', 'Value', {'Select a scenario and click Run Simulation.'});
txt_reason.Layout.Column = [1 2];

% --- 6 Engineering Plots ---
ax_in   = uiaxes(gl); ax_in.Layout.Row = 2; ax_in.Layout.Column = 2;
ax_rf   = uiaxes(gl); ax_rf.Layout.Row = 2; ax_rf.Layout.Column = 3;
ax_dsp  = uiaxes(gl); ax_dsp.Layout.Row = 2; ax_dsp.Layout.Column = 4;
ax_spec = uiaxes(gl); ax_spec.Layout.Row = 3; ax_spec.Layout.Column = [2 3];
ax_flt  = uiaxes(gl); ax_flt.Layout.Row = 3; ax_flt.Layout.Column = 4;

% Sync default fields when scenario dropdown changes
dd_scen.ValueChangedFcn = @(src, ~) sync_fields();
btn_run.ButtonPushedFcn = @(src, ~) run_and_update();

sync_fields();
run_and_update();

    function idx = get_scen_idx()
        val_str = dd_scen.Value;
        tok = strtok(val_str, ':');
        idx = str2double(tok);
    end

    function sync_fields()
        cfg0 = simulation_config(num2str(get_scen_idx()));
        if isfinite(cfg0.interference.isr_db)
            ef_isr.Value = cfg0.interference.isr_db;
        else
            ef_isr.Value = -99;
        end
        ef_snr.Value = cfg0.noise.snr_db;
        ef_ord.Value = cfg0.rf.filter_order;
        ef_fc.Value  = cfg0.rf.cutoff_norm;
        ef_bits.Value = cfg0.adc.bits;
        cb_aux.Value = cfg0.dsp.has_aux_reference;
    end

    function run_and_update()
        cfg = simulation_config(num2str(get_scen_idx()));
        if cfg.interference.enabled
            cfg.interference.isr_db = ef_isr.Value;
        end
        cfg.noise.snr_db = ef_snr.Value;
        cfg.rf.filter_order = ef_ord.Value;
        cfg.rf.cutoff_norm = ef_fc.Value;
        cfg.adc.bits = ef_bits.Value;
        cfg.dsp.has_aux_reference = cb_aux.Value;

        rC = run_single_pipeline(cfg, 'hybrid');
        idx = 1:300; t_us = cfg.t(idx) * 1e6;

        % Plot 1: Combined Input
        plot(ax_in, t_us, real(rC.x_raw(idx)), 'r'); grid(ax_in, 'on');
        title(ax_in, 'Input Signal Re\{x[n]\}'); xlabel(ax_in, '\mus'); ylabel(ax_in, 'V');

        % Plot 2: Protected Analogue
        plot(ax_rf, t_us, real(rC.y_rx(idx)), 'Color', [0 0.55 0.2]); grid(ax_rf, 'on');
        title(ax_rf, 'Protected Analogue Re\{y_{RF}[n]\}'); xlabel(ax_rf, '\mus'); ylabel(ax_rf, 'V');

        % Plot 3: Final Digital
        plot(ax_dsp, t_us, real(rC.x_dsp(idx)), 'b'); grid(ax_dsp, 'on');
        title(ax_dsp, 'Final Digital Re\{x_{DSP}[n]\}'); xlabel(ax_dsp, '\mus'); ylabel(ax_dsp, 'V');

        % Plot 4: Input vs Output Spectrum
        sp_in = calculate_fft(rC.x_raw, cfg);
        sp_rf = calculate_fft(rC.y_rx, cfg);
        sp_out = calculate_fft(rC.x_dsp, cfg);
        cla(ax_spec); hold(ax_spec, 'on');
        plot(ax_spec, sp_in.f_norm, sp_in.psd_db, 'r', 'LineWidth', 1.0);
        plot(ax_spec, sp_rf.f_norm, sp_rf.psd_db, 'Color', [0 0.6 0.2], 'LineWidth', 1.1);
        plot(ax_spec, sp_out.f_norm, sp_out.psd_db, 'b', 'LineWidth', 1.2);
        hold(ax_spec, 'off'); grid(ax_spec, 'on');
        title(ax_spec, 'Frequency Spectrum (Input vs RF vs Final Digital)');
        xlabel(ax_spec, 'Normalized Frequency (f / f_s)'); ylabel(ax_spec, 'PSD (dB/bin)');
        legend(ax_spec, 'Input', 'After RF', 'Final DSP', 'Location', 'southwest');

        % Plot 5: RF Filter Response
        flt = rC.rf_info.filter;
        plot(ax_flt, flt.f_norm, flt.mag_db - rC.rf_info.insertion_loss_db, 'b', 'LineWidth', 1.3);
        ylim(ax_flt, [-80 5]); grid(ax_flt, 'on');
        title(ax_flt, 'RF Filter Response (incl. IL)');
        xlabel(ax_flt, 'f / f_s'); ylabel(ax_flt, 'dB');

        % Update Live Metrics
        if rC.det_pre.interference_detected
            m_det.Text = 'DETECTED';
        else
            m_det.Text = 'None';
        end
        m_sinr.Text = sprintf('%.1f dB / %.1f dB', rC.dec.blind_sinr_post_db, rC.val.stage_dsp.sinr_gt_db);
        m_rmse.Text = sprintf('%.4f / %.3f', rC.val.stage_dsp.rmse_norm, rC.val.stage_dsp.correlation);
        m_clip.Text = sprintf('%.2f %%', rC.dec.clip_pct);
        m_dsp.Text  = rC.dsp_info.method_used;
        txt_reason.Value = {['Decision: ' rC.dec.state], rC.dec.reason, ...
            sprintf('RF Wanted Loss: %.2f dB | Interf Rej: %.2f dB', ...
            rC.rf_info.wanted_atten_db, rC.rf_info.interf_atten_db)};

        % Decision Badge Color
        lbl_status_badge.Text = ['DECISION: ' rC.dec.state];
        switch rC.dec.state
            case 'CLEAN'
                lbl_status_badge.BackgroundColor = [0.12 0.58 0.28];
            case 'PROTECTED'
                lbl_status_badge.BackgroundColor = [0.10 0.45 0.78];
            case 'RECOVERED'
                lbl_status_badge.BackgroundColor = [0.85 0.52 0.08];
            otherwise
                lbl_status_badge.BackgroundColor = [0.78 0.16 0.16];
        end
    end
end
