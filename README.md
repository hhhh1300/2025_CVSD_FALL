# Computer-Aided VLSI System Design (CVSD) - Fall 2025

This repository contains the coursework and final project for the CVSD course at National Taiwan University (NTU), Graduate Institute of Electronics Engineering.

## Course Overview

The course covers digital system design, verification, synthesis, and physical design, leading to a complete chip implementation.

---

## Assignments

### [HW1: ALU Design](hw1/README.md)
- **Description**: Implementation of a versatile Arithmetic Logic Unit (ALU).
- **Features**: Supports integer arithmetic, logic operations, count leading zeros, and endian conversion.

### [HW2: Single-Cycle RISC-V Core](hw2/README.md)
- **Description**: Design of a single-cycle implementation of a RISC-V processor.
- **Features**: Supports a subset of the **RV32I** (Integer) and **RV32F** (Floating-Point) instruction sets, including data processing, branching, and memory access instructions.

### [HW3: Image Processing Accelerator](hw3/README.md)
- **Description**: An accelerator for barcode detection and convolution operations.
- **Key Optimizations**:
    - **Parallel Computation**: 4 sets of convolution units for high throughput.
    - **Window Buffer**: Reduces memory bandwidth usage by reusing pixel data.
    - **8-Bank SRAM**: Maximizes data fetching efficiency.
- **Performance**: Rank 15/230.

### [HW4: IoT Data Fusion](hw4/README.md)
- **Description**: A multi-function accelerator for IoT applications.
- **Functions**:
    - **DES Encryption/Decryption**: 16-round shared datapath architecture.
    - **CRC Generation**: LUT-based parallel calculation.
    - **Sorting**: On-the-fly Binary Insertion Sort.
- **Performance**: Rank 16/230.

### [HW5: Automatic Place and Route (APR)](hw5/README.md)
- **Description**: Physical Implementation flow using Cadence Innovus.
- **Results**: Achieved timing closure (5ns clock) with 0 DRC/LVS violations.
- **Strategy**: Optimized floorplan with SRAMs placed at corners to ease routing congestion.

---

## Final Project: Low-Power BCH Decoder

### [Project Link](final/team027_final/README.md)

- **Goal**: High-performance BCH Decoder for NAND Flash Error Correction.
- **Specs**: Supports **(63, 51)**, **(255, 239)**, and **(1023, 983)** BCH codes.
- **Comparison**:
    - **Architecture**: Transitioned to a **Banked Memory Architecture** (~51% area reduction).
    - **Power**: **25.6 mW** (Dynamic), achieved via aggressive clock gating and algorithmic optimizations in the Soft-Decision unit.
- **Layout**:

![Layout](final/team027_final/images/layout.png)