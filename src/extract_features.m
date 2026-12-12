function [f, names] = extract_features(x, cfg)
%EXTRACT_FEATURES  35-value feature vector for one clip.
%   The clip is band-pass filtered first (the receiver filter), then framed
%   (25 ms, 10 ms hop, Hann). Each frame feature is summarised by mean/std.
%
%   MFCC 1-13 (26) | ZCR (2) | RMS (2) | centroid (2) | f0 mean/std/voiced (3)

fs   = cfg.audio.fs;
x    = bandpass_filter(x, cfg);

fl   = round(cfg.frame.lenMs * 1e-3 * fs);
hop  = round(cfg.frame.hopMs * 1e-3 * fs);
nfft = cfg.frame.nfft;
F    = frame_signal(x, fl, hop);

zcr  = 0.5 * mean(abs(diff(sign(F), 1, 1)), 1);
rmsv = sqrt(mean(F.^2, 1));

w     = 0.5 - 0.5 * cos(2 * pi * (0:fl-1)' / fl);          % periodic Hann
P     = abs(fft(F .* w, nfft, 1)).^2;
P     = P(1:nfft/2+1, :);
freqs = (0:nfft/2)' * fs / nfft;
cent  = sum(freqs .* P, 1) ./ (sum(P, 1) + eps);

fb   = mel_filterbank(cfg.mfcc.numBands, nfft, fs);
logE = log(fb * P + eps);
mf   = dct_matrix(cfg.mfcc.numCoeffs, cfg.mfcc.numBands) * logE;

f0     = pitch_track(x, cfg);
voiced = ~isnan(f0);
vf     = mean(voiced);
if any(voiced),     f0m = mean(f0(voiced)); else, f0m = 0; end
if nnz(voiced) > 1, f0s = std(f0(voiced));  else, f0s = 0; end

f = [mean(mf, 2)' std(mf, 0, 2)' ...
     mean(zcr) std(zcr) mean(rmsv) std(rmsv) mean(cent) std(cent) ...
     f0m f0s vf];

if nargout > 1
    K = cfg.mfcc.numCoeffs;
    names = [arrayfun(@(k) sprintf('mfcc%d_mean', k), 1:K, 'UniformOutput', false), ...
             arrayfun(@(k) sprintf('mfcc%d_std',  k), 1:K, 'UniformOutput', false), ...
             {'zcr_mean','zcr_std','rms_mean','rms_std','centroid_mean','centroid_std', ...
              'f0_mean','f0_std','voiced_frac'}];
end
end

function D = dct_matrix(K, B)
%DCT_MATRIX  Orthonormal DCT-II rows 1..K (c0 dropped) for B mel bands.
n = 1:B;
k = (1:K)';
D = sqrt(2 / B) * cos(pi * k .* (n - 0.5) / B);
end
