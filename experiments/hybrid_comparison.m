function [summary_tbl, all_results] = hybrid_comparison(results_root)
%HYBRID_COMPARISON Module 8: Benchmarks System A, B, and C across all 12 scenarios.
%   Saves CSV table, MAT archive, performance figure, and text summary report.

if nargin < 1 || isempty(results_root)
    this_dir = fileparts(mfilename('fullpath'));
    results_root = fullfile(fileparts(this_dir), 'results');
end

fig_dir = fullfile(results_root, 'figures');
met_dir = fullfile(results_root, 'metrics');
rep_dir = fullfile(results_root, 'reports');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
if ~exist(met_dir, 'dir'), mkdir(met_dir); end
if ~exist(rep_dir, 'dir'), mkdir(rep_dir); end

n_sc = 12;
Scenario = cell(n_sc, 1);
Input_SINR_dB = zeros(n_sc, 1);
SINR_A_dB = zeros(n_sc, 1);
SINR_B_dB = zeros(n_sc, 1);
SINR_C_dB = zeros(n_sc, 1);
Gain_C_vs_A_dB = zeros(n_sc, 1);
Gain_C_vs_B_dB = zeros(n_sc, 1);
RMSE_A = zeros(n_sc, 1);
RMSE_B = zeros(n_sc, 1);
RMSE_C = zeros(n_sc, 1);
Corr_A = zeros(n_sc, 1);
Corr_B = zeros(n_sc, 1);
Corr_C = zeros(n_sc, 1);
PSLR_A_dB = zeros(n_sc, 1);
PSLR_C_dB = zeros(n_sc, 1);
Clip_A_Pct = zeros(n_sc, 1);
Clip_C_Pct = zeros(n_sc, 1);
RF_Wanted_Loss_dB = zeros(n_sc, 1);
RF_Interf_Rej_dB = zeros(n_sc, 1);
DSP_Method_C = cell(n_sc, 1);
Decision_C = cell(n_sc, 1);
Decision_Reason_C = cell(n_sc, 1);

all_results = struct([]);

for k = 1:n_sc
    cfg = simulation_config(num2str(k));
    rA = run_single_pipeline(cfg, 'baseline');
    rB = run_single_pipeline(cfg, 'rf_only');
    rC = run_single_pipeline(cfg, 'hybrid');

    Scenario{k} = cfg.scenario_name;
    Input_SINR_dB(k) = rA.env_info.input_sinr_db;

    SINR_A_dB(k) = rA.val.stage_dsp.sinr_gt_db;
    SINR_B_dB(k) = rB.val.stage_dsp.sinr_gt_db;
    SINR_C_dB(k) = rC.val.stage_dsp.sinr_gt_db;
    Gain_C_vs_A_dB(k) = SINR_C_dB(k) - SINR_A_dB(k);
    Gain_C_vs_B_dB(k) = SINR_C_dB(k) - SINR_B_dB(k);

    RMSE_A(k) = rA.val.stage_dsp.rmse_norm;
    RMSE_B(k) = rB.val.stage_dsp.rmse_norm;
    RMSE_C(k) = rC.val.stage_dsp.rmse_norm;

    Corr_A(k) = rA.val.stage_dsp.correlation;
    Corr_B(k) = rB.val.stage_dsp.correlation;
    Corr_C(k) = rC.val.stage_dsp.correlation;

    PSLR_A_dB(k) = rA.val.stage_dsp.dechirp_pslr_db;
    PSLR_C_dB(k) = rC.val.stage_dsp.dechirp_pslr_db;

    Clip_A_Pct(k) = max(rA.rx_info.clip_pct, rA.adc_info.clip_pct);
    Clip_C_Pct(k) = max(rC.rx_info.clip_pct, rC.adc_info.clip_pct);

    RF_Wanted_Loss_dB(k) = rC.rf_info.wanted_atten_db;
    RF_Interf_Rej_dB(k)  = rC.rf_info.interf_atten_db;

    DSP_Method_C{k} = rC.dsp_info.method_used;
    Decision_C{k} = rC.dec.state;
    Decision_Reason_C{k} = rC.dec.reason;

    all_results(k).scenario = cfg.scenario_name;
    all_results(k).A = rA;
    all_results(k).B = rB;
    all_results(k).C = rC;
end

summary_tbl = table(Scenario, Input_SINR_dB, SINR_A_dB, SINR_B_dB, SINR_C_dB, ...
    Gain_C_vs_A_dB, Gain_C_vs_B_dB, RMSE_A, RMSE_B, RMSE_C, ...
    Corr_A, Corr_B, Corr_C, PSLR_A_dB, PSLR_C_dB, Clip_A_Pct, Clip_C_Pct, ...
    RF_Wanted_Loss_dB, RF_Interf_Rej_dB, DSP_Method_C, Decision_C, Decision_Reason_C);

% Export CSV and MAT
csv_path = fullfile(met_dir, 'hybrid_comparison_table.csv');
mat_path = fullfile(met_dir, 'hybrid_comparison_results.mat');
writetable(summary_tbl, csv_path);
save(mat_path, 'summary_tbl', 'all_results');

% Plot comparative bar charts
fig_perf = plot_performance(summary_tbl, fullfile(fig_dir, 'exp08_hybrid_performance_comparison.png'));
close(fig_perf);

% Write clean text report for easy copy-paste / PPT generation
txt_path = fullfile(rep_dir, 'simulation_summary.txt');
fid = fopen(txt_path, 'w');
fprintf(fid, '=====================================================================\n');
fprintf(fid, 'HYBRID ALTIGUARD - 12-SCENARIO BENCHMARK SUMMARY (A vs B vs C)\n');
fprintf(fid, '=====================================================================\n\n');
fprintf(fid, '%-36s | %6s | %6s | %6s | %6s | %6s | %-11s | %-16s\n', ...
    'Scenario', 'InSINR', 'SINR_A', 'SINR_B', 'SINR_C', 'ClipA%', 'Decision_C', 'DSP_Method');
fprintf(fid, '%s\n', repmat('-', 1, 118));
for k = 1:n_sc
    fprintf(fid, '%-36s | %6.1f | %6.1f | %6.1f | %6.1f | %6.2f | %-11s | %-16s\n', ...
        Scenario{k}, Input_SINR_dB(k), SINR_A_dB(k), SINR_B_dB(k), SINR_C_dB(k), ...
        Clip_A_Pct(k), Decision_C{k}, DSP_Method_C{k});
end
fprintf(fid, '\nDetailed Decision Reasons (System C - Blind Decision Engine):\n');
for k = 1:n_sc
    fprintf(fid, '  %02d. %-36s -> [%s] %s\n', k, Scenario{k}, Decision_C{k}, Decision_Reason_C{k});
end
fclose(fid);

fprintf('[PASS] 12-Scenario Comparison Complete. Saved CSV, MAT, PNG, and TXT summary.\n');
end
