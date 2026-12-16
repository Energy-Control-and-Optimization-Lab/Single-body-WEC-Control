% Runs after wecSim is run

%% Save the results into regular or irregular variable
controller_name = 'SMC';
% Check wave type used
if startsWith(string(waves.type), 'regular')
    waveName = 'regular';
else
    waveName = 'irregular';
end
runName = [controller_name '_' waveName '_out'];   % e.g. SMC_irregular_out

% Signals to get
signals = {'F_pto', 'P_pto', 'Energy', 'v_ref', 'a_ref'};
s = struct();

% For each signal, find and add to the struct
for i = 1:numel(signals)
    n = signals{i};
    disp(n)
    if exist('out', 'var') && ismember(n, out.who)
        ts = out.get(n);        % stored inside "out"
    else
        ts = eval(n);           % stored directly in workspace
    end
    s.(n)      = squeeze(ts.Data);
end

% Get the time vector from the last one
s.time = ts.Time;

% Create the struct
assignin('base', runName, s);

tmp = struct();
tmp.(runName) = s;
save(fullfile('output_saved', [runName '.mat']), '-struct', 'tmp');