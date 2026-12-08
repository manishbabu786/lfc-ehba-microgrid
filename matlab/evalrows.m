function y = evalrows(fun, X)
%EVALROWS Evaluate a scalar objective on each row of X.
y = zeros(size(X,1),1);
for k = 1:size(X,1), y(k) = fun(X(k,:)); end
end
