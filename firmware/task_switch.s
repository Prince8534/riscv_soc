.global task_switch
.text

task_switch:
    /* 1. Allocate 64 bytes on the current stack */
    addi sp, sp, -64

    /* 2. Push Return Address and Callee-Saved Registers */
    sw   ra,   0(sp)
    sw   s0,   4(sp)
    sw   s1,   8(sp)
    sw   s2,  12(sp)
    sw   s3,  16(sp)
    sw   s4,  20(sp)
    sw   s5,  24(sp)
    sw   s6,  28(sp)
    sw   s7,  32(sp)
    sw   s8,  36(sp)
    sw   s9,  40(sp)
    sw   s10, 44(sp)
    sw   s11, 48(sp)

    /* 3. Save current Stack Pointer into old_tcb->sp */
    sw   sp, 0(a0)

    /* 4. Load new Stack Pointer from new_tcb->sp */
    lw   sp, 0(a1)

    /* 5. Pop Return Address and Callee-Saved Registers */
    lw   ra,   0(sp)
    lw   s0,   4(sp)
    lw   s1,   8(sp)
    lw   s2,  12(sp)
    lw   s3,  16(sp)
    lw   s4,  20(sp)
    lw   s5,  24(sp)
    lw   s6,  28(sp)
    lw   s7,  32(sp)
    lw   s8,  36(sp)
    lw   s9,  40(sp)
    lw   s10, 44(sp)
    lw   s11, 48(sp)

    /* 6. Deallocate 64 bytes from the new stack */
    addi sp, sp, 64

    /* 7. Jump to the restored task */
    ret
