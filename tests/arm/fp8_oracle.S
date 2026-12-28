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
        mov     r9, r0
        lsls    r0, r0, #1
        cmp.w   r0, #0xff000000
        bhi     .Lnan_ok\@
        movs    r0, #(\base+6)
        b       .Lexit
.Lnan_ok\@:
        @ Re-encoding a NaN must produce the signed canonical quiet code.
        mov     r0, r9
        bl      \encode
.if \last == 0x7b
        orr.w   r9, r5, #0x7e
.else
        orr.w   r9, r5, #0x7f
.endif
        expect  r9, \base+6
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

@ Enumerate all ordered finite pairs, including either sign of zero. The generated
@ source operators take FP8 codes. Only the reference uses the table.
.macro load_operand code, word, skip
        and.w   r0, \code, #127
        cmp     r0, r7
        bhi     \skip
        ldr.w   \word, [r6, r0, lsl #2]
        and.w   r1, \code, #128
        orr.w   \word, \word, r1, lsl #24
.endm

.macro check_op instruction, function, failure
        vmov    s0, r8
        vmov    s1, r9
        \instruction s0, s0, s1
        bl      .Lnearest
        mov     r10, r0
        mov     r0, r4
        mov     r1, r5
        bl      \function
        expect  r10, \failure
.endm

@ r4/r5 = argument codes, r6/r7 = table and last finite magnitude,
@ r8/r9 = binary32 operands, r10 = expected code, r11 = pair count.
.macro check_pairs tag, table, last, count, base
        ldr     r6, =\table
        movs    r7, #\last
        mov.w   r11, #0
        movs    r4, #0
.Lleft\@:
        load_operand r4, r8, .Lnext_left\@
        movs    r5, #0
.Lright\@:
        load_operand r5, r9, .Lnext_right\@
        check_op vadd.f32, \tag\()_source_add_test, \base+1
        check_op vsub.f32, \tag\()_source_sub_test, \base+2
        check_op vmul.f32, \tag\()_source_mul_test, \base+3
        check_op vdiv.f32, \tag\()_source_div_test, \base+4
        add.w   r11, r11, #1
.Lnext_right\@:
        adds    r5, r5, #1
        cmp.w   r5, #256
        blo     .Lright\@
.Lnext_left\@:
        adds    r4, r4, #1
        cmp.w   r4, #256
        blo     .Lleft\@
        movw    r0, #\count
        expect  r11, \base+5
.endm

@ Find the nearest unsigned magnitude to binary32 s0, then restore its
@ sign, including underflow to zero. The inclusive search interval [r1,r2]
@ starts at [0,last], so finite overflow and infinity saturate naturally.
.thumb_func
.Lnearest:
        vmov    r0, s0
        lsr.w   r0, r0, #31
        lsl.w   r0, r0, #7
        vabs.f32 s0, s0
        vmov.f32 s3, #0.5
        movs    r1, #0
        mov     r2, r7
.Lsearch:
        cmp     r1, r2
        beq     .Lfound
        adds    r3, r1, r2
        lsrs    r3, r3, #1
        add.w   r12, r6, r3, lsl #2
        vldr    s1, [r12]
        vldr    s2, [r12, #4]
        vadd.f32 s1, s1, s2
        vmul.f32 s1, s1, s3
        vcmp.f32 s0, s1
        vmrs    APSR_nzcv, fpscr
        bvs     .Lzero_div_zero
        beq     .Leven
        blo     .Lbelow
        adds    r1, r3, #1
        b       .Lsearch
.Lbelow:
        mov     r2, r3
        b       .Lsearch
.Leven:
        adds    r1, r3, #1
        bic.w   r1, r1, #1
.Lfound:
        orrs    r0, r1
        bx      lr
.Lzero_div_zero:
        @ An unordered reference result uses the canonical quiet NaN.
        cmp     r7, #0x7e
        ite     eq
        orreq   r0, r0, #0x7f
        orrne   r0, r0, #0x7e
        bx      lr

.global _start
.type _start, %function
.thumb_func
_start:
        @ Finite overflows of 480 and 65536, respectively.
        check_format e4m3_to_f32_test, f32_to_e4m3_test, .Le4, 0x7e, 0x43f00000, 0
        check_format e5m2_to_f32_test, f32_to_e5m2_test, .Le5, 0x7b, 0x47800000, 10
        @ Exit 61..64 / 71..74 identifies add, subtract, multiply or divide.
        @ Exit 65 / 75 identifies a missed or extra pair.
        check_pairs e4m3, .Le4, 0x7e, 64516, 60
        check_pairs e5m2, .Le5, 0x7b, 61504, 70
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
