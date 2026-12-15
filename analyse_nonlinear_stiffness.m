function analyse_nonlinear_stiffness()
%% ====== Parameters ======
rho = 1025;     % kg/m3
g   = 9.81;     % m/s2
a   = 5.0;      % semi-axis x/y (m)
c   = 2.5;      % semi-axis z (m)

%% ====== Load Linear Khs from BEM ======
simu    = simulationClass();
body(1) = bodyClass('Shared_Files/ellipsoid.h5');
hydro   = readBEMIOH5(body(1).h5File{1}, 1, 0);

Khs = hydro.hydro_coeffs.linear_restoring_stiffness(3,3) * rho * g;
V0  = hydro.properties.volume;   % equilibrium displaced volume

fprintf('Linear Khs from BEM = %.4f N/m\n', Khs);
fprintf('Equilibrium volume  = %.4f m^3\n', V0);

%% ====== Compute Nonlinear Stiffness Curve ======
% Displacement range — full range from fully submerged to fully emerged
z_range = linspace(-c, c, 1000);   % m

% Buoyancy force at each displacement
F_buoy_nl  = arrayfun(@(z) ellipsoid_buoyancy(z, a, c, rho, g), z_range);

% Equilibrium buoyancy force (at z=0)
F_buoy_eq  = ellipsoid_buoyancy(0, a, c, rho, g);

% Restoring force = change from equilibrium
F_hs_nl    = F_buoy_nl - F_buoy_eq;

% Linear restoring force for comparison
F_hs_lin   = -Khs * z_range;

% Local (tangent) stiffness: dF/dz at each point
% Analytical: K(z) = rho*g*pi*a^2*(1 - z^2/c^2)
K_tangent  = rho * g * pi * a^2 * (1 - (z_range/c).^2);
K_tangent(abs(z_range) > c) = 0;   % outside ellipsoid

% Secant stiffness: F(z)/z at each point
K_secant        = F_hs_nl ./ z_range;
K_secant(z_range == 0) = Khs;      % avoid division by zero at origin

%% ====== Error Analysis ======
% Force error
F_error_abs = F_hs_nl - F_hs_lin;                          % N
F_error_pct = 100 * F_error_abs ./ max(abs(F_hs_nl), 1);  % %

% Stiffness error (tangent)
K_error_pct = 100 * (K_tangent - Khs) / Khs;              % %

%% ====== Print Table at Key Displacements ======
z_table = [0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.25, 2.5];

fprintf('\n=== Stiffness Error Table ===\n');
fprintf('%-12s %-14s %-14s %-14s %-14s\n', ...
        'z (m)', 'K_lin (N/m)', 'K_tang (N/m)', 'K_sec (N/m)', 'Error (%)');
fprintf('%s\n', repmat('-', 1, 70));

for z = z_table
    K_t = rho * g * pi * a^2 * (1 - (z/c)^2);
    F_nl = ellipsoid_buoyancy(z, a, c, rho, g) - F_buoy_eq;
    if abs(z) > 1e-6
        K_s = F_nl / z;
    else
        K_s = Khs;
    end
    err = 100 * (K_t - Khs) / Khs;
    fprintf('%-12.3f %-14.1f %-14.1f %-14.1f %-14.1f\n', ...
             z, Khs, K_t, K_s, err);
end

%% ====== Wave Condition Specific Analysis ======
% Your specific wave conditions
Hs_list = [0.8222, 2.0, 3.0];   % m — test multiple sea states
Tp_list = [6.0,    8.0, 9.0];   % s

fprintf('\n=== Wave Condition Error Analysis ===\n');
fprintf('%-8s %-8s %-12s %-14s %-14s %-12s\n', ...
        'Hs (m)', 'Tp (s)', 'A (m)', 'K_lin (N/m)', 'K_sec (N/m)', 'Error (%)');
fprintf('%s\n', repmat('-', 1, 70));

