# CVSD Fall 2025 HW3: Image Processing (Barcode & Convolution)

This project implements an image processing hardware accelerator capable of Barcode Detection and Image Convolution.

## Overview

The design processes a 64x64 input image stored in SRAM. It first detects specific barcode patterns and then performs 3x3 convolution with support for padding, stride, and dilation.

### Features
- **Barcode Detection**: Identifies 4 specific barcode patterns in the image.
- **Convolution**: 3x3 Convolution with configurable kernel, stride, and dilation.
- **Image Size**: 64x64 pixels (8 bits per pixel).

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