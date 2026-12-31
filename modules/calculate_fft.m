function spec = calculate_fft(x, cfg)
%CALCULATE_FFT Windowed two-sided FFT & Power Spectral Density (Base MATLAB).
%   SPEC = CALCULATE_FFT(X, CFG) computes Hann-windowed normalized PSD in dB.
%   Note: FFT is strictly an analysis tool and does not remove interference.

N = length(x);
nfft = max(cfg.fft.nfft, N);

% Base MATLAB Hann window (no Signal Processing Toolbox required)
if N > 1
    win = 0.5 * (1 - cos(2 * pi * (0:N-1).' / (N - 1)));
else
    win = 1;
end

xw = x(:) .* win;
X = fftshift(fft(xw, nfft));

% Normalized power spectral density (power per bin)
win_norm = sum(win.^2);
psd_lin = (abs(X).^2) / (nfft * win_norm + eps);
psd_db = 10 * log10(psd_lin + 1e-15);

f_norm = ((-nfft/2):(nfft/2 - 1)).' / nfft;
f_hz = f_norm * cfg.fs;

spec.f_norm = f_norm;
spec.f_hz = f_hz;
spec.X = X;
spec.psd_lin = psd_lin;
spec.psd_db = psd_db;
spec.nfft = nfft;
end
