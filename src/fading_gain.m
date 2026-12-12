function h = fading_gain(n, blockLen, m)
%nakagami gain has unit average power... h = sqrt(g)
%g is chi-square with 2m degrees divided by 2m
%m = 1 is rayleigh and m = 0.5 is the most severe tested fading

k = round(2 * m);
if abs(2 * m - k) > 1e-9 || k < 1
    error('2*m must be a positive integer (got m = %g).', m);
end
nBlocks = ceil(n / blockLen);
G  = sum(randn(k, nBlocks).^2, 1) / k;       %one value per fading block
hb = sqrt(G(:));
h  = repelem(hb, blockLen);
h  = h(1:n);
end
