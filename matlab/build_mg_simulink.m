function build_mg_simulink(mdl)
%BUILD_MG_SIMULINK Build the Simulink model of the EV-integrated islanded microgrid
% with the five EHBA-tuned controllers (PID, TID, FOPID, FO-T2F-PID, proposed
% FOTD-(1+FOPI)), selected by the workspace variable CTRL.
% Fixed-step discrete (Ts = 10 ms): every block is the exact ZOH equivalent used
% in the manuscript, so results match mg_simulate.m. Requires Simulink only.
if nargin < 1, mdl = 'mg_lfc_ehba'; end
load_system('simulink');
if bdIsLoaded(mdl), close_system(mdl, 0); end
if exist([mdl '.slx'], 'file'), delete([mdl '.slx']); end
new_system(mdl);
set_param(mdl, 'Solver', 'FixedStepDiscrete', 'FixedStep', 'Ts', 'StopTime', 'Tend', ...
    'ReturnWorkspaceOutputs', 'on', 'SaveTime', 'off', 'SaveOutput', 'off');
set_param(mdl, 'InitFcn', 'if ~exist(''mg'',''var'') || ~exist(''c'',''var''), sim_setup(); end');
lag  = @(K, T) {'Numerator', sprintf('[(1-exp(-Ts/%s))*%s 0]', T, K), 'Denominator', sprintf('[1 -exp(-Ts/%s)]', T), 'SampleTime', 'Ts'};
lagd = @(K, T) {'Numerator', sprintf('[(1-exp(-Ts/%s))*%s]', T, K), 'Denominator', sprintf('[1 -exp(-Ts/%s)]', T), 'SampleTime', 'Ts'};
DTF = 'simulink/Discrete/Discrete Transfer Fcn';
s = mdl;
% ---------------- disturbances ----------------
fw = {'Interpolate', 'off', 'SampleTime', 'Ts', 'OutputAfterFinalValue', 'Holding final value'};
B(s, 'simulink/Sources/From Workspace', 'Irradiance dPS', [20 40 110 70], 'VariableName', 'PS_ts', fw{:});
B(s, 'simulink/Sources/From Workspace', 'Wind dPW',       [20 120 110 150], 'VariableName', 'PW_ts', fw{:});
B(s, 'simulink/Sources/From Workspace', 'Load dPL',       [20 560 110 590], 'VariableName', 'PL_ts', fw{:});
% ---------------- renewable sources, electrolyser, fuel cells ----------------
B(s, DTF, 'PV',  [160 35 260 75],  lag('mg.KS', 'mg.TS'));
B(s, DTF, 'WTG', [160 115 260 155], lag('mg.KW', 'mg.TW'));
B(s, 'simulink/Math Operations/Sum', 'Sum RES', [300 80 320 110], 'Inputs', '++');
B(s, 'simulink/Math Operations/Gain', 'Kn', [370 40 420 70], 'Gain', 'mg.KN');
B(s, 'simulink/Math Operations/Gain', '1-Kn', [370 130 420 160], 'Gain', '1-mg.KN');
B(s, DTF, 'Aqua-electrolyser', [460 125 570 165], lag('mg.KAE', 'mg.TAE'));
B(s, DTF, 'Fuel cell 1', [610 105 710 140], lag('mg.KFC', 'mg.TFC'));
B(s, DTF, 'Fuel cell 2', [610 160 710 195], lag('mg.KFC', 'mg.TFC'));
B(s, 'simulink/Math Operations/Sum', 'Sum FC', [750 135 770 165], 'Inputs', '++');
L(s, 'Irradiance dPS/1', 'PV/1'); L(s, 'Wind dPW/1', 'WTG/1');
L(s, 'PV/1', 'Sum RES/1'); L(s, 'WTG/1', 'Sum RES/2');
L(s, 'Sum RES/1', 'Kn/1'); L(s, 'Sum RES/1', '1-Kn/1'); L(s, '1-Kn/1', 'Aqua-electrolyser/1');
L(s, 'Aqua-electrolyser/1', 'Fuel cell 1/1'); L(s, 'Aqua-electrolyser/1', 'Fuel cell 2/1');
L(s, 'Fuel cell 1/1', 'Sum FC/1'); L(s, 'Fuel cell 2/1', 'Sum FC/2');
% ---------------- dispatchable units and storage ----------------
B(s, DTF, 'DEG', [610 240 710 280], lag('mg.KD', 'mg.TD'));
B(s, 'simulink/Discontinuities/Rate Limiter', 'DEG rate limit', [740 245 790 275], 'RisingSlewLimit', 'mg.RD', 'FallingSlewLimit', '-mg.RD');
B(s, DTF, 'EV aggregator', [610 310 710 350], lag('mg.KEV', 'mg.TEV'));
B(s, 'simulink/Discontinuities/Saturation', 'EV fleet limit', [740 315 790 345], 'UpperLimit', 'mg.EVMAX', 'LowerLimit', '-mg.EVMAX');
B(s, DTF, 'FESS', [610 380 710 420], lagd('mg.KF', 'mg.TF'));
B(s, 'simulink/Discontinuities/Rate Limiter', 'FESS rate limit', [740 385 790 415], 'RisingSlewLimit', 'mg.RF', 'FallingSlewLimit', '-mg.RF');
B(s, DTF, 'BESS', [610 450 710 490], lagd('mg.KB', 'mg.TB'));
B(s, 'simulink/Discontinuities/Rate Limiter', 'BESS rate limit', [740 455 790 485], 'RisingSlewLimit', 'mg.RB', 'FallingSlewLimit', '-mg.RB');
for r = {'DEG rate limit', 'FESS rate limit', 'BESS rate limit'}
    try, set_param([s '/' r{1}], 'SampleTimeMode', 'inherited'); catch, end
