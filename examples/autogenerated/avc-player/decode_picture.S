.syntax unified
.arch armv7-a
.thumb
.text
.p2align 2
.global decode_picture
.type decode_picture, %function
.thumb_func
decode_picture:
    push {r4-r11, lr}
    subw sp, sp, #3860
    mov r11, sp
    mov r4, r0
    mov r5, r1
    mov r6, r2
    mov r7, r3
    cmp r4, #0
    beq.w .Lfailed
    cmp r7, #0
    beq.w .Lfailed
    bl .Lproc_header
    movw r0, #0
    str r0, [r11, #24]
    movw r0, #0
    str r0, [r11, #28]
    movw r0, #0
    str r0, [r11, #32]
    cmp r6, #0
    mov.w r0, #0
    it ne
    movne r0, #1
    cmp r0, #0
    beq.w .Lentry_4_else
.Lentry_4a_0:
    ldr r0, [r11, #24]
    movw r1, #300
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lentry_4a_0_end
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    str r0, [r11, #20]
    ldr r0, [r11, #24]
    ldr r1, [r11, #20]
    add.w r0, r0, r1
    movw r1, #300
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
.Lentry_4a_0w_3:
    ldr r0, [r11, #20]
    cmp r0, #0
    beq.w .Lentry_4a_0w_3_end
    bl .Lproc_skip_motion
    bl .Lproc_predicted_block
    bl .Lproc_move_forward
    ldr r0, [r11, #20]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #20]
    b.w .Lentry_4a_0w_3
.Lentry_4a_0w_3_end:
    ldr r0, [r11, #24]
    movw r1, #300
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lentry_4a_0w_4_else
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #30
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lentry_4a_0w_4a_1_else
    bl .Lproc_literal_block
    b.w .Lentry_4a_0w_4a_1_end
.Lentry_4a_0w_4a_1_else:
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_inter_block
.Lentry_4a_0w_4a_1_end:
    bl .Lproc_move_forward
    b.w .Lentry_4a_0w_4_end
.Lentry_4a_0w_4_else:
.Lentry_4a_0w_4_end:
    b.w .Lentry_4a_0
.Lentry_4a_0_end:
    b.w .Lentry_4_end
.Lentry_4_else:
.Lentry_4b_0:
    ldr r0, [r11, #24]
    movw r1, #300
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lentry_4b_0_end
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #25
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_literal_block
    bl .Lproc_move_forward
    b.w .Lentry_4b_0
.Lentry_4b_0_end:
.Lentry_4_end:
    bl .Lproc_read_bit
    ldr r0, [r11, #4]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_align_zero
    ldr r0, [r11, #0]
    mov r1, r5
    movw r2, #8
    mul r1, r1, r2
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movs r0, #0
    b .Lreturn
.Lfailed:
    movs r0, #1
.Lreturn:
    mov sp, r11
    addw sp, sp, #3860
    pop {r4-r11, pc}
.thumb_func
.Lproc_header:
    push {r12, lr}
    mov r0, r5
    movw r1, #2
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    mov r0, r5
    movw r1, #1
    movt r1, #2
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    cmp r0, r5
    bhs.w .Lfailed
    ldrb r0, [r4, r0]
    movw r1, #101
    cmp r6, #0
    mov.w r2, #0
    it ne
    movne r2, #1
    movw r3, #36
    mul r2, r2, r3
    sub.w r1, r1, r2
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #8
    str r0, [r11, #0]
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #2
    cmp r6, #0
    mov.w r2, #0
    it ne
    movne r2, #1
    movw r3, #2
    mul r2, r2, r3
    sub.w r1, r1, r2
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #4
    str r0, [r11, #8]
    bl .Lproc_collect
    cmp r6, #0
    mov.w r0, #0
    it ne
    movne r0, #1
    cmp r0, #0
    beq.w .Lheader_13_else
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #3
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    b.w .Lheader_13_end
.Lheader_13_else:
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #2
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
.Lheader_13_end:
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    pop {r12, pc}
.thumb_func
.Lproc_read_bit:
    push {r12, lr}
    ldr r0, [r11, #0]
    mov r1, r5
    movw r2, #8
    mul r1, r1, r2
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #0]
    movw r1, #3
    lsr.w r0, r0, r1
    cmp r0, r5
    bhs.w .Lfailed
    ldrb r0, [r4, r0]
    movw r1, #7
    ldr r2, [r11, #0]
    movw r3, #7
    and.w r2, r2, r3
    sub.w r1, r1, r2
    lsr.w r0, r0, r1
    movw r1, #1
    and.w r0, r0, r1
    str r0, [r11, #4]
    ldr r0, [r11, #0]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #0]
    pop {r12, pc}
.thumb_func
.Lproc_collect:
    push {r12, lr}
.Lcollect_0:
    ldr r0, [r11, #8]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lcollect_0_end
    bl .Lproc_read_bit
    ldr r0, [r11, #12]
    movw r1, #2
    mul r0, r0, r1
    ldr r1, [r11, #4]
    add.w r0, r0, r1
    str r0, [r11, #12]
    ldr r0, [r11, #8]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #8]
    b.w .Lcollect_0
.Lcollect_0_end:
    pop {r12, pc}
.thumb_func
.Lproc_unary:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #16]
    bl .Lproc_read_bit
.Lunary_2:
    ldr r0, [r11, #4]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lunary_2_end
    ldr r0, [r11, #16]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #16]
    ldr r0, [r11, #16]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_read_bit
    b.w .Lunary_2
.Lunary_2_end:
    pop {r12, pc}
.thumb_func
.Lproc_unsigned_code:
    push {r12, lr}
    bl .Lproc_unary
    movw r0, #1
    str r0, [r11, #12]
    ldr r0, [r11, #16]
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #12]
    pop {r12, pc}
.thumb_func
.Lproc_signed_code:
    push {r12, lr}
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lsigned_code_1_else
    ldr r0, [r11, #12]
    movw r1, #1
    add.w r0, r0, r1
    movw r1, #1
    lsr.w r0, r0, r1
    str r0, [r11, #12]
    b.w .Lsigned_code_1_end
.Lsigned_code_1_else:
    movw r0, #0
    ldr r1, [r11, #12]
    movw r2, #1
    lsr.w r1, r1, r2
    sub.w r0, r0, r1
    str r0, [r11, #12]
.Lsigned_code_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_align_zero:
    push {r12, lr}
.Lalign_zero_0:
    ldr r0, [r11, #0]
    movw r1, #7
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lalign_zero_0_end
    bl .Lproc_read_bit
    ldr r0, [r11, #4]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    b.w .Lalign_zero_0
.Lalign_zero_0_end:
    pop {r12, pc}
.thumb_func
.Lproc_predict_motion:
    push {r12, lr}
    ldr r0, [r11, #24]
    movw r1, #19
    sub.w r0, r0, r1
    str r0, [r11, #96]
    ldr r0, [r11, #28]
    movw r1, #19
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_1_else
    ldr r0, [r11, #24]
    movw r1, #21
    sub.w r0, r0, r1
    str r0, [r11, #96]
    b.w .Lpredict_motion_1_end
.Lpredict_motion_1_else:
.Lpredict_motion_1_end:
    ldr r0, [r11, #28]
    cmp r0, #0
    beq.w .Lpredict_motion_2_else
    ldr r0, [r11, #24]
    movw r1, #1
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #256
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #36]
    ldr r0, [r11, #24]
    movw r1, #1
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1456
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #40]
    ldr r0, [r11, #24]
    movw r1, #1
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2656
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #44]
    b.w .Lpredict_motion_2_end
.Lpredict_motion_2_else:
    movw r0, #0
    str r0, [r11, #36]
    movw r0, #0
    str r0, [r11, #40]
    movw r0, #0
    str r0, [r11, #44]
.Lpredict_motion_2_end:
    ldr r0, [r11, #32]
    cmp r0, #0
    beq.w .Lpredict_motion_3_else
    ldr r0, [r11, #24]
    movw r1, #20
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #256
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #48]
    ldr r0, [r11, #24]
    movw r1, #20
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1456
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #52]
    ldr r0, [r11, #24]
    movw r1, #20
    sub.w r0, r0, r1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2656
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #56]
    b.w .Lpredict_motion_3_end
.Lpredict_motion_3_else:
    movw r0, #0
    str r0, [r11, #48]
    movw r0, #0
    str r0, [r11, #52]
    movw r0, #0
    str r0, [r11, #56]
.Lpredict_motion_3_end:
    ldr r0, [r11, #32]
    cmp r0, #0
    beq.w .Lpredict_motion_4_else
    ldr r0, [r11, #96]
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #256
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #60]
    ldr r0, [r11, #96]
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1456
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #64]
    ldr r0, [r11, #96]
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2656
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #68]
    b.w .Lpredict_motion_4_end
.Lpredict_motion_4_else:
    movw r0, #0
    str r0, [r11, #60]
    movw r0, #0
    str r0, [r11, #64]
    movw r0, #0
    str r0, [r11, #68]
.Lpredict_motion_4_end:
    ldr r0, [r11, #44]
    ldr r1, [r11, #56]
    add.w r0, r0, r1
    ldr r1, [r11, #68]
    add.w r0, r0, r1
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_5_else
    ldr r0, [r11, #36]
    ldr r1, [r11, #44]
    mul r0, r0, r1
    ldr r1, [r11, #48]
    ldr r2, [r11, #56]
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #60]
    ldr r2, [r11, #68]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #72]
    b.w .Lpredict_motion_5_end
.Lpredict_motion_5_else:
    ldr r0, [r11, #36]
    str r0, [r11, #80]
    ldr r0, [r11, #48]
    str r0, [r11, #84]
    ldr r0, [r11, #60]
    str r0, [r11, #88]
    ldr r0, [r11, #80]
    ldr r1, [r11, #84]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_5b_3_else
    ldr r0, [r11, #80]
    str r0, [r11, #92]
    ldr r0, [r11, #84]
    str r0, [r11, #80]
    ldr r0, [r11, #92]
    str r0, [r11, #84]
    b.w .Lpredict_motion_5b_3_end
.Lpredict_motion_5b_3_else:
.Lpredict_motion_5b_3_end:
    ldr r0, [r11, #84]
    ldr r1, [r11, #88]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_5b_4_else
    ldr r0, [r11, #84]
    str r0, [r11, #92]
    ldr r0, [r11, #88]
    str r0, [r11, #84]
    ldr r0, [r11, #92]
    str r0, [r11, #88]
    b.w .Lpredict_motion_5b_4_end
.Lpredict_motion_5b_4_else:
.Lpredict_motion_5b_4_end:
    ldr r0, [r11, #80]
    ldr r1, [r11, #84]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_5b_5_else
    ldr r0, [r11, #80]
    str r0, [r11, #92]
    ldr r0, [r11, #84]
    str r0, [r11, #80]
    ldr r0, [r11, #92]
    str r0, [r11, #84]
    b.w .Lpredict_motion_5b_5_end
.Lpredict_motion_5b_5_else:
.Lpredict_motion_5b_5_end:
    ldr r0, [r11, #84]
    str r0, [r11, #72]
.Lpredict_motion_5_end:
    ldr r0, [r11, #44]
    ldr r1, [r11, #56]
    add.w r0, r0, r1
    ldr r1, [r11, #68]
    add.w r0, r0, r1
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_6_else
    ldr r0, [r11, #40]
    ldr r1, [r11, #44]
    mul r0, r0, r1
    ldr r1, [r11, #52]
    ldr r2, [r11, #56]
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #64]
    ldr r2, [r11, #68]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #76]
    b.w .Lpredict_motion_6_end
.Lpredict_motion_6_else:
    ldr r0, [r11, #40]
    str r0, [r11, #80]
    ldr r0, [r11, #52]
    str r0, [r11, #84]
    ldr r0, [r11, #64]
    str r0, [r11, #88]
    ldr r0, [r11, #80]
    ldr r1, [r11, #84]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_6b_3_else
    ldr r0, [r11, #80]
    str r0, [r11, #92]
    ldr r0, [r11, #84]
    str r0, [r11, #80]
    ldr r0, [r11, #92]
    str r0, [r11, #84]
    b.w .Lpredict_motion_6b_3_end
.Lpredict_motion_6b_3_else:
.Lpredict_motion_6b_3_end:
    ldr r0, [r11, #84]
    ldr r1, [r11, #88]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_6b_4_else
    ldr r0, [r11, #84]
    str r0, [r11, #92]
    ldr r0, [r11, #88]
    str r0, [r11, #84]
    ldr r0, [r11, #92]
    str r0, [r11, #88]
    b.w .Lpredict_motion_6b_4_end
.Lpredict_motion_6b_4_else:
.Lpredict_motion_6b_4_end:
    ldr r0, [r11, #80]
    ldr r1, [r11, #84]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_motion_6b_5_else
    ldr r0, [r11, #80]
    str r0, [r11, #92]
    ldr r0, [r11, #84]
    str r0, [r11, #80]
    ldr r0, [r11, #92]
    str r0, [r11, #84]
    b.w .Lpredict_motion_6b_5_end
.Lpredict_motion_6b_5_else:
.Lpredict_motion_6b_5_end:
    ldr r0, [r11, #84]
    str r0, [r11, #76]
.Lpredict_motion_6_end:
    pop {r12, pc}
.thumb_func
.Lproc_skip_motion:
    push {r12, lr}
    bl .Lproc_predict_motion
    ldr r0, [r11, #28]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    ldr r1, [r11, #32]
    movw r2, #0
    cmp r1, r2
    mov.w r1, #0
    it eq
    moveq r1, #1
    orr.w r0, r0, r1
    ldr r1, [r11, #44]
    ldr r2, [r11, #36]
    ldr r3, [r11, #40]
    orr.w r2, r2, r3
    movw r3, #0
    cmp r2, r3
    mov.w r2, #0
    it eq
    moveq r2, #1
    and.w r1, r1, r2
    ldr r2, [r11, #56]
    ldr r3, [r11, #48]
    ldr r8, [r11, #52]
    orr.w r3, r3, r8
    movw r8, #0
    cmp r3, r8
    mov.w r3, #0
    it eq
    moveq r3, #1
    and.w r2, r2, r3
    orr.w r1, r1, r2
    orr.w r0, r0, r1
    cmp r0, #0
    beq.w .Lskip_motion_1_else
    movw r0, #0
    str r0, [r11, #72]
    movw r0, #0
    str r0, [r11, #76]
    b.w .Lskip_motion_1_end
.Lskip_motion_1_else:
.Lskip_motion_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_literal_plane:
    push {r12, lr}
    ldr r0, [r11, #112]
    str r0, [r11, #120]
.Lliteral_plane_1:
    ldr r0, [r11, #120]
    cmp r0, #0
    beq.w .Lliteral_plane_1_end
    ldr r0, [r11, #112]
    str r0, [r11, #124]
.Lliteral_plane_1w_1:
    ldr r0, [r11, #124]
    cmp r0, #0
    beq.w .Lliteral_plane_1w_1_end
    ldr r0, [r11, #108]
    ldr r1, [r11, #104]
    cmp r1, r5
    bhs.w .Lfailed
    ldrb r1, [r4, r1]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #104]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #104]
    ldr r0, [r11, #108]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #124]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #124]
    b.w .Lliteral_plane_1w_1
.Lliteral_plane_1w_1_end:
    ldr r0, [r11, #108]
    ldr r1, [r11, #116]
    add.w r0, r0, r1
    ldr r1, [r11, #112]
    sub.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #104]
    ldr r1, [r11, #112]
    add.w r0, r0, r1
    ldr r1, [r11, #112]
    sub.w r0, r0, r1
    str r0, [r11, #104]
    ldr r0, [r11, #120]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #120]
    b.w .Lliteral_plane_1
.Lliteral_plane_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_predicted_plane:
    push {r12, lr}
    ldr r0, [r11, #112]
    str r0, [r11, #120]
.Lpredicted_plane_1:
    ldr r0, [r11, #120]
    cmp r0, #0
    beq.w .Lpredicted_plane_1_end
    ldr r0, [r11, #112]
    str r0, [r11, #124]
.Lpredicted_plane_1w_1:
    ldr r0, [r11, #124]
    cmp r0, #0
    beq.w .Lpredicted_plane_1w_1_end
    ldr r0, [r11, #108]
    ldr r1, [r11, #104]
    movw r12, #49664
    movt r12, #1
    cmp r6, #0
    beq.w .Lfailed
    cmp r1, r12
    bhs.w .Lfailed
    ldrb r1, [r6, r1]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #104]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #104]
    ldr r0, [r11, #108]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #124]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #124]
    b.w .Lpredicted_plane_1w_1
.Lpredicted_plane_1w_1_end:
    ldr r0, [r11, #108]
    ldr r1, [r11, #116]
    add.w r0, r0, r1
    ldr r1, [r11, #112]
    sub.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #104]
    ldr r1, [r11, #116]
    add.w r0, r0, r1
    ldr r1, [r11, #112]
    sub.w r0, r0, r1
    str r0, [r11, #104]
    ldr r0, [r11, #120]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #120]
    b.w .Lpredicted_plane_1
.Lpredicted_plane_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_literal_block:
    push {r12, lr}
    bl .Lproc_align_zero
    ldr r0, [r11, #0]
    movw r1, #3
    lsr.w r0, r0, r1
    str r0, [r11, #104]
    movw r0, #320
    str r0, [r11, #116]
    movw r0, #16
    str r0, [r11, #112]
    movw r0, #0
    ldr r1, [r11, #32]
    movw r2, #320
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #16
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    bl .Lproc_literal_plane
    movw r0, #160
    str r0, [r11, #116]
    movw r0, #8
    str r0, [r11, #112]
    movw r0, #11264
    movt r0, #1
    ldr r1, [r11, #32]
    movw r2, #160
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #8
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    bl .Lproc_literal_plane
    movw r0, #160
    str r0, [r11, #116]
    movw r0, #8
    str r0, [r11, #112]
    movw r0, #30464
    movt r0, #1
    ldr r1, [r11, #32]
    movw r2, #160
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #8
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    bl .Lproc_literal_plane
    ldr r0, [r11, #104]
    movw r1, #8
    mul r0, r0, r1
    str r0, [r11, #0]
    ldr r0, [r11, #24]
    movw r1, #0
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #256
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #24]
    movw r1, #0
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1456
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #24]
    movw r1, #0
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2656
    str r1, [r12, r0, lsl #2]
    pop {r12, pc}
.thumb_func
.Lproc_predicted_block:
    push {r12, lr}
    ldr r0, [r11, #28]
    movw r1, #16
    mul r0, r0, r1
    ldr r1, [r11, #72]
    add.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it ge
    movge r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #28]
    movw r1, #16
    mul r0, r0, r1
    ldr r1, [r11, #72]
    add.w r0, r0, r1
    movw r1, #304
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #32]
    movw r1, #16
    mul r0, r0, r1
    ldr r1, [r11, #76]
    add.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it ge
    movge r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #32]
    movw r1, #16
    mul r0, r0, r1
    ldr r1, [r11, #76]
    add.w r0, r0, r1
    movw r1, #224
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #24]
    ldr r1, [r11, #72]
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #256
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #24]
    ldr r1, [r11, #76]
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1456
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #24]
    movw r1, #1
    movw r12, #300
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2656
    str r1, [r12, r0, lsl #2]
    movw r0, #320
    str r0, [r11, #116]
    movw r0, #16
    str r0, [r11, #112]
    movw r0, #0
    ldr r1, [r11, #32]
    movw r2, #320
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #16
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #108]
    ldr r1, [r11, #72]
    movw r2, #0
    asr.w r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #76]
    movw r2, #0
    asr.w r1, r1, r2
    movw r2, #320
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #104]
    bl .Lproc_predicted_plane
    movw r0, #160
    str r0, [r11, #116]
    movw r0, #8
    str r0, [r11, #112]
    movw r0, #11264
    movt r0, #1
    ldr r1, [r11, #32]
    movw r2, #160
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #8
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #108]
    ldr r1, [r11, #72]
    movw r2, #1
    asr.w r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #76]
    movw r2, #1
    asr.w r1, r1, r2
    movw r2, #160
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #104]
    bl .Lproc_predicted_plane
    movw r0, #160
    str r0, [r11, #116]
    movw r0, #8
    str r0, [r11, #112]
    movw r0, #30464
    movt r0, #1
    ldr r1, [r11, #32]
    movw r2, #160
    mul r1, r1, r2
    ldr r2, [r11, #28]
    add.w r1, r1, r2
    movw r2, #8
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #108]
    ldr r0, [r11, #108]
    ldr r1, [r11, #72]
    movw r2, #1
    asr.w r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #76]
    movw r2, #1
    asr.w r1, r1, r2
    movw r2, #160
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #104]
    bl .Lproc_predicted_plane
    pop {r12, pc}
.thumb_func
.Lproc_read_token:
    push {r12, lr}
    ldr r0, [r11, #28]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    ldr r1, [r11, #132]
    movw r2, #0
    cmp r1, r2
    mov.w r1, #0
    it eq
    moveq r1, #1
    ldr r2, [r11, #44]
    movw r3, #0
    cmp r2, r3
    mov.w r2, #0
    it eq
    moveq r2, #1
    and.w r1, r1, r2
    and.w r0, r0, r1
    ldr r1, [r11, #32]
    movw r2, #0
    cmp r1, r2
    mov.w r1, #0
    it gt
    movgt r1, #1
    ldr r2, [r11, #136]
    movw r3, #0
    cmp r2, r3
    mov.w r2, #0
    it eq
    moveq r2, #1
    ldr r3, [r11, #56]
    movw r8, #0
    cmp r3, r8
    mov.w r3, #0
    it eq
    moveq r3, #1
    and.w r2, r2, r3
    and.w r1, r1, r2
    orr.w r0, r0, r1
    cmp r0, #0
    beq.w .Lread_token_0_else
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #6
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    str r0, [r11, #140]
    b.w .Lread_token_0_end
.Lread_token_0_else:
    bl .Lproc_read_bit
    ldr r0, [r11, #4]
    cmp r0, #0
    beq.w .Lread_token_0b_1_else
    movw r0, #3
    str r0, [r11, #140]
    b.w .Lread_token_0b_1_end
.Lread_token_0b_1_else:
    bl .Lproc_read_bit
    ldr r0, [r11, #4]
    cmp r0, #0
    beq.w .Lread_token_0b_1b_1_else
    movw r0, #1
    str r0, [r11, #140]
    b.w .Lread_token_0b_1b_1_end
.Lread_token_0b_1b_1_else:
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #4
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    movw r1, #5
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    str r0, [r11, #140]
.Lread_token_0b_1b_1_end:
.Lread_token_0b_1_end:
.Lread_token_0_end:
    pop {r12, pc}
.thumb_func
.Lproc_read_level:
    push {r12, lr}
    ldr r0, [r11, #140]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lread_level_0_else
    bl .Lproc_read_bit
    movw r0, #1
    ldr r1, [r11, #4]
    movw r2, #2
    mul r1, r1, r2
    sub.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lread_level_0_end
.Lread_level_0_else:
    ldr r0, [r11, #140]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_unary
    ldr r0, [r11, #16]
    movw r1, #14
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #2
    ldr r1, [r11, #16]
    movw r2, #1
    lsr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #144]
    ldr r0, [r11, #16]
    movw r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lread_level_0b_4_else
    movw r0, #0
    ldr r1, [r11, #144]
    sub.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lread_level_0b_4_end
.Lread_level_0b_4_else:
.Lread_level_0b_4_end:
.Lread_level_0_end:
    bl .Lproc_read_bit
    ldr r0, [r11, #4]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    pop {r12, pc}
.thumb_func
.Lproc_add_dc:
    push {r12, lr}
    ldr r0, [r11, #100]
    ldr r1, [r11, #136]
    movw r2, #1280
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #132]
    movw r2, #4
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #152]
    movw r0, #4
    str r0, [r11, #120]
.Ladd_dc_2:
    ldr r0, [r11, #120]
    cmp r0, #0
    beq.w .Ladd_dc_2_end
    movw r0, #4
    str r0, [r11, #124]
.Ladd_dc_2w_1:
    ldr r0, [r11, #124]
    cmp r0, #0
    beq.w .Ladd_dc_2w_1_end
    ldr r0, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    ldr r1, [r11, #144]
    add.w r0, r0, r1
    str r0, [r11, #148]
    ldr r0, [r11, #148]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_dc_2w_1w_1_else
    movw r0, #0
    str r0, [r11, #148]
    b.w .Ladd_dc_2w_1w_1_end
.Ladd_dc_2w_1w_1_else:
.Ladd_dc_2w_1w_1_end:
    ldr r0, [r11, #148]
    movw r1, #255
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ladd_dc_2w_1w_2_else
    movw r0, #255
    str r0, [r11, #148]
    b.w .Ladd_dc_2w_1w_2_end
.Ladd_dc_2w_1w_2_else:
.Ladd_dc_2w_1w_2_end:
    ldr r0, [r11, #152]
    ldr r1, [r11, #148]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #152]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #152]
    ldr r0, [r11, #124]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #124]
    b.w .Ladd_dc_2w_1
.Ladd_dc_2w_1_end:
    ldr r0, [r11, #152]
    movw r1, #316
    add.w r0, r0, r1
    str r0, [r11, #152]
    ldr r0, [r11, #120]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #120]
    b.w .Ladd_dc_2
.Ladd_dc_2_end:
    pop {r12, pc}
.thumb_func
.Lproc_residual:
    push {r12, lr}
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #32]
    movw r1, #320
    mul r0, r0, r1
    ldr r1, [r11, #28]
    add.w r0, r0, r1
    movw r1, #16
    mul r0, r0, r1
    str r0, [r11, #100]
    movw r0, #0
    str r0, [r11, #128]
.Lresidual_4:
    ldr r0, [r11, #128]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lresidual_4_end
    ldr r0, [r11, #128]
    movw r1, #1
    lsr.w r0, r0, r1
    movw r1, #2
    and.w r0, r0, r1
    ldr r1, [r11, #128]
    movw r2, #1
    and.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #132]
    ldr r0, [r11, #128]
    movw r1, #2
    lsr.w r0, r0, r1
    movw r1, #2
    and.w r0, r0, r1
    ldr r1, [r11, #128]
    movw r2, #1
    lsr.w r1, r1, r2
    movw r2, #1
    and.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #136]
    bl .Lproc_read_token
    ldr r0, [r11, #140]
    movw r1, #3
    cmp r0, r1
    mov.w r0, #0
    it ne
    movne r0, #1
    cmp r0, #0
    beq.w .Lresidual_4w_3_else
    bl .Lproc_read_level
    bl .Lproc_add_dc
    b.w .Lresidual_4w_3_end
.Lresidual_4w_3_else:
.Lresidual_4w_3_end:
    ldr r0, [r11, #128]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #128]
    b.w .Lresidual_4
.Lresidual_4_end:
    pop {r12, pc}
.thumb_func
.Lproc_inter_block:
    push {r12, lr}
    bl .Lproc_predict_motion
    bl .Lproc_signed_code
    ldr r0, [r11, #12]
    movw r1, #7
    and.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #72]
    ldr r1, [r11, #12]
    movw r2, #2
    asr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #72]
    bl .Lproc_signed_code
    ldr r0, [r11, #12]
    movw r1, #7
    and.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #76]
    ldr r1, [r11, #12]
    movw r2, #2
    asr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #76]
    bl .Lproc_predicted_block
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    cmp r0, #0
    beq.w .Linter_block_9_else
    ldr r0, [r11, #12]
    movw r1, #11
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lfailed
    bl .Lproc_residual
    b.w .Linter_block_9_end
.Linter_block_9_else:
.Linter_block_9_end:
    pop {r12, pc}
.thumb_func
.Lproc_move_forward:
    push {r12, lr}
    ldr r0, [r11, #24]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #24]
    ldr r0, [r11, #28]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #28]
    ldr r0, [r11, #28]
    movw r1, #20
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lmove_forward_2_else
    movw r0, #0
    str r0, [r11, #28]
    ldr r0, [r11, #32]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #32]
    b.w .Lmove_forward_2_end
.Lmove_forward_2_else:
.Lmove_forward_2_end:
    pop {r12, pc}
.size decode_picture, .-decode_picture
.section .note.GNU-stack,"",%progbits
