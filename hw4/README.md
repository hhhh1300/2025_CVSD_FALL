# CVSD Fall 2025 HW4: IoT Data Fusion

This project implements an IoT Data Fusion (IOTDF) accelerator that performs encryption/decryption, data integrity checking, and data sorting.

## Overview

The design supports three main functions selectable via `fn_sel`:
1.  **DES Encryption/Decryption** (`F1`/`F2`): 64-bit Data Encryption Standard.
2.  **CRC Generation** (`F3`): Cyclic Redundancy Check with polynomial $x^3 + x^2 + 1$.
3.  **Sorting** (`F4`): Sorting of 128-bit data (16 bytes).

## Interface

| Signal Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| **clk** | Input | 1 | System Clock |
| **rst** | Input | 1 | Active-High Reset |
| **in_en** | Input | 1 | Input Enable |
| **iot_in** | Input | 8 | Input Data (Byte) |
| **fn_sel** | Input | 3 | Function Select (001: Enc, 010: Dec, 011: CRC, 100: Sort) |
| **busy** | Output | 1 | System Busy |
| **valid** | Output | 1 | Output Valid |
| **iot_out** | Output | 128 | Output Data |

## Optimizations

1.  **Iterative DES Architecture**:
    - Implemented a **shared datapath for 16 rounds** of DES operations. This significantly reduces the area compared to a fully unrolled architecture while maintaining sufficient throughput.
    - Resource sharing between encryption and decryption modes further minimizes logic utilization.

2.  **Precomputed CRC Calculation**:
    - Utilized a **Look-up Table (LUT) approach** for CRC generation. The contribution of each input byte to the final CRC checksum is determined by its position and precomputed values, allowing for efficient parallel calculation in a single cycle per byte.

3.  **On-the-Fly Sorting**:
    - Implemented **Binary Insertion Sort** to process data as it arrives. This "sort-as-you-go" strategy hides the sorting latency within the data input cycles, allowing the result to be ready immediately after the last byte is received.


## Directory Structure

- **01_RTL/**
  - `IOTDF.v`: Main RTL code.
  - `rtl_01.f`: File list for simulation.
- **Docs**
  - `1141_hw4.pdf`: Assignment specification.
  - `1141_hw4_note-2.pdf`: Supplementary notes.
- **Feedback**
  - `r14943059_hw4_feedback.txt`: Feedback and performance report.

## Performance & Feedback

Please refer to the feedback file for detailed test results and scores:
- **Report**: [r14943059_hw4_feedback.txt](r14943059_hw4_feedback.txt)
- **Rank**: 16/230 (Total Rank)