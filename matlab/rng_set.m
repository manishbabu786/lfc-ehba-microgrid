function rng_set(s)
%RNG_SET Seed the generator in both MATLAB and Octave.
if exist('rng','file') || exist('rng','builtin'), rng(s); else, rand('twister', s); randn('state', s); end
end
