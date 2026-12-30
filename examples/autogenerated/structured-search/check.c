/* Linux entry only. Both targets call the same generated function. */
#if defined(__aarch64__)
__asm__(".text\n.global _start\n_start:\n"
        "bl check_search\nmov x8, #93\nsvc #0\n");
#elif defined(__arm__)
__asm__(".text\n.thumb\n.global _start\n.thumb_func\n_start:\n"
        "bl check_search\nmovs r7, #1\nsvc #0\n");
#else
#error Expected ARMv7 or AArch64
#endif

typedef unsigned char byte;
#ifndef SEARCH_ONLY
extern unsigned check_words(const byte *input, unsigned length,
                            const byte *reference, byte *output);
#endif
extern unsigned find_delimiter(const byte *input, unsigned length,
                               const byte *reference, byte *output);

/* Start the destination at a value distinct from every expected success.
   A rejected search must preserve it as well as the surrounding guards. */
static int matches(const byte *record, unsigned length,
                   unsigned expected_status, byte expected_offset)
{
    byte guarded[3] = {0x57, (byte)~expected_offset, 0x9a};
    const unsigned status = find_delimiter(record, length, 0, guarded + 1);
    const byte expected = expected_status ? (byte)~expected_offset : expected_offset;
    return status == expected_status && guarded[0] == 0x57 &&
           guarded[1] == expected && guarded[2] == 0x9a;
}

int check_search(void)
{
    static const byte delimiters[] = {'\t', '\n', ','};
    byte record[258];
    for (unsigned selector = 0; selector < 3; ++selector) {
        record[0] = selector;
        const byte other = delimiters[selector == 2 ? 0 : selector + 1];
        for (unsigned offset = 0; offset < 256; ++offset) {
            record[1 + offset] = delimiters[selector];
            if (!matches(record, offset + 2, 0, offset)) return 1;
            if (!matches(record, offset + 1, 1, 0)) return 2;
            record[1 + offset] = offset & 1 ? other : (offset & 2 ? 255 : 0);
        }
        record[257] = delimiters[selector];
        if (!matches(record, 258, 1, 0)) return 3;
        record[1] = record[2] = delimiters[selector];
        if (!matches(record, 258, 0, 0)) return 4;
    }
    if (!matches(record, 0, 1, 0)) return 5;
    record[0] = 3;
    if (!matches(record, 3, 1, 0)) return 6;
    record[0] = 255;
    if (!matches(record, 3, 1, 0)) return 7;
#ifndef SEARCH_ONLY
    byte sentinel = 0x5a;
    if (check_words(record, 0, 0, &sentinel) != 0 || sentinel != 0x5a) return 8;
#endif
    return 0;
}
