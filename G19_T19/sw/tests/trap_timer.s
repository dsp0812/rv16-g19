.section .text
.globl _start
_start:
    la   t0, trap_handler
    csrw mtvec, t0
    li   t1, (1 << 7)
    csrs mie, t1
    csrsi mstatus, 0x8
wait_loop:
    j    wait_loop

trap_handler:
    csrr t3, mcause
    mret
