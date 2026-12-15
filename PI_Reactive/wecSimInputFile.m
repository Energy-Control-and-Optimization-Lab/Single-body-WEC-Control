%% Load shared parameters
run('/home/nova/Documents/WEC/PI-Control/Shared_Files/wecSimInputFile_base.m');

%% Wave Information
% Regular Waves
waves = waveClass('regular');
waves.height = 0.8222;
waves.period = 6;

%% Configure PI controller
load('PI_Regular/pi_regular_gains.mat');

controller(1).PI.Kp = KpOpt;
controller(1).PI.Ki = KiOpt;