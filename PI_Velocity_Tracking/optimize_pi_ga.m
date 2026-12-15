function optimize_pi_ga
%% ====== Initialize WEC-Sim (define T_f BEFORE calling wecSimInputFile) ======
clc; clear;

T_f      = 200;                 % total sim time [s]
tSettle  = 100;                 % ignore energy before this time [s]
SimFileName = 'ellipsoid_PI_vcc';    % your PI model name (no .slx)

run('wecSimInputFile');
clear simu waves body cable pto constraint ptoSim mooring
runWecSimCML = 1;
run('initializeWecSim');

%% ====== GA setup: x = [Kp, Ki] (searched in log10 space) ======
x0 = [1e5, 1e5];                % start from optimalGainCalc.m values
LB = log10(x0/20);
UB = log10(x0*20);
nvars = numel(LB);

fitness = @(z) energy_cost_local(10.^z, SimFileName, T_f, tSettle);

opts = optimoptions('ga', ...
    'PopulationSize'    , 20, ...
    'MaxGenerations'    , 15, ...
    'EliteCount'        , 2, ...
    'CrossoverFraction' , 0.8, ...
    'MutationFcn'       , {@mutationadaptfeasible}, ...
    'UseVectorized'     , false, ...
    'Display'           , 'iter', ...
    'PlotFcn'           , {@gaplotbestf, @gaplotscorediversity});

%% ====== Run GA ======
[zbest, fbest] = ga(fitness, nvars, [], [], [], [], LB, UB, [], opts);
xbest = 10.^zbest;
Kp = xbest(1);  Ki = xbest(2);

fprintf('\nBest PI gains:\n  Kp=%.6g  Ki=%.6g\n', Kp, Ki);
fprintf('Best GA cost (=-Energy) = %.6g\n', fbest);

assignin('base','Kp',Kp);
assignin('base','Ki',Ki);

[~, Ebest] = energy_cost_local(xbest, SimFileName, T_f, tSettle);
fprintf('Final validation energy = %.6g (J)\n', Ebest);
save('best_pi_gains.mat','Kp','Ki','Ebest');
end

%% ================== Local fitness ==================
function [J, E] = energy_cost_local(x, modelName, T_f, tSettle)
% x = [Kp, Ki]
J = 1e9; E = -Inf;
try
    % 1) Push gains into base workspace (model reads Kp, Ki from there)
    assignin('base','Kp', x(1));
    assignin('base','Ki', x(2));

    if evalin('base','exist(''accEnergy'',''var'')')
        evalin('base','clear accEnergy');
    end

    % 2) Run simulation
    simOut = sim(modelName, ...
        'StopTime', num2str(T_f), ...
        'SaveOutput', 'on', ...
        'ReturnWorkspaceOutputs', 'on');

    % 3) Find accEnergy: simOut first, then base workspace
    En = [];
    try, En = simOut.get('accEnergy'); catch, end
    if isempty(En) && evalin('base','exist(''accEnergy'',''var'')')
        En = evalin('base','accEnergy');
    end
    [t, y] = energy_series(En);

    % 4) Energy accumulated AFTER the transient
    if t(end) <= tSettle
        error('Sim ended (t=%.1f) before tSettle=%.1f', t(end), tSettle);
    end
    E = interp1(t, y, t(end)) - interp1(t, y, tSettle);

    fprintf('Kp=%.3g Ki=%.3g | max|E|=%.4g  E=%.4g\n', x(1), x(2), max(abs(y)), E);
    if max(abs(y)) == 0
        warning('accEnergy identically zero for Kp=%.3g Ki=%.3g', x(1), x(2));
    end

    if ~isfinite(E), J = 1e8; else, J = -E; end   % maximize energy
catch ME
    fprintf(2, '%s\n', getReport(ME, 'extended', 'hyperlinks', 'off'));
    J = 1e9; E = -Inf;
end
end

%% --------------------- Helper ---------------------
function [t, y] = energy_series(En)
col = 3;    % heave DOF
if isa(En,'timeseries')
    t = En.Time(:);  y = En.Data(:,col);
elseif istimetable(En)
    t = seconds(En.Time - En.Time(1));  v = En.Variables;  y = v(:,col);
elseif isstruct(En) && isfield(En,'time') && isfield(En,'signals')
    t = En.time(:);  y = En.signals.values(:,col);
else
    error('Unrecognized accEnergy format (%s)', class(En));
end
end