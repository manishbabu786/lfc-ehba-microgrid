function prof = load_profile(k)
%LOAD_PROFILE Scenario k (1-4) disturbance profiles, identical to the manuscript runs.
S = load('profiles.mat');
prof.t = S.t(:); prof.PL = S.(sprintf('S%d_PL',k))(:);
prof.PW = S.(sprintf('S%d_PW',k))(:); prof.PS = S.(sprintf('S%d_PS',k))(:);
end
