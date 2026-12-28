.syntax unified
.arch armv7-a
.fpu vfpv3-d16
.thumb
.text

@ Test the generated softfp exports. A failure exits with the assertion
@ number below for E4M3, or that number plus 10 for E5M2.
.macro expect expected, failure
        cmp     r0, \expected
        beq     9f
        movs    r0, #(\failure)
        b       .Lexit
9:
.endm

@ r4 = magnitude code, r5 = FP8 sign, r6 = positive binary32 table,
@ r7 = signed code, r8 = binary32 sign, r9 = expected, r10 = midpoint.
@ All of these survive calls. No VFP register is live across a call.
.macro check_format decode, encode, table, last, overflow, base
        ldr     r6, =\table
        movs    r5, #0
.Lsign\@:
        lsl.w   r8, r5, #24
        movs    r4, #0
.Lfinite\@:
        orr.w   r7, r5, r4
        ldr.w   r9, [r6, r4, lsl #2]
        orr.w   r9, r9, r8
        mov     r0, r7
        bl      \decode
        expect  r9, \base+1
        mov     r0, r9
        bl      \encode
        expect  r7, \base+2
        cmp     r4, #\last
        beq     .Lspecial\@

        @ Every adjacent pair has an exact binary32 sum and midpoint.
        @ Move by one binary32 bit pattern toward and away from zero.
        vmov    s0, r9
        adds    r4, r4, #1
        ldr.w   r0, [r6, r4, lsl #2]
        orr.w   r0, r0, r8
        vmov    s1, r0
        vadd.f32 s0, s0, s1
        vmov.f32 s1, #0.5
        vmul.f32 s0, s0, s1
        vmov    r10, s0
        sub.w   r0, r10, #1
        bl      \encode
        expect  r7, \base+3
        mov     r0, r10
        bl      \encode
        add.w   r9, r7, #1
        bic.w   r9, r9, #1
        expect  r9, \base+4
        add.w   r0, r10, #1
        bl      \encode
        adds    r7, r7, #1
        expect  r7, \base+5
        b       .Lfinite\@

.Lspecial\@:
        @ E5M2 alone has infinities. All remaining codes must be NaNs.
        adds    r4, r4, #1
.if \last == 0x7b
        orr.w   r0, r5, r4
        bl      \decode
        orr.w   r9, r8, #0x7f800000
        expect  r9, \base+7
        adds    r4, r4, #1
.endif
.Lnan\@:
        orr.w   r0, r5, r4
        bl      \decode
        @ Clear the sign by shifting it out. Magnitude must exceed infinity.
        lsls    r0, r0, #1
        cmp.w   r0, #0xff000000
        bhi     .Lnan_ok\@
        movs    r0, #(\base+6)
        b       .Lexit
.Lnan_ok\@:
        adds    r4, r4, #1
        cmp     r4, #128
        blo     .Lnan\@

        @ r7 still holds the largest signed finite code. Exercise both
        @ near-range saturation and overflow by a large finite exponent.
        ldr     r0, =\overflow
        orr.w   r0, r0, r8
        bl      \encode
        expect  r7, \base+8
        ldr     r0, =0x7f7fffff
        orr.w   r0, r0, r8
        bl      \encode
        expect  r7, \base+8
        @ The smallest binary32 subnormal underflows to signed zero.
        orr.w   r0, r8, #1
        bl      \encode
        expect  r5, \base+9
        adds    r5, r5, #128
        cmp.w   r5, #256
        bne     .Lsign\@
.endm

.global _start
.type _start, %function
.thumb_func
_start:
        @ Finite overflows of 480 and 65536, respectively.
        check_format e4m3_to_f32_test, f32_to_e4m3_test, .Le4, 0x7e, 0x43f00000, 0
        check_format e5m2_to_f32_test, f32_to_e5m2_test, .Le5, 0x7b, 0x47800000, 10
        movs    r0, #0
.Lexit:
        movs    r7, #1
        svc     #0
.size _start, .-_start
.ltorg

@ Independent codebooks. List zero and subnormals as exact binary32 words.
@ From the first normal onward, consecutive positive codes advance by a
@ constant number of binary32 encodings, including across powers of two.
.section .rodata
.p2align 2
.Le4:
        @ k / 512 for k = 0..7. Normals run from 1/64 through 448.
        .word 0x00000000, 0x3b000000, 0x3b800000, 0x3bc00000
        .word 0x3c000000, 0x3c200000, 0x3c400000, 0x3c600000
        .set .Le4_word, 0x3c800000
        .rept 119
        .word .Le4_word
        .set .Le4_word, .Le4_word + 0x00100000
        .endr
.Le5:
        @ k / 65536 for k = 0..3. Normals run from 1/16384 through 57344.
        .word 0x00000000, 0x37800000, 0x38000000, 0x38400000
        .set .Le5_word, 0x38800000
        .rept 120
        .word .Le5_word
        .set .Le5_word, .Le5_word + 0x00200000
        .endr
.section .note.GNU-stack,"",%progbits
