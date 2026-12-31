# HYBRID ALTIGUARD — Mathematical Signal Model

## 1. Complex-Baseband Signal Environment
$$x[n] = s[n] + i[n] + w[n]$$
- **Wanted FMCW Signal:** $s[n] = A_s \exp(j 2\pi ((-B_w/2)t[n] + \frac{\mu}{2}t[n]^2) + j\phi_0)$, $\mu = B_w / T$.
- **Interference:** Configurable CW tone, raised-cosine bandlimited modulated block (5G C-band analogue), or swept chirp scaled to exact ISR (dB).
- **AWGN:** $w[n] \sim \mathcal{CN}(0, \sigma_w^2)$ scaled to configured SNR (dB).

## 2. RF Front-End & Receiver Overload
- Exact s-plane Butterworth or Chebyshev-I poles mapped via bilinear transform $z_k = (2 + p_k)/(2 - p_k)$ with pre-warping $\Omega_c = 2\tan(\pi f_c / f_s)$, scaled by insertion loss $\alpha_{\text{IL}} = 10^{-\text{IL}_{\text{dB}}/20}$.
- Rapp soft-compression envelope model $y = x / (1 + (|x|/V_{\text{sat}})^{2p})^{1/(2p)}$ with hard rail ceiling at $V_{\text{sat}}$.

## 3. ADC & Conditional DSP
- Uniform $B$-bit mid-tread I/Q quantiser over $[-V_{\text{FS}}, +V_{\text{FS}}]$ with step $\Delta = 2V_{\text{FS}}/(2^B - 1)$.
- Conditional DSP selects windowed-sinc FIR, complex single-frequency IIR notch, spectral excision, or auxiliary-reference NLMS—and explicitly bypasses when saturated or co-channel overlapped without reference.
