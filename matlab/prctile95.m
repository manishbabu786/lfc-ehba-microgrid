function q = prctile95(x)
%PRCTILE95 95th percentile without the Statistics Toolbox (linear interpolation).
x = sort(x(:)); n = numel(x); h = (n - 1)*0.95 + 1;
q = x(floor(h)) + (h - floor(h))*(x(min(ceil(h), n)) - x(floor(h)));
end
