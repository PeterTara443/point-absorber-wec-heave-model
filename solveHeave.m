function [t_sol,z_sol,P_avg,P] = solveHeave(m,B,k,A,omega,corr,t_end,T)
% Solves the heave motion ODE and computes instantaneous and average power

    % Initial conditions: zero displacement and velocity
    z0 = [0;0];

    % Solve second-order ODE using ode45 (converted to two first-order equations)
    [t_sol,z_sol] = ode45(@(t,z)[
        z(2);
        (k*A*sin(omega*t)*corr - B*z(2) - k*z(1))/m
        ],[0 t_end],z0);

    % Extract velocity from solution
    zdot = z_sol(:,2);

    % Instantaneous power extracted by PTO damping
    P = B*zdot.^2;

    % Determine number of points corresponding to final wave cycles
    N = round(length(t_sol)/(t_end/T));

    % Limit averaging window to last few cycles only
    N = min(3*N,length(P)-1);

    % Compute average power over steady-state portion
    P_avg = mean(P(end-N:end));
end