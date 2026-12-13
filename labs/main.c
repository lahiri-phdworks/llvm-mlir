#include <stdint.h>
#include <stdio.h>
extern uint32_t f(uint32_t x);
int main(void) {
    for (uint32_t i = 0; i < 4; ++i)
        printf("f(%u) = %u\n", (unsigned)i, (unsigned)f(i));
}
