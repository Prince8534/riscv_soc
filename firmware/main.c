#include <stdarg.h>

#define GPIO_REG        (*(volatile unsigned int *)0x40000000)
#define UART_DATA_REG   (*(volatile unsigned int *)0x40000004)
#define UART_STATUS_REG (*(volatile unsigned int *)0x40000008)
#define TIMER_REG       (*(volatile unsigned int *)0x4000000C)
#define UART_RX_REG     (*(volatile unsigned int *)0x40000010)

// --- UART DRIVERS ---

void uart_putc(char c) {
    while (UART_STATUS_REG & 0x01);
    UART_DATA_REG = c;
}

void uart_puts(const char *str) {
    while (*str) uart_putc(*str++);
}

char uart_getc(void) {
    unsigned int val;
    do {
        val = UART_RX_REG;
    } while ((val & 0x100) == 0);
    return (char)(val & 0xFF);
}

// --- PRINTF & NUMBER UTILITIES ---

void print_hex(unsigned int num) {
    const char hex_chars[] = "0123456789ABCDEF";
    uart_puts("0x");
    for (int i = 7; i >= 0; i--) {
        uart_putc(hex_chars[(num >> (i * 4)) & 0x0F]);
    }
}

unsigned int udiv10(unsigned int n) {
    unsigned int q = 0, r = 0;
    for (int i = 31; i >= 0; i--) {
        r = (r << 1) | ((n >> i) & 1);
        if (r >= 10) { r -= 10; q |= (1 << i); }
    }
    return q;
}

unsigned int umod10(unsigned int n) {
    unsigned int r = 0;
    for (int i = 31; i >= 0; i--) {
        r = (r << 1) | ((n >> i) & 1);
        if (r >= 10) r -= 10;
    }
    return r;
}

void print_dec(int num) {
    if (num == 0) { uart_putc('0'); return; }
    if (num < 0) { uart_putc('-'); num = -num; }
    char buf[10];
    int i = 0;
    unsigned int unum = num;
    while (unum > 0) {
        buf[i++] = '0' + umod10(unum);
        unum = udiv10(unum);
    }
    while (i > 0) uart_putc(buf[--i]);
}

void mini_printf(const char *format, ...) {
    va_list args;
    va_start(args, format);
    while (*format) {
        if (*format == '%') {
            format++;
            switch (*format) {
                case 'c': uart_putc((char)va_arg(args, int)); break;
                case 's': {
                    char *s = va_arg(args, char *);
                    uart_puts(s ? s : "(null)");
                    break;
                }
                case 'd':
                case 'i': print_dec(va_arg(args, int)); break;
                case 'x':
                case 'p': print_hex(va_arg(args, unsigned int)); break;
                case '%': uart_putc('%'); break;
                default:  uart_putc('%'); uart_putc(*format); break;
            }
        } else {
            uart_putc(*format);
        }
        format++;
    }
    va_end(args);
}

// --- STRING & COMMAND PARSER ---

int streq(const char *s1, const char *s2) {
    while (*s1 && (*s1 == *s2)) { s1++; s2++; }
    return (*s1 == *s2);
}

int starts_with(const char *str, const char *prefix) {
    while (*prefix) {
        if (*str++ != *prefix++) return 0;
    }
    return 1;
}

unsigned int parse_hex(const char *str) {
    unsigned int val = 0;
    while (*str) {
        char c = *str++;
        if (c >= '0' && c <= '9') val = (val << 4) | (c - '0');
        else if (c >= 'a' && c <= 'f') val = (val << 4) | (c - 'a' + 10);
        else if (c >= 'A' && c <= 'F') val = (val << 4) | (c - 'A' + 10);
        else if (c == ' ' || c == 'x' || c == 'X') continue;
        else break;
    }
    return val;
}

void process_command(char *cmd) {
    if (streq(cmd, "help")) {
        uart_puts("Available commands:\n");
        uart_puts("  help        - Display this menu\n");
        uart_puts("  time        - Read hardware cycle counter\n");
        uart_puts("  gpio <hex>  - Write value to GPIO register\n");
        uart_puts("  peek <hex>  - Inspect 32-bit memory address\n");
        uart_puts("  exit        - Terminate simulation\n");
    } 
    else if (streq(cmd, "time")) {
        mini_printf("Timer Register: %d cycles (%x)\n", TIMER_REG, TIMER_REG);
    } 
    else if (starts_with(cmd, "gpio ")) {
        unsigned int val = parse_hex(cmd + 5);
        GPIO_REG = val;
        mini_printf("GPIO output set to %x\n", val);
    } 
    else if (starts_with(cmd, "peek ")) {
        unsigned int addr = parse_hex(cmd + 5);
        volatile unsigned int *ptr = (volatile unsigned int *)addr;
        mini_printf("Read Memory [0x%x] = 0x%x\n", addr, *ptr);
    } 
    else if (streq(cmd, "exit")) {
        uart_puts("Exiting Shell...\n");
        GPIO_REG = 0xFF;
    } 
    else if (cmd[0] != '\0') {
        mini_printf("Unknown command: '%s'. Type 'help' for command list.\n", cmd);
    }
}

// --- MAIN CLI LOOP ---

int main(void) {
    char line_buf[64];
    int idx = 0;

    uart_puts("\n=========================================\n");
    uart_puts("   RISC-V SoC Interactive Shell (CLI)   \n");
    uart_puts("=========================================\n");
    uart_puts("Type 'help' for commands.\n\n$ ");

    while (1) {
        char c = uart_getc();

        if (c == '\r' || c == '\n') {
            uart_puts("\n");
            line_buf[idx] = '\0';
            process_command(line_buf);
            idx = 0;
            if (GPIO_REG != 0xFF) {
                uart_puts("$ ");
            }
        } 
        else if (c == '\b' || c == 127) { // Backspace
            if (idx > 0) {
                idx--;
                uart_puts("\b \b");
            }
        } 
        else if (idx < 63) {
            line_buf[idx++] = c;
            uart_putc(c); // Echo back character
        }
    }

    return 0;
}
