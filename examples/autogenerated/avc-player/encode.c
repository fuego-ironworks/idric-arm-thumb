/* Host-only H.264 fixture writer. The player never sees the reconstructed
 * file. FFmpeg decodes the compressed bytes independently for comparison. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum {
    width = 320, height = 240, samples = width * height,
    picture_size = samples * 3 / 2, frames = 150,
    columns = width / 16, blocks = samples / 256
};

typedef struct {
    int x, y; /* in whole luma pixels */
} vector;

typedef struct {
    vector motion;
    int pcm;
    int level[16]; /* raster order, one signed DC coefficient per 4x4 */
} macroblock;

static macroblock row_data[blocks];
static uint8_t source[picture_size], previous[picture_size], current[picture_size];
static FILE *stream;
static unsigned pending, used, zeros;
static unsigned literals, skipped, displaced, corrected, dense_context;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "AVC fixture: %s\n", message);
        exit(1);
    }
}

static void byte(unsigned value) {
    check(fputc((int)value, stream) != EOF, "cannot write stream");
}

static void start(unsigned header) {
    check(used == 0, "unaligned NAL");
    byte(0); byte(0); byte(0); byte(1); byte(header);
    zeros = 0;
}

/* Insert prevention bytes only into the payload. Alignment and bit lengths
 * are measured before insertion, including the I_PCM samples. */
static void escaped(unsigned value) {
    if (zeros == 2 && value <= 3) {
        byte(3);
        zeros = 0;
    }
    byte(value);
    zeros = value == 0 ? zeros + 1 : 0;
}

static void bits(unsigned count, unsigned value) {
    while (count) {
        pending = pending * 2 + ((value >> --count) & 1);
        if (++used == 8) {
            escaped(pending);
            pending = used = 0;
        }
    }
}

static void ue(unsigned value) {
    unsigned prefix = 0;
    for (unsigned n = value + 1; n > 1; n >>= 1) ++prefix;
    bits(prefix, 0);
    bits(prefix + 1, value + 1);
}

static void se(int value) {
    ue((unsigned)(value > 0 ? 2 * value - 1 : -2 * value));
}

static void align_zero(void) {
    if (used) bits(8 - used, 0);
}

static void end(void) {
    bits(1, 1);
    align_zero();
}

static void parameters(void) {
    start(0x67);
    bits(8, 66); bits(8, 0xc0); bits(8, 21);
    ue(0); ue(0); ue(2); ue(1); /* SPS 0, 4-bit frame_num, POC type 2, one reference */
    bits(1, 0); ue(columns - 1); ue(height / 16 - 1);
    bits(4, 13); /* progressive, direct inference, uncropped, VUI */
    bits(5, 1); /* timing only */
    bits(32, 1); bits(32, 30); bits(5, 16); /* 15 Hz, no HRD or restrictions */
    end();

    start(0x68);
    ue(0); ue(0); bits(2, 0); ue(0); /* PPS 0, SPS 0, CAVLC, one group */
    ue(0); ue(0); bits(3, 0); /* one active reference, no weighting */
    se(-10); se(0); se(0); /* QP 16 */
    bits(3, 4); /* deblocking control present */
    end();
}

static void slice(int number) {
    start(number ? 0x41 : 0x65);
    ue(0); ue(number ? 0 : 2); ue(0);
    bits(4, (unsigned)number & 15);
    if (number) {
        bits(3, 0); /* default reference list, no reordering or adaptive marking */
    } else {
        ue(0); bits(2, 0); /* IDR id 0, no marking flags */
    }
    se(0); ue(1); /* unchanged QP, deblocking disabled */
}

static int median(int a, int b, int c) {
    if (a > b) { int swap = a; a = b; b = swap; }
    return b < c ? b : (a < c ? c : a);
}

static int zero(vector v) { return v.x == 0 && v.y == 0; }

static int uses_reference(const macroblock *m) { return m && !m->pcm; }

static vector prediction(int i, int *can_skip) {
    const macroblock *a = i % columns ? row_data + i - 1 : NULL;
    const macroblock *b = i >= columns ? row_data + i - columns : NULL;
    const macroblock *c = b ? b + (i % columns == columns - 1 ? -1 : 1) : NULL;
    vector z = {0, 0};
    vector av = a ? a->motion : z, bv = b ? b->motion : z, cv = c ? c->motion : z;
    vector p = {median(av.x, bv.x, cv.x), median(av.y, bv.y, cv.y)};
    if (uses_reference(a) + uses_reference(b) + uses_reference(c) == 1)
        p = uses_reference(a) ? av : (uses_reference(b) ? bv : cv);
    *can_skip = !a || !b || (uses_reference(a) && zero(av)) ||
                (uses_reference(b) && zero(bv)) || zero(p);
    return p;
}

/* Search the reconstructed reference, never the original previous picture.
 * A two-pixel step keeps both colour planes on their integer grids. */
static vector search(int x, int y) {
    vector best = {0, 0};
    int cost = 256 * 256 * 256;
    int origin = y * width + x;
    for (int dy = -12; dy <= 12; dy += 2) {
        if (y + dy < 0 || y + dy > height - 16) continue;
        for (int dx = -12; dx <= 12; dx += 2) {
            if (x + dx < 0 || x + dx > width - 16) continue;
            int error = (dx || dy) ? 160 + 2 * (abs(dx) + abs(dy)) : 0;
            for (int r = 0; r < 16 && error < cost; r += 2) {
                int k = origin + r * width;
                for (int s = 0; s < 16; s += 2)
                    error += abs(source[k + s] - previous[k + s + dy * width + dx]);
            }
            if (error < cost) {
                cost = error;
                best = (vector){dx, dy};
            }
        }
    }
    return best;
}

