function fb = mel_filterbank(numBands, nfft, fs)
%MEL_FILTERBANK  Triangular mel filters, numBands x (nfft/2+1).
hz2mel = @(f) 2595 * log10(1 + f / 700);
mel2hz = @(m) 700 * (10 .^ (m / 2595) - 1);

edges = mel2hz(linspace(hz2mel(0), hz2mel(fs / 2), numBands + 2));
f     = (0:nfft/2) * fs / nfft;          % 1 x K bin frequencies

fb = zeros(numBands, numel(f));
for b = 1:numBands
    lo = edges(b);  mid = edges(b + 1);  hi = edges(b + 2);
    up   = (f - lo)  / (mid - lo);
    down = (hi - f)  / (hi - mid);
    fb(b, :) = max(0, min(up, down));
end
end
