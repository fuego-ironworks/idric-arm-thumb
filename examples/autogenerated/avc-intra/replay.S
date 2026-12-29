@ Freestanding ARM harness for x264 Annex B. The Android reader checks
@ parameter sets and order. Here we isolate the generated slice decoder.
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
    ldr r9, =picture
    ldr r10, =payload
.Lnext:
    @ Locate the next three- or four-byte Annex B prefix.
    movs r2, #0
.Lstart:
    cmp r4, r5
    bhs .Lfail
    ldrb r0, [r4], #1
    cbnz r0, .Lprefix
    adds r2, #1
    b .Lstart
.Lprefix:
    cmp r0, #1
    bne .Lfail
    cmp r2, #2
    blo .Lfail
    movs r11, #0
    movs r2, #0
.Lscan:
    cmp r4, r5
    beq .Lready
    ldrb r1, [r4], #1
    cmp r2, #2
    blo .Lkeep
    cmp r1, #1
    beq .Lboundary
    cmp r1, #3
    bne .Lkeep
    movs r2, #0
    b .Lscan
.Lkeep:
    cmp r11, #131072
    bhs .Lfail
    strb r1, [r10, r11]
    add r11, #1
    cmp r1, #0
    ite eq
    addeq r2, #1
    movne r2, #0
    b .Lscan
.Lboundary:
    sub r11, r2
    subs r4, #1
    sub r4, r2
.Lready:
    cmp r11, #0
    beq .Lfail
    ldrb r0, [r10]
    cmp r0, #0x65
    bne .Lnext
    @ For every picture require failure with the last byte missing.
    mov r0, r10
    subs r1, r11, #1
    movs r2, #0
    mov r3, r9
    bl decode_intra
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
    movs r2, #0
    mov r3, r9
    bl decode_intra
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
    adds r6, #1
    cmp r4, r5
    bne .Lnext
    cmp r6, #150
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
#ifndef STREAM_FILE
#define STREAM_FILE "camera.264"
#endif
stream:
    .incbin STREAM_FILE
stream_end:
.bss
.balign 8
payload: .space 131072
picture: .space 115200
.section .note.GNU-stack,"",%progbits
