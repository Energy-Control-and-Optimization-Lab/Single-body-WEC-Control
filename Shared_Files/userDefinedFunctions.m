%Example of user input MATLAB file for post processing
% https://github.com/WEC-Sim/WEC-Sim_Applications/blob/main/Controls/Reactive%20(PI)/userDefinedFunctions.m

close all

%Plot waves
waves.plotElevation(simu.rampTime);
try 
    waves.plotSpectrum();
catch
end

%Plot heave response for body 1
output.plotResponse(1,3);

%Plot heave forces for body 1
output.plotForces(1,3);

% Plot PTO force
figure()
plot(output.ptos(1).time, output.ptos(1).forceActuation(:,3) / 1e3)
title('PTO Actuation Force')
ylabel('Force (kN)')
xlabel('Time (s)')

controllersOutput = controller1_out;
signals = {'force','power'};
for ii = 1:length(controllersOutput)
    for jj = 1:length(signals)
        controllersOutput(ii).(signals{jj}) =  controllersOutput(ii).signals.values(:,(jj-1)*6+1:(jj-1)*6+6);
    end
end

% Plot controller power
figure()
plot(controllersOutput.time,controllersOutput.power(:,3)/1e3)
title('Controller Power')
ylabel('Power (kW)')
xlabel('Time (s)')

% Calculate average power for last 10 wave periods
endInd = length(controllersOutput.power(:,3));
startTime = controllersOutput.time(end) - 10*waves.period; % select last 10 periods
[~,startInd] = min(abs(controllersOutput.time(:) - startTime));
disp('Average Controller Power (kW):')
disp(mean(controllersOutput.power(startInd:endInd,3)) / 1e3);

dtime = diff(controllersOutput.time);
energy = controllersOutput.power(1:end-1,3).*dtime;
accEnergy = cumsum(energy);

figure()
plot(controllersOutput.time(1:end-1),accEnergy)
title('Controller Energy')
ylabel('Energy (J)')
xlabel('Time (s)')

disp("Total Accumulated Energy (MJ): ")
disp(accEnergy(end) / 1e6)

%save('..\Results\ControlFLC')