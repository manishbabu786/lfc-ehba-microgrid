function B = opt_budget(nfe)
B = struct('nfe', nfe, 'used', 0, 'best', inf, 'bestx', [], 'curve', zeros(0,2));
end