end
L(s, 'DEG/1', 'DEG rate limit/1'); L(s, 'EV aggregator/1', 'EV fleet limit/1');
L(s, 'FESS/1', 'FESS rate limit/1'); L(s, 'BESS/1', 'BESS rate limit/1');
% ---------------- power balance and frequency ----------------
B(s, 'simulink/Math Operations/Sum', 'Power balance', [870 120 890 520], 'Inputs', '++++++-');
B(s, DTF, 'Microgrid dynamics', [930 300 1050 340], 'Numerator', '[(1-exp(-mg.D*Ts/mg.M))/mg.D 0]', ...
    'Denominator', '[1 -exp(-mg.D*Ts/mg.M)]', 'SampleTime', 'Ts');
L(s, 'Kn/1', 'Power balance/1'); L(s, 'Sum FC/1', 'Power balance/2'); L(s, 'DEG rate limit/1', 'Power balance/3');
L(s, 'FESS rate limit/1', 'Power balance/4'); L(s, 'BESS rate limit/1', 'Power balance/5');
L(s, 'EV fleet limit/1', 'Power balance/6'); L(s, 'Load dPL/1', 'Power balance/7');
L(s, 'Power balance/1', 'Microgrid dynamics/1');
L(s, 'Microgrid dynamics/1', 'FESS/1'); L(s, 'Microgrid dynamics/1', 'BESS/1');
% ---------------- measurement delay and controller ----------------
B(s, 'simulink/Discrete/Delay', 'Comm. delay', [1100 600 1160 640], 'DelayLength', 'mg.nd+1', 'SampleTime', 'Ts');
B(s, 'simulink/Math Operations/Gain', 'e = -df', [1000 605 1050 635], 'Gain', '-1');
B(s, 'built-in/Subsystem', 'Controller', [380 590 520 650]);
build_controller([s '/Controller'], mdl);   % creates the subsystem's ports first
L(s, 'Microgrid dynamics/1', 'Comm. delay/1'); L(s, 'Comm. delay/1', 'e = -df/1');
L(s, 'e = -df/1', 'Controller/1');
L(s, 'Controller/1', 'DEG/1'); L(s, 'Controller/1', 'EV aggregator/1');
% ---------------- logging ----------------
tw = {'SaveFormat', 'Array', 'MaxDataPoints', 'inf', 'SampleTime', '-1'};
B(s, 'simulink/Sinks/To Workspace', 'log df',  [1120 300 1190 330], 'VariableName', 'df_out', tw{:});
B(s, 'simulink/Sinks/Scope', 'Frequency deviation', [1120 360 1160 400]);
B(s, 'simulink/Sinks/To Workspace', 'log u',   [600 660 670 690], 'VariableName', 'u_out', tw{:});
B(s, 'simulink/Sinks/To Workspace', 'log PEV', [830 560 900 590], 'VariableName', 'pev_out', tw{:});
B(s, 'simulink/Sinks/To Workspace', 'log PD',  [830 200 900 230], 'VariableName', 'pd_out', tw{:});
B(s, 'simulink/Math Operations/Sum', 'Sum ESS', [830 420 850 450], 'Inputs', '++');
B(s, 'simulink/Sinks/To Workspace', 'log PB+PF', [880 600 950 630], 'VariableName', 'pess_out', tw{:});
B(s, 'simulink/Sinks/To Workspace', 'log PFC', [800 60 870 90], 'VariableName', 'pfc_out', tw{:});
B(s, 'simulink/Sinks/To Workspace', 'log KnPT', [460 20 530 50], 'VariableName', 'knpt_out', tw{:});
L(s, 'Microgrid dynamics/1', 'log df/1'); L(s, 'Microgrid dynamics/1', 'Frequency deviation/1');
L(s, 'Controller/1', 'log u/1'); L(s, 'EV fleet limit/1', 'log PEV/1'); L(s, 'DEG rate limit/1', 'log PD/1');
L(s, 'FESS rate limit/1', 'Sum ESS/1'); L(s, 'BESS rate limit/1', 'Sum ESS/2'); L(s, 'Sum ESS/1', 'log PB+PF/1');
L(s, 'Sum FC/1', 'log PFC/1'); L(s, 'Kn/1', 'log KnPT/1');
try, Simulink.BlockDiagram.arrangeSystem(mdl); catch, end
save_system(mdl, [mdl '.slx']);
fprintf('Built %s.slx\n', mdl);
end

