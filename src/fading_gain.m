function h = fading_gain(n, blockLen, m)
%FADING_GAIN  Block-fading amplitude gain with E[h^2] = 1.
%   Nakagami-m: h = sqrt(G), G ~ Gamma(m, 1/m).
%   For 2m integer, Gamma(m, 1/m) = chi-square(2m)/(2m), i.e. the average of
%   2m squared standard normals, so no toolbox is needed.
%   m = 1 is Rayleigh; m = 0.5 is the one-sided Gaussian (worst fading).

k = round(2 * m);
if abs(2 * m - k) > 1e-9 || k < 1
    error('2*m must be a positive integer (got m = %g).', m);
end
nBlocks = ceil(n / blockLen);
G  = sum(randn(k, nBlocks).^2, 1) / k;       % 1 x nBlocks
hb = sqrt(G(:));
h  = repelem(hb, blockLen);
h  = h(1:n);
end
