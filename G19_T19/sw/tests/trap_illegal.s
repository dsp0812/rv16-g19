.section .text
.globl _start
_start:
    la   t0, trap_handler
    csrw mtvec, t0
    .word 0x00000000
hang:
    j    hang

trap_handler:
    csrr t3, mcause
    csrr t4, mepc
    addi t4, t4, 4
    csrw mepc, t4
    li   t1, 0x600D
    li   t2, 0x80FE
    sh   t1, 0(t2)
    mret