for i = 1:length(Hs_list)
    Hs = Hs_list(i);
    A  = Hs / 2;   % wave amplitude

    % Secant stiffness at wave amplitude
    F_at_A = ellipsoid_buoyancy(A, a, c, rho, g) - F_buoy_eq;
    K_s    = F_at_A / A;
    err    = 100 * (K_s - Khs) / Khs;

    fprintf('%-8.4f %-8.1f %-12.4f %-14.1f %-14.1f %-12.2f\n', ...
             Hs, Tp_list(i), A, Khs, K_s, err);
end

%% ====== Figure 1: Force Comparison ======
figure('Name', 'Nonlinear vs Linear Restoring Force', ...
       'Position', [100 100 900 600])

subplot(2,1,1)
plot(z_range, F_hs_nl/1e3,  'b',   'LineWidth', 2, ...
     'DisplayName', 'Nonlinear (exact)')
hold on
plot(z_range, F_hs_lin/1e3, 'r--', 'LineWidth', 2, ...
     'DisplayName', 'Linear BEM')
xline(0,  'k:', 'LineWidth', 1)
yline(0,  'k:', 'LineWidth', 1)
xline( Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'DisplayName', sprintf('A = %.2f m (Hs=%.2f m)', Hs_list(1)/2, Hs_list(1)))
xline(-Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'HandleVisibility', 'off')
xlabel('Displacement \$z\$ (m)',        'interpreter', 'latex')
ylabel('Restoring Force (kN)', 'interpreter', 'latex')
title('Hydrostatic Restoring Force',  'interpreter', 'latex')
legend('Location', 'northwest',       'interpreter', 'latex')
grid on
xlim([-c c])

subplot(2,1,2)
plot(z_range, F_error_abs/1e3, 'k', 'LineWidth', 2)
xline( Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'DisplayName', sprintf('A = %.2f m', Hs_list(1)/2))
xline(-Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'HandleVisibility', 'off')
yline(0, 'k:', 'LineWidth', 1)
xlabel('Displacement \$z\$ (m)',              'interpreter', 'latex')
ylabel('Force Error (kN)', 'interpreter', 'latex')
title('Absolute Error: Nonlinear - Linear', 'interpreter', 'latex')
legend('interpreter', 'latex')
grid on
xlim([-c c])

%% ====== Figure 2: Stiffness Comparison ======
figure('Name', 'Stiffness Comparison', ...
       'Position', [100 100 900 600])

subplot(2,1,1)
plot(z_range, K_tangent/1e3, 'b',   'LineWidth', 2, ...
     'DisplayName', 'Tangent stiffness \$K(z)\$')
hold on
plot(z_range, K_secant/1e3,  'm--', 'LineWidth', 2, ...
     'DisplayName', 'Secant stiffness \$F(z)/z\$')
yline(Khs/1e3, 'r--', 'LineWidth', 2, ...
      'DisplayName', 'Linear BEM \$K_{hs}\$')
xline( Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'DisplayName', sprintf('\$A\$ = %.2f m', Hs_list(1)/2))
xline(-Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'HandleVisibility', 'off')
xlabel('Displacement \$z\$ (m)',       'interpreter', 'latex')
ylabel('Stiffness (kN/m)',           'interpreter', 'latex')
title('Hydrostatic Stiffness vs Displacement', 'interpreter', 'latex')
legend('Location', 'south',          'interpreter', 'latex')
grid on
xlim([-c c])

subplot(2,1,2)
plot(z_range, K_error_pct, 'b', 'LineWidth', 2)
hold on
xline( Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'DisplayName', sprintf('\$A\$ = %.2f m (Hs=%.2fm)', ...
       Hs_list(1)/2, Hs_list(1)))
xline(-Hs_list(1)/2, 'g--', 'LineWidth', 1.5, ...
       'HandleVisibility', 'off')
yline(0, 'k:', 'LineWidth', 1)
xlabel('Displacement \$z\$ (m)',          'interpreter', 'latex')
ylabel('Stiffness Error (\%)',           'interpreter', 'latex')
title('Tangent Stiffness Error vs Linear BEM', 'interpreter', 'latex')
legend('interpreter', 'latex')
grid on
xlim([-c c])

