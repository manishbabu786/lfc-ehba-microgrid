%VALIDATE_AGAINST_PYTHON Re-simulate all tuned controllers in Scenarios 1-3 and
% compare J, ISE, ITAE with the Python results reported in the manuscript.
ref = jsondecode(fileread('python_reference.json'));
D = ctrl_defs(); p = mg_params();
gf = {'PID','TID','FOPID','FO_T2F_PID','Proposed'};
fprintf('%-4s %-11s %10s %10s %9s %9s %9s\n','Scn','Controller','J(MATLAB)','J(Python)','rel.err','ITAE(M)','ITAE(P)');
maxerr = 0;
for k = 1:3
    prof = load_profile(k);
    for i = 1:5
        g = ref.gains.(gf{i})(:)';
        tic; [~, ise, itae, jdu] = mg_simulate(D.code(i), g, p, prof.PL, prof.PW, prof.PS, false); tt = toc;
        J = itae + 1e-2*jdu;
        r = ref.ref.(sprintf('S%d_%s', k, gf{i}));
        err = abs(J - r(1)) / r(1); maxerr = max(maxerr, err);
        fprintf('S%-3d %-11s %10.4f %10.4f %9.2e %9.4f %9.4f  (%.2fs)\n', k, D.names{i}, J, r(1), err, itae, r(3), tt);
    end
end
fprintf('Max relative difference in J: %.2e\n', maxerr);
