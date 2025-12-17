# CVSD Fall 2025 HW1: ALU Design

This project contains the Verilog implementation of an Arithmetic Logic Unit (ALU) for the CVSD Fall 2025 Homework 1 assignment.

## Overview

The ALU operates on **16-bit signed fixed-point numbers** (1 sign bit, 5 integer bits, 10 fractional bits) and supports various arithmetic and logic operations, including specialized functions like Taylor Series expansion for Sine and pattern matching.

### Data Format
- **Width**: 16 bits (`DATA_W`)
- **Format**: Signed Fixed-Point
  - **Integer Width**: 6 bits (`INT_W`)
  - **Fractional Width**: 10 bits (`FRAC_W`)

## Interface

| Signal Name | Direction | Width | Description |
|---|---|---|---|
| `i_clk` | Input | 1 | System Clock |
| `i_rst_n` | Input | 1 | Active-low Asynchronous Reset |
| `i_in_valid`| Input | 1 | Input Data Valid |
| `o_busy` | Output | 1 | Busy Signal (Module cannot accept new input) |
| `i_inst` | Input | 4 | Instruction Opcode |
| `i_data_a` | Input | 16 | Operand A |
| `i_data_b` | Input | 16 | Operand B |
| `o_out_valid`| Output | 1 | Output Data Valid |
| `o_data` | Output | 16 | Result Output |

## Instruction Set

The ALU supports the following usage via `i_inst`:

| Opcode | Mnemonic | Function | Description |
|---|---|---|---|
| `4'b0000` | **ADD** | Addition | Signed Addition with saturation |
| `4'b0001` | **SUB** | Subtraction | Signed Subtraction with saturation |
| `4'b0010` | **MAC** | Multiply-Accumulate | `Acc += A * B` with rounding and saturation |
| `4'b0011` | **SIN** | Sine (Taylor) | Taylor expansion (first 3 terms) of `sin(A)` |
| `4'b0100` | **B2G** | Binary to Gray | Converts Binary `A` to Gray Code |
| `4'b0101` | **LRCW** | LRCW | Bit permutation based on set bits |
| `4'b0110` | **ROR** | Rotate Right | Right rotate `A` by `B` positions |
| `4'b0111` | **CLZ** | Count Leading Zeros| Count leading zeros in `A` |
| `4'b1000` | **RVM** | Reverse Match4 | 4-bit pattern matching of `B` in `A` (Reversed) |
| `4'b1001` | **MAT** | Matrix Transpose | Transpose 8x8 matrix (input column-wise) |

## Directory Structure

- **01_RTL/**
  - `alu.v`: Main ALU design source code.
  - `rtl.f`: File list for simulation.
- **Docs**
  - `114-1_HW1.pdf`: Assignment specification.
  - `114-1_HW1_note.pdf`: Supplementary notes.