%% ====== Figure 3: Impact on Resonant Frequency ======
figure('Name', 'Resonant Frequency Shift', ...
       'Position', [100 100 900 400])

w         = hydro.simulation_parameters.w(:);
mass      = rho * V0;
addedMass = squeeze(hydro.hydro_coeffs.added_mass.all(3,3,:)) * rho;

K_range  = linspace(0.5*Khs, 1.5*Khs, 500);
omega_r  = zeros(size(K_range));

for i = 1:length(K_range)
    Gi    = -(w.^2).*(mass + addedMass) + K_range(i);
    phase = angle(Gi) * 180/pi;

    % Check there is actually a zero crossing before interpolating
    if any(phase > 0) && any(phase < 0)
        try
            omega_r(i) = interp1(phase, w, 0, 'linear');
        catch
            omega_r(i) = NaN;
        end
    else
        omega_r(i) = NaN;
    end
end

% Remove NaNs before plotting and interpolating
valid      = ~isnan(omega_r);
K_valid    = K_range(valid);
omega_valid = omega_r(valid);

% Check we have enough valid points
fprintf('Valid resonant frequency points: %d / %d\n', sum(valid), length(K_range));

% Interpolate only on valid points
K_at_A    = interp1(z_range, K_secant, Hs_list(1)/2, 'linear');
omega_FDm = interp1(K_valid, omega_valid, Khs,     'linear');
omega_NL  = interp1(K_valid, omega_valid, K_at_A,  'linear');

plot(K_valid/Khs, omega_valid/(2*pi), 'b', 'LineWidth', 2)
hold on
xline(1.0,        'r--', 'LineWidth', 2, ...
      'DisplayName', 'Linear \$K_{hs}\$')
xline(K_at_A/Khs, 'g--', 'LineWidth', 2, ...
      'DisplayName', sprintf('Nonlinear \$K_{sec}\$ at A=%.2fm', Hs_list(1)/2))
xlabel('\$K_{eq} / K_{hs}\$',        'interpreter', 'latex')
ylabel('Resonant Frequency (Hz)',   'interpreter', 'latex')
title('Resonant Frequency vs Equivalent Stiffness', 'interpreter', 'latex')
legend('interpreter', 'latex', 'Location', 'northwest')
grid on

fprintf('\n=== Resonant Frequency Shift ===\n')
fprintf('FDm resonant frequency  = %.4f Hz (%.4f rad/s)\n', ...
         omega_FDm/(2*pi), omega_FDm)
fprintf('Nonlinear resonant freq = %.4f Hz (%.4f rad/s)\n', ...
         omega_NL/(2*pi),  omega_NL)
fprintf('Shift                   = %.4f Hz (%.2f%%)\n', ...
        (omega_NL - omega_FDm)/(2*pi), ...
        100*(omega_NL - omega_FDm)/omega_FDm)
end

%% ====== Helper: Ellipsoid Buoyancy Force ======
function F = ellipsoid_buoyancy(z_disp, a, c, rho, g)
% Compute buoyancy force for half-submerged ellipsoid
% displaced by z_disp from equilibrium (positive = upward)
%
% Ellipsoid equation: x^2/a^2 + y^2/a^2 + z'^2/c^2 = 1
% At equilibrium: center at z'=0, waterline at z'=0
% (half submerged — lower hemisphere)
%
% After displacement z_disp:
% waterline is at z' = -z_disp relative to ellipsoid center
% submerged region: z' from -c to -z_disp

z_wl     = -z_disp;              % waterline in body frame
z_bottom = -c;
z_top    = min(z_wl, c);         % can't go above top of ellipsoid
z_top    = max(z_top, -c);       % can't go below bottom

if z_top <= z_bottom
    F = 0;   % fully emerged
    return
end

% Integrate cross-sectional area
z_vec = linspace(z_bottom, z_top, 2000);
A_cs  = pi * a^2 * max(1 - (z_vec/c).^2, 0);
V_sub = trapz(z_vec, A_cs);

F = rho * g * V_sub;
end