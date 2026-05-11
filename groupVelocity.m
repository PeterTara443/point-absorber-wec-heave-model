function cg = groupVelocity(omega,k,h)
% Computes wave group velocity in finite water depth

    % Finite-depth group velocity expression based on dispersion relation
    cg = (omega/(2*k))*(1 + (2*k*h/sinh(2*k*h)));
end