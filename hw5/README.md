# CVSD Fall 2025 HW5: Automatic Place and Route (APR)

This project focuses on the Physical Design (P&R) flow using Cadence Innovus.

## APR Results

The design successfully passed both DRC and LVS checks with zero violations, achieving the target timing constraints.

### Physical Statistics
- **Die Area**: 1,349,232.52 $\mu m^2$
- **Core Area**: 1,002,329.98 $\mu m^2$
- **Clock Period**: 5 ns
- **Violations**:
    - **DRC**: 0
    - **LVS**: 0

## Floorplanning Strategy

### SRAM Placement
- **Strategy**: The 8 SRAM macros are distributed evenly across the four corners of the core (2 macros per corner).
- **Reasoning**: Placing large macros at the corners creates a large, contiguous central area for standard cells. This reduces placement congestion, simplifies power structure planning, and generally leads to better routing resource utilization, minimizing both DRC and timing violations.

![Layout View](./images/hw5_layout.png)

## Directory Structure

- `core.v`: Input Gate-level Netlist.
- `core.gds`: Final GDSII Layout stream.
- `report.pdf`: Detailed report including snapshots of layout, timing analysis, and verification results.
- `1141_hw5.pdf`: Assignment specification.

## Report

For detailed screenshots and analysis, please refer to:
- [report.pdf](report.pdf)
