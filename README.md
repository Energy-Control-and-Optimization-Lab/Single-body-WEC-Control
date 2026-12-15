# WEC-Sim Control Strategy Evaluation

This repository contains various controllers implemented with Simulink and WEC-Sim for a point absorber wave energy converter (WEC). The controllers aim to maximize absorbed energy from incident waves by dynamically regulating the PTO (power take-off) system.

---

## Overview

The following control strategies are implemented:
- PI Reactive Control
- PI Velocity Tracking Control
- ST-SMC Velocity Tracking Control

## Requirements

Ensure the following software/tools are installed:

- MATLAB (R2020a or later)
- Simulink
- [WEC-Sim Toolbox](https://github.com/WEC-Sim/WEC-Sim)

## How to Run (not finished yet)

### 1. Clone the Repository

```bash
git clone https://github.com/Energy-Control-and-Optimization-Lab/Control-codesign-of-wave-energy-converters.git
cd Control-codesign-of-wave-energy-converters
```

### 2. Set Up WEC-Sim

In MATLAB, add WEC-Sim to your path:

```matlab
addpath('path_to_WEC-Sim')
```

### 3. Configure Simulation

Open and edit `wecSimInputFile.m`:

- Ensure correct paths to `.h5` and `.stl` files
- Choose wave type and characteristics (e.g., JONSWAP spectrum)

### 4. Run the Simulation (not correct)

```matlab
wecSim
```

Simulation results (heave motion, PTO force, absorbed energy, etc.) will be saved in the `Results/` folder.

---

## Output Data

- Time series of body motion
- PTO force and displacement
- Instantaneous and total absorbed power
- Plots and data files for comparison across controllers

---



---


---

## Contact
Arezoo.Hasankhani@unh.edu
