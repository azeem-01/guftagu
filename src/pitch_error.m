function e = pitch_error(f0est, f0true)
%return median f0 error...use 100 when no pitch is found
v = f0est(~isnan(f0est));
if isempty(v)
    e = 100;
else
    e = min(100, abs(median(v) - f0true) / f0true * 100);
end
end
