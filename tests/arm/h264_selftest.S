.syntax unified
.arch armv7-a
.thumb

@ Caller only. The generated leaves read eight pixels beginning at (x,y)
@ and return a little-endian pair of words, lane zero in the low byte of r0.
.equ stride, 23
.text
.global _start
.type _start, %function
.thumb_func
_start:
        sub     sp, sp, #8
        ldr     r4, =predictions
        movs    r5, #(2 * stride + 2)
        ldr     r6, =kernels
        mov     r8, #32                 @ Two eight-pixel groups in each row
.Lgroup:
        movs    r7, #0                  @ Phase = 4 * dy + dx
.Lphase:
        ldr     r0, =picture
        mov     r1, r5
        movs    r2, #stride
        ldr     r3, [r6, r7, lsl #2]
        blx     r3
        strd    r0, r1, [sp]

        @ Transpose the eight returned bytes into (y, x, dy, dx) order.
        add     r1, r4, r7
        movs    r2, #0
.Llane:
        ldrb    r0, [sp, r2]
        strb    r0, [r1], #16
        adds    r2, #1
        cmp     r2, #8
        bne     .Llane
        adds    r7, #1
        cmp     r7, #16
        bne     .Lphase

        adds    r4, #128
        adds    r5, #8
        subs    r8, #1
        beq     .Lwrite
        tst     r8, #1
        bne     .Lgroup
        adds    r5, #(stride - 16)
        b       .Lgroup

.Lwrite:
        add     sp, sp, #8
        movs    r0, #1
        ldr     r1, =predictions
        mov     r2, #4096
        movs    r7, #4
        svc     #0
        cmp     r0, #4096
        ite     eq
        moveq   r0, #0
        movne   r0, #1
        movs    r7, #1
        svc     #0
.size _start, .-_start

.section .rodata
.p2align 2
kernels:
        .word h264_luma_00, h264_luma_01, h264_luma_02, h264_luma_03
        .word h264_luma_10, h264_luma_11, h264_luma_12, h264_luma_13
        .word h264_luma_20, h264_luma_21, h264_luma_22, h264_luma_23
        .word h264_luma_30, h264_luma_31, h264_luma_32, h264_luma_33

@ Each reference row is rotated three bytes relative to its predecessor.
@ Extend both axes by two before and three after. Two unrelated bytes
@ at each row end make the stride different from the padded width.
.macro padded_row first,b,c,d,e,f,g,h,i,j,k,l,m,n,o,last
        .byte \first,\first
        .byte \first,\b,\c,\d,\e,\f,\g,\h,\i,\j,\k,\l,\m,\n,\o,\last
        .byte \last,\last,\last,0xa5,0x5a
.endm
picture:
.rept 3
        padded_row   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16
.endr
        padded_row   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4
        padded_row 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4
        padded_row  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9
        padded_row 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239
        padded_row  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16
        padded_row   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255
        padded_row   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255
        padded_row   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235
        padded_row 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75
        padded_row  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16
        padded_row 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4
        padded_row 255,   4, 248, 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4
        padded_row 235,   9,  22,  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248
        padded_row  75, 239, 186,  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22
.rept 4
        padded_row  16,  16,  16,   4, 255,   4,   4, 255,   4, 248, 235,   9,  22,  75, 239, 186
.endr
.if (. - picture) != (21 * stride)
.error "Unexpected reference plane size"
.endif

.bss
predictions:
        .space 4096
.section .note.GNU-stack,"",%progbits
