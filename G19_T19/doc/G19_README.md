# Group 19 - Task 19: Trap Controller (`trap_ctrl.v`)

## Overview
Combinational trap and interrupt controller for the RV16 processor. Evaluates synchronous exceptions, LSU misalignment/MMU/bus faults, CSR illegal access, and M/U-mode external/timer interrupts, while driving `trap_take`, `mret_take`, `csr_commit`, `trap_redirect`, and `trap_redirect_pc`.

## Verification
- Linted with Verilator (`-Wall`) with zero warnings.
- Tested with self-checking testbench `tb/tb_trap_ctrl.v` (`make test` -> `PASS`), covering exception priority, interrupt eligibility/gating, `mret_take`/`csr_commit` suppression on traps, redirect target selection, and 16,384 exhaustive control combinations with no `X` outputs.
- Assembly test cases placed in `sw/tests/trap_ecall.s`, `sw/tests/trap_illegal.s`, `sw/tests/trap_misaligned.s`, and `sw/tests/trap_timer.s`.

## Synthesis & Waveform
- Synthesis report: `doc/synth_50mhz.rpt`
- Waveform capture: `doc/waveform_t19.png`
