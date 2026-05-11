clear; clc; close all;

%% PHYSICAL CONSTANTS

rho = 1025;   % Density of seawater (kg/m^3)
g   = 9.81;   % Gravitational acceleration (m/s^2)

%% BASE BUOY GEOMETRY

R  = 2;       % Radius of the cylindrical buoy (m)
d  = 1.5;     % Draft (submerged depth of the buoy) (m)
Ca = 1.0;     % Added mass coefficient, Represents additional inertia from surrounding water accelerating with the buoy
Bpto = 50000; % Power Take-Off (PTO) damping coefficient (Ns/m), Models energy extraction mechanism

%% DERIVED GEOMETRIC & PHYSICAL PROPERTIES

Aw = pi*R^2;  % Waterplane area (m^2)
V  = pi*R^2*d;% Displaced volume (m^3)
m  = rho*V;   % Structural mass (kg), assuming neutral buoyancy
ma = Ca*m;    % Added mass (kg), extra effective mass due to acceleration of surrounding fluid
mtotal = m + ma;  % Total oscillating mass (kg)
k_hydro = rho*g*Aw; % Hydrostatic stiffness (N/m)

%% WAVE CONDITIONS
h = 50;             % Water depth (m)
A = 1.0;            % Wave amplitude (m)
T = 4;              % Initial wave period (s)
omega = 2*pi/T;     % angular frequency of the wave (rad/s)

%% FROUDE–KRYLOV FORCE (SIMPLIFIED)

t = linspace(0,60,1000);   % Time vector over 60 s with enough resolution for smooth oscillations
eta = A*sin(omega*t);      % Sinusoidal wave elevation representing surface motion
F_fk = rho*g*Aw*eta;       % Simplified FK force proportional to wave elevation and waterplane area

% Plot time-varying excitation force on the buoy
figure
plot(t,F_fk,'LineWidth',2)
xlabel('Time (s)')
ylabel('Force (N)')
title('Froude–Krylov Force (Simplified)')
grid on

%% HEAVE SOLUTION

% Solves the heave ODE and returns time, motion, average power, and instantaneous power
[t_sol,z_sol,P_avg,P] = solveHeave(mtotal,Bpto,k_hydro,A,omega,1,120,T);

% Extract vertical displacement from solution vector
z = z_sol(:,1);

% Plot buoy vertical motion over time
figure
plot(t_sol,z,'LineWidth',2)
xlabel('Time (s)')
ylabel('Heave (m)')
title('Buoy Motion')
grid on

% Plot instantaneous power extracted by the PTO system
figure
plot(t_sol,P,'LineWidth',2)
xlabel('Time (s)')
ylabel('Power (W)')
title(['Instantaneous Power (Avg = ',num2str(P_avg,'%.0f'),' W)'])
grid on

%% NATURAL FREQUENCY CHECK

omega_n = sqrt(k_hydro/mtotal); % angular frequency
T_n = 2*pi/omega_n;             % Corresponding natural period of oscillation (s)

fprintf('\nNatural frequency: %.3f rad/s (T = %.2f s)\n',omega_n,T_n)
fprintf('Wave frequency:    %.3f rad/s\n\n',omega)

%% STUDY 1 – FREQUENCY RESPONSE

T_range = linspace(4,12,30);    % Range of wave periods used to analyse system response across frequencies

% Preallocate arrays for performance and to store results from each simulation
P_avg_array = zeros(size(T_range));
z_amp_array = zeros(size(T_range));
CWR_array   = zeros(size(T_range));
phase_array = zeros(size(T_range));

% Solve system response for each wave frequency
for i = 1:length(T_range)

    T_i = T_range(i);
    omega_i = 2*pi/T_i;

    k_i = solveDispersion(omega_i,h,g);

    [~,z_sol_i,P_avg_i,~] = solveHeave(mtotal,Bpto,k_hydro,A,omega_i,1,500,T_i);
    
% Store average power and steady-state motion amplitude
    P_avg_array(i) = P_avg_i;
    z_amp_array(i) = max(abs(z_sol_i(end-100:end,1)));

    cg = groupVelocity(omega_i,k_i,h);
    P_wave = 0.5*rho*g*A^2*cg;

% Capture Width Ratio = efficiency of energy extraction,
% simplified FK model can overestimate excitation
    CWR_array(i) = P_avg_i/(P_wave*2*R);

% Phase difference between excitation force and buoy response
    phase_array(i) = atan2(Bpto*omega_i,k_hydro-mtotal*omega_i^2);
end

%% Plots

% Heave amplitude vs wave period showing resonance behaviour
figure
plot(T_range,z_amp_array,'o-','LineWidth',2)
xlabel('Wave Period (s)')
ylabel('Amplitude (m)')
title('Heave Response')
grid on

% Average power output vs wave period to identify optimal operating conditions
figure
plot(T_range,P_avg_array/1000,'o-','LineWidth',2)
xlabel('Wave Period (s)')
ylabel('Power (kW)')
title('Power Absorption')
grid on

% Capture Width Ratio indicating efficiency of energy extraction
figure
plot(T_range,CWR_array*100,'o-','LineWidth',2)
xlabel('Wave Period (s)')
ylabel('CWR (%)')
title('Capture Width Ratio')
grid on

% Phase difference between excitation force and response across frequencies
figure
plot(T_range,rad2deg(phase_array),'o-','LineWidth',2)
xlabel('Wave Period (s)')
ylabel('Phase (deg)')
title('Phase Between Excitation and Response')
grid on

