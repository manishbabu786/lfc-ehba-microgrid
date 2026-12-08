function tidy_mg_layout(mdl)
%TIDY_MG_LAYOUT Place the top-level blocks of the microgrid model in a compact
% left-to-right layout, re-route all wires, save the model and export
% fig_simulink_model.png (300 dpi). Only positions change; the simulation is unaffected.
if nargin < 1, mdl = 'mg_lfc_ehba'; end
load_system(mdl);
P = {  % block name, [left top right bottom]
 'Irradiance dPS',      [  20  40 100  70]
 'Wind dPW',            [  20 110 100 140]
 'PV',                  [ 140  35 240  75]
 'WTG',                 [ 140 105 240 145]
 'Sum RES',             [ 280  78 300 112]
 'Kn',                  [ 340  25 390  55]
 '1-Kn',                [ 340 120 390 150]
 'log KnPT',            [ 430   0 510  22]
 'Aqua-electrolyser',   [ 430 115 540 155]
 'Fuel cell 1',         [ 580  90 680 125]
 'Fuel cell 2',         [ 580 150 680 185]
 'Sum FC',              [ 715 122 735 152]
 'log PFC',             [ 770  60 850  82]
 'Load dPL',            [ 620 240 700 270]
 'Power balance',       [ 800 170 820 400]
 'Microgrid dynamics',  [ 860 265 980 305]
 'log df',              [1030 195 1110 217]
 'Frequency deviation', [1030 230 1070 265]
 'FESS',                [1030 290 1130 325]
 'FESS rate limit',     [1160 292 1210 322]
 'BESS',                [1030 350 1130 385]
 'BESS rate limit',     [1160 352 1210 382]
 'Sum ESS',             [1240 322 1260 352]
 'log PB+PF',           [1290 326 1370 348]
 'Comm. delay',         [1030 430 1090 465]
 'e = -df',             [ 290 495 340 525]
 'Controller',          [ 380 480 520 540]
 'DEG',                 [ 580 420 680 455]
 'DEG rate limit',      [ 715 422 765 452]
 'log PD',              [ 820 460 900 482]
 'EV aggregator',       [ 580 500 680 535]
 'EV fleet limit',      [ 715 502 765 532]
 'log PEV',             [ 820 540 900 562]
 'log u',               [ 580 560 660 582]
};
missing = {};
for i = 1:size(P, 1)
    b = [mdl '/' P{i, 1}];
    try
        set_param(b, 'Position', P{i, 2});
    catch
        missing{end + 1} = P{i, 1}; %#ok<AGROW>
    end
end
if ~isempty(missing), fprintf('Not found (left in place): %s\n', strjoin(missing, ', ')); end
lines = find_system(mdl, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
try
    Simulink.BlockDiagram.routeLine(lines);
catch err
    fprintf('Automatic line routing not available (%s); wires keep their old paths.\n', err.message);
end
save_system(mdl);
print(['-s' mdl], '-dpng', '-r300', 'fig_simulink_model.png');
fprintf('Saved %s.slx and fig_simulink_model.png\n', mdl);
end
