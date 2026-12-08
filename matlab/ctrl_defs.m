function D = ctrl_defs()
%CTRL_DEFS Controller structures, codes and search bounds.
G = 50;
D = struct();
D.names = {'PID','TID','FOPID','FO-T2F-PID','Proposed'};
D.code  = [0 1 2 3 4];
D.lb = {[0 0 0], [0 1.5 0 0], [0 0 0.1 0 0.1], [0 0 0 0 0 0.1 0.1 0.1], [0 1.5 0 0.1 0 0 0.1]};
D.ub = {[G G 10], [G 40 G 10], [G G 0.99 10 0.99], [G G G G 10 0.99 0.99 0.99], [G 40 10 0.99 G G 0.99]};
D.par = {{'KP','KI','KD'}, {'KT','n','KI','KD'}, {'KP','KI','lam','KD','mu'}, ...
         {'K1','K2','KP','KI','KD','mu1','mu2','lam'}, {'KT','n','KD','mu','KP2','KI2','lam'}};
end
