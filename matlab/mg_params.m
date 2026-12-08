function p = mg_params(varargin)
%MG_PARAMS Nominal benchmark microgrid parameters (Pan & Das 2015 / Prusty et al.)
%  p = mg_params('DELAY',0.1,'M',0.3,...) overrides fields.
p = struct('KS',1,'TS',1.8,'KW',1,'TW',1.5,'KAE',0.002,'TAE',0.5,'KFC',0.01,'TFC',4, ...
    'KF',-0.01,'TF',0.1,'KB',-0.003,'TB',0.1,'KD',0.003,'TD',2,'KEV',1,'TEV',1, ...
    'M',0.4,'D',0.03,'KN',0.6,'RD',0.01,'RF',0.9,'RB',0.2,'EVMAX',0.5,'DELAY',0.05);
for i = 1:2:numel(varargin)
    p.(varargin{i}) = varargin{i+1};
end
end
