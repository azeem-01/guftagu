function x = harmonic_tone(f0, fs, seconds)
%HARMONIC_TONE  Synthetic voiced-like signal: harmonics of f0 up to 4 kHz, 1/h roll-off.
if nargin < 3
    seconds = 1;
end
t = (0:round(seconds * fs) - 1)' / fs;
x = zeros(size(t));
for h = 1:floor(4000 / f0)
    x = x + sin(2 * pi * h * f0 * t) / h;
end
x = 0.95 * x / max(abs(x));
end
