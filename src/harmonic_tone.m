function x = harmonic_tone(f0, fs, seconds)
%sum harmonics of f0 with amplitude proportional to 1/h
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
