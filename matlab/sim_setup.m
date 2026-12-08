function sim_setup(ctrl, scen, G, p)
%SIM_SETUP Put everything the Simulink model mg_lfc_ehba needs into the base workspace.
%  sim_setup(ctrl, scen, G, p)
%    ctrl : 1 PID, 2 TID, 3 FOPID, 4 FO-T2F-PID, 5 proposed FOTD-(1+FOPI)  (default 5)
%    scen : scenario 1-4 from profiles.mat                                  (default 3)
%    G    : 1x5 cell of gain vectors (default get_gains: manuscript or tuned_gains.mat)
%    p    : plant struct from mg_params (default nominal)
if nargin < 1 || isempty(ctrl), ctrl = 5; end
if nargin < 2 || isempty(scen), scen = 3; end
if nargin < 3 || isempty(G), G = get_gains(); end
if nargin < 4 || isempty(p), p = mg_params(); end
Ts = 0.01; prof = load_profile(scen); t = prof.t(:);
mg = p; mg.nd = round(p.DELAY/Ts);
c.N = 100;
c.pid = G{1};
c.tid = G{2};   c.tid_t = frac_op(-1/G{2}(2), Ts);
c.fopid = G{3}; c.fopid_i = frac_op(-G{3}(3), Ts); c.fopid_d = frac_op(G{3}(5), Ts);
c.ft = G{4};    c.ft_d1 = frac_op(G{4}(6), Ts); c.ft_d2 = frac_op(G{4}(7), Ts); c.ft_i = frac_op(-G{4}(8), Ts);
c.pr = G{5};    c.pr_t = frac_op(-1/G{5}(2), Ts); c.pr_d = frac_op(G{5}(4), Ts); c.pr_i = frac_op(-G{5}(7), Ts);
assignin('base', 'Ts', Ts);
assignin('base', 'Tend', t(end));
assignin('base', 'mg', mg);
assignin('base', 'c', c);
assignin('base', 'CTRL', ctrl);
assignin('base', 'PL_ts', [t prof.PL(:)]);
assignin('base', 'PW_ts', [t prof.PW(:)]);
assignin('base', 'PS_ts', [t prof.PS(:)]);
end
