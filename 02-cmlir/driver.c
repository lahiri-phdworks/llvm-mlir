#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
extern int32_t f(int32_t x);

int main(void) {
    int32_t x;
    while (scanf("%" SCNd32, &x) == 1)
        printf("%" PRId32 "\n", f(x));
    return 0;
}
