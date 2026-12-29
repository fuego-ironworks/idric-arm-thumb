.syntax unified
.arch armv7-a
.thumb
.text

@ Test caller. Route four adjacent words to each generated projection.
@ Write a transposed row so that the next pass sees contiguous columns.
.macro project function, offset
        ldm     r4, {r0-r3}
        bl      \function
        str     r0, [r5, #\offset]
.endm

.macro pass source, destination
        ldr     r4, =\source
        ldr     r5, =\destination
        movs    r6, #4
1:
        project inverse_first, 0
        project inverse_second, 16
        project inverse_third, 32
        project inverse_fourth, 48
        adds    r4, #16
        adds    r5, #4
        subs    r6, #1
        bne     1b
.endm

.global _start
.type _start, %function
.thumb_func
_start:
        ldr     r4, =block
        movs    r5, #48
.Lread:
        movs    r0, #0
        mov     r1, r4
        mov     r2, r5
        movs    r7, #3
        svc     #0
        cmp     r0, #0
        blt     .Lerror
        beq     .Leof
        add     r4, r0
        subs    r5, r0
        bne     .Lread

        ldr     r4, =block
        ldr     r5, =coefficients
        movs    r6, #16
.Lwiden:
        ldrsh   r0, [r4], #2
        str     r0, [r5], #4
        subs    r6, #1
        bne     .Lwiden

        pass coefficients, rows
        pass rows, output

        ldr     r4, =block+32
        ldr     r5, =output
        movs    r6, #0
.Lreconstruct:
        ldr     r0, [r5, r6, lsl #2]
        bl      normalize_residual
        str     r0, [r5, r6, lsl #2]
        mov     r1, r0
        ldrb    r0, [r4, r6]
        bl      reconstruct_luma
        add     r2, r5, #64
        strb    r0, [r2, r6]
        adds    r6, #1
        cmp     r6, #16
        bne     .Lreconstruct

        movs    r0, #1
        mov     r1, r5
        movs    r2, #80
        movs    r7, #4
        svc     #0
        cmp     r0, #80
        beq     _start
.Lerror:
        movs    r0, #1
        b       .Lexit
.Leof:
        cmp     r5, #48
        bne     .Lerror
        movs    r0, #0
.Lexit:
        movs    r7, #1
        svc     #0
.size _start, .-_start

.bss
.balign 4
block:        .space 48
coefficients: .space 64
rows:         .space 64
output:       .space 80
.section .note.GNU-stack,"",%progbits
