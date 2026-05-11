function k = solveDispersion(omega,h,g)
% Solves the wave dispersion relation for wavenumber k in finite depth

    % Initial guess assuming deep water conditions
    k = omega^2/g;

    % Iteratively update k using dispersion relation: omega^2 = gk tanh(kh)
    for iter = 1:100
        k = omega^2/(g*tanh(k*h));
    end
end