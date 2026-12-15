% figure()
% 
% load('/home/nova/Documents/WEC/Controllers/PI_Velocity_Tracking/output_saved/irregular_ellipsoid_PI_vcc_matlabWorkspace.mat')
% accEnergyIrreg = accEnergy.Data(2:end,3);
% 
% load('/home/nova/Documents/WEC/Controllers/PI_Velocity_Tracking/output_saved/regular_ellipsoid_PI_vcc_matlabWorkspace.mat')
% accEnergyReg = -accEnergy;
% 
% % Plot 
% t = controllersOutput.time(1:end-1);
% 
% plot(t,accEnergyReg, LineWidth=2.5);
% hold on
% plot(t,accEnergyIrreg, LineWidth=2.5);
% 
% title('Absorbed Mechanical Energy, PI Controller')
% ylabel('Energy (J)')
% xlabel('Time (s)')
% legend("Regular Waves", "Irregular Waves")
%% Load data
irreg = load('/home/nova/Documents/WEC/Controllers/PI_Velocity_Tracking/output_saved/irregular_ellipsoid_PI_vcc_matlabWorkspace.mat', 'accEnergy');
accEnergyIrreg = irreg.accEnergy.Data(2:end,3) / 1e6;

smc = load('/home/nova/Documents/WEC/Controllers/ST-SMC/output_saved/irregular_ellipsoid_ST_SMC_matlabWorkspace.mat', 'accEnergy', 'controllersOutput');
%accEnergySMC = -reg.accEnergy / 1e6;
accEnergySMC = accEnergy_smc / 1e6;
t = controllersOutput.time(1:end-1);

%% Plot
c = [0.000 0.447 0.741;     % blue
    0.835 0.369 0.000];    % vermillion (colorblind-safe pair)

fig = figure('Units','centimeters','Position',[5 5 8.5 6.5], ...  % single-column width
    'Color','w','PaperPositionMode','auto');
ax = axes(fig); hold(ax,'on')

plot(ax, t, accEnergySMC,   '-',  'Color',c(1,:), 'LineWidth',2, 'DisplayName','SMC');
plot(ax, t, accEnergyIrreg, '--', 'Color',c(2,:), 'LineWidth',2, 'DisplayName','PI');

xlabel(ax, 'Time (s)')
ylabel(ax, 'Absorbed energy (MJ)')
legend(ax, 'Location','northwest', 'Box','off')

set(ax, 'FontName','Arial', 'FontSize',14, 'LineWidth',0.75, ...
    'Box','on', 'TickDir','in', 'XMinorTick','on', 'YMinorTick','on', ...
    'XGrid','on', 'YGrid','on', 'GridAlpha',0.15, 'Layer','top')
xlim(ax, [t(1) t(end)])

%% Export (vector for print, raster as backup)
exportgraphics(fig, 'absorbed_energy_both.pdf', 'ContentType','vector');
exportgraphics(fig, 'absorbed_energy_both.png', 'Resolution',600);

title('Absorbed Mechanical Energy, PI Controller')