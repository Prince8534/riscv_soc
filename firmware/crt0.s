.section .text
.global _start

_start:
    # 1. Set Stack Pointer (sp) to the top of 8 KB RAM (0x00002000)
    # Stack grows downwards toward 0x00000000
    lui sp, %hi(0x00002000)
    addi sp, sp, %lo(0x00002000)

    # 2. Call main() function in main.c
    call main

    # 3. Infinite trap loop if main() ever returns
trap:
    j trap
