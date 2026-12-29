// Data only. The two sections represent independent stdin and stdout files.
// Three OpenH264 luma observations, then small hand-checkable controls.

// 720p frame 0, x=0 y=0
.section .input
.short -2080,1352,0,-416,1352,-1536,0,512,0,0,0,0,-416,512,0,-128
.fill 16,1,128
.section .expected
.long -13,-15,-15,-16,-15,-14,-16,-16,-15,-16,-83,-84,-16,-16,-84,-85
.byte 115,113,113,112,113,114,112,112,113,112,45,44,112,112,44,43

// 720p frame 177, x=0 y=240
.section .input
.short 2304,2560,0,-640,0,0,0,0,0,0,0,0,0,0,0,0
.rept 4
.byte 42,45,207,207
.endr
.section .expected
.rept 4
.long 71,66,6,1
.endr
.rept 4
.byte 113,111,213,208
.endr

// 1080p frame 28, x=608 y=512
.section .input
.short 1152,-1104,0,368,1472,-1392,0,464,0,0,0,0,-368,464,0,0
.rept 4
.byte 205,207,44,45
.endr
.section .expected
.long 9,7,69,67,5,8,62,66,3,-1,2,-1,-2,0,-4,-2
.byte 214,214,113,112,210,215,106,111,208,206,46,44,203,207,40,43

// With only DC, both passes simply replicate its value.
.macro dc value, residual, luma
.section .input
.short \value
.zero 30
.fill 16,1,128
.section .expected
.fill 16,4,\residual
.fill 16,1,\luma
.endm
dc 0, 0, 128
dc -33, -1, 127
dc -32, 0, 128
dc 31, 0, 128
dc 32, 1, 129
dc -32768, -512, 0
dc 32767, 512, 255

// Half of -1 must round down. Row zero becomes 31,31,33,33.
.section .input
.short 32,-1
.zero 28
.fill 16,1,128
.section .expected
.rept 4
.long 0,0,1,1
.endr
.rept 4
.byte 128,128,129,129
.endr

// OpenH264 2.6.0 with d[1,1] = 63. Reversing the two passes transposes
// the off-diagonal 1 from index 11 to index 14.
.section .input
.zero 10
.short 63
.zero 20
.fill 16,1,128
.section .expected
.long 1,0,0,-1,0,0,0,0,0,0,0,1,-1,0,0,1
.byte 129,128,128,127,128,128,128,128,128,128,128,129,127,128,128,129
