function y = add_awgn(x, snrDb)
%ADD_AWGN  Add white Gaussian noise at a target SNR (dB).
x  = x(:);
ps = mean(x.^2);
y  = x + sqrt(ps / 10^(snrDb / 10)) * randn(size(x));
end
