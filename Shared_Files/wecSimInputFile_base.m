%% Simulation Data
caseDir = '/home/nova/Documents/WEC/PI-Control';
cd(caseDir)
simu = simulationClass();

simu.simMechanicsFile = 'ellipsoid_PI.slx';
simu.solver='ode45';                    % 'ode4' for fixed step or 'ode45' for variable step
simu.mode = 'normal';                   % Specify Simulation Mode ('normal','accelerator','rapid-accelerator')
simu.explorer='off';                     % Turn SimMechanics Explorer (on/off)
simu.startTime = 0;
simu.rampTime = 30;
simu.endTime=220;
simu.dt = 0.01;
simu.rho=1025;
simu.stateSpace=1; %Fr state space added and can be used with regular waves
simu.nonlinearDt = 3*simu.dt;


%% Body Data
body(1) = bodyClass('Shared_Files/ellipsoid.h5');
body(1).mass = 'equilibrium';
body(1).inertia = ...
    [1.375264e6 1.375264e6 1.341721e6];
body(1).geometryFile = 'Shared_Files/ellipsoid.stl' ;
% body(1).quadDrag.cd=[1 0 1 0 1 0];
% body(1).quadDrag.area=[25 0 pi*5^2 0 pi*5^5 0];
body(1).nonlinearHydro = 0;                  

% Translational PTO
pto(1) = ptoClass('PTO1');
pto(1).stiffness=0;
pto(1).damping=0;
pto(1).location = [0 0 -12.5];

%% PTO and Constraint Parameters
% Fixed Constraint
% constraint(1) = constraintClass('Constraint1');
% constraint(1).location = [0 0 -12.5];

%% Force limiting
%F_sat = 4e5; % Newtons
F_sat = 1e14;



