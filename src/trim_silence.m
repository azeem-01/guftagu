function x = trim_silence(x, topDb)
%TRIM_SILENCE  Remove leading/trailing frames quieter than max-topDb.
frame = 2048;
hop   = 512;
x = x(:);
n = numel(x);
if n < frame
    return
end
idx    = (1:frame)' + (0:floor((n - frame) / hop)) * hop;
rmsDb  = 10 * log10(mean(x(idx).^2, 1) + 1e-12);
keep   = find(rmsDb > max(rmsDb) - abs(topDb));
if isempty(keep)
    return
end
first = (keep(1) - 1) * hop + 1;
last  = min(n, (keep(end) - 1) * hop + frame);
x = x(first:last);
end
