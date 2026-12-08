function [y, B] = opt_eval(f, X, B)
%OPT_EVAL Evaluate rows of X under a function-evaluation budget B and track the best.
room = B.nfe - B.used;
y = inf(size(X,1),1);
if room <= 0, return; end
m = min(room, size(X,1));
y(1:m) = f(X(1:m,:)); B.used = B.used + m;
[v, i] = min(y);
if v < B.best, B.best = v; B.bestx = X(i,:); end
B.curve(end+1,:) = [B.used, B.best];
end
