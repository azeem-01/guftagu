function [f0, strength] = pitch_cepstrum(F, fs, fmin, fmax, thr, minRms)
%PITCH_CEPSTRUM  Frame-wise pitch from the real cepstrum.
%   c[n] = IFFT( log |FFT(x w)| ). Harmonics spaced f0 apart ripple the log
%   spectrum; the ripple becomes a peak at quefrency fs/f0 samples.
%   strength is the peak's z-score against the other quefrencies searched.

[N, ~] = size(F);
F    = F - mean(F, 1);
rmsv = sqrt(mean(F.^2, 1));

w    = 0.54 - 0.46 * cos(2 * pi * (0:N-1)' / (N - 1));   % Hamming
nfft = 2^nextpow2(N);
X    = abs(fft(F .* w, nfft, 1));
c    = real(ifft(log(X + 1e-10), nfft, 1));

qmin = floor(fs / fmax);
qmax = min(ceil(fs / fmin), nfft/2 - 1);
seg  = c(qmin+1:qmax+1, :);

[pk, i]  = max(seg, [], 1);
strength = (pk - mean(seg, 1)) ./ (std(seg, 0, 1) + eps);
f0       = fs ./ (qmin + i - 1);

f0(strength < thr | rmsv < minRms) = NaN;
end