static uint8_t clip(int n) {
    return (uint8_t)(n < 0 ? 0 : n > 255 ? 255 : n);
}

static int plane_index(int plane, int x, int y) {
    return plane ? samples + (plane - 1) * samples / 4 + (y / 2) * (width / 2) + x / 2
                 : y * width + x;
}

static void literal(int x, int y) {
    align_zero();
    for (int plane = 0; plane < 3; ++plane) {
        int size = plane ? 8 : 16;
        int k = plane_index(plane, x, y);
        for (int r = 0; r < size; ++r, k += size * columns) {
            for (int s = 0; s < size; ++s)
                escaped(current[k + s] = source[k + s]);
        }
    }
    ++literals;
}

/* QP 16 maps each signed DC level to 64 times that level before
 * normalization. The inverse transform therefore adds a constant integer
 * to every sample in its 4x4 block. High-error areas refresh as I_PCM. */
static void reconstruct(macroblock *m, int x, int y) {
    vector v = m->motion = search(x, y);
    int shift = v.x + v.y * width;
    int error = 0;
    for (int block = 0; block < 16; ++block) {
        int start_index = (y + 4 * (block / 4)) * width + x + 4 * (block % 4);
        int sum = 0;
        for (int r = 0; r < 4; ++r) {
            for (int s = 0; s < 4; ++s) {
                int k = start_index + r * width + s;
                sum += source[k] - previous[k + shift];
            }
        }
        int level = abs(sum) < 16 ? 0 : (abs(sum) + 8) / 16;
        if (level > 8) level = 8;
        m->level[block] = sum < 0 ? -level : level;
        for (int r = 0; r < 4; ++r) {
            for (int s = 0; s < 4; ++s) {
                int k = start_index + r * width + s;
                current[k] = clip(previous[k + shift] + m->level[block]);
                int delta = source[k] - current[k];
                error += delta * delta;
            }
        }
    }
    int colour_error = 0;
    for (int plane = 1; plane <= 2; ++plane) {
        int dst = plane_index(plane, x, y);
        int src = plane_index(plane, x + v.x, y + v.y);
        for (int r = 0; r < 8; ++r) {
            for (int s = 0; s < 8; ++s) {
                int k = r * (width / 2) + s;
                current[dst + k] = previous[src + k];
                int delta = source[dst + k] - current[dst + k];
                colour_error += delta * delta;
            }
        }
    }
    if (error > 256 * 100 || colour_error > 128 * 64) {
        m->pcm = 1;
        m->motion = (vector){0, 0};
    }
}

/* Every transformed block has at most one nonzero coefficient, except that
 * I_PCM contributes a count of 16. The averaged context reaches 8 exactly
 * when a directly adjacent macroblock across that edge used I_PCM. */
static void coefficients(int i) {
    const macroblock *m = row_data + i;
    for (int n = 0; n < 16; ++n) {
        int col = ((n >> 1) & 2) + (n & 1);
        int row = ((n >> 2) & 2) + ((n >> 1) & 1);
        int value = m->level[row * 4 + col];
        int dense = (!col && i % columns && row_data[i-1].pcm) ||
                    (!row && i >= columns && row_data[i-columns].pcm);
        if (dense) {
            bits(6, !value ? 3 : abs(value) == 1 ? 1 : 0);
            ++dense_context;
        } else if (!value) bits(1, 1);
        else if (abs(value) == 1) bits(2, 1);
        else bits(6, 5);
        if (value) {
            if (abs(value) == 1) bits(1, value < 0);
            else bits((unsigned)(2 * abs(value) - 3 + (value < 0)), 1);
            bits(1, 1); /* total_zeros = 0 */
        }
    }
}

static void picture(int number) {
    slice(number);
    memset(row_data, 0, sizeof row_data);
    unsigned run = 0;
    for (int i = 0; i < blocks; ++i) {
        int x = i % columns * 16, y = i / columns * 16;
        macroblock *m = row_data + i;
        int can_skip, any = 0;
        vector predictor = prediction(i, &can_skip);
        if (number) {
            reconstruct(m, x, y);
            for (int j = 0; j < 16; ++j) any |= m->level[j] != 0;
            if (can_skip && !m->pcm && zero(m->motion) && !any) {
                ++run;
                ++skipped;
                continue;
            }
            ue(run);
            run = 0;
        } else m->pcm = 1;
        if (m->pcm) {
            ue(number ? 30 : 25);
            literal(x, y);
        } else {
            ue(0); /* P_L0_16x16 */
            se(4 * (m->motion.x - predictor.x));
            se(4 * (m->motion.y - predictor.y));
            if (!zero(m->motion)) ++displaced;
            ue(any ? 11 : 0); /* inter CBP 15 or 0 */
            if (any) {
                se(0);
                coefficients(i);
                ++corrected;
            }
        }
    }
    if (run) ue(run);
    end();
    memcpy(previous, current, picture_size);
}

int main(int argc, char **argv) {
    check(argc == 4, "usage: encode camera.yuv camera.264 reconstructed.yuv");
    FILE *in = fopen(argv[1], "rb");
    stream = fopen(argv[2], "wb");
    FILE *out = fopen(argv[3], "wb");
    check(in && stream && out, "open");
    parameters();
    for (int n = 0; n < frames; ++n) {
        check(fread(source, 1, picture_size, in) == picture_size, "short input");
        picture(n);
        check(fwrite(current, 1, picture_size, out) == picture_size, "reconstruction");
    }
    check(fgetc(in) == EOF && !ferror(in), "long or unreadable input");
    check(!fclose(in) && !fclose(stream) && !fclose(out), "close");
    fprintf(stderr, "%u PCM, %u skipped, %u displaced, %u corrected, %u dense tokens\n",
            literals, skipped, displaced, corrected, dense_context);
}
