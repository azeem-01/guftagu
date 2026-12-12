function y = add_awgn(x, snrDb)
%add gaussian noise using the target signal to noise ratio
x  = x(:);
ps = mean(x.^2);
y  = x + sqrt(ps / 10^(snrDb / 10)) * randn(size(x));
end
