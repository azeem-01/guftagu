function e = pitch_error(f0est, f0true)
%PITCH_ERROR  Percent error of the median voiced estimate; 100 if nothing is voiced.
v = f0est(~isnan(f0est));
if isempty(v)
    e = 100;
else
    e = min(100, abs(median(v) - f0true) / f0true * 100);
end
end
