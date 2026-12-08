function y = it2flc(e, de)
%IT2FLC Interval type-2 fuzzy PD-type inference (structure of Prusty et al.):
% 5 triangular sets per input (UMF half-width 0.65, LMF 0.35), 25-rule table,
% min firing, averaged upper/lower centre-of-sets type reduction.
persistent C R
if isempty(C)
    C = [-1 -0.5 0 0.5 1];
    R = [1 1 2 2 3; 1 2 2 3 4; 2 2 3 4 4; 2 3 4 4 5; 3 4 4 5 5];
end
e = min(max(e, -1), 1); de = min(max(de, -1), 1);
ue = tri(e, C, 0.65); le = tri(e, C, 0.35);
ud = tri(de, C, 0.65); ld = tri(de, C, 0.35);
FU = min(ue(:) * ones(1,5), ones(5,1) * ud(:)');   % 5x5 upper firing
FL = min(le(:) * ones(1,5), ones(5,1) * ld(:)');
Y = C(R);
su = sum(FU(:)); sl = sum(FL(:));
if su > 0, yu = sum(FU(:) .* Y(:)) / su; else, yu = 0; end
if sl > 0, yl = sum(FL(:) .* Y(:)) / sl; else, yl = yu; end
y = 0.5 * (yu + yl);
end

function m = tri(x, C, w)
m = max(1 - abs(x - C) / w, 0);
if x <= C(1), m(1) = 1; end
if x >= C(5), m(5) = 1; end
end
