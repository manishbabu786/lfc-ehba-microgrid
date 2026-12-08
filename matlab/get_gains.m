function G = get_gains()
%GET_GAINS Tuned gains: from tuned_gains.mat (your own run_tuning) if present,
% otherwise the EHBA-tuned values reported in the manuscript (Table 3).
if exist('tuned_gains.mat', 'file')
    S = load('tuned_gains.mat'); G = S.G; fprintf('Using gains from tuned_gains.mat\n');
else
    r = jsondecode(fileread('python_reference.json')); f = {'PID','TID','FOPID','FO_T2F_PID','Proposed'};
    G = cell(1,5); for i = 1:5, G{i} = r.gains.(f{i})(:)'; end
    fprintf('Using manuscript gains (Table 3)\n');
end
end
