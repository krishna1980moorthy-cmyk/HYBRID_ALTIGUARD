function flt = design_rf_filter_base(order, cutoff_norm, filter_type, ripple_db, n_freq)
%DESIGN_RF_FILTER_BASE Pure Base-MATLAB IIR lowpass-equivalent RF filter designer.
%   FLT = DESIGN_RF_FILTER_BASE(ORDER, CUTOFF_NORM, FILTER_TYPE, RIPPLE_DB, N_FREQ)
%   designs a guaranteed-stable digital IIR filter via exact analog s-plane
%   poles + bilinear transformation with frequency pre-warping.
%
%   Requires ZERO external toolboxes (100% MATLAB Online compatible).
%   CUTOFF_NORM is normalized to sample rate fs (0 < cutoff_norm < 0.5).

if nargin < 3 || isempty(filter_type), filter_type = 'butterworth'; end
if nargin < 4 || isempty(ripple_db), ripple_db = 0.5; end
if nargin < 5 || isempty(n_freq), n_freq = 2048; end

assert(order >= 1 && order <= 10 && floor(order) == order, 'Order must be integer 1..10.');
assert(cutoff_norm > 0 && cutoff_norm < 0.49, 'cutoff_norm must lie in (0, 0.49).');

% Frequency pre-warping for bilinear transform s = 2*(z-1)/(z+1)
Wc = 2 * tan(pi * cutoff_norm);

k = (1:order).';
switch lower(filter_type)
    case 'butterworth'
        % Stable left-half-plane Butterworth poles
        theta = pi * (2*k + order - 1) / (2 * order);
        p_analog = Wc * exp(1j * theta);
        dc_gain = 1.0;

    case 'cheby1'
        % Stable left-half-plane Chebyshev Type I poles
        eps_r = sqrt(10^(ripple_db / 10) - 1);
        mu = asinh(1 / eps_r) / order;
        theta = pi * (2*k - 1) / (2 * order);
        p_analog = Wc * (-sinh(mu) * sin(theta) + 1j * cosh(mu) * cos(theta));
        if mod(order, 2) == 0
            dc_gain = 10^(-ripple_db / 20);
        else
            dc_gain = 1.0;
        end

    otherwise
        error('HYBRID_ALTIGUARD:InvalidFilterType', ...
            'Filter type must be butterworth or cheby1.');
end

% Bilinear pole mapping: z_k = (2 + p_k) / (2 - p_k)
z_poles = (2 + p_analog) ./ (2 - p_analog);
z_zeros = -ones(order, 1);

a = real(poly(z_poles));
b_raw = real(poly(z_zeros));

% Normalize DC gain at z = 1
b = b_raw * (dc_gain * sum(a) / sum(b_raw));

% Evaluate two-sided complex frequency response over f in [-0.5, 0.5)
f_norm = linspace(-0.5, 0.5, n_freq).';
omega = 2 * pi * f_norm;
ejw = exp(-1j * omega);

num = zeros(n_freq, 1);
for m = 0:length(b)-1
    num = num + b(m+1) * (ejw .^ m);
end
den = zeros(n_freq, 1);
for m = 0:length(a)-1
    den = den + a(m+1) * (ejw .^ m);
end
H = num ./ den;
mag_db = 20 * log10(abs(H) + 1e-12);
phase_rad = unwrap(angle(H));

% Numerical group delay in samples: tau_g = -d(phi)/d(omega)
domega = omega(2) - omega(1);
gd_samples = -gradient(phase_rad, domega);

% Average passband group delay
pb_mask = abs(f_norm) <= 0.7 * cutoff_norm;
pb_gd = mean(gd_samples(pb_mask));

flt.b = b;
flt.a = a;
flt.order = order;
flt.cutoff_norm = cutoff_norm;
flt.filter_type = lower(filter_type);
flt.f_norm = f_norm;
flt.H = H;
flt.mag_db = mag_db;
flt.phase_rad = phase_rad;
flt.group_delay_samples = gd_samples;
flt.passband_group_delay = pb_gd;
end
