# CVSD Fall 2025 Final Project: BCH Decoder

This project implements a high-performance, low-power BCH Decoder.

## Project Specifications

The goal of this project is to implement a **BCH Decoder** capable of decoding the following BCH codes:
- **(63, 51)**
- **(255, 239)**
- **(1023, 983)**

The decoder supports two decoding modes:
1.  **Hard-Decision Decoding**
2.  **Soft-Decision Decoding** (Chase Algorithm)

## Interface

| Signal Name | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| **clk** | Input | 1 | System Clock |
| **rstn** | Input | 1 | Active-Low Reset |
| **mode** | Input | 1 | Decoding Mode (0: Hard, 1: Soft) |
| **code** | Input | 2 | BCH Code Select |
| **set** | Input | 1 | Configuration Set Enable |
| **idata** | Input | 64 | Input Data |
| **ready** | Output | 1 | System Ready |
| **finish** | Output | 1 | Decoding Finished |
| **odata** | Output | 10 | Output Data (Error Location) |

## I. Architecture & Algorithms

### 1. Banked Memory Architecture
To address the routing congestion and area overhead of a monolithic register file, the design employs a **Banked Memory Architecture**.
- **Implementation**: The register file is partitioned into 8 independent banks.
- **Benefit**: This allows parallel access for the Input and Soft Decode stages without complex multiplexing logic, reducing cell area by ~51% compared to earlier versions and improving timing.

### 2. Joint Syndrome & Chien Search Unit
- **Parallel MPCN Chains**: Implements a joint architecture for Syndrome calculation and Chien search using parallel MPCN (Massive Parallel Computational Node) chains.
- **Split-Chain Optimization**: Applied optimization to the Chien search kernel to eliminate long critical paths, enabling high-speed operation.
- **Aggressive Clock Gating**: The Chien Search logic is disabled during the Syndrome calculation phase to save power.

### 3. Berlekamp-Massey Algorithm Unit
The AlgorithmPB module efficiently solves the key equation $\Lambda(x)S(x) \equiv \Omega(x) \pmod{x^{2t}}$ to find error locations.
- **Iterative FSM**: Uses a sequential Finite State Machine with 4 states (`S_IDLE`, `S_CALC_D`, `S_UPDATE`, `S_DONE`) to handle the recursive algorithm.
- **In-Place Update**: Updates polynomials $\sigma(x)$ and $\sigma_{\rho}(x)$ in place using shared arithmetic resources, saving area.
- **Multi-Mode Support**: Configurable for different BCH codes (e.g., (63,51), (255,239), (1023,983)).
- **Resources**: Uses purely combinational GF inversion lookup tables to avoid iterative inversion latency.

### 3. Soft-Decision Architecture
A dedicated hardware pipeline supports soft-decision decoding by identifying the least reliable bits (smallest LLR magnitudes) for candidate generation (Chase algorithm).

#### Find Two Min (mVG Module)
- **Hierarchical Tree**: Uses a pipelined sorting tree structure (`mVG_2` -> `mVG_4` -> `mVG_8`) to process 8 LLR values per cycle.
- **Global Accumulation**: Separates local batch sorting from global state retention. An `Accumulator_Unit` updates the global top-2 minimums as data streams in, enabling scalability for any codeword length.

#### Winner Decision Unit (Soft Decision)
- **Algorithmic Optimization**: Selectively accumulates LLR scores to avoid unnecessary toggling.
- **Power Efficiency**: This targeted optimization significantly reduces dynamic switching activity.

#### Test Pattern Generation
- **On-the-Fly Generation**: Generates candidate codewords without storing multiple frame copies.
- **Chase Strategy**: Supports 4 test patterns controlled by a counter:
    - **Pattern 0**: Original hard-decision bits.
    - **Pattern 1**: Flip bit at index `min1`.
    - **Pattern 2**: Flip bit at index `min2`.
    - **Pattern 3**: Flip both `min1` and `min2`.

## II. APR Results & Layout

### Timing Closure
- **Target**: Initial synthesis target was 4.5 ns.
- **Optimization**: Post-route analysis revealed critical paths in Register-to-Output (`reg2out`). We inserted dedicated output registers and applied **Interactive ECO** (Cell Upsizing) to fix timing violations.
- **Final Result**: Achieved a clock period of **4.0 ns** (250 MHz) with clean Setup/Hold reports.

### Physical Statistics
- **Core Area**: 684,772 $\mu m^2$
- **Total Area**: Significantly more efficient than baseline (~16% reduction) due to banked memory architecture.
- **Layout**:

![Layout View](images/layout.png)

## III. Performance Evaluation

| Metric | Value |
| :--- | :--- |
| **Clock Period** | 4.0 ns |
| **Speed** | 250 MHz |
| **Area** | 684,772 $\mu m^2$ |
| **Power** | 0.0256 W (25.6 mW) |

- **Speed**: 250 MHz frequency meets high-throughput requirements, enabled by Split-Chain Chien search and deep pipelining.
- **Power**: **25.6 mW** dynamic power, achieved through **Aggressive Clock Gating** (disabling inactive modules like Chien Search during Syndrome calculation) and algorithmic optimizations in the Winner Decision Unit.


## Directory Structure

- **01_RTL/**: Verilog Source Code.
- **02_SYN/**: Synthesis scripts and reports.
- **04_APR/**: P&R scripts (Cadence Innovus).
- **114-1_final_note_v2.pdf**: Project requirements and notes.
- **team027_report.pdf**: Detailed final report.

## Report

For a comprehensive analysis of the architecture, algorithms, and results, please refer to:
- [team027_report.pdf](team027_report.pdf)
