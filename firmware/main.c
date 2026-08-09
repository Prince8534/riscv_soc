#include <stdarg.h>

#define GPIO_REG        (*(volatile unsigned int *)0x40000000)
#define UART_DATA_REG   (*(volatile unsigned int *)0x40000004)
#define UART_STATUS_REG (*(volatile unsigned int *)0x40000008)

// Send a single character over UART
void uart_putc(char c) {
    while (UART_STATUS_REG & 0x01); // Wait while tx_busy == 1
    UART_DATA_REG = c;
}

// Send a null-terminated string over UART
void uart_puts(const char *str) {
    while (*str != '\0') {
        uart_putc(*str);
        str++;
    }
}

// Print an integer in decimal format
void print_dec(int num) {
    if (num == 0) {
        uart_putc('0');
        return;
    }

    if (num < 0) {
        uart_putc('-');
        num = -num;
    }

    char buf[10];
    int i = 0;

    // Convert digits in reverse order
    while (num > 0) {
        buf[i++] = '0' + (num % 10);
        num /= 10;
    }

    // Print digits in correct order
    while (i > 0) {
        uart_putc(buf[--i]);
    }
}

// Print an unsigned integer in 8-digit hexadecimal format
void print_hex(unsigned int num) {
    const char hex_chars[] = "0123456789ABCDEF";
    uart_puts("0x");

    // Extract each 4-bit nibble from MSB to LSB
    for (int i = 7; i >= 0; i--) {
        unsigned int nibble = (num >> (i * 4)) & 0x0F;
        uart_putc(hex_chars[nibble]);
    }
}

// Bare-Metal Formatted Printf
void mini_printf(const char *format, ...) {
    va_list args;
    va_start(args, format);

    while (*format != '\0') {
        if (*format == '%') {
            format++; // Move past '%'
            switch (*format) {
                case 'c': {
                    char c = (char)va_arg(args, int);
                    uart_putc(c);
                    break;
                }
                case 's': {
                    char *s = va_arg(args, char *);
                    if (s) uart_puts(s);
                    else   uart_puts("(null)");
                    break;
                }
                case 'd':
                case 'i': {
                    int d = va_arg(args, int);
                    print_dec(d);
                    break;
                }
                case 'x':
                case 'p': {
                    unsigned int x = va_arg(args, unsigned int);
                    print_hex(x);
                    break;
                }
                case '%': {
                    uart_putc('%');
                    break;
                }
                default: {
                    uart_putc('%');
                    uart_putc(*format);
                    break;
                }
            }
        } else {
            uart_putc(*format);
        }
        format++;
    }

    va_end(args);
}

int main() {
    GPIO_REG = 0x00000005;

    // Test mini_printf with different data types
    mini_printf("=== RISC-V BARE-METAL PRINTF TEST ===\n");
    mini_printf("String Output : %s\n", "Hello Bare-Metal!");
    mini_printf("Char Output   : %c\n", 'A');
    mini_printf("Decimal Num   : %d\n", -12345);
    mini_printf("Positive Num  : %d\n", 67890);
    mini_printf("GPIO Address  : %x\n", 0x40000000);
    mini_printf("GPIO Value    : %x\n", GPIO_REG);

    GPIO_REG = 0x000000FF;

    while (1) {
        // Loop forever
    }

    return 0;
}