% =====================================================================
function build_controller(sub, mdl)
DSS = 'simulink/Discrete/Discrete State-Space';
DTF = 'simulink/Discrete/Discrete Transfer Fcn';
DTI = 'simulink/Discrete/Discrete-Time Integrator';
G = 'simulink/Math Operations/Gain'; S = 'simulink/Math Operations/Sum';
ss = @(op) {'A', [op '.A'], 'B', [op '.B'], 'C', [op '.C'], 'D', [op '.D'], 'SampleTime', 'Ts'};
der = {'Numerator', '[c.N*exp(-c.N*Ts) -c.N*exp(-c.N*Ts)]', 'Denominator', '[1 -exp(-c.N*Ts)]', 'SampleTime', 'Ts'};
filt = {'Numerator', '[1-exp(-c.N*Ts) 0]', 'Denominator', '[1 -exp(-c.N*Ts)]', 'SampleTime', 'Ts'};
integ = {'IntegratorMethod', 'Integration: Backward Euler', 'SampleTime', 'Ts'};
B(sub, 'simulink/Sources/In1', 'e', [20 300 50 314]);
B(sub, 'simulink/Sinks/Out1', 'u', [760 300 790 314]);
B(sub, 'simulink/Sources/Constant', 'CTRL', [560 160 600 190], 'Value', 'CTRL', 'SampleTime', 'inf');
B(sub, 'simulink/Signal Routing/Multiport Switch', 'Select controller', [660 150 690 460], ...
    'Inputs', '5', 'DataPortOrder', 'One-based contiguous');
names = {'PID', 'TID', 'FOPID', 'FO-T2F-PID', 'FOTD-(1+FOPI) proposed'};
for i = 1:5
    B(sub, 'built-in/Subsystem', names{i}, [200 60+i*90 320 110+i*90]);
    q = [sub '/' names{i}];
    B(q, 'simulink/Sources/In1', 'e', [20 200 50 214]);
    B(q, 'simulink/Sinks/Out1', 'u', [820 200 850 214]);
    L(sub, 'e/1', [names{i} '/1']); L(sub, [names{i} '/1'], sprintf('Select controller/%d', i + 1));
