%% optimize_pi_gains.m  -- run as a SCRIPT from your WEC-Sim case folder
clear; clc; close all

%% ---- User settings ----
modelName = 'ellipsoid_PI_vcc';  % your Simulink model (no .slx)
gainNames = {'Kp','Ki'};         % base-workspace variables the model reads
x0        = [1.95e6, 5156.4];          % starting gains (e.g. from optimalGainCalc.m)
LB        = x0/10;  UB = x0*10;  % search bounds
T_f       = 120;                 % total sim time [s]
tSettle   = 60;                 % ignore energy before this time [s]
energyVar = 'accEnergy';         % To Workspace var: cumulative absorbed energy [J]
col       = 3;                   % column of accEnergy to use (DOF 3 = heave)
nGrid     = 5;                   % grid points per gain (nGrid^2 sims)

%% ---- Initialize WEC-Sim in the base workspace ----
runWecSimCML = 1;
initializeWecSim;                % should run wecSimInputFile itself
% If simu/waves/body don't exist afterwards, add run('wecSimInputFile') above.

%% ---- Objective in log10(gain) space ----
obj = @(z) cost(10.^z, modelName, gainNames, T_f, tSettle, energyVar, col);
zLB = log10(LB);  zUB = log10(UB);

%% ---- Stage 1: coarse grid scan ----
g1 = linspace(zLB(1), zUB(1), nGrid);
g2 = linspace(zLB(2), zUB(2), nGrid);
Jgrid = nan(nGrid);
for i = 1:nGrid
    for j = 1:nGrid
        Jgrid(i,j) = obj([g1(i) g2(j)]);
        fprintf('grid %d,%d: Kp=%.3g Ki=%.3g  J=%.4g\n', i, j, 10^g1(i), 10^g2(j), Jgrid(i,j));
    end
end
[~,k] = min(Jgrid(:));
[i,j] = ind2sub(size(Jgrid), k);
zStart = [g1(i) g2(j)];

%% ---- Stage 2: local refinement (derivative-free) ----
opts = optimoptions('patternsearch', 'Display','iter', 'MaxIterations',40, ...
    'InitialMeshSize',0.3, 'MeshTolerance',1e-2, 'PlotFcn',@psplotbestf);
[zBest, Jbest] = patternsearch(obj, zStart, [],[],[],[], zLB, zUB, [], opts);
xBest = 10.^zBest;

%% ---- Report and validate ----
[~, Ebest] = cost(xBest, modelName, gainNames, T_f, tSettle, energyVar, col);
fprintf('\nBest gains: Kp = %.6g, Ki = %.6g\n', xBest(1), xBest(2));
fprintf('Energy over t = [%g, %g] s: %.6g J\n', tSettle, T_f, Ebest);
for n = 1:numel(gainNames), assignin('base', gainNames{n}, xBest(n)); end
save('best_gains.mat','xBest','Ebest','Jgrid','g1','g2');

%% ================= Local functions =================
function [J, E] = cost(x, modelName, gainNames, T_f, tSettle, energyVar, col)
J = 1e9;  E = -Inf;
try
    in = Simulink.SimulationInput(modelName);
    for n = 1:numel(gainNames)
        in = in.setVariable(gainNames{n}, x(n));
    end
    in = in.setModelParameter('StopTime', num2str(T_f));
    out = sim(in);
    if ~isempty(out.ErrorMessage), error('%s', out.ErrorMessage); end

    [t, En] = getSignal(out, energyVar, col);
    if t(end) <= tSettle
        error('Sim ended (t=%.1f) before tSettle=%.1f', t(end), tSettle);
    end
    E = interp1(t, En, t(end)) - interp1(t, En, tSettle);  % post-transient energy

    if isfinite(E), J = -E; else, J = 1e8; end
catch ME
    fprintf(2, 'Sim failed for x = [%s]:\n%s\n', num2str(x,'%.3g '), ...
        getReport(ME, 'extended', 'hyperlinks', 'off'));
end
end

function [t, y] = getSignal(out, name, col)
s = out.get(name);
if isa(s,'timeseries')
    t = s.Time;  D = s.Data;
elseif isstruct(s)
    t = s.time;  D = s.signals.values;
else
    t = out.tout;  D = s;
end
if size(D,2) < col
    error('%s has %d column(s), but col = %d was requested', name, size(D,2), col);
end
t = t(:);  y = D(:,col);
end