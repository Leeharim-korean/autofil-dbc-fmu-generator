# AUTOFIL: Auto Generator for FIL Node FMUs

An automated pipeline that generates **FMU-based Interaction Layer (FIL) Node** models from CAN DBC files for time-synchronized multi-vECU co-simulation in virtual Hardware-in-the-Loop (vHIL) environments.

## Overview

In traditional HIL workflows, engineers manually extract message and signal definitions from DBC files and map them to real-time variable channels — a repetitive, error-prone process. AUTOFIL eliminates this bottleneck by automatically parsing DBC files and generating FIL Node FMUs that reproduce CAN network behavior in a virtual environment.

The generated FIL Nodes integrate with **Renode-based virtual ECUs** and **MasterSim** co-simulation master to form a complete vHIL environment, enabling early-stage network integration testing without physical ECU hardware.

### Key Features

- **DBC-driven automation**: Parse DBC files and auto-generate per-ECU Simulink models and C source code
- **Cyclic & event-triggered message support**: Separate Tx/Rx paths for periodic and event-based CAN traffic
- **CAN / CAN FD timing model**: 3-phase frame timing calculation (Arbitration / Data / Trailing) with BRS support
- **Priority-based message scheduling**: Min-heap arbitration buffer ensures CAN ID priority ordering
- **FMI 2.0 Co-Simulation export**: Generated models are exported as standalone FMU packages

## Project Structure

```
AUTOFIL/
├── master_pipeline.m              # Entry point
├── parse_dbc.m                    # Regex-based DBC parser
│
├── pipeline/                      # Three-stage pipeline
│   ├── step1_dbc_to_json.m        #   DBC -> JSON conversion
│   ├── step2_json_to_workspace_can_arrays.m  #   JSON -> workspace variables
│   └── step3_workspace_to_FILNode_generate.m #   Workspace -> Simulink model
│
├── src/                           # C/H source for FMU internals
│   ├── fmu_can_1.c/h              #   CAN bus arbitration & transmission (with BRS)
│   ├── fmu_can_1_no_brs.c/h       #   Backward-compatible version (BRS=1 assumed when fd=1)
│   ├── can_buf.c/h                #   Circular queue for Tx/Rx buffering
│   ├── Pack_ver2.c/h              #   Signal -> CAN frame serialization
│   ├── Unpack_ver2.c/h            #   CAN frame -> signal deserialization
│   ├── Initialize_ver2.c/h        #   System initialization
│   ├── Pack_Tx_Counter_ver2.c/h   #   Transmission counter management
│   └── gen_src/                   #   Auto-generated per-ECU source code
│
├── input/                         # Pipeline inputs
│   ├── dbc/                       #   CAN database files (.dbc) [excluded — see note below]
│   └── json/                      #   Intermediate JSON representations
│
├── output/                        # Pipeline outputs
│   ├── fmu_linux/                 #   Linux FMU packages
│   ├── fmu_windows/               #   Windows FMU packages
│   ├── slx/                       #   Generated Simulink models
│   └── json/                      #   Generated JSON files
│
├── export_scripts/                # FMU export configuration
│   ├── exportFMUS_script_R2024a.m
│   ├── exportFMUS_script_R2023a.m
│   └── preCheckFMU_custom.m
│
├── reference/                     # Reference Simulink models
└── archive/                       # Legacy code and debug utilities
```

## Pipeline

The auto-generation process consists of three stages:

```
┌─────────┐     Step 1      ┌──────────┐     Step 2      ┌────────────┐     Step 3      ┌──────────┐
│ DBC     │ ──────────────> │  JSON    │ ──────────────> │ Workspace  │ ──────────────> │ Simulink │
│ File    │   parse_dbc()   │ (message │   per-ECU       │ Variables  │   auto-generate │ .slx +   │
│         │                 │  -oriented)│  Tx/Rx split   │ (Cyclic/   │   model skeleton│ .fmu     │
└─────────┘                 └──────────┘                 │  Event)    │                 └──────────┘
                                                         └────────────┘
```

**Step 1** converts the raw DBC file into a structured, message-oriented JSON representation.

**Step 2** reorganizes the JSON into per-ECU workspace arrays, classifying messages as Cyclic or Event-triggered (NoMsgSendType).

**Step 3** consumes the workspace variables to auto-generate a Simulink model per ECU, including:
- Input constants and internal logic subsystems
- CANPackEnqueue subsystems (Tx path) with C Caller blocks
- CANUnpack subsystems (Rx path) with configurable delay
- Dequeue + Encoder assembly with CAN ID priority scheduling
- Initialization and transmission counter blocks

