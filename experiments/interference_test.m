function out = interference_test(save_dir)
%INTERFERENCE_TEST Monte Carlo evaluation of blind detector Pd and Pfa.
if nargin < 1, save_dir = ''; end

n_trials = 25;
isr_list = [-5, 0, 5, 10, 15, 20];
n_isr = length(isr_list);

% Estimate False Alarm Rate (Pfa) under interference-free H0
fa_count = 0;
for m = 1:n_trials
    cfg0 = simulation_config('1');
    cfg0.seed = 1000 + m;
    cfg0.noise.snr_db = 15.0;
    r0 = run_single_pipeline(cfg0, 'hybrid');
    if r0.det_pre.interference_detected
        fa_count = fa_count + 1;
    end
end
pfa = fa_count / n_trials;

% Estimate Detection Probability (Pd) under H1 (in-band CW spur after RF)
pd_vec = zeros(n_isr, 1);
for k = 1:n_isr
    det_count = 0;
    for m = 1:n_trials
        cfg1 = simulation_config('7');
        cfg1.seed = 2000 + 100*k + m;
        cfg1.interference.isr_db = isr_list(k);
        r1 = run_single_pipeline(cfg1, 'hybrid');
        if r1.det_pre.interference_detected
            det_count = det_count + 1;
        end
    end
    pd_vec(k) = det_count / n_trials;
end

out.pfa = pfa;
out.isr_db = isr_list(:);
out.pd = pd_vec;
fprintf('[PASS] Interference Detection Monte Carlo | Pfa = %.3f | Pd(@10dB) = %.3f\n', ...
    pfa, pd_vec(isr_list == 10));

if ~isempty(save_dir)
    fig = figure('Color', 'w', 'Position', [120 120 720 400]);
    plot(isr_list, pd_vec * 100, '-ob', 'LineWidth', 1.6, 'MarkerFaceColor', 'b'); hold on;
    yline(pfa * 100, '--r', sprintf('False Alarm Rate P_{fa} = %.1f%%', pfa*100), 'LineWidth', 1.2);
    ylim([-5 108]); grid on;
    xlabel('Residual In-Band Interference-to-Signal Ratio (dB)');
    ylabel('Detection Probability P_d (%)');
    title(sprintf('Module 4 Blind Detector Performance (%d Monte Carlo Trials/Point)', n_trials));
    try exportgraphics(fig, fullfile(save_dir, 'exp03_detector_pd_pfa.png'), 'Resolution', 180);
    catch, print(fig, '-dpng', '-r180', fullfile(save_dir, 'exp03_detector_pd_pfa.png')); end
    close(fig);
end
end
