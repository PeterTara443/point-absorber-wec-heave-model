# point-absorber-wec-heave-model
Final year mechanical engineering project investigating the hydrodynamic response and power absorption of a point absorber wave energy converter using a simplified time-domain MATLAB model.
## Software Requirements

- MATLAB R2025b
- No additional toolboxes required (if true)

The project was developed and tested using MATLAB R2025b.
## Project Structure

The MATLAB model is split into separate functions for clarity and maintainability:

- `main.m` — Main simulation script and parametric studies
- `solveHeave.m` — Solves the heave motion equation
- `solveDispersion.m` — Solves the wave dispersion relation
- `groupVelocity.m` — Calculates wave group velocity

This modular structure improves readability and allows individual components of the numerical model to be tested independently.
## Running the Model

1. Open the project folder in MATLAB R2025b
2. Ensure all `.m` files are located in the same directory
3. Open and run:

```matlab
main.m