end
L(sub, 'CTRL/1', 'Select controller/1'); L(sub, 'Select controller/1', 'u/1');
% --- 1 PID: Kp + Ki/s + Kd N s/(s+N) ---
q = [sub '/PID'];
B(q, G, 'KP', [300 80 350 110], 'Gain', 'c.pid(1)');
B(q, DTI, 'Integrator', [150 180 200 220], integ{:}); B(q, G, 'KI', [300 185 350 215], 'Gain', 'c.pid(2)');
B(q, DTF, 'Filtered derivative', [130 280 230 320], der{:}); B(q, G, 'KD', [300 285 350 315], 'Gain', 'c.pid(3)');
B(q, S, 'Sum', [450 180 470 240], 'Inputs', '+++');
L(q, 'e/1', 'KP/1'); L(q, 'e/1', 'Integrator/1'); L(q, 'e/1', 'Filtered derivative/1');
L(q, 'Integrator/1', 'KI/1'); L(q, 'Filtered derivative/1', 'KD/1');
L(q, 'KP/1', 'Sum/1'); L(q, 'KI/1', 'Sum/2'); L(q, 'KD/1', 'Sum/3'); L(q, 'Sum/1', 'u/1');
% --- 2 TID: Kt s^(-1/n) + Ki/s + Kd N s/(s+N) ---
q = [sub '/TID'];
B(q, DSS, 'Tilt operator', [130 70 230 120], ss('c.tid_t')); B(q, G, 'KT', [300 80 350 110], 'Gain', 'c.tid(1)');
B(q, DTI, 'Integrator', [150 180 200 220], integ{:}); B(q, G, 'KI', [300 185 350 215], 'Gain', 'c.tid(3)');
B(q, DTF, 'Filtered derivative', [130 280 230 320], der{:}); B(q, G, 'KD', [300 285 350 315], 'Gain', 'c.tid(4)');
B(q, S, 'Sum', [450 180 470 240], 'Inputs', '+++');
L(q, 'e/1', 'Tilt operator/1'); L(q, 'e/1', 'Integrator/1'); L(q, 'e/1', 'Filtered derivative/1');
L(q, 'Tilt operator/1', 'KT/1'); L(q, 'Integrator/1', 'KI/1'); L(q, 'Filtered derivative/1', 'KD/1');
L(q, 'KT/1', 'Sum/1'); L(q, 'KI/1', 'Sum/2'); L(q, 'KD/1', 'Sum/3'); L(q, 'Sum/1', 'u/1');
% --- 3 FOPID: Kp + Ki s^(-lambda) + Kd s^mu ---
q = [sub '/FOPID'];
B(q, G, 'KP', [300 80 350 110], 'Gain', 'c.fopid(1)');
B(q, DSS, 'FO integral s^(-lambda)', [130 170 230 220], ss('c.fopid_i')); B(q, G, 'KI', [300 185 350 215], 'Gain', 'c.fopid(2)');
B(q, DSS, 'FO derivative s^mu', [130 270 230 320], ss('c.fopid_d')); B(q, G, 'KD', [300 285 350 315], 'Gain', 'c.fopid(4)');
B(q, S, 'Sum', [450 180 470 240], 'Inputs', '+++');
L(q, 'e/1', 'KP/1'); L(q, 'e/1', 'FO integral s^(-lambda)/1'); L(q, 'e/1', 'FO derivative s^mu/1');
L(q, 'FO integral s^(-lambda)/1', 'KI/1'); L(q, 'FO derivative s^mu/1', 'KD/1');
L(q, 'KP/1', 'Sum/1'); L(q, 'KI/1', 'Sum/2'); L(q, 'KD/1', 'Sum/3'); L(q, 'Sum/1', 'u/1');
% --- 4 FO-T2F-PID (Prusty et al. structure) ---
q = [sub '/FO-T2F-PID'];
B(q, G, 'K1', [150 100 200 130], 'Gain', 'c.ft(1)');
B(q, DSS, 'FO derivative s^mu1', [100 220 200 270], ss('c.ft_d1')); B(q, G, 'K2', [230 230 280 260], 'Gain', 'c.ft(2)');
B(q, 'simulink/User-Defined Functions/MATLAB Function', 'IT2 fuzzy', [330 140 430 240]);
set_fuzzy_code([q '/IT2 fuzzy'], mdl);
B(q, G, 'KP', [560 60 610 90], 'Gain', 'c.ft(3)');
B(q, DSS, 'FO integral s^(-lambda)', [480 160 580 210], ss('c.ft_i')); B(q, G, 'KI', [620 170 670 200], 'Gain', 'c.ft(4)');
B(q, DSS, 'FO derivative s^mu2', [480 270 580 320], ss('c.ft_d2')); B(q, G, 'KD', [620 280 670 310], 'Gain', 'c.ft(5)');
B(q, S, 'Sum', [730 170 750 230], 'Inputs', '+++');
L(q, 'e/1', 'K1/1'); L(q, 'e/1', 'FO derivative s^mu1/1'); L(q, 'FO derivative s^mu1/1', 'K2/1');
L(q, 'K1/1', 'IT2 fuzzy/1'); L(q, 'K2/1', 'IT2 fuzzy/2');
L(q, 'IT2 fuzzy/1', 'KP/1'); L(q, 'IT2 fuzzy/1', 'FO integral s^(-lambda)/1'); L(q, 'IT2 fuzzy/1', 'FO derivative s^mu2/1');
L(q, 'FO integral s^(-lambda)/1', 'KI/1'); L(q, 'FO derivative s^mu2/1', 'KD/1');
L(q, 'KP/1', 'Sum/1'); L(q, 'KI/1', 'Sum/2'); L(q, 'KD/1', 'Sum/3'); L(q, 'Sum/1', 'u/1');
% --- 5 proposed FOTD-(1+FOPI): u = (1+Kp2 + Ki2 s^-lambda)(Kt s^(-1/n) + Kd s^mu N/(s+N)) e ---
q = [sub '/FOTD-(1+FOPI) proposed'];
B(q, DSS, 'Tilt operator', [100 70 200 120], ss('c.pr_t')); B(q, G, 'KT', [250 80 300 110], 'Gain', 'c.pr(1)');
B(q, DSS, 'FO derivative s^mu', [100 270 200 320], ss('c.pr_d'));
B(q, DTF, 'Derivative filter', [230 275 310 315], filt{:}); B(q, G, 'KD', [340 280 390 310], 'Gain', 'c.pr(3)');
B(q, S, 'Stage 1 sum (v)', [430 150 450 250], 'Inputs', '++');
B(q, G, '1+KP2', [520 120 570 150], 'Gain', '1+c.pr(5)');
B(q, DSS, 'FO integral s^(-lambda)', [500 240 600 290], ss('c.pr_i')); B(q, G, 'KI2', [630 250 680 280], 'Gain', 'c.pr(6)');
B(q, S, 'Stage 2 sum', [730 170 750 230], 'Inputs', '++');
L(q, 'e/1', 'Tilt operator/1'); L(q, 'e/1', 'FO derivative s^mu/1');
L(q, 'Tilt operator/1', 'KT/1'); L(q, 'FO derivative s^mu/1', 'Derivative filter/1'); L(q, 'Derivative filter/1', 'KD/1');
L(q, 'KT/1', 'Stage 1 sum (v)/1'); L(q, 'KD/1', 'Stage 1 sum (v)/2');
L(q, 'Stage 1 sum (v)/1', '1+KP2/1'); L(q, 'Stage 1 sum (v)/1', 'FO integral s^(-lambda)/1');
L(q, 'FO integral s^(-lambda)/1', 'KI2/1');
L(q, '1+KP2/1', 'Stage 2 sum/1'); L(q, 'KI2/1', 'Stage 2 sum/2'); L(q, 'Stage 2 sum/1', 'u/1');
end

