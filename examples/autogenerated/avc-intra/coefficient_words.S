@ Standalone QEMU caller. Nonzero exit is the first failing row (1-based).
.syntax unified
.arch armv7-a
.thumb
.text
.global _start
.type _start, %function
.thumb_func
_start:
    sub sp, #8
    ldr r4, =vectors
    ldr r5, =vectors_end
    movs r6, #0
1:  adds r6, #1
    mov r0, r4
    movs r1, #41
    movs r2, #0
    mov r3, sp
    bl probe
    ldrb r1, [r4, #3]
    cmp r1, #255
    it eq
    eoreq r0, r0, #1
    cbnz r0, 2f
    adds r4, #41
    cmp r4, r5
    blo 1b
    movs r6, #0
2:  mov r0, r6
    movs r7, #1
    svc #0

.section .rodata
@ Rows contain nC, maximum, expected TotalCoeff (255 = rejection),
@ code bits and raster-order levels with trailing zeros omitted.
.macro check context, maximum, count, bits, levels:vararg
    .set bit_count, 0
    .irpc digit, \bits
    .set bit_count, bit_count + 1
    .endr
    .if bit_count > 40
    .error "fixture exceeds five bytes"
    .endif
    .byte (\context + 1), \maximum, bit_count, \count
1:  .ifnb \levels
    .short \levels
    .endif
    .space 32 - (. - 1b)
    .irp shift, 32, 24, 16, 8, 0
    .byte ((0b\bits >> \shift) & 255)
    .endr
.endm

vectors:
    @ Empty blocks in all five supported contexts.
    check 0,16,0,1
    check 2,16,0,11
    check 4,16,0,1111
    check 8,16,0,000011
    check -1,4,0,01
    @ AC-only last scan position, mixed levels and short/long runs.
    check 0,15,1,011000000010, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,-1
    check 2,16,2,00111110100010, 0,0,0,0,2,0,-1
    check 4,16,3,11000100000000000000001, 1,-1,0,0,0,0,0,0,0,0,0,0,0,0,0,1
    check -1,4,2,001100001, 0,1,0,-1
    @ Level prefixes 14 and 15. A full block starts with suffix length 1.
    check 8,16,1,00000000000000000000100001, 9
    check 8,16,1,00000000000000000000011111111111111, -2064
    check 8,16,16,11110010111111111111111111111111111111, -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,2
    @ Forbidden token, too many coefficients, excessive zero count,
    @ prefix 16, missing sign, missing suffix, missing run_before.
    check 8,16,255,000010
    check 0,15,255,0000000000000100
    check 8,15,255,0000011000000001
    check 8,16,255,0000000000000000000000111111111111111
    check 0,16,255,01
    check 8,16,255,000000000000000000001000
    check -1,4,255,0011000
    @ Constant lookup bounds, including an unsigned underflow.
    check 0,0,0,0
    check 15,0,15,0
    check 16,0,255,0
    check -1,0,255,0
vectors_end:
.section .note.GNU-stack,"",%progbits
