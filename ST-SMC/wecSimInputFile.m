%% Simulation Data
simu = simulationClass();

simu.simMechanicsFile = 'ellipsoid_ST_SMC.slx';
simu.solver='ode45';                    % 'ode4' for fixed step or 'ode45' for variable step
simu.mode = 'normal';                   % Specify Simulation Mode ('normal','accelerator','rapid-accelerator')
simu.explorer='off';                     % Turn SimMechanics Explorer (on/off)
simu.startTime = 0;
simu.rampTime = 30;
simu.endTime=150;
simu.dt = 0.01;
simu.rho=1025;
simu.stateSpace=1; %Fr state space added and can be used with regular waves
simu.nonlinearDt = 3*simu.dt;

h5file    = '../Shared_Files/ellipsoid.h5';
hydro = readBEMIOH5(h5file, 1, 0);   % load fresh every time

%% Body Data
body(1) = bodyClass('../Shared_Files/ellipsoid.h5');
body(1).mass = 'equilibrium';
body(1).inertia = ...
    [1.375264e6 1.375264e6 1.341721e6];
body(1).geometryFile = '../Shared_Files/ellipsoid.stl' ;
% body(1).quadDrag.cd=[1 0 1 0 1 0];
% body(1).quadDrag.area=[25 0 pi*5^2 0 pi*5^5 0];
body(1).nonlinearHydro = 2;          


% Translational PTO
pto(1) = ptoClass('PTO1');
pto(1).stiffness=0;
pto(1).damping=0;
pto(1).location = [0 0 -12.5];

%% Set up waves
% waves = waveClass('regular');
% waves.height = 0.8222;
% waves.period = 6;

%% Irregular Waves using JS Spectrum with Equal Energy and Seeded Phase
waves = waveClass('irregular');           % Initialize Wave Class and Specify Type
waves.height = 0.8222;                       % Significant Wave Height [m]
waves.period = 6;                         % Peak Period [s]
waves.spectrumType = 'JS';                % Specify Wave Spectrum Type
waves.bem.option = 'EqualEnergy';         % Uses 'EqualEnergy' bins (default) 
waves.phaseSeed = 1;                      % Phase is seeded so eta is the same



%% Calculate the damping coefficient
dof = 3;    % Heave 

% Get freq from bem
w_bem = hydro.simulation_parameters.w(:);

% Extract and scale radiation damping
Ch_vec = squeeze(hydro.hydro_coeffs.radiation_damping.all(dof,dof,:)) ...
    .* w_bem * simu.rho;

% Wave frequency
omega_wave = 2*pi / waves.period;

% Interpolate Ch at wave frequency
Ch = interp1(w_bem, Ch_vec, omega_wave, 'spline');

%% PTO and Constraint Parameters
% Fixed Constraint
% constraint(1) = constraintClass('Constraint1');
% constraint(1).location = [0 0 -12.5];

%% Force limiting
%F_sat = 4e5; % Newtons
F_sat = 1e14;

%% Controller parameters
load("best_smc_gains.mat")

%controller(1).a=83.6;      % should be 1?
%controller(1).alpha=0.99;  % should be 0.5?
controller(1).a = 1;
controller(1).alpha = 0.5;
controller(1).k1=xBest(1);
controller(1).k2=xBest(2);
controller(1).phi=xBest(3);

%controller(1).c = 117291.501000088; 

%controller(1).m = body(1).mass + 1.4946e+05; % Added mass at infinity
controller(1).m = 2.8284e+05;