# CVSD Fall 2025 HW3: Image Processing (Barcode & Convolution)

This project implements an image processing hardware accelerator capable of Barcode Detection and Image Convolution.

## Overview

The design processes a 64x64 input image stored in SRAM. It first detects specific barcode patterns and then performs 3x3 convolution with support for padding, stride, and dilation.

### Features
- **Barcode Detection**: Identifies 4 specific barcode patterns in the image.
- **Convolution**: 3x3 Convolution with configurable kernel, stride, and dilation.
- **Image Size**: 64x64 pixels (8 bits per pixel).

## Interface

| Signal Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| **i_clk** | Input | 1 | System Clock |
| **i_rst_n** | Input | 1 | Active-Low Reset |
| **i_in_valid** | Input | 1 | Input Data Valid |
| **i_in_data** | Input | 32 | Input Pixel Data |
| **o_in_ready** | Output | 1 | Ready for Input |
| **o_out_data1~4** | Output | 8 | Output Pixel Data (Parallel) |
| **o_out_addr1~4** | Output | 12 | Output Memory Address (Parallel) |
| **o_out_valid1~4** | Output | 1 | Output Valid (Parallel) |
| **o_exe_finish** | Output | 1 | Execution Finished |

## Optimizations

This design incorporates several architectural optimizations to achieve high performance:

1.  **Parallel Computation**:
    - The core utilizes **4 parallel 3x3 Convolution units** (`Convolution_3x3`), allowing it to process multiple pixels simultaneously and significantly increasing throughput.

2.  **Data Reuse with Window Buffer**:
    - A **5x8 Window Buffer** (`window_buffer`) is implemented to cache image pixels. This drastically reduces the number of SRAM read operations required for sliding window convolution, as pixels are shifted and reused across cycles.

3.  **Efficient Memory Access**:
    - The system leverages an **8-bank SRAM architecture**. This allows the design to fetch 8 pixels in a single cycle, keeping the parallel computation units fed with data and maximizing internal bandwidth.

4.  **DesignWare Library**:
    - Utilized **Synopsys DesignWare Library** components to optimize arithmetic and logic operations for better area and timing.

5.  **Pipelining**:
    - Implemented **pipeline stages** within the Convolution units to break down critical paths and improve maximum operating frequency.


## Directory Structure

- **01_RTL/**
  - `core.v`: Main accelerator logic including the window buffer and control state machine.
  - `rtl_01.f`: File list for simulation.
- **02_SYN/**: Synthesis scripts and reports.
- **03_GATE/**: Gate-level simulation files.
- **Docs**
  - `1141_hw3_v3.pdf`: Assignment specification.
  - `1141_hw3_note_v2.pdf`: Supplementary notes.
- **Feedback**
  - `r14943059_hw3_feedback.txt`: Feedback and performance report.

## Performance & Feedback

Please refer to the feedback file for detailed test results and scores:
- **Report**: [r14943059_hw3_feedback.txt](r14943059_hw3_feedback.txt)
- **Rank**: 15/230 (Total Rank)