# CVSD Fall 2025 HW2: RISC-V Core Design

This project contains the Verilog implementation of a single-cycle RISC-V Core supporting both Integer (RV32I subset) and Single-Precision Floating-Point (RV32F subset) instructions.

## Overview

The core implements a subset of the RISC-V instruction set architecture, integrated with a Floating-Point Unit (FPU).

### Features
- **Architecture**: Single-cycle RISC-V
- **Data Width**: 32-bit
- **Address Width**: 32-bit
- **Floating Point**: IEEE 754 Single-Precision (Round to Nearest Even)

## Interface

| Signal Name | Direction | Width | Description |
|---|---|---|---|
| `i_clk` | Input | 1 | System Clock |
| `i_rst_n` | Input | 1 | Active-low Asynchronous Reset |
| `o_status` | Output | 3 | Instruction Status / Type |
| `o_status_valid`| Output | 1 | Status Valid Signal |
| `o_addr` | Output | 32 | Memory Address |
| `o_wdata` | Output | 32 | Memory Write Data |
| `o_we` | Output | 1 | Memory Write Enable |
| `i_rdata` | Input | 32 | Memory Read Data |

## Supported Instructions

### Integer Instructions (RV32I Subset)
- **Arithmetic**: `ADD` (via `ADDI` logic/R-type), `SUB`, `ADDI`, `AUIPC`
- **Logical**: `SLT`, `SRL`
- **Memory**: `LW`, `SW`
- **Branch/Jump**: `BEQ`, `BLT`, `JALR`
- **Control**: `EOF` (End of File / Simulation)

### Floating-Point Instructions (RV32F Subset)
- **Arithmetic**: `FSUB`, `FMUL`
- **Conversion**: `FCVT.W.S` (Float to Signed Integer)
- **Memory**: `FLW`, `FSW`
- **Classification**: `FCLASS` (Classify Floating-Point Number)

## Directory Structure

- **01_RTL/**
  - `core.v`: Main RISC-V Core logic.
  - `fp_alu.v`: Floating-Point ALU implementation.
  - `alu.v`: Integer ALU implementation (if separate).
  - `rtl.f`: File list for simulation.
- **Docs**
  - `1141_HW2_v4.pdf`: Assignment specification and requirements.
  - `1141_hw2_note_v5.pdf`: Supplementary notes.

## Memory Map
- **ADDR_START**: `0x0000_0000`
- **ADDR_END**:   `0x0000_1FFF` (8 KB)
