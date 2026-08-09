OUTPUT_ARCH( "riscv" )
ENTRY(_start)

MEMORY
{
    /* 8 KB RAM starting at address 0x00000000 */
    RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 8K
}

SECTIONS
{
    /* Code section */
    .text : {
        *(.text._start)  /* Ensure _start from crt0.s is at address 0x0 */
        *(.text*)
    } > RAM

    /* Read-only data (constants, strings) */
    .rodata : {
        *(.rodata*)
    } > RAM

    /* Initialized data variables */
    .data : {
        *(.data*)
    } > RAM

    /* Uninitialized data variables */
    .bss : {
        *(.bss*)
    } > RAM
}
