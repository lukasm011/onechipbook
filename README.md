# ONECHIPBOOK

This project aims to implement a RiscV CPU and SoC for the OneChipBook.

## SoC Overview

//WIP//
A UART Module is underway. 


## CPU Overview

The CPU is built on the RiscV ISA with the RV32I instruction set. It is, as of now, a multicycle implementation.
All RV32I instructions except ecall and ebreak are implemented.
To get started:
Install required tools:
- Verilator
- A RiscV toolchain of your choice (don't forget to change the toolchain name in the sim/test_sw/ makefile!)
- Spike (Official RiscV simulation tool)
- Python3 (also needs to be set in makefile)
- Make
Verify all required tools are installed by doing:
```
$ cd sim/test_sw/
$ python3 test_scripts/rvtestrunner.py
```
The output should consist of Tried with X, followed by Test X passed, with X being the instruction name.
