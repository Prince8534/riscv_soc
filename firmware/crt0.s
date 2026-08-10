.section .text.init, "ax"
.global _start

_start:
    j reset_handler        /* 0x00: Normal Boot Vector */

.org 0x10                  /* 0x10: PicoRV32 Hardware Trap Vector */
irq_entry:
    /* Allocate 80 bytes on stack to preserve ALL caller-saved registers */
    addi sp, sp, -80
    sw ra,  0(sp)
    sw t0,  4(sp)
    sw t1,  8(sp)
    sw t2, 12(sp)
    sw a0, 16(sp)
    sw a1, 20(sp)
    sw a2, 24(sp)
    sw a3, 28(sp)
    sw a4, 32(sp)
    sw a5, 36(sp)
    sw a6, 40(sp)
    sw a7, 44(sp)
    sw t3, 48(sp)
    sw t4, 52(sp)
    sw t5, 56(sp)
    sw t6, 60(sp)

    /* Preserve PicoRV32 internal return address (q0) */
    .insn r 0x0b, 5, 0, a0, x0, x0  /* getq a0, q0 */
    sw a0, 64(sp)

    /* Execute C Interrupt Service Routine */
    call isr

    /* Restore q0 register */
    lw a0, 64(sp)
    .insn r 0x0b, 6, 0, x0, a0, x0  /* setq q0, a0 */

    /* Restore ALL caller-saved registers */
    lw t6, 60(sp)
    lw t5, 56(sp)
    lw t4, 52(sp)
    lw t3, 48(sp)
    lw a7, 44(sp)
    lw a6, 40(sp)
    lw a5, 36(sp)
    lw a4, 32(sp)
    lw a3, 28(sp)
    lw a2, 20(sp) // Correct offset
    lw a2, 24(sp)
    lw a1, 20(sp)
    lw a0, 16(sp)
    lw t2, 12(sp)
    lw t1,  8(sp)
    lw t0,  4(sp)
    lw ra,  0(sp)
    addi sp, sp, 80

    /* Resume main() */
    .insn r 0x0b, 1, 0, x0, x0, x0  /* retirq */

reset_handler:
    li sp, 8192
    jal main
1:  j 1b