% =====================================================================
function set_fuzzy_code(blk, mdl)
code = sprintf([ ...
'function y = it2_fuzzy(e, de)\n' ...
'%%#codegen\n' ...
'%% Interval type-2 fuzzy PD inference (Prusty et al. structure): 5 triangular sets per input\n' ...
'%% (UMF half-width 0.65, LMF 0.35), 25 rules, min firing, averaged upper/lower type reduction.\n' ...
'C = [-1 -0.5 0 0.5 1];\n' ...
'R = [1 1 2 2 3; 1 2 2 3 4; 2 2 3 4 4; 2 3 4 4 5; 3 4 4 5 5];\n' ...
'e = min(max(e, -1), 1); de = min(max(de, -1), 1);\n' ...
'nu = 0; du = 0; nl = 0; dl = 0;\n' ...
'for i = 1:5\n' ...
'    ue = mf(e, C(i), 0.65, i); le = mf(e, C(i), 0.35, i);\n' ...
'    for j = 1:5\n' ...
'        ud = mf(de, C(j), 0.65, j); ld = mf(de, C(j), 0.35, j);\n' ...
'        fu = min(ue, ud); fl = min(le, ld); yo = C(R(i, j));\n' ...
'        nu = nu + fu*yo; du = du + fu; nl = nl + fl*yo; dl = dl + fl;\n' ...
'    end\n' ...
'end\n' ...
'if du > 0, yu = nu/du; else, yu = 0; end\n' ...
'if dl > 0, yl = nl/dl; else, yl = yu; end\n' ...
'y = 0.5*(yu + yl);\n' ...
'end\n\n' ...
'function m = mf(x, c, w, i)\n' ...
'if (i == 1 && x <= c) || (i == 5 && x >= c)\n' ...
'    m = 1;\n' ...
'else\n' ...
'    m = max(1 - abs(x - c)/w, 0);\n' ...
'end\n' ...
'end\n']);
rt = sfroot;
m = rt.find('-isa', 'Simulink.BlockDiagram', 'Name', mdl);
ch = m.find('-isa', 'Stateflow.EMChart', 'Path', blk);
ch.Script = code;
end

% =====================================================================
function B(sys, lib, name, pos, varargin)
if numel(varargin) == 1 && iscell(varargin{1}), varargin = varargin{1}; end
add_block(lib, [sys '/' name], 'Position', pos, varargin{:});
end

function L(sys, a, b)
add_line(sys, a, b, 'autorouting', 'on');
end
