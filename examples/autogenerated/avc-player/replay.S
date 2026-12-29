@ Freestanding ARM test caller only. Read the exact encoder output as Annex B,
@ call the generated decoder with RBSP, and write pristine planes to stdout.
.syntax unified
.arch armv7-a
.thumb
.text
.global _start
.type _start, %function
.thumb_func
_start:
    ldr r4, =stream
    ldr r5, =stream_end
    movs r6, #0
    movs r8, #0                     @ no reference for frame zero
    ldr r9, =picture_a

    @ Header, four-bit frame id, 300 skipped blocks, rbsp_stop_one_bit.
    @ Reject a missing reference, one extra block and a missing stop bit.
    ldr r0, =all_skipped
    movs r1, #5
    movs r2, #0
    mov r3, r9
    bl decode_picture
    cbz r0, .Lbad
    ldr r0, =overrun
    movs r1, #5
    ldr r2, =picture_b
    mov r3, r9
    bl decode_picture
    cbz r0, .Lbad
    ldr r0, =missing_stop
    movs r1, #5
    ldr r2, =picture_b
    mov r3, r9
    bl decode_picture
    cbz r0, .Lbad
    b .Lnext
.Lbad:
    b .Lfail

.Lnext:
    sub r0, r5, r4
    cmp r0, #5
    blo .Lfail
    ldr r0, [r4], #4
    cmp r0, #0x01000000
    bne .Lfail
    ldr r10, =payload
    movs r11, #0
    movs r2, #0
.Lunescape:
    cmp r4, r5
    beq .Lready
    sub r0, r5, r4
    cmp r0, #4
    blo .Ltake
    ldr r0, [r4]
    cmp r0, #0x01000000
    beq .Lready
.Ltake:
    ldrb r1, [r4], #1
    cmp r2, #2
    bne .Lkeep
    cmp r1, #3
    bne .Lkeep
    movs r2, #0
    b .Lunescape
.Lkeep:
    cmp r11, #131072
    bhs .Lfail
    strb r1, [r10, r11]
    add r11, #1
    cmp r1, #0
    ite eq
    addeq r2, #1
    movne r2, #0
    b .Lunescape
.Lready:
    @ Each picture must reject truncation. Poison the destination to
    @ prevent a missing write from accidentally inheriting the answer.
    mov r0, r10
    subs r1, r11, #1
    mov r2, r8
    mov r3, r9
    bl decode_picture
    cmp r0, #0
    beq .Lfail
    ldr r0, =115200
    mov r1, r9
    movs r2, #0xa5
.Lpoison:
    strb r2, [r1], #1
    subs r0, #1
    bne .Lpoison
    mov r0, r10
    mov r1, r11
    mov r2, r8
    mov r3, r9
    bl decode_picture
    cmp r0, #0
    bne .Lfail
    mov r1, r9
    ldr r2, =115200
.Lwrite:
    movs r0, #1
    movs r7, #4
    svc #0
    cmp r0, #0
    ble .Lfail
    add r1, r0
    subs r2, r0
    bne .Lwrite
    cmp r8, #0
    it eq
    ldreq r8, =picture_b
    mov r0, r8
    mov r8, r9
    mov r9, r0
    adds r6, #1
    cmp r6, #150
    bne .Lnext
    cmp r4, r5
    bne .Lfail
    movs r0, #0
    b .Lexit
.Lfail:
    movs r0, #1
.Lexit:
    movs r7, #1
    svc #0
.size _start, .-_start
.section .rodata
all_skipped:  .byte 0x41,0xe2,0x28,0x02,0x5b
overrun:      .byte 0x41,0xe2,0x28,0x02,0x5d
missing_stop: .byte 0x41,0xe2,0x28,0x02,0x5a
.balign 4
stream:
    @ The test fixture's SPS and PPS occupy precisely 31 bytes.
    .incbin "camera.264",31
stream_end:
.bss
.balign 8
payload: .space 131072
picture_a: .space 115200
picture_b: .space 115200
.section .note.GNU-stack,"",%progbits
