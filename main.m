%% HYBRID ALTIGUARD - Master Execution Script
% Intelligent RF Interference Protection and Signal Integrity Monitoring
% for Aircraft Radar Altimeters (Educational Baseband Simulation Prototype)
%
% HOW TO RUN IN MATLAB ONLINE:
%   1. Upload HYBRID_ALTIGUARD.zip to MATLAB Drive and unzip it.
%   2. Open the HYBRID_ALTIGUARD folder as your Current Folder.
%   3. Type 'main' in the Command Window and press Enter.
%   4. Optional: Type 'monitoring_dashboard' to launch the interactive UI.

clear; clc; close all;

% Portable path setup (works on MATLAB Online, Windows, macOS, Linux)
proj_root = fileparts(mfilename('fullpath'));
if isempty(proj_root)
    proj_root = pwd;
end
addpath(fullfile(proj_root, 'config'));
addpath(fullfile(proj_root, 'modules'));
addpath(fullfile(proj_root, 'experiments'));
addpath(fullfile(proj_root, 'visualisation'));
addpath(fullfile(proj_root, 'dashboard'));

results_root = fullfile(proj_root, 'results');
fig_dir = fullfile(results_root, 'figures');
met_dir = fullfile(results_root, 'metrics');
rep_dir = fullfile(results_root, 'reports');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
if ~exist(met_dir, 'dir'), mkdir(met_dir); end
if ~exist(rep_dir, 'dir'), mkdir(rep_dir); end

fprintf('=====================================================================\n');
fprintf('  HYBRID ALTIGUARD - Complete Simulation & Validation Suite\n');
fprintf('=====================================================================\n');
cfg_check = simulation_config('default');
fprintf('Sample Rate: %.2f MHz | Samples: %d | Signal Toolbox Used: %d (Base MATLAB Default)\n\n', ...
    cfg_check.fs/1e6, cfg_check.N, cfg_check.use_signal_toolbox);

%% 1. Run Individual Module Validation Experiments
fprintf('--- Running Modular Verification Experiments ---\n');
exp_clean = clean_signal_test(fig_dir);
exp_noise = noise_test(fig_dir);
exp_det   = interference_test(fig_dir);
exp_rf    = rf_protection_test(fig_dir);
exp_adc   = adc_test(fig_dir);
exp_dsp   = dsp_test(fig_dir);
exp_clip  = clipping_test(fig_dir);

%% 2. Run 12-Scenario 3-System Benchmark (System A vs B vs C)
fprintf('\n--- Running 12-Scenario Hybrid Benchmark (A vs B vs C) ---\n');
[summary_tbl, all_results] = hybrid_comparison(results_root);

%% 3. Display Compact Console Table
disp(' ');
disp(summary_tbl(:, {'Scenario', 'Input_SINR_dB', 'SINR_A_dB', 'SINR_B_dB', ...
    'SINR_C_dB', 'Clip_A_Pct', 'Clip_C_Pct', 'DSP_Method_C', 'Decision_C'}));

%% 4. Append Detector & ADC Metrics to Master Report
rep_file = fullfile(rep_dir, 'simulation_summary.txt');
fid = fopen(rep_file, 'a');
fprintf(fid, '\n=====================================================================\n');
fprintf(fid, 'MODULE 4 DETECTOR MONTE CARLO SUMMARY\n');
fprintf(fid, '=====================================================================\n');
fprintf(fid, 'False Alarm Rate (Pfa): %.4f\n', exp_det.pfa);
for k = 1:length(exp_det.isr_db)
    fprintf(fid, '  ISR = %+4.0f dB -> Pd = %.3f\n', exp_det.isr_db(k), exp_det.pd(k));
end
fprintf(fid, '\n=====================================================================\n');
fprintf(fid, 'MODULE 3 ADC BIT-DEPTH SWEEP\n');
fprintf(fid, '=====================================================================\n');
for k = 1:height(exp_adc)
    fprintf(fid, '  %2d bits -> Measured SQNR = %5.2f dB | Post-ADC SINR = %5.2f dB\n', ...
        exp_adc.ADC_Bits(k), exp_adc.Measured_SQNR_dB(k), exp_adc.Post_ADC_SINR_dB(k));
end
fclose(fid);

fprintf('\n=====================================================================\n');
fprintf('ALL SIMULATIONS COMPLETE!\n');
fprintf('  - Summary Report : results/reports/simulation_summary.txt\n');
fprintf('  - CSV Metrics    : results/metrics/hybrid_comparison_table.csv\n');
fprintf('  - Figures (PNG)  : results/figures/\n');
fprintf('  - Dashboard      : Type "monitoring_dashboard" to launch UI\n');
fprintf('=====================================================================\n');
