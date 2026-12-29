.syntax unified
.arch armv7-a
.fpu vfpv3-d16
.thumb
.text

@ Call the compiled ordinary source operators through the softfp ABI.
@ Each failure number is a process exit code. The mutation tests use 21.
.macro check function, first, second, expected, failure
        ldr     r0, =\first
        ldr     r1, =\second
        bl      \function
        ldr     r1, =\expected
        cmp     r0, r1
        beq     9f
        movs    r0, #\failure
        b       .Lexit
9:
.endm

.global _start
.type _start, %function
.thumb_func
_start:
        @ 1.5 + 0.5, 0.5 - 1.5, -1.5 * 0.5, 1.5 / 0.5
        check   e4m3_source_add_test, 0x3c, 0x30, 0x40, 21
        check   e4m3_source_sub_test, 0x30, 0x3c, 0xb8, 22
        check   e4m3_source_mul_test, 0xbc, 0x30, 0xb4, 23
        check   e4m3_source_div_test, 0x3c, 0x30, 0x44, 24
        check   e5m2_source_add_test, 0x3e, 0x38, 0x40, 25
        check   e5m2_source_sub_test, 0x38, 0x3e, 0xbc, 26
        check   e5m2_source_mul_test, 0xbe, 0x38, 0xba, 27
        check   e5m2_source_div_test, 0x3e, 0x38, 0x42, 28
        check   float16_source_add_test, 0x3e00, 0x3800, 0x4000, 29
        check   e3m2_source_add_test, 0x0e, 0x08, 0x10, 30

        @ 1 + h + h. Each tie rounds to 1. Keeping the intermediate wide
        @ would give 0x39 and 0x3d. An odd initial code rounds up once.
        check   e4m3_source_add_twice_test, 0x38, 0x18, 0x38, 31
        check   e5m2_source_add_twice_test, 0x3c, 0x30, 0x3c, 32
        check   e4m3_source_add_twice_test, 0x39, 0x18, 0x3a, 33
        check   e5m2_source_add_twice_test, 0x3d, 0x30, 0x3e, 34

        @ Input starts as binary32, not an already rounded byte. 17/16 and
        @ 9/8 are ties at 1. A delayed conversion would leave a nonzero sum.
        check   e4m3_construct_add, 0x3f880000, 0xb8, 0x00, 55
        check   e4m3_construct_add, 0xbf880000, 0x38, 0x00, 56
        check   e5m2_construct_add, 0x3f900000, 0xbc, 0x00, 57
        check   e5m2_construct_add, 0xbf900000, 0x3c, 0x00, 58
        @ A single Float ulp away from those ties changes the result.
        check   e4m3_construct_add, 0x3f880001, 0xb8, 0x20, 59
        check   e4m3_construct_add, 0xbf880001, 0x38, 0xa0, 60
        check   e5m2_construct_add, 0x3f900001, 0xbc, 0x34, 61
        check   e5m2_construct_add, 0xbf900001, 0x3c, 0xb4, 62
        check   e4m3_construct_observe, 0x3f880000, 0, 0x3f800000, 63
        check   e4m3_construct_observe, 0xbf880001, 0, 0xbf900000, 64
        check   e5m2_construct_observe, 0x3f900000, 0, 0x3f800000, 65
        check   e5m2_construct_observe, 0xbf900001, 0, 0xbfa00000, 66

        @ A checked result reserves no byte. Reject both signs of zero,
        @ negatives, non-finite inputs and values just outside the domain.
        check   f32_to_ootomo_e5m3_test, 0,          0, 256, 40
        check   f32_to_ootomo_e5m3_test, 0x80000000, 0, 256, 41
        check   f32_to_ootomo_e5m3_test, 0xbf800000, 0, 256, 42
        check   f32_to_ootomo_e5m3_test, 0x7f800000, 0, 256, 43
        check   f32_to_ootomo_e5m3_test, 0xff800000, 0, 256, 44
        check   f32_to_ootomo_e5m3_test, 0x7fc00001, 0, 256, 45
        check   f32_to_ootomo_e5m3_test, 0x37ffffff, 0, 256, 46
        check   f32_to_ootomo_e5m3_test, 0x48000000, 0, 256, 47
        check   f32_to_ootomo_e5m3_test, 0x38000000, 0,   0, 48
        check   f32_to_ootomo_e5m3_test, 0x47ffffff, 0, 255, 49
        check   observe_ootomo_encoding_test, 256, 0, 0x7fc00000, 50
        check   observe_ootomo_encoding_test, 0xffffffff, 0, 0x7fc00000, 51
        check   ootomo_e5m3_sub_observe, 0x78, 0x78, 0x7fc00000, 52
        check   ootomo_e5m3_sub_observe, 0x77, 0x78, 0x7fc00000, 53

        @ Check both decoders and the checked encoder against all midpoints.
        movs    r4, #0
        ldr     r5, =0x38080000
.Lstorage:
        mov     r0, r4
        bl      ootomo_e5m3_to_f32_test
        cmp     r0, r5
        bne     .Lstorage_fail
        mov     r0, r4
        bl      observe_ootomo_encoding_test
        cmp     r0, r5
        bne     .Lstorage_fail
        mov     r0, r5
        bl      f32_to_ootomo_e5m3_test
        cmp     r0, r4
        bne     .Lstorage_fail
        add.w   r5, r5, #0x100000
        adds    r4, r4, #1
        cmp.w   r4, #256
        blo     .Lstorage
        movs    r0, #0
        b       .Lexit
.Lstorage_fail:
        movs    r0, #54
.Lexit:
        movs    r7, #1
        svc     #0
.size _start, .-_start
.ltorg
.section .note.GNU-stack,"",%progbits