% Resonance
[~,idx] = max(P_avg_array);   % Find index of maximum average power across all wave periods
T_res_sim = T_range(idx);     % Corresponding wave period where resonance occurs

fprintf('Predicted resonance period: %.2f s\n',T_n)
fprintf('Simulated resonance period: %.2f s\n',T_res_sim)
fprintf('Agreement: %.1f%%\n\n', (1 - abs(T_n-T_res_sim)/T_n)*100)


%% STUDY 2 – PTO OPTIMISATION

% Convert resonant wave period to angular frequency
omega_res = 2*pi/T_res_sim;
k_res = solveDispersion(omega_res,h,g);

% Range of PTO damping values to evaluate power performance
Bpto_range = linspace(10000,200000,40);
P_avg_s2 = zeros(size(Bpto_range));

% Compute average power at resonance for each damping value
for i = 1:length(Bpto_range)
    [~,~,P_avg_s2(i),~] = solveHeave(mtotal,Bpto_range(i),k_hydro,A,omega_res,1,500,T_res_sim);
end

% Identify optimal damping that maximises power output
[P_max,idx2] = max(P_avg_s2);
B_opt = Bpto_range(idx2);

fprintf('Optimal PTO damping: %.0f Ns/m\n',B_opt)
fprintf('Peak power: %.2f kW\n\n',P_max/1000)

% Plot power vs damping to visualise optimal PTO setting
figure
plot(Bpto_range/1000,P_avg_s2/1000,'o-','LineWidth',2)
xlabel('PTO Damping (kNs/m)')
ylabel('Average Power (kW)')
title(['PTO Optimisation at T = ',num2str(T_res_sim,'%.2f'),' s'])
grid on

%% STUDY 3 – GEOMETRY COMPARISON

% Create figure for comparing heave amplitude across geometries
fig_amp  = figure; hold on; grid on;
title('Geometry Comparison – Heave Amplitude')
xlabel('Wave Period (s)')
ylabel('Amplitude (m)')

% Create figure for comparing power output across geometries
fig_pow  = figure; hold on; grid on;
title('Geometry Comparison – Power Absorption')
xlabel('Wave Period (s)')
ylabel('Average Power (kW)')

% Create figure for comparing energy capture efficiency (CWR)
fig_cwr  = figure; hold on; grid on;
title('Geometry Comparison – Capture Width Ratio')
xlabel('Wave Period (s)')
ylabel('CWR (%)')

% Define first buoy geometry (larger radius)
geometries(1).R = 2.0;
geometries(1).d = 1.5;
geometries(1).Ca = 1.0;
geometries(1).label = 'R = 2 m';

% Define second buoy geometry for comparison
geometries(2).R = 1.5;
geometries(2).d = 1.5;
geometries(2).Ca = 1.0;
geometries(2).label = 'R = 1.5 m';

% Select current geometry configuration
for g_idx = 1:length(geometries)
    geo = geometries(g_idx);

% Compute geometry-dependent physical properties

    Aw_g = pi*geo.R^2;
    V_g  = pi*geo.R^2*geo.d;
    m_g  = rho*V_g;
    ma_g = geo.Ca*m_g;
    mtotal_g  = m_g + ma_g;
    k_hydro_g = rho*g*Aw_g;

    % Output natural frequency to compare dynamic behaviour

    omega_n_g = sqrt(k_hydro_g/mtotal_g);
    fprintf('Geometry %s → ω_n = %.3f rad/s (T_n = %.2f s)\n', geo.label, omega_n_g, 2*pi/omega_n_g)

    % Storage for results across wave periods
    P_s3   = zeros(size(T_range));
    z_s3   = zeros(size(T_range));
    CWR_s3 = zeros(size(T_range));
    
    % Solve response for this geometry at each wave frequency
    for i = 1:length(T_range)

        T_i = T_range(i);
        omega_i = 2*pi/T_i;

        k_i = solveDispersion(omega_i,h,g);

        [~,z_sol_i,P_avg_i,~] = solveHeave( mtotal_g,Bpto,k_hydro_g,A,omega_i,1,500,T_i);
        % Store power output and steady-state motion amplitude

        P_s3(i) = P_avg_i;
        z_s3(i) = max(abs(z_sol_i(end-100:end,1)));

        cg_i = groupVelocity(omega_i,k_i,h);
        P_wave_i = 0.5*rho*g*A^2*cg_i;

        % Compute efficiency for this geometry
        CWR_s3(i) = P_avg_i/(P_wave_i*2*geo.R);
    end

    % Add amplitude curve for this geometry
    figure(fig_amp)
    plot(T_range,z_s3,'LineWidth',2,'DisplayName',geo.label)

    % Add power curve for comparison
    figure(fig_pow)
    plot(T_range,P_s3/1000,'LineWidth',2,'DisplayName',geo.label)

    % Add efficiency curve for comparison
    figure(fig_cwr)
    plot(T_range,CWR_s3*100,'LineWidth',2,'DisplayName',geo.label)
end

% Display legend to distinguish different geometries on amplitude plot
figure(fig_amp); legend show

% Display legend for power comparison between geometries
figure(fig_pow); legend show
% Display legend for CWR comparison between geometries
figure(fig_cwr); legend show

% Print maximum average power achieved in frequency sweep
fprintf('Max power (Study 1): %.2f kW\n', max(P_avg_array)/1000)

% Print peak efficiency (Capture Width Ratio) from Study 1
fprintf('Max CWR: %.2f %%\n', max(CWR_array)*100)
