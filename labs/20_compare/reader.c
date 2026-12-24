// The digit reader in C, with exactly the same numbers as the circuit. For the ARM on the board:
//   gcc -O3 -mcpu=cortex-a53 -shared -fPIC -pthread -o reader.so reader.c
#include <stdint.h>
#include <pthread.h>
#include "weights.h"

static int one_picture(const uint8_t *pixel) {
  uint8_t pool[4][36];
  for (int k = 0; k < 4; k++) {
    uint8_t conv[12][12];
    for (int y = 0; y < 12; y++) {                       // layer 1: a line of 12 windows at a time
      int32_t sum[12];
      for (int x = 0; x < 12; x++) sum[x] = KERNEL_BIAS[0][k];
      for (int r = 0; r < 3; r++)
        for (int c = 0; c < 3; c++) {
          const uint8_t *p = pixel + 14 * (y + r) + c;
          int16_t w = KERNEL[k][3 * r + c];
          for (int x = 0; x < 12; x++) sum[x] += (int16_t)p[x] * w;
        }
      for (int x = 0; x < 12; x++) {
        int32_t v = sum[x] >> 8;
        v = v < 0 ? 0 : v;
        conv[y][x] = v > 255 ? 255 : v;
      }
    }
    for (int y = 0; y < 6; y++)                          // the largest of 2 x 2
      for (int x = 0; x < 6; x++) {
        uint8_t *a = &conv[2 * y][2 * x], *b = &conv[2 * y + 1][2 * x];
        uint8_t m = a[0] > a[1] ? a[0] : a[1], n = b[0] > b[1] ? b[0] : b[1];
        pool[k][6 * y + x] = m > n ? m : n;
      }
  }
  int16_t value[144];                                    // the order of the weights: four channels for each place
  for (int i = 0; i < 36; i++)
    for (int k = 0; k < 4; k++) value[4 * i + k] = pool[k][i];

  int best = 0;
  int32_t highest = 0;
  for (int d = 0; d < 10; d++) {                         // layer 2: ten sums of 144 products
    int32_t sum = BIAS[0][d];
    for (int i = 0; i < 144; i++) sum += value[i] * WEIGHT[d][i];
    if (d == 0 || sum > highest) { highest = sum; best = d; }
  }
  return best;
}

void read_digits(const uint8_t *pictures, uint8_t *digits, int n) {
  for (int i = 0; i < n; i++) digits[i] = one_picture(pictures + 196 * i);
}

// ---- the same on several processor cores ----
typedef struct { const uint8_t *pictures; uint8_t *digits; int n; } job_t;
static void *work(void *arg) { job_t *j = arg; read_digits(j->pictures, j->digits, j->n); return 0; }

void read_digits_threads(const uint8_t *pictures, uint8_t *digits, int n, int threads) {
  pthread_t id[16];
  job_t job[16];
  for (int t = 0; t < threads; t++) {
    int from = (int64_t)n * t / threads, to = (int64_t)n * (t + 1) / threads;
    job[t] = (job_t){pictures + 196 * (int64_t)from, digits + from, to - from};
    pthread_create(&id[t], 0, work, &job[t]);
  }
  for (int t = 0; t < threads; t++) pthread_join(id[t], 0);
}
