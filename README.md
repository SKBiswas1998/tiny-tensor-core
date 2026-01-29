# Tiny Tensor Core

An educational tensor core implementation featuring a 4x4 systolic array for matrix multiplication, designed to be extended into a multi-GPU cluster.

## Project Goals

1. **Phase 1**: Single 4x4 systolic array tensor core (INT8, 32-bit accumulator)
2. **Phase 2**: Integration with tiny-gpu architecture  
3. **Phase 3**: 2x2 GPU cluster with mesh NoC interconnect
4. **Phase 4**: Ring AllReduce for distributed training

## Architecture
```
┌─────────────────────────────────────────┐
│           Tensor Core Top               │
│  ┌─────────────────────────────────┐   │
│  │     4x4 Systolic Array          │   │
│  │  ┌────┬────┬────┬────┐         │   │
│  │  │ PE │ PE │ PE │ PE │ ← Weights│   │
│  │  ├────┼────┼────┼────┤         │   │
│  │  │ PE │ PE │ PE │ PE │         │   │
│  │  ├────┼────┼────┼────┤         │   │
│  │  │ PE │ PE │ PE │ PE │         │   │
│  │  ├────┼────┼────┼────┤         │   │
│  │  │ PE │ PE │ PE │ PE │         │   │
│  │  └────┴────┴────┴────┘         │   │
│  │    ↑ Activations    ↓ Results  │   │
│  └─────────────────────────────────┘   │
│  ┌─────────────┐ ┌─────────────────┐   │
│  │ Controller  │ │ Weight Buffer   │   │
│  │ (FSM)       │ │ Act Buffer      │   │
│  └─────────────┘ └─────────────────┘   │
└─────────────────────────────────────────┘
```

## Features

- **Weight-Stationary Dataflow**: Weights preloaded, activations stream through
- **INT8 Multiplication**: 8-bit signed inputs
- **32-bit Accumulation**: Prevents overflow for large matrix chains
- **Skewed Input**: Proper diagonal wavefront for systolic operation

## Building & Simulation
```bash
# Windows (PowerShell) - requires iverilog and sv2v
.\scripts\build.ps1
.\scripts\run_test.ps1
```

## Directory Structure
```
tiny-tensor-core/
├── src/
│   ├── pe/           # Processing Element
│   ├── array/        # Systolic Array
│   ├── controller/   # FSM Controller
│   ├── memory/       # Buffers and scratchpads
│   └── top/          # Top-level integration
├── test/             # Testbenches
├── build/            # Compiled outputs
├── docs/             # Documentation
└── scripts/          # Build scripts
```

## References

- Google TPU v1 Architecture
- Berkeley Gemmini
- NVIDIA Tensor Core Architecture

## License

MIT License
