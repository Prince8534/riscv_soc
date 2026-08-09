#define GPIO_REG        (*(volatile unsigned int *)0x40000000)
#define UART_DATA_REG   (*(volatile unsigned int *)0x40000004)
#define UART_STATUS_REG (*(volatile unsigned int *)0x40000008)

// Send a single character over UART
void uart_putc(char c) {
    // Poll bit 0 of UART_STATUS_REG until tx_busy is 0
    while (UART_STATUS_REG & 0x01);
    UART_DATA_REG = c;
}

// Send a null-terminated string over UART
void uart_puts(const char *str) {
    while (*str) {
        uart_putc(*str++);
    }
}

int main() {
    GPIO_REG = 0x00000005;

    // Print text string over UART
    uart_puts("HELLO RISC-V!\n");

    GPIO_REG = 0x000000FF;

    while (1) {
        // Loop forever
    }

    return 0;
}