## Quick Start

### Prerequisites

- MATLAB R2023a or later (R2024a recommended)
- Simulink
- Simulink Coder (for FMU export)

### Usage

```matlab
% Run full pipeline with defaults
master_pipeline()

% Specify a custom DBC file
master_pipeline('dbc', 'input/dbc/Project.dbc')

% Run only Step 1 (DBC -> JSON)
master_pipeline('step', 1)

% Set simulation step size to 100 us
master_pipeline('FixedStep_us', 100)
```

### FMU Export

After generating Simulink models, export them as FMUs:

```matlab
% Configure and export (R2024a)
run('export_scripts/exportFMUS_script_R2024a.m')
```

## CAN Frame Timing Model

The FIL Node's bus FMU (`fmu_can_1.c`) models CAN/CAN FD frame transmission delay based on the physical bit-level structure.

### Classic CAN

| Frame Type | Total Bits |
|------------|-----------|
| Standard (11-bit ID) | SOF(1) + ID(11) + RTR(1) + IDE(1) + r(1) + DLC(4) + DATA(dlc\*8) + CRC(15) + DEL(1) + ACK(1) + DEL(1) + EOF(7) = **44 + dlc\*8** |
| Extended (29-bit ID) | SOF(1) + ID(11) + SRR(1) + IDE(1) + extID(18) + RTR(1) + r0(1) + r1(1) + DLC(4) + DATA(dlc\*8) + CRC(15) + DEL(1) + ACK(1) + DEL(1) + EOF(7) = **64 + dlc\*8** |

All bits transmitted at the nominal bit rate.

### CAN FD (ISO 11898-1:2015)

| Phase | Standard | Extended | Bit Rate |
|-------|----------|----------|----------|
| **Arbitration** | SOF(1)+ID(11)+RRS(1)+IDE(1)+FDF(1)+r0(1)+BRS(1) = **17** | SOF(1)+ID(11)+RRS(1)+IDE(1)+extID(18)+FDF(1)+r0(1)+BRS(1) = **35** | Nominal |
| **Data** | ESI(1)+DLC(4)+DATA(dlc\*8)+Stuff(4)+CRC(21)+DEL(1) = **31 + dlc\*8** | *(same)* | Fast (if BRS=1) |
| **Trailing** | ACK(1)+DEL(1)+EOF(7) = **9** | *(same)* | Nominal |

Two source variants are provided:
- `fmu_can_1.c/h` — explicit `brs` field in frame struct and function signatures
- `fmu_can_1_no_brs.c/h` — backward-compatible; assumes BRS=1 when fd=1

## Co-Simulation Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                    MasterSim (FMI Co-Simulation Master)            │
│                                                                     │
│  ┌──────────────┐   ┌──────────────┐         ┌──────────────┐      │
│  │ FIL Node FMU │   │ Controller   │  socket │  Virtual ECU │      │
│  │ (ECU3)       │   │ FMU          │◄───────►│  (Renode)    │      │
│  └──────┬───────┘   └──────────────┘         │  ECU1        │      │
│         │                                     └──────────────┘      │
│  ┌──────┴───────┐                                                   │
│  │  BUS FMU     │   ┌──────────────┐         ┌──────────────┐      │
│  │              │   │ Controller   │  socket │  Virtual ECU │      │
│  └──────┬───────┘   │ FMU          │◄───────►│  (Renode)    │      │
│         │           └──────────────┘         │  ECU2        │      │
│  ┌──────┴───────┐                            └──────────────┘      │
│  │ FIL Node FMU │                                                   │
│  │ (ECU4)       │                                                   │
│  └──────────────┘                                                   │
└─────────────────────────────────────────────────────────────────────┘
```

FIL Nodes replace vECUs for nodes where only network behavior (not binary execution) is needed, reducing socket-communication overhead and improving scalability.


## DBC Files

The `input/dbc/` directory is **not included** in this repository. DBC files contain vehicle network definitions that are proprietary to the original equipment manufacturer (OEM) or organization and cannot be distributed publicly.

To use this pipeline, supply your own `.dbc` file and place it under `input/dbc/`. An example structure can be found in `input/json/` to understand the expected signal and message format.

```matlab
% Point the pipeline to your own DBC file
master_pipeline('dbc', 'input/dbc/YourNetwork.dbc')
```

## License

This project is provided for academic and research purposes.
