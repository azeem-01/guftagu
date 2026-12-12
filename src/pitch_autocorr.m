function [f0, strength] = pitch_autocorr(F, fs, fmin, fmax, thr, minRms)
%PITCH_AUTOCORR  Frame-wise pitch from the autocorrelation peak.
%   F is frameLen x nFrames. f0 is NaN for unvoiced frames; strength is the
%   normalised autocorrelation peak (1 = perfectly periodic).
%
%   R[k] = sum_n x[n] x[n+k],  f0 = fs / k*  where k* is the peak lag.
%   Lags before the first zero crossing belong to the main lobe around
%   lag 0 and are skipped, so the peak search starts at the first period.

[N, ~] = size(F);
F    = F - mean(F, 1);
rmsv = sqrt(mean(F.^2, 1));

nfft = 2^nextpow2(2 * N);
X    = fft(F, nfft, 1);
r    = real(ifft(abs(X).^2, nfft, 1));       % r(k+1,:) is lag k
rn   = r ./ (r(1, :) + eps);                 % r(0) = 1

kmin = floor(fs / fmax);
kmax = min(ceil(fs / fmin), N - 1);
lags = (kmin:kmax)';

neg = double(rn(2:kmax+1, :) < 0);           % rows are lags 1..kmax
[hasNeg, firstNeg] = max(neg, [], 1);
firstNeg(hasNeg == 0) = kmax + 1;

seg = rn(kmin+1:kmax+1, :);
seg(lags < firstNeg) = -Inf;                 % skip the main lobe

[strength, i] = max(seg, [], 1);
f0 = fs ./ (kmin + i - 1);

f0(strength < thr | rmsv < minRms) = NaN;
strength(~isfinite(strength)) = 0;
end
