# HYBRID ALTIGUARD — System Architecture

## 1. Overview
HYBRID ALTIGUARD is an educational complex-baseband MATLAB simulation comparing three receiver architectures under identical seeded RF interference conditions:
- **System A (Baseline):** Direct receiver dynamic-range/overload model + ADC (no RF protection, no DSP mitigation).
- **System B (RF-Only):** Option 1 analogue RF bandpass filter + insertion loss + receiver overload + ADC.
- **System C (Hybrid AltiGuard):** Option 1 RF protection + ADC + Option 2 blind spectral analysis, interference detection, conditional DSP mitigation, and blind signal-integrity decision engine.

## 2. Operational vs. Simulation Boundary
- **Blind Operational Path:** `detect_interference.m` and `decision_engine.m` rely strictly on observable receiver metrics (clipping %, OOB-to-IB power ratio, in-band peak-to-median ratio, RF pre/post power delta, and blind SINR estimate).
- **Offline Simulation Validation:** `validate_signal.m` and `calculate_metrics.m` use clean ground truth `s[n]` (aligned for deterministic filter group delay) strictly to audit accuracy, waveform RMSE, correlation, and FMCW dechirp PSLR.
