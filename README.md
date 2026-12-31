# HYBRID ALTIGUARD

Intelligent RF Interference Protection and Signal Integrity Monitoring for Aircraft Radar Altimeters (educational complex-baseband MATLAB simulation prototype).

- **Toolbox Requirement:** None (100% Base MATLAB compatible)
- **Architectures Compared:**
  - **System A (Baseline):** Direct receiver dynamic-range/overload model + ADC
  - **System B (RF-Only):** Analogue RF bandpass filter + insertion loss + receiver overload + ADC
  - **System C (Hybrid AltiGuard):** RF protection + ADC + blind spectral analysis, interference detection, conditional DSP mitigation, and blind signal-integrity decision engine

## Quick Start (MATLAB / MATLAB Online)

1. Open the `HYBRID_ALTIGUARD` folder as your Current Folder in MATLAB (or upload the repository to MATLAB Drive).
2. Run in the Command Window:
   ```matlab
   main
   ```
3. Wait ~5–10 seconds for all 8 validation experiments and the 12-scenario A/B/C benchmark to complete.
4. Inspect generated outputs:
   - `results/reports/simulation_summary.txt`
   - `results/metrics/hybrid_comparison_table.csv`
   - `results/figures/*.png`
5. Optional interactive dashboard:
   ```matlab
   monitoring_dashboard
   ```

See [README_RUN_FIRST.txt](README_RUN_FIRST.txt) for the original quick-start notes.

## Repository Structure

- `main.m` — Master execution script
- `config/` — Simulation configuration (`simulation_config.m`)
- `modules/` — Signal generation, RF protection, ADC, interference detection, DSP recovery, decision engine, and metrics
- `experiments/` — 8 modular validation tests and the `hybrid_comparison.m` benchmark
- `visualisation/` — Time-domain, frequency-domain, filter-response, and performance plots
- `dashboard/` — Interactive monitoring dashboard (`monitoring_dashboard.m`)
- `documentation/` — Architecture, mathematical model, limitations, and evaluation template
- `results/` — Output directories for generated `figures/`, `metrics/`, and `reports/`

## Documentation

- [System Architecture](documentation/system_architecture.md)
- [Mathematical Signal Model](documentation/mathematical_model.md)
- [Engineering Limitations & Scope](documentation/limitations.md)
- [Experimental Evaluation Template](documentation/test_report.md)
