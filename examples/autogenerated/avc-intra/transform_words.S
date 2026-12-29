.syntax unified
.arch armv7-a
.thumb
.text
.global _start
.thumb_func
_start:
   ldr r3,=destination
   mov r0,r3
   bl probe
   movs r7,#1
   svc #0
.bss
destination:
   .space 115200
.section .note.GNU-stack,"",%progbits
