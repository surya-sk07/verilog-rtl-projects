# Verilog RTL Projects

A collection of synthesizable Verilog RTL designs and testbenches covering communication protocols, memory interfaces, and hardware accelerators.

## Projects

### Communication Protocols & Interfaces
| Module | Folder | Description |
| :--- | :--- | :--- |
| **AXI4-Lite Slave** | `axi4_lite/` | AXI4-Lite slave interface with read/write channels and testbench |
| **SPI Master & Slave** | `spi/` | SPI master, mock sensor slave, and sensor controller system |
| **UART Transmitter** | `uart/` | UART TX module with loopback/verification testbench |
| **PS/2 Receiver & Decoder** | `ps2/` | PS/2 keyboard protocol receiver and scan-code decoder |

### Compute & Hardware Accelerators
| Module | Folder | Description |
| :--- | :--- | :--- |
| **4×4 Systolic Array** | `systolic_array/` | Output-stationary 4×4 matrix multiplication array (`pe.v`, `systolic_array_4x4.v`) |
| **CORDIC Engine** | `cordic/` | Iterative and pipelined CORDIC architectures with testbenches |
| **3×3 Image Filter** | `image_filter/` | Gaussian/Sobel 3×3 image filter pipeline with Python image helper (`make_img.py`) |

### Memory & Digital Logic
| Module | Folder | Description |
| :--- | :--- | :--- |
| **FIFOs** | `fifo/` | Synchronous and asynchronous FIFO designs |
| **Ring Counter** | `ring_counter/` | Ring counter module and testbench |

## Simulation & Verification
Simulated using **Icarus Verilog** (`iverilog`) / **Verilator** and **GTKWave**.

For the `image_filter` project, generate the PGM input before running the testbench:
```bash
cd image_filter
python make_img.py