OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY {
    /* 8 KB of On-Chip RAM starting at Address 0 */
    RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 8192
}

SECTIONS {
    /* 1. Executable Code */
    .text : {
        *(.text.init)  /* Boot code (crt0.s) must go first! */
        *(.text*)      /* All other C functions */
    } > RAM

    /* 2. Read-Only Data (Strings, Printf Formats, Constants) */
    .rodata : {
        *(.rodata*)
        *(.srodata*)   /* RISC-V specific small strings */
    } > RAM

    /* 3. Initialized Variables (e.g., int x = 5;) */
    .data : {
        *(.data*)
        *(.sdata*)
    } > RAM

    /* 4. Uninitialized Variables (e.g., int y;) */
    .bss : {
        *(.bss*)
        *(.sbss*)
        *(COMMON)
    } > RAM
}
