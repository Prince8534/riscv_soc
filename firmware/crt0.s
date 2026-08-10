.section .text.init, "ax"
.global _start

_start:
    j reset_handler        /* 0x00: Normal Boot Vector */

.org 0x10                  /* 0x10: Hardware Trap Vector (Crash Handler) */
trap_catcher:
    /* If the CPU crashes, print '!' to the UART so we know */
    li t0, 0x40000004
    li t1, 33              /* ASCII '!' */
    sw t1, 0(t0)
1:  j 1b                   /* Freeze forever */

reset_handler:
    li sp, 8192            /* Initialize stack */
    jal main
1:  j 1b
