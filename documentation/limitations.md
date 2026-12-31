# HYBRID ALTIGUARD — Engineering Limitations & Scope

1. **Educational Prototype Only:** Uses illustrative complex-baseband normalized frequencies and synthetic FMCW waveforms—not certified avionics hardware or DO-160/MOPS compliance testing.
2. **Irreversible Saturation:** Once analogue front-end or ADC clipping destroys waveform dynamic range, DSP cannot reconstruct lost information; the Decision Engine flags `UNRELIABLE`.
3. **Co-Channel Overlap:** Without an independent correlated auxiliary reference channel, linear DSP filtering cannot separate wideband interference occupying the same spectrum as the wanted chirp without damaging the wanted signal.
4. **Filter Trade-Offs:** Over-tight RF cutoff increases adjacent-band rejection at the cost of wanted-signal attenuation and group-delay dispersion (demonstrated in Scenario 11).
