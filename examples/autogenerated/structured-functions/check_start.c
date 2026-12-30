/* Freestanding Linux caller for the generated video functions. */
#if defined(__aarch64__)
__asm__(".text\n.global _start\n_start:\n"
        "bl check_start\nmov x8, #93\nsvc #0\n");
#elif defined(__arm__)
__asm__(".text\n.thumb\n.global _start\n.thumb_func\n_start:\n"
        "bl check_start\nmovs r7, #1\nsvc #0\n");
#else
#error Expected ARMv7 or AArch64
#endif

typedef unsigned char byte;
extern unsigned find_start_code(const byte *input, unsigned length,
                                const byte *reference, byte *output);

/* Advance past a match, or skip 256 possible starts. Keep two bytes
   of overlap when the next window could complete a split prefix. */
static unsigned advance(const byte *input, unsigned length)
{
    unsigned offset = 0;
    while (offset < 256 && offset + 2 < length) {
        if (input[offset] == 0 && input[offset + 1] == 0 && input[offset + 2] == 1)
            break;
        ++offset;
    }
    const unsigned missing = offset == 256 || offset + 2 >= length;
    const byte initial = missing ? 0xa5 : (byte)~offset;
    byte guarded[3] = {0x63, initial, 0x92};
    const unsigned status = find_start_code(input, length, 0, guarded + 1);
    if (status != missing || guarded[0] != 0x63 || guarded[2] != 0x92 ||
        guarded[1] != (missing ? initial : offset)) return 0;
    return status ? 256 : guarded[1] + 3;
}

#ifdef STREAM_FILE
__asm__(".pushsection .rodata\nstream:\n.incbin \"" STREAM_FILE "\"\n"
        "stream_end:\n.balign 4\nstream_size:\n.long stream_end - stream\n.popsection\n");
extern const byte stream[];
extern const unsigned stream_size;
#else
extern unsigned sample_distance(const byte *input, unsigned length,
                                const byte *reference, byte *output);

static int check_distance(void)
{
    for (int left = 0; left < 256; ++left) {
        for (int right = 0; right < 256; ++right) {
            const byte pair[] = {left, right};
            const byte distance = left < right ? right - left : left - right;
            byte result = (byte)~distance;
            if (sample_distance(pair, 2, 0, &result) || result != distance) return 8;
        }
    }
    return 0;
}
#endif

int check_start(void)
{
    static const byte alphabet[4] = {0, 1, 3, 255};
    static const byte repeated[] = {0, 0, 1, 0, 0, 1};
    byte input[259];
    for (unsigned length = 0; length < 5; ++length)
        if (!advance(repeated, length)) return 1;
    if (!advance(repeated, sizeof repeated)) return 2;

    /* All five-byte words over an alphabet including the escape byte.
       For example, 03 03 00 01 ff catches a duplicated window byte. */
    for (unsigned code = 0; code < 1024; ++code) {
        for (unsigned index = 0; index < 5; ++index)
            input[index] = alphabet[(code >> (2 * index)) & 3];
        if (!advance(input, 5)) return 3;
    }

    /* Leave the 01 in memory while excluding it from the shorter span. */
    input[0] = input[1] = 0;
    for (unsigned offset = 0; offset <= 256; ++offset) {
        input[offset + 2] = 1;
        if (!advance(input, offset + 3)) return 4;
        if (!advance(input, offset + 2)) return 5;
        input[offset + 2] = 0;
    }
#ifdef STREAM_FILE
    if (!stream_size) return 6;
    for (unsigned position = 0; position < stream_size;) {
        const unsigned remaining = stream_size - position;
        const unsigned step = advance(stream + position, remaining > 258 ? 258 : remaining);
        if (!step) return 7;
        if (step >= remaining) break;
        position += step;
    }
    return 0;
#else
    return check_distance();
#endif
}
