#include <stdarg.h>

#define GPIO_REG        (*(volatile unsigned int *)0x40000000)
#define UART_DATA_REG   (*(volatile unsigned int *)0x40000004)
#define UART_STATUS_REG (*(volatile unsigned int *)0x40000008)

void uart_putc(char c) {
    while (UART_STATUS_REG & 0x01);
    UART_DATA_REG = c;
}

void uart_puts(const char *str) {
    while (*str) uart_putc(*str++);
}

#define NUM_TASKS   2
#define STACK_SIZE  256

typedef struct {
    unsigned int *sp;
} TCB_t;

unsigned int task1_stack[STACK_SIZE];
unsigned int task2_stack[STACK_SIZE];

TCB_t tcb[NUM_TASKS];
int current_task; // Left uninitialized globally to avoid .bss trap

extern void task_switch(TCB_t *old_tcb, TCB_t *new_tcb);

void task_yield(void) {
    int prev_task = current_task;
    current_task = (current_task == 0) ? 1 : 0;
    task_switch(&tcb[prev_task], &tcb[current_task]);
}

void task_create(int id, void (*task_func)(void), unsigned int *stack_buf) {
    unsigned int *sp = stack_buf + STACK_SIZE;
    sp -= 16;
    for (int i = 0; i < 16; i++) sp[i] = 0;
    sp[0] = (unsigned int)task_func;
    tcb[id].sp = sp;
}

void task1(void) {
    while (1) {
        uart_puts("[TASK 1] Reading sensor data... Done!\n");
        for (volatile int i = 0; i < 5; i++); // Super-fast delay
        task_yield();
    }
}

void task2(void) {
    int led_state = 0; // Explicitly initialized inside the function
    while (1) {
        uart_puts("[TASK 2] Updating GPIO LED outputs... Done!\n");
        led_state ^= 0x0F;
        GPIO_REG = led_state; 
        for (volatile int i = 0; i < 5; i++); // Super-fast delay
        task_yield();
    }
}

int main(void) {
    // Explicitly write 0 to RAM at startup to overwrite simulation garbage
    current_task = 0; 

    uart_puts("\n=========================================\n");
    uart_puts("   RISC-V Mini-RTOS Cooperative Scheduler \n");
    uart_puts("=========================================\n\n");

    task_create(0, task1, task1_stack);
    task_create(1, task2, task2_stack);

    uart_puts("Starting Scheduler...\n\n");

    TCB_t dummy_tcb;
    task_switch(&dummy_tcb, &tcb[0]);

    while (1);
    return 0;
}
