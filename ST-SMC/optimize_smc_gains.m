%% optimize_smc_gains.m  -- run as a SCRIPT from your WEC-Sim case folder
clear; clc; close all
%% ---- User settings ----
modelName = 'ellipsoid_ST_SMC';  % your Simulink model (no .slx)
gainNames = {'controller(1).k1','controller(1).k2','controller(1).phi'};  % tuned variables the model reads
x0 = [1.5,  1.6,  0.05];
LB = [0.1,  0.1,  0.02];
UB = [20,   20,   1];
T_f       = 320;                 % total sim time [s]
tSettle   = 60;                  % ignore energy before this time [s]
energyVar = 'accEnergy';         % To Workspace var: cumulative absorbed energy [J]
col       = 3;                   % column of accEnergy to use (DOF 3 = heave)
nGrid     = 3;                   % grid points per gain (nGrid^3 sims)
Pmax      = 200000;                % reject runs averaging more than this [W]
%% ---- Initialize WEC-Sim in the base workspace ----
runWecSimCML = 1;
initializeWecSim;                % should run wecSimInputFile itself
%% ---- Objective in log10(gain) space ----
obj = @(z) cost(10.^z, modelName, gainNames, T_f, tSettle, energyVar, col, Pmax);
zLB = log10(LB);  zUB = log10(UB);
%% ---- Stage 1: coarse grid scan (plus x0) ----
[G1,G2,G3] = ndgrid(linspace(zLB(1),zUB(1),nGrid), ...
    linspace(zLB(2),zUB(2),nGrid), ...
    linspace(zLB(3),zUB(3),nGrid));
Z = [log10(x0); G1(:) G2(:) G3(:)];
J = nan(size(Z,1),1);
for i = 1:size(Z,1)
    J(i) = obj(Z(i,:));
    fprintf('grid %d/%d: k1=%.3g k2=%.3g phi=%.3g  J=%.4g\n', i, size(Z,1), 10.^Z(i,:), J(i));
end
[Jmin, iBest] = min(J);
if Jmin >= 1e8, error('No grid run gave a valid result.'); end
zStart = Z(iBest,:);
%% ---- Stage 2: local refinement (derivative-free) ----
opts = optimoptions('patternsearch', 'Display','iter', 'MaxIterations',40, ...
    'InitialMeshSize',0.3, 'MeshTolerance',1e-2, 'PlotFcn',@psplotbestf);
zBest = patternsearch(obj, zStart, [],[],[],[], zLB, zUB, [], opts);
xBest = 10.^zBest;
%% ---- Report and validate ----
[~, Ebest] = cost(xBest, modelName, gainNames, T_f, tSettle, energyVar, col, Pmax);
fprintf('\nBest gains: k1 = %.6g, k2 = %.6g, phi = %.6g\n', xBest);
fprintf('Energy over t = [%g, %g] s: %.6g J\n', tSettle, T_f, Ebest);
for n = 1:numel(gainNames)
    evalin('base', sprintf('%s = %.17g;', gainNames{n}, xBest(n)));
end
save('best_smc_gains.mat','xBest','Ebest','Z','J');
%% ================= Local functions =================
function [J, E] = cost(x, modelName, gainNames, T_f, tSettle, energyVar, col, Pmax)
J = 1e9;  E = -Inf;
try
    controller = evalin('base','controller');
    for n = 1:numel(gainNames)
        eval(sprintf('%s = x(n);', gainNames{n}));
    end
    in = Simulink.SimulationInput(modelName);
    in = in.setVariable('controller', controller);
    in = in.setModelParameter('StopTime', num2str(T_f));
    out = sim(in);
    if ~isempty(out.ErrorMessage), error('%s', out.ErrorMessage); end
    [t, En] = getSignal(out, energyVar, col);
    Simulink.sdi.clear
    if isempty(t) || t(end) <= tSettle
        error('No data after tSettle (sim ended early or nothing was recorded).');
    end
    E = En(end) - interp1(t, En, tSettle);  % post-transient energy
    if isfinite(E) && E <= Pmax*(T_f - tSettle)
        J = -E;
    else
        J = 1e8;  E = -Inf;                 % unstable run
    end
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
[t, idx] = unique(t(:), 'last');    % drop repeated time points
y = D(idx, col);
end