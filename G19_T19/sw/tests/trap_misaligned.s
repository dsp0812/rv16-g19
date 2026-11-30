.section .text
.globl _start
_start:
    la   t0, trap_handler
    csrw mtvec, t0
    li   t1, 0x0101
    lh   t2, 0(t1)
hang:
    j    hang

trap_handler:
    csrr t3, mcause
    csrr t4, mtval
    csrr t5, mepc
    addi t5, t5, 4
    csrw mepc, t5
    mret
