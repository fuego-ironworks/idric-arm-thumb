.syntax unified
.arch armv7-a
.thumb
.text
.p2align 2
.global decode_intra
.type decode_intra, %function
.thumb_func
decode_intra:
    push {r4-r11, lr}
    subw sp, sp, #3460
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
    str r0, [r11, #292]
.Lentry_2:
    ldr r0, [r11, #292]
    movw r1, #15
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lentry_2_end
    movw r0, #0
    str r0, [r11, #288]
.Lentry_2w_1:
    ldr r0, [r11, #288]
    movw r1, #20
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lentry_2w_1_end
    bl .Lproc_macroblock
    ldr r0, [r11, #288]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #288]
    b.w .Lentry_2w_1
.Lentry_2w_1_end:
    ldr r0, [r11, #292]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #292]
    b.w .Lentry_2
.Lentry_2_end:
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
    addw sp, sp, #3460
    pop {r4-r11, pc}
.thumb_func
.Lproc_header:
    push {r12, lr}
    mov r0, r5
    movw r1, #3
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
    movw r1, #7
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
    movt r1, #1
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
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
    movw r1, #32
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
    ldr r0, [r11, #16]
    movw r1, #17
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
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
.Lproc_context_slots:
    push {r12, lr}
    ldr r0, [r11, #296]
    movw r1, #4
    mul r0, r0, r1
    ldr r1, [r11, #308]
    add.w r0, r0, r1
    str r0, [r11, #344]
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Lcontext_slots_1_else
    ldr r0, [r11, #296]
    movw r1, #1
    sub.w r0, r0, r1
    movw r1, #40
    mul r0, r0, r1
    ldr r1, [r11, #288]
    movw r2, #2
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #304]
    add.w r0, r0, r1
    str r0, [r11, #340]
    b.w .Lcontext_slots_1_end
.Lcontext_slots_1_else:
    ldr r0, [r11, #288]
    movw r1, #4
    mul r0, r0, r1
    ldr r1, [r11, #304]
    add.w r0, r0, r1
    str r0, [r11, #340]
.Lcontext_slots_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_read_context:
    push {r12, lr}
    ldr r0, [r11, #288]
    ldr r1, [r11, #304]
    add.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    str r0, [r11, #348]
    ldr r0, [r11, #292]
    ldr r1, [r11, #308]
    add.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    str r0, [r11, #352]
    movw r0, #0
    str r0, [r11, #20]
    ldr r0, [r11, #348]
    cmp r0, #0
    beq.w .Lread_context_3_else
    ldr r0, [r11, #344]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #3072
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #20]
    b.w .Lread_context_3_end
.Lread_context_3_else:
.Lread_context_3_end:
    ldr r0, [r11, #352]
    cmp r0, #0
    beq.w .Lread_context_4_else
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Lread_context_4a_0_else
    ldr r0, [r11, #20]
    ldr r1, [r11, #340]
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #2688
    ldr r1, [r12, r1, lsl #2]
    add.w r0, r0, r1
    str r0, [r11, #20]
    b.w .Lread_context_4a_0_end
.Lread_context_4a_0_else:
    ldr r0, [r11, #20]
    ldr r1, [r11, #340]
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #2304
    ldr r1, [r12, r1, lsl #2]
    add.w r0, r0, r1
    str r0, [r11, #20]
.Lread_context_4a_0_end:
    ldr r0, [r11, #348]
    cmp r0, #0
    beq.w .Lread_context_4a_1_else
    ldr r0, [r11, #20]
    movw r1, #1
    add.w r0, r0, r1
    movw r1, #1
    lsr.w r0, r0, r1
    str r0, [r11, #20]
    b.w .Lread_context_4a_1_end
.Lread_context_4a_1_else:
.Lread_context_4a_1_end:
    b.w .Lread_context_4_end
.Lread_context_4_else:
.Lread_context_4_end:
    pop {r12, pc}
.thumb_func
.Lproc_decode_tiles:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #324]
.Ldecode_tiles_1:
    ldr r0, [r11, #324]
    ldr r1, [r11, #332]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldecode_tiles_1_end
    ldr r0, [r11, #324]
    movw r1, #1
    lsr.w r0, r0, r1
    movw r1, #2
    and.w r0, r0, r1
    ldr r1, [r11, #324]
    movw r2, #1
    and.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #304]
    ldr r0, [r11, #324]
    movw r1, #2
    lsr.w r0, r0, r1
    movw r1, #2
    and.w r0, r0, r1
    ldr r1, [r11, #324]
    movw r2, #1
    lsr.w r1, r1, r2
    movw r2, #1
    and.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #308]
    bl .Lproc_context_slots
    ldr r0, [r11, #328]
    cmp r0, #0
    beq.w .Ldecode_tiles_1w_3_else
    bl .Lproc_read_context
    movw r0, #15
    str r0, [r11, #24]
    bl .Lproc_cavlc
    b.w .Ldecode_tiles_1w_3_end
.Ldecode_tiles_1w_3_else:
    movw r0, #0
    str r0, [r11, #28]
.Ldecode_tiles_1w_3_end:
    ldr r0, [r11, #344]
    ldr r1, [r11, #28]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #3072
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Ldecode_tiles_1w_5_else
    ldr r0, [r11, #340]
    ldr r1, [r11, #28]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2688
    str r1, [r12, r0, lsl #2]
    b.w .Ldecode_tiles_1w_5_end
.Ldecode_tiles_1w_5_else:
    ldr r0, [r11, #340]
    ldr r1, [r11, #28]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #2304
    str r1, [r12, r0, lsl #2]
.Ldecode_tiles_1w_5_end:
    bl .Lproc_add_tile
    ldr r0, [r11, #324]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #324]
    b.w .Ldecode_tiles_1
.Ldecode_tiles_1_end:
    pop {r12, pc}
.thumb_func
.Lproc_macroblock:
    push {r12, lr}
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #12]
    movw r1, #25
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #12]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #12]
    ldr r0, [r11, #12]
    movw r1, #3
    and.w r0, r0, r1
    str r0, [r11, #300]
    ldr r0, [r11, #12]
    movw r1, #11
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    str r0, [r11, #320]
    ldr r0, [r11, #12]
    movw r1, #12
    ldr r2, [r11, #320]
    mul r1, r1, r2
    sub.w r0, r0, r1
    movw r1, #2
    lsr.w r0, r0, r1
    str r0, [r11, #316]
    bl .Lproc_unsigned_code
    ldr r0, [r11, #12]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #12]
    str r0, [r11, #312]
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
    str r0, [r11, #296]
    bl .Lproc_predict_plane
    movw r0, #0
    str r0, [r11, #304]
    movw r0, #0
    str r0, [r11, #308]
    bl .Lproc_context_slots
    bl .Lproc_read_context
    movw r0, #16
    str r0, [r11, #24]
    bl .Lproc_cavlc
    bl .Lproc_luma_dc
    ldr r0, [r11, #320]
    str r0, [r11, #328]
    movw r0, #16
    str r0, [r11, #332]
    bl .Lproc_decode_tiles
    ldr r0, [r11, #316]
    cmp r0, #0
    beq.w .Lmacroblock_24_else
    movw r0, #1
    str r0, [r11, #296]
.Lmacroblock_24a_1:
    ldr r0, [r11, #296]
    movw r1, #3
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lmacroblock_24a_1_end
    movw r0, #4
    str r0, [r11, #24]
    movw r0, #0
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #20]
    bl .Lproc_cavlc
    bl .Lproc_chroma_dc
    ldr r0, [r11, #296]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #296]
    b.w .Lmacroblock_24a_1
.Lmacroblock_24a_1_end:
    b.w .Lmacroblock_24_end
.Lmacroblock_24_else:
    movw r0, #16
    str r0, [r11, #336]
.Lmacroblock_24b_1:
    ldr r0, [r11, #336]
    movw r1, #24
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lmacroblock_24b_1_end
    ldr r0, [r11, #336]
    movw r1, #0
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #336]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #336]
    b.w .Lmacroblock_24b_1
.Lmacroblock_24b_1_end:
.Lmacroblock_24_end:
    ldr r0, [r11, #316]
    movw r1, #2
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    str r0, [r11, #328]
    movw r0, #4
    str r0, [r11, #332]
    movw r0, #1
    str r0, [r11, #296]
    ldr r0, [r11, #312]
    str r0, [r11, #300]
.Lmacroblock_29:
    ldr r0, [r11, #296]
    movw r1, #3
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lmacroblock_29_end
    bl .Lproc_predict_plane
    bl .Lproc_decode_tiles
    ldr r0, [r11, #296]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #296]
    b.w .Lmacroblock_29
.Lmacroblock_29_end:
    pop {r12, pc}
.thumb_func
.Lproc_cavlc:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #40]
.Lcavlc_1:
    ldr r0, [r11, #40]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lcavlc_1_end
    ldr r0, [r11, #40]
    movw r1, #0
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #40]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #40]
    b.w .Lcavlc_1
.Lcavlc_1_end:
    bl .Lproc_decode_token
    ldr r0, [r11, #28]
    cmp r0, #0
    beq.w .Lcavlc_3_else
    bl .Lproc_decode_levels
    bl .Lproc_place_levels
    b.w .Lcavlc_3_end
.Lcavlc_3_else:
.Lcavlc_3_end:
    pop {r12, pc}
.thumb_func
.Lproc_decode_symbol:
    push {r12, lr}
    ldr r0, [r11, #32]
    movw r12, #:lower16:.Llookup_cavlc_roots_length
    cmp r0, r12
    bhs.w .Lfailed
    movw r12, #:lower16:(.Llookup_cavlc_roots - (1f + 4))
    movt r12, #:upper16:(.Llookup_cavlc_roots - (1f + 4))
    1: add r12, pc
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #32]
.Ldecode_symbol_1:
    ldr r0, [r11, #32]
    movw r1, #127
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ldecode_symbol_1_end
    bl .Lproc_read_bit
    ldr r0, [r11, #32]
    movw r1, #128
    sub.w r0, r0, r1
    ldr r1, [r11, #4]
    add.w r0, r0, r1
    movw r12, #:lower16:.Llookup_cavlc_edges_length
    cmp r0, r12
    bhs.w .Lfailed
    movw r12, #:lower16:(.Llookup_cavlc_edges - (1f + 4))
    movt r12, #:upper16:(.Llookup_cavlc_edges - (1f + 4))
    1: add r12, pc
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #32]
    b.w .Ldecode_symbol_1
.Ldecode_symbol_1_end:
    ldr r0, [r11, #32]
    movw r1, #127
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    pop {r12, pc}
.thumb_func
.Lproc_decode_token:
    push {r12, lr}
    ldr r0, [r11, #20]
    movw r1, #7
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ldecode_token_0_else
    movw r0, #0
    str r0, [r11, #12]
    movw r0, #6
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #12]
    movw r1, #3
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Ldecode_token_0a_3_else
    movw r0, #0
    str r0, [r11, #32]
    b.w .Ldecode_token_0a_3_end
.Ldecode_token_0a_3_else:
    ldr r0, [r11, #12]
    movw r1, #4
    add.w r0, r0, r1
    str r0, [r11, #32]
.Ldecode_token_0a_3_end:
    b.w .Ldecode_token_0_end
.Ldecode_token_0_else:
    ldr r0, [r11, #20]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldecode_token_0b_0_else
    movw r0, #3
    str r0, [r11, #32]
    b.w .Ldecode_token_0b_0_end
.Ldecode_token_0b_0_else:
    ldr r0, [r11, #20]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    ldr r1, [r11, #20]
    movw r2, #3
    cmp r1, r2
    mov.w r1, #0
    it gt
    movgt r1, #1
    add.w r0, r0, r1
    str r0, [r11, #32]
.Ldecode_token_0b_0_end:
    bl .Lproc_decode_symbol
.Ldecode_token_0_end:
    ldr r0, [r11, #32]
    movw r1, #2
    lsr.w r0, r0, r1
    str r0, [r11, #28]
    ldr r0, [r11, #32]
    movw r1, #3
    and.w r0, r0, r1
    str r0, [r11, #36]
    ldr r0, [r11, #28]
    ldr r1, [r11, #24]
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #36]
    ldr r1, [r11, #28]
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    pop {r12, pc}
.thumb_func
.Lproc_decode_levels:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #40]
.Ldecode_levels_1:
    ldr r0, [r11, #40]
    ldr r1, [r11, #36]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldecode_levels_1_end
    bl .Lproc_read_bit
    ldr r0, [r11, #40]
    movw r1, #1
    ldr r2, [r11, #4]
    movw r3, #2
    mul r2, r2, r3
    sub.w r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #768
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #40]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #40]
    b.w .Ldecode_levels_1
.Ldecode_levels_1_end:
    ldr r0, [r11, #28]
    movw r1, #10
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    ldr r1, [r11, #36]
    movw r2, #3
    cmp r1, r2
    mov.w r1, #0
    it lt
    movlt r1, #1
    and.w r0, r0, r1
    str r0, [r11, #44]
.Ldecode_levels_3:
    ldr r0, [r11, #40]
    ldr r1, [r11, #28]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldecode_levels_3_end
    bl .Lproc_read_level
    ldr r0, [r11, #40]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #40]
    b.w .Ldecode_levels_3
.Ldecode_levels_3_end:
    pop {r12, pc}
.thumb_func
.Lproc_read_level:
    push {r12, lr}
    bl .Lproc_unary
    ldr r0, [r11, #16]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #44]
    str r0, [r11, #48]
    ldr r0, [r11, #16]
    ldr r1, [r11, #44]
    lsl.w r0, r0, r1
    str r0, [r11, #56]
    ldr r0, [r11, #16]
    movw r1, #15
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lread_level_4_else
    movw r0, #12
    str r0, [r11, #48]
    ldr r0, [r11, #44]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lread_level_4a_1_else
    movw r0, #30
    str r0, [r11, #56]
    b.w .Lread_level_4a_1_end
.Lread_level_4a_1_else:
.Lread_level_4a_1_end:
    b.w .Lread_level_4_end
.Lread_level_4_else:
    ldr r0, [r11, #16]
    movw r1, #14
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    ldr r1, [r11, #44]
    movw r2, #0
    cmp r1, r2
    mov.w r1, #0
    it eq
    moveq r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lread_level_4b_0_else
    movw r0, #4
    str r0, [r11, #48]
    b.w .Lread_level_4b_0_end
.Lread_level_4b_0_else:
.Lread_level_4b_0_end:
.Lread_level_4_end:
    movw r0, #0
    str r0, [r11, #12]
    ldr r0, [r11, #48]
    str r0, [r11, #8]
    bl .Lproc_collect
    ldr r0, [r11, #56]
    ldr r1, [r11, #12]
    add.w r0, r0, r1
    str r0, [r11, #56]
    ldr r0, [r11, #40]
    ldr r1, [r11, #36]
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    ldr r1, [r11, #36]
    movw r2, #3
    cmp r1, r2
    mov.w r1, #0
    it lt
    movlt r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lread_level_9_else
    ldr r0, [r11, #56]
    movw r1, #2
    add.w r0, r0, r1
    str r0, [r11, #56]
    b.w .Lread_level_9_end
.Lread_level_9_else:
.Lread_level_9_end:
    ldr r0, [r11, #56]
    movw r1, #2
    add.w r0, r0, r1
    movw r1, #1
    lsr.w r0, r0, r1
    str r0, [r11, #52]
    ldr r0, [r11, #40]
    ldr r1, [r11, #52]
    movw r2, #1
    ldr r3, [r11, #56]
    movw r8, #1
    and.w r3, r3, r8
    movw r8, #2
    mul r3, r3, r8
    sub.w r2, r2, r3
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #768
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #44]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lread_level_12_else
    movw r0, #1
    str r0, [r11, #44]
    b.w .Lread_level_12_end
.Lread_level_12_else:
.Lread_level_12_end:
    ldr r0, [r11, #44]
    movw r1, #6
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    ldr r1, [r11, #52]
    movw r2, #3
    ldr r3, [r11, #44]
    movw r8, #1
    sub.w r3, r3, r8
    lsl.w r2, r2, r3
    cmp r1, r2
    mov.w r1, #0
    it gt
    movgt r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lread_level_13_else
    ldr r0, [r11, #44]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #44]
    b.w .Lread_level_13_end
.Lread_level_13_else:
.Lread_level_13_end:
    pop {r12, pc}
.thumb_func
.Lproc_place_levels:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #60]
    ldr r0, [r11, #28]
    ldr r1, [r11, #24]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lplace_levels_1_else
    ldr r0, [r11, #28]
    movw r1, #3
    add.w r0, r0, r1
    ldr r1, [r11, #24]
    movw r2, #4
    cmp r1, r2
    mov.w r1, #0
    it eq
    moveq r1, #1
    movw r2, #15
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #32]
    bl .Lproc_decode_symbol
    ldr r0, [r11, #32]
    str r0, [r11, #60]
    ldr r0, [r11, #60]
    ldr r1, [r11, #28]
    add.w r0, r0, r1
    ldr r1, [r11, #24]
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    b.w .Lplace_levels_1_end
.Lplace_levels_1_else:
.Lplace_levels_1_end:
    ldr r0, [r11, #60]
    ldr r1, [r11, #28]
    add.w r0, r0, r1
    movw r1, #1
    sub.w r0, r0, r1
    ldr r1, [r11, #24]
    movw r2, #15
    cmp r1, r2
    mov.w r1, #0
    it eq
    moveq r1, #1
    add.w r0, r0, r1
    str r0, [r11, #64]
    movw r0, #0
    str r0, [r11, #40]
.Lplace_levels_4:
    ldr r0, [r11, #40]
    ldr r1, [r11, #28]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lplace_levels_4_end
    ldr r0, [r11, #24]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lplace_levels_4w_0_else
    ldr r0, [r11, #64]
    str r0, [r11, #68]
    b.w .Lplace_levels_4w_0_end
.Lplace_levels_4w_0_else:
    ldr r0, [r11, #64]
    movw r12, #:lower16:.Llookup_cavlc_scan_length
    cmp r0, r12
    bhs.w .Lfailed
    movw r12, #:lower16:(.Llookup_cavlc_scan - (1f + 4))
    movt r12, #:upper16:(.Llookup_cavlc_scan - (1f + 4))
    1: add r12, pc
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #68]
.Lplace_levels_4w_0_end:
    ldr r0, [r11, #68]
    ldr r1, [r11, #40]
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #768
    ldr r1, [r12, r1, lsl #2]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #40]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #40]
    ldr r0, [r11, #60]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    ldr r1, [r11, #40]
    ldr r2, [r11, #28]
    cmp r1, r2
    mov.w r1, #0
    it lt
    movlt r1, #1
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Lplace_levels_4w_3_else
    ldr r0, [r11, #60]
    movw r1, #6
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lplace_levels_4w_3a_0_else
    movw r0, #28
    str r0, [r11, #32]
    b.w .Lplace_levels_4w_3a_0_end
.Lplace_levels_4w_3a_0_else:
    movw r0, #21
    ldr r1, [r11, #60]
    add.w r0, r0, r1
    str r0, [r11, #32]
.Lplace_levels_4w_3a_0_end:
    bl .Lproc_decode_symbol
    ldr r0, [r11, #32]
    ldr r1, [r11, #60]
    cmp r0, r1
    mov.w r0, #0
    it le
    movle r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #60]
    ldr r1, [r11, #32]
    sub.w r0, r0, r1
    str r0, [r11, #60]
    ldr r0, [r11, #64]
    ldr r1, [r11, #32]
    sub.w r0, r0, r1
    str r0, [r11, #64]
    b.w .Lplace_levels_4w_3_end
.Lplace_levels_4w_3_else:
.Lplace_levels_4w_3_end:
    ldr r0, [r11, #64]
    movw r1, #1
    sub.w r0, r0, r1
    str r0, [r11, #64]
    b.w .Lplace_levels_4
.Lplace_levels_4_end:
    pop {r12, pc}
.thumb_func
.Lproc_geometry:
    push {r12, lr}
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Lgeometry_0_else
    movw r0, #160
    str r0, [r11, #128]
    movw r0, #8
    str r0, [r11, #132]
    movw r0, #11264
    movt r0, #1
    ldr r1, [r11, #296]
    movw r2, #1
    sub.w r1, r1, r2
    movw r2, #19200
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #136]
    b.w .Lgeometry_0_end
.Lgeometry_0_else:
    movw r0, #320
    str r0, [r11, #128]
    movw r0, #16
    str r0, [r11, #132]
    movw r0, #0
    str r0, [r11, #136]
.Lgeometry_0_end:
    ldr r0, [r11, #136]
    ldr r1, [r11, #292]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    ldr r2, [r11, #288]
    add.w r1, r1, r2
    ldr r2, [r11, #132]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #136]
    pop {r12, pc}
.thumb_func
.Lproc_dc_means:
    push {r12, lr}
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Ldc_means_0_else
    movw r0, #4
    str r0, [r11, #160]
    movw r0, #2
    str r0, [r11, #164]
    b.w .Ldc_means_0_end
.Ldc_means_0_else:
    movw r0, #16
    str r0, [r11, #160]
    movw r0, #4
    str r0, [r11, #164]
.Ldc_means_0_end:
    movw r0, #0
    str r0, [r11, #172]
.Ldc_means_2:
    ldr r0, [r11, #172]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldc_means_2_end
    movw r0, #0
    str r0, [r11, #168]
.Ldc_means_2w_1:
    ldr r0, [r11, #168]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldc_means_2w_1_end
    ldr r0, [r11, #292]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    str r0, [r11, #180]
    ldr r0, [r11, #288]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    str r0, [r11, #184]
    ldr r0, [r11, #180]
    ldr r1, [r11, #184]
    and.w r0, r0, r1
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_2_else
    ldr r0, [r11, #168]
    ldr r1, [r11, #172]
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_2a_0_else
    movw r0, #0
    str r0, [r11, #184]
    b.w .Ldc_means_2w_1w_2a_0_end
.Ldc_means_2w_1w_2a_0_else:
.Ldc_means_2w_1w_2a_0_end:
    ldr r0, [r11, #168]
    ldr r1, [r11, #172]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_2a_1_else
    movw r0, #0
    str r0, [r11, #180]
    b.w .Ldc_means_2w_1w_2a_1_end
.Ldc_means_2w_1w_2a_1_else:
.Ldc_means_2w_1w_2a_1_end:
    b.w .Ldc_means_2w_1w_2_end
.Ldc_means_2w_1w_2_else:
.Ldc_means_2w_1w_2_end:
    movw r0, #0
    str r0, [r11, #188]
    movw r0, #0
    str r0, [r11, #176]
.Ldc_means_2w_1w_5:
    ldr r0, [r11, #176]
    ldr r1, [r11, #160]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_5_end
    ldr r0, [r11, #180]
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_5w_0_else
    ldr r0, [r11, #188]
    ldr r1, [r11, #136]
    ldr r2, [r11, #128]
    sub.w r1, r1, r2
    ldr r2, [r11, #168]
    ldr r3, [r11, #176]
    add.w r2, r2, r3
    add.w r1, r1, r2
    movw r12, #49664
    movt r12, #1
    cmp r1, r12
    bhs.w .Lfailed
    ldrb r1, [r7, r1]
    add.w r0, r0, r1
    str r0, [r11, #188]
    b.w .Ldc_means_2w_1w_5w_0_end
.Ldc_means_2w_1w_5w_0_else:
.Ldc_means_2w_1w_5w_0_end:
    ldr r0, [r11, #184]
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_5w_1_else
    ldr r0, [r11, #188]
    ldr r1, [r11, #136]
    movw r2, #1
    sub.w r1, r1, r2
    ldr r2, [r11, #172]
    ldr r3, [r11, #176]
    add.w r2, r2, r3
    ldr r3, [r11, #128]
    mul r2, r2, r3
    add.w r1, r1, r2
    movw r12, #49664
    movt r12, #1
    cmp r1, r12
    bhs.w .Lfailed
    ldrb r1, [r7, r1]
    add.w r0, r0, r1
    str r0, [r11, #188]
    b.w .Ldc_means_2w_1w_5w_1_end
.Ldc_means_2w_1w_5w_1_else:
.Ldc_means_2w_1w_5w_1_end:
    ldr r0, [r11, #176]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #176]
    b.w .Ldc_means_2w_1w_5
.Ldc_means_2w_1w_5_end:
    ldr r0, [r11, #180]
    ldr r1, [r11, #184]
    add.w r0, r0, r1
    cmp r0, #0
    beq.w .Ldc_means_2w_1w_6_else
    ldr r0, [r11, #188]
    ldr r1, [r11, #160]
    ldr r2, [r11, #180]
    ldr r3, [r11, #184]
    add.w r2, r2, r3
    mul r1, r1, r2
    movw r2, #1
    lsr.w r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #164]
    ldr r2, [r11, #180]
    ldr r3, [r11, #184]
    and.w r2, r2, r3
    add.w r1, r1, r2
    lsr.w r0, r0, r1
    str r0, [r11, #152]
    b.w .Ldc_means_2w_1w_6_end
.Ldc_means_2w_1w_6_else:
    movw r0, #128
    str r0, [r11, #152]
.Ldc_means_2w_1w_6_end:
    ldr r0, [r11, #172]
    movw r1, #2
    mul r0, r0, r1
    ldr r1, [r11, #168]
    add.w r0, r0, r1
    ldr r1, [r11, #164]
    lsr.w r0, r0, r1
    ldr r1, [r11, #152]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #168]
    ldr r1, [r11, #160]
    add.w r0, r0, r1
    str r0, [r11, #168]
    b.w .Ldc_means_2w_1
.Ldc_means_2w_1_end:
    ldr r0, [r11, #172]
    ldr r1, [r11, #160]
    add.w r0, r0, r1
    str r0, [r11, #172]
    b.w .Ldc_means_2
.Ldc_means_2_end:
    pop {r12, pc}
.thumb_func
.Lproc_gradients:
    push {r12, lr}
    ldr r0, [r11, #292]
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #288]
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Lgradients_2_else
    movw r0, #3
    str r0, [r11, #192]
    movw r0, #34
    str r0, [r11, #196]
    b.w .Lgradients_2_end
.Lgradients_2_else:
    movw r0, #7
    str r0, [r11, #192]
    movw r0, #5
    str r0, [r11, #196]
.Lgradients_2_end:
    movw r0, #0
    str r0, [r11, #200]
    movw r0, #0
    str r0, [r11, #204]
    movw r0, #1
    str r0, [r11, #176]
.Lgradients_6:
    ldr r0, [r11, #176]
    ldr r1, [r11, #192]
    movw r2, #2
    add.w r1, r1, r2
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lgradients_6_end
    ldr r0, [r11, #200]
    ldr r1, [r11, #176]
    ldr r2, [r11, #136]
    ldr r3, [r11, #128]
    sub.w r2, r2, r3
    ldr r3, [r11, #192]
    ldr r8, [r11, #176]
    add.w r3, r3, r8
    add.w r2, r2, r3
    movw r12, #49664
    movt r12, #1
    cmp r2, r12
    bhs.w .Lfailed
    ldrb r2, [r7, r2]
    ldr r3, [r11, #136]
    ldr r8, [r11, #128]
    sub.w r3, r3, r8
    ldr r8, [r11, #192]
    ldr r9, [r11, #176]
    sub.w r8, r8, r9
    add.w r3, r3, r8
    movw r12, #49664
    movt r12, #1
    cmp r3, r12
    bhs.w .Lfailed
    ldrb r3, [r7, r3]
    sub.w r2, r2, r3
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #200]
    ldr r0, [r11, #204]
    ldr r1, [r11, #176]
    ldr r2, [r11, #136]
    movw r3, #1
    sub.w r2, r2, r3
    ldr r3, [r11, #192]
    ldr r8, [r11, #176]
    add.w r3, r3, r8
    ldr r8, [r11, #128]
    mul r3, r3, r8
    add.w r2, r2, r3
    movw r12, #49664
    movt r12, #1
    cmp r2, r12
    bhs.w .Lfailed
    ldrb r2, [r7, r2]
    ldr r3, [r11, #136]
    movw r8, #1
    sub.w r3, r3, r8
    ldr r8, [r11, #192]
    ldr r9, [r11, #176]
    sub.w r8, r8, r9
    ldr r9, [r11, #128]
    mul r8, r8, r9
    add.w r3, r3, r8
    movw r12, #49664
    movt r12, #1
    cmp r3, r12
    bhs.w .Lfailed
    ldrb r3, [r7, r3]
    sub.w r2, r2, r3
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #204]
    ldr r0, [r11, #176]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #176]
    b.w .Lgradients_6
.Lgradients_6_end:
    ldr r0, [r11, #200]
    ldr r1, [r11, #196]
    mul r0, r0, r1
    movw r1, #32
    add.w r0, r0, r1
    movw r1, #6
    asr.w r0, r0, r1
    str r0, [r11, #200]
    ldr r0, [r11, #204]
    ldr r1, [r11, #196]
    mul r0, r0, r1
    movw r1, #32
    add.w r0, r0, r1
    movw r1, #6
    asr.w r0, r0, r1
    str r0, [r11, #204]
    ldr r0, [r11, #136]
    ldr r1, [r11, #128]
    sub.w r0, r0, r1
    ldr r1, [r11, #132]
    movw r2, #1
    sub.w r1, r1, r2
    add.w r0, r0, r1
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    ldr r1, [r11, #136]
    movw r2, #1
    sub.w r1, r1, r2
    ldr r2, [r11, #132]
    movw r3, #1
    sub.w r2, r2, r3
    ldr r3, [r11, #128]
    mul r2, r2, r3
    add.w r1, r1, r2
    movw r12, #49664
    movt r12, #1
    cmp r1, r12
    bhs.w .Lfailed
    ldrb r1, [r7, r1]
    add.w r0, r0, r1
    movw r1, #16
    mul r0, r0, r1
    movw r1, #16
    add.w r0, r0, r1
    ldr r1, [r11, #192]
    ldr r2, [r11, #200]
    ldr r3, [r11, #204]
    add.w r2, r2, r3
    mul r1, r1, r2
    sub.w r0, r0, r1
    str r0, [r11, #208]
    pop {r12, pc}
.thumb_func
.Lproc_predict_plane:
    push {r12, lr}
    bl .Lproc_geometry
    ldr r0, [r11, #300]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lfailed
    ldr r0, [r11, #300]
    str r0, [r11, #156]
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Lpredict_plane_3_else
    ldr r0, [r11, #300]
    movw r1, #3
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_3a_0_else
    movw r0, #2
    ldr r1, [r11, #300]
    sub.w r0, r0, r1
    str r0, [r11, #156]
    b.w .Lpredict_plane_3a_0_end
.Lpredict_plane_3a_0_else:
.Lpredict_plane_3a_0_end:
    b.w .Lpredict_plane_3_end
.Lpredict_plane_3_else:
.Lpredict_plane_3_end:
    ldr r0, [r11, #156]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4_else
    ldr r0, [r11, #292]
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    str r0, [r11, #148]
.Lpredict_plane_4a_2:
    ldr r0, [r11, #148]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4a_2_end
    movw r0, #0
    str r0, [r11, #144]
    ldr r0, [r11, #136]
    ldr r1, [r11, #148]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
.Lpredict_plane_4a_2w_2:
    ldr r0, [r11, #144]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4a_2w_2_end
    ldr r0, [r11, #136]
    ldr r1, [r11, #128]
    sub.w r0, r0, r1
    ldr r1, [r11, #144]
    add.w r0, r0, r1
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    str r0, [r11, #152]
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #144]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lpredict_plane_4a_2w_2
.Lpredict_plane_4a_2w_2_end:
    ldr r0, [r11, #148]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #148]
    b.w .Lpredict_plane_4a_2
.Lpredict_plane_4a_2_end:
    b.w .Lpredict_plane_4_end
.Lpredict_plane_4_else:
    ldr r0, [r11, #156]
    movw r1, #1
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0_else
    ldr r0, [r11, #288]
    cmp r0, #0
    beq.w .Lfailed
    movw r0, #0
    str r0, [r11, #148]
.Lpredict_plane_4b_0a_2:
    ldr r0, [r11, #148]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0a_2_end
    movw r0, #0
    str r0, [r11, #144]
    ldr r0, [r11, #136]
    ldr r1, [r11, #148]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
.Lpredict_plane_4b_0a_2w_2:
    ldr r0, [r11, #144]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0a_2w_2_end
    ldr r0, [r11, #136]
    movw r1, #1
    sub.w r0, r0, r1
    ldr r1, [r11, #148]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    add.w r0, r0, r1
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    str r0, [r11, #152]
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #144]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lpredict_plane_4b_0a_2w_2
.Lpredict_plane_4b_0a_2w_2_end:
    ldr r0, [r11, #148]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #148]
    b.w .Lpredict_plane_4b_0a_2
.Lpredict_plane_4b_0a_2_end:
    b.w .Lpredict_plane_4b_0_end
.Lpredict_plane_4b_0_else:
    ldr r0, [r11, #156]
    movw r1, #2
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0_else
    bl .Lproc_dc_means
    movw r0, #0
    str r0, [r11, #148]
.Lpredict_plane_4b_0b_0a_2:
    ldr r0, [r11, #148]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0a_2_end
    movw r0, #0
    str r0, [r11, #144]
    ldr r0, [r11, #136]
    ldr r1, [r11, #148]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
.Lpredict_plane_4b_0b_0a_2w_2:
    ldr r0, [r11, #144]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0a_2w_2_end
    ldr r0, [r11, #148]
    ldr r1, [r11, #164]
    lsr.w r0, r0, r1
    movw r1, #2
    mul r0, r0, r1
    ldr r1, [r11, #144]
    ldr r2, [r11, #164]
    lsr.w r1, r1, r2
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #152]
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #144]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lpredict_plane_4b_0b_0a_2w_2
.Lpredict_plane_4b_0b_0a_2w_2_end:
    ldr r0, [r11, #148]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #148]
    b.w .Lpredict_plane_4b_0b_0a_2
.Lpredict_plane_4b_0b_0a_2_end:
    b.w .Lpredict_plane_4b_0b_0_end
.Lpredict_plane_4b_0b_0_else:
    bl .Lproc_gradients
    movw r0, #0
    str r0, [r11, #148]
.Lpredict_plane_4b_0b_0b_2:
    ldr r0, [r11, #148]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0b_2_end
    movw r0, #0
    str r0, [r11, #144]
    ldr r0, [r11, #136]
    ldr r1, [r11, #148]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
.Lpredict_plane_4b_0b_0b_2w_2:
    ldr r0, [r11, #144]
    ldr r1, [r11, #132]
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0b_2w_2_end
    ldr r0, [r11, #208]
    ldr r1, [r11, #200]
    ldr r2, [r11, #144]
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #204]
    ldr r2, [r11, #148]
    mul r1, r1, r2
    add.w r0, r0, r1
    movw r1, #5
    asr.w r0, r0, r1
    str r0, [r11, #152]
    ldr r0, [r11, #152]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0b_2w_2w_1_else
    movw r0, #0
    str r0, [r11, #152]
    b.w .Lpredict_plane_4b_0b_0b_2w_2w_1_end
.Lpredict_plane_4b_0b_0b_2w_2w_1_else:
.Lpredict_plane_4b_0b_0b_2w_2w_1_end:
    ldr r0, [r11, #152]
    movw r1, #255
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Lpredict_plane_4b_0b_0b_2w_2w_2_else
    movw r0, #255
    str r0, [r11, #152]
    b.w .Lpredict_plane_4b_0b_0b_2w_2w_2_end
.Lpredict_plane_4b_0b_0b_2w_2w_2_else:
.Lpredict_plane_4b_0b_0b_2w_2w_2_end:
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #144]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #144]
    b.w .Lpredict_plane_4b_0b_0b_2w_2
.Lpredict_plane_4b_0b_0b_2w_2_end:
    ldr r0, [r11, #148]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #148]
    b.w .Lpredict_plane_4b_0b_0b_2
.Lpredict_plane_4b_0b_0b_2_end:
.Lpredict_plane_4b_0b_0_end:
.Lpredict_plane_4b_0_end:
.Lpredict_plane_4_end:
    pop {r12, pc}
.thumb_func
.Lproc_luma_dc:
    push {r12, lr}
    movw r0, #0
    str r0, [r11, #212]
.Lluma_dc_1:
    ldr r0, [r11, #212]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lluma_dc_1_end
    ldr r0, [r11, #212]
    movw r1, #4
    mul r0, r0, r1
    str r0, [r11, #216]
    ldr r0, [r11, #216]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #220]
    ldr r0, [r11, #216]
    movw r1, #1
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #224]
    ldr r0, [r11, #216]
    movw r1, #2
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #228]
    ldr r0, [r11, #216]
    movw r1, #3
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #232]
    ldr r0, [r11, #220]
    ldr r1, [r11, #232]
    add.w r0, r0, r1
    str r0, [r11, #236]
    ldr r0, [r11, #220]
    ldr r1, [r11, #232]
    sub.w r0, r0, r1
    str r0, [r11, #240]
    ldr r0, [r11, #224]
    ldr r1, [r11, #228]
    add.w r0, r0, r1
    str r0, [r11, #244]
    ldr r0, [r11, #224]
    ldr r1, [r11, #228]
    sub.w r0, r0, r1
    str r0, [r11, #248]
    ldr r0, [r11, #212]
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #4
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #12
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #8
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #212]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #212]
    b.w .Lluma_dc_1
.Lluma_dc_1_end:
    movw r0, #0
    str r0, [r11, #212]
.Lluma_dc_3:
    ldr r0, [r11, #212]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Lluma_dc_3_end
    ldr r0, [r11, #212]
    movw r1, #4
    mul r0, r0, r1
    str r0, [r11, #216]
    ldr r0, [r11, #216]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #220]
    ldr r0, [r11, #216]
    movw r1, #1
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #224]
    ldr r0, [r11, #216]
    movw r1, #2
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #228]
    ldr r0, [r11, #216]
    movw r1, #3
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #232]
    ldr r0, [r11, #220]
    ldr r1, [r11, #232]
    add.w r0, r0, r1
    str r0, [r11, #236]
    ldr r0, [r11, #220]
    ldr r1, [r11, #232]
    sub.w r0, r0, r1
    str r0, [r11, #240]
    ldr r0, [r11, #224]
    ldr r1, [r11, #228]
    add.w r0, r0, r1
    str r0, [r11, #244]
    ldr r0, [r11, #224]
    ldr r1, [r11, #228]
    sub.w r0, r0, r1
    str r0, [r11, #248]
    ldr r0, [r11, #212]
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    add.w r1, r1, r2
    movw r2, #52
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    movw r0, #4
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    add.w r1, r1, r2
    movw r2, #52
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    movw r0, #12
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    sub.w r1, r1, r2
    movw r2, #52
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    movw r0, #8
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    sub.w r1, r1, r2
    movw r2, #52
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #212]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #212]
    b.w .Lluma_dc_3
.Lluma_dc_3_end:
    pop {r12, pc}
.thumb_func
.Lproc_chroma_dc:
    push {r12, lr}
    movw r0, #12
    ldr r1, [r11, #296]
    movw r2, #4
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #216]
    movw r0, #0
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    movw r1, #1
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r1, [r12, r1, lsl #2]
    add.w r0, r0, r1
    str r0, [r11, #220]
    movw r0, #0
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    movw r1, #1
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r1, [r12, r1, lsl #2]
    sub.w r0, r0, r1
    str r0, [r11, #224]
    movw r0, #2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    movw r1, #3
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r1, [r12, r1, lsl #2]
    add.w r0, r0, r1
    str r0, [r11, #228]
    movw r0, #2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r0, [r12, r0, lsl #2]
    movw r1, #3
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r1, [r12, r1, lsl #2]
    sub.w r0, r0, r1
    str r0, [r11, #232]
    ldr r0, [r11, #216]
    ldr r1, [r11, #220]
    ldr r2, [r11, #228]
    add.w r1, r1, r2
    movw r2, #104
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #216]
    movw r1, #1
    add.w r0, r0, r1
    ldr r1, [r11, #224]
    ldr r2, [r11, #232]
    add.w r1, r1, r2
    movw r2, #104
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #216]
    movw r1, #2
    add.w r0, r0, r1
    ldr r1, [r11, #220]
    ldr r2, [r11, #228]
    sub.w r1, r1, r2
    movw r2, #104
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #216]
    movw r1, #3
    add.w r0, r0, r1
    ldr r1, [r11, #224]
    ldr r2, [r11, #232]
    sub.w r1, r1, r2
    movw r2, #104
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    str r1, [r12, r0, lsl #2]
    pop {r12, pc}
.thumb_func
.Lproc_add_tile:
    push {r12, lr}
    ldr r0, [r11, #296]
    cmp r0, #0
    beq.w .Ladd_tile_0_else
    movw r0, #12
    ldr r1, [r11, #296]
    movw r2, #4
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #308]
    movw r2, #2
    mul r1, r1, r2
    add.w r0, r0, r1
    ldr r1, [r11, #304]
    add.w r0, r0, r1
    str r0, [r11, #216]
    b.w .Ladd_tile_0_end
.Ladd_tile_0_else:
    ldr r0, [r11, #308]
    movw r1, #4
    mul r0, r0, r1
    ldr r1, [r11, #304]
    add.w r0, r0, r1
    str r0, [r11, #216]
.Ladd_tile_0_end:
    ldr r0, [r11, #216]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1152
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #256]
    ldr r0, [r11, #28]
    cmp r0, #0
    beq.w .Ladd_tile_2_else
    movw r0, #0
    ldr r1, [r11, #256]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #1
    str r0, [r11, #176]
.Ladd_tile_2a_2:
    ldr r0, [r11, #176]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_2_end
    movw r0, #256
    str r0, [r11, #252]
    ldr r0, [r11, #176]
    movw r1, #5
    and.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_2w_1_else
    movw r0, #208
    str r0, [r11, #252]
    b.w .Ladd_tile_2a_2w_1_end
.Ladd_tile_2a_2w_1_else:
.Ladd_tile_2a_2w_1_end:
    ldr r0, [r11, #176]
    movw r1, #5
    and.w r0, r0, r1
    movw r1, #5
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_2w_2_else
    movw r0, #320
    str r0, [r11, #252]
    b.w .Ladd_tile_2a_2w_2_end
.Ladd_tile_2a_2w_2_else:
.Ladd_tile_2a_2w_2_end:
    ldr r0, [r11, #176]
    ldr r1, [r11, #176]
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #384
    ldr r1, [r12, r1, lsl #2]
    ldr r2, [r11, #252]
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #176]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #176]
    b.w .Ladd_tile_2a_2
.Ladd_tile_2a_2_end:
    movw r0, #0
    str r0, [r11, #212]
.Ladd_tile_2a_4:
    ldr r0, [r11, #212]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_4_end
    ldr r0, [r11, #212]
    movw r1, #4
    mul r0, r0, r1
    str r0, [r11, #216]
    ldr r0, [r11, #216]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #220]
    ldr r0, [r11, #216]
    movw r1, #1
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #224]
    ldr r0, [r11, #216]
    movw r1, #2
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #228]
    ldr r0, [r11, #216]
    movw r1, #3
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #232]
    ldr r0, [r11, #220]
    ldr r1, [r11, #228]
    add.w r0, r0, r1
    str r0, [r11, #236]
    ldr r0, [r11, #220]
    ldr r1, [r11, #228]
    sub.w r0, r0, r1
    str r0, [r11, #240]
    ldr r0, [r11, #224]
    ldr r1, [r11, #232]
    movw r2, #1
    asr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #244]
    ldr r0, [r11, #224]
    movw r1, #1
    asr.w r0, r0, r1
    ldr r1, [r11, #232]
    sub.w r0, r0, r1
    str r0, [r11, #248]
    ldr r0, [r11, #212]
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    str r1, [r12, r0, lsl #2]
    movw r0, #4
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    str r1, [r12, r0, lsl #2]
    movw r0, #8
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    str r1, [r12, r0, lsl #2]
    movw r0, #12
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #212]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #212]
    b.w .Ladd_tile_2a_4
.Ladd_tile_2a_4_end:
    movw r0, #0
    str r0, [r11, #212]
.Ladd_tile_2a_6:
    ldr r0, [r11, #212]
    movw r1, #4
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_6_end
    ldr r0, [r11, #212]
    movw r1, #4
    mul r0, r0, r1
    str r0, [r11, #216]
    ldr r0, [r11, #216]
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #220]
    ldr r0, [r11, #216]
    movw r1, #1
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #224]
    ldr r0, [r11, #216]
    movw r1, #2
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #228]
    ldr r0, [r11, #216]
    movw r1, #3
    add.w r0, r0, r1
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1920
    ldr r0, [r12, r0, lsl #2]
    str r0, [r11, #232]
    ldr r0, [r11, #220]
    ldr r1, [r11, #228]
    add.w r0, r0, r1
    str r0, [r11, #236]
    ldr r0, [r11, #220]
    ldr r1, [r11, #228]
    sub.w r0, r0, r1
    str r0, [r11, #240]
    ldr r0, [r11, #224]
    ldr r1, [r11, #232]
    movw r2, #1
    asr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #244]
    ldr r0, [r11, #224]
    movw r1, #1
    asr.w r0, r0, r1
    ldr r1, [r11, #232]
    sub.w r0, r0, r1
    str r0, [r11, #248]
    ldr r0, [r11, #212]
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #4
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    add.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #8
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #240]
    ldr r2, [r11, #248]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    movw r0, #12
    ldr r1, [r11, #212]
    add.w r0, r0, r1
    ldr r1, [r11, #236]
    ldr r2, [r11, #244]
    sub.w r1, r1, r2
    movw r2, #1
    mul r1, r1, r2
    movw r12, #96
    cmp r0, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    str r1, [r12, r0, lsl #2]
    ldr r0, [r11, #212]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #212]
    b.w .Ladd_tile_2a_6
.Ladd_tile_2a_6_end:
    bl .Lproc_geometry
    ldr r0, [r11, #136]
    ldr r1, [r11, #308]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    ldr r2, [r11, #304]
    add.w r1, r1, r2
    movw r2, #4
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
    movw r0, #0
    str r0, [r11, #176]
.Ladd_tile_2a_10:
    ldr r0, [r11, #176]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_10_end
    ldr r0, [r11, #140]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    ldr r1, [r11, #176]
    movw r12, #96
    cmp r1, r12
    bhs.w .Lfailed
    addw r12, r11, #1536
    ldr r1, [r12, r1, lsl #2]
    movw r2, #32
    add.w r1, r1, r2
    movw r2, #6
    asr.w r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #152]
    ldr r0, [r11, #152]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_10w_1_else
    movw r0, #0
    str r0, [r11, #152]
    b.w .Ladd_tile_2a_10w_1_end
.Ladd_tile_2a_10w_1_else:
.Ladd_tile_2a_10w_1_end:
    ldr r0, [r11, #152]
    movw r1, #255
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_10w_2_else
    movw r0, #255
    str r0, [r11, #152]
    b.w .Ladd_tile_2a_10w_2_end
.Ladd_tile_2a_10w_2_else:
.Ladd_tile_2a_10w_2_end:
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #176]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #176]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #176]
    movw r1, #3
    and.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2a_10w_6_else
    ldr r0, [r11, #140]
    ldr r1, [r11, #128]
    add.w r0, r0, r1
    movw r1, #4
    sub.w r0, r0, r1
    str r0, [r11, #140]
    b.w .Ladd_tile_2a_10w_6_end
.Ladd_tile_2a_10w_6_else:
.Ladd_tile_2a_10w_6_end:
    b.w .Ladd_tile_2a_10
.Ladd_tile_2a_10_end:
    b.w .Ladd_tile_2_end
.Ladd_tile_2_else:
    ldr r0, [r11, #256]
    movw r1, #32
    add.w r0, r0, r1
    movw r1, #6
    asr.w r0, r0, r1
    str r0, [r11, #260]
    ldr r0, [r11, #260]
    cmp r0, #0
    beq.w .Ladd_tile_2b_1_else
    bl .Lproc_geometry
    ldr r0, [r11, #136]
    ldr r1, [r11, #308]
    ldr r2, [r11, #128]
    mul r1, r1, r2
    ldr r2, [r11, #304]
    add.w r1, r1, r2
    movw r2, #4
    mul r1, r1, r2
    add.w r0, r0, r1
    str r0, [r11, #140]
    movw r0, #0
    str r0, [r11, #176]
.Ladd_tile_2b_1a_3:
    ldr r0, [r11, #176]
    movw r1, #16
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2b_1a_3_end
    ldr r0, [r11, #140]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    ldrb r0, [r7, r0]
    ldr r1, [r11, #260]
    add.w r0, r0, r1
    str r0, [r11, #152]
    ldr r0, [r11, #152]
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it lt
    movlt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2b_1a_3w_1_else
    movw r0, #0
    str r0, [r11, #152]
    b.w .Ladd_tile_2b_1a_3w_1_end
.Ladd_tile_2b_1a_3w_1_else:
.Ladd_tile_2b_1a_3w_1_end:
    ldr r0, [r11, #152]
    movw r1, #255
    cmp r0, r1
    mov.w r0, #0
    it gt
    movgt r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2b_1a_3w_2_else
    movw r0, #255
    str r0, [r11, #152]
    b.w .Ladd_tile_2b_1a_3w_2_end
.Ladd_tile_2b_1a_3w_2_else:
.Ladd_tile_2b_1a_3w_2_end:
    ldr r0, [r11, #140]
    ldr r1, [r11, #152]
    movw r12, #49664
    movt r12, #1
    cmp r0, r12
    bhs.w .Lfailed
    strb r1, [r7, r0]
    ldr r0, [r11, #176]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #176]
    ldr r0, [r11, #140]
    movw r1, #1
    add.w r0, r0, r1
    str r0, [r11, #140]
    ldr r0, [r11, #176]
    movw r1, #3
    and.w r0, r0, r1
    movw r1, #0
    cmp r0, r1
    mov.w r0, #0
    it eq
    moveq r0, #1
    cmp r0, #0
    beq.w .Ladd_tile_2b_1a_3w_6_else
    ldr r0, [r11, #140]
    ldr r1, [r11, #128]
    add.w r0, r0, r1
    movw r1, #4
    sub.w r0, r0, r1
    str r0, [r11, #140]
    b.w .Ladd_tile_2b_1a_3w_6_end
.Ladd_tile_2b_1a_3w_6_else:
.Ladd_tile_2b_1a_3w_6_end:
    b.w .Ladd_tile_2b_1a_3
.Ladd_tile_2b_1a_3_end:
    b.w .Ladd_tile_2b_1_end
.Ladd_tile_2b_1_else:
.Ladd_tile_2b_1_end:
.Ladd_tile_2_end:
    pop {r12, pc}
.p2align 2
.equ .Llookup_cavlc_roots_length, 29
.Llookup_cavlc_roots:
    .word 128
    .word 252
    .word 376
    .word 500
    .word 526
    .word 558
    .word 586
    .word 612
    .word 636
    .word 658
    .word 678
    .word 696
    .word 712
    .word 726
    .word 738
    .word 748
    .word 756
    .word 762
    .word 766
    .word 768
    .word 774
    .word 778
    .word 780
    .word 782
    .word 786
    .word 792
    .word 800
    .word 810
    .word 822
.p2align 2
.equ .Llookup_cavlc_edges_length, 724
.Llookup_cavlc_edges:
    .word 130
    .word 0
    .word 132
    .word 5
    .word 134
    .word 10
    .word 136
    .word 248
    .word 138
    .word 244
    .word 140
    .word 238
    .word 142
    .word 232
    .word 144
    .word 226
    .word 146
    .word 220
    .word 148
    .word 206
    .word 150
    .word 192
    .word 152
    .word 178
    .word 154
    .word 164
    .word 156
    .word 158
    .word 127
    .word 53
    .word 160
    .word 162
    .word 64
    .word 66
    .word 65
    .word 60
    .word 166
    .word 172
    .word 168
    .word 170
    .word 67
    .word 62
    .word 61
    .word 56
    .word 174
    .word 176
    .word 63
    .word 58
    .word 57
    .word 52
    .word 180
    .word 186
    .word 182
    .word 184
    .word 59
    .word 54
    .word 49
    .word 48
    .word 188
    .word 190
    .word 55
    .word 50
    .word 45
    .word 44
    .word 194
    .word 200
    .word 196
    .word 198
    .word 51
    .word 46
    .word 41
    .word 40
    .word 202
    .word 204
    .word 47
    .word 42
    .word 37
    .word 36
    .word 208
    .word 214
    .word 210
    .word 212
    .word 32
    .word 38
    .word 33
    .word 28
    .word 216
    .word 218
    .word 43
    .word 34
    .word 29
    .word 24
    .word 222
    .word 224
    .word 39
    .word 30
    .word 25
    .word 20
    .word 228
    .word 230
    .word 35
    .word 26
    .word 21
    .word 16
    .word 234
    .word 236
    .word 31
    .word 22
    .word 17
    .word 12
    .word 240
    .word 242
    .word 27
    .word 18
    .word 13
    .word 8
    .word 246
    .word 19
    .word 23
    .word 14
    .word 250
    .word 15
    .word 9
    .word 4
    .word 254
    .word 374
    .word 256
    .word 370
    .word 258
    .word 360
    .word 260
    .word 354
    .word 262
    .word 348
    .word 264
    .word 342
    .word 266
    .word 336
    .word 268
    .word 322
    .word 270
    .word 308
    .word 272
    .word 294
    .word 274
    .word 284
    .word 276
    .word 278
    .word 127
    .word 63
    .word 280
    .word 282
    .word 67
    .word 66
    .word 65
    .word 64
    .word 286
    .word 292
    .word 288
    .word 290
    .word 61
    .word 60
    .word 62
    .word 57
    .word 58
    .word 56
    .word 296
    .word 302
    .word 298
    .word 300
    .word 59
    .word 54
    .word 53
    .word 52
    .word 304
    .word 306
    .word 55
    .word 50
    .word 49
    .word 48
    .word 310
    .word 316
    .word 312
    .word 314
    .word 44
    .word 46
    .word 45
    .word 40
    .word 318
    .word 320
    .word 51
    .word 42
    .word 41
    .word 36
    .word 324
    .word 330
    .word 326
    .word 328
    .word 47
    .word 38
    .word 37
    .word 32
    .word 332
    .word 334
    .word 43
    .word 34
    .word 33
    .word 28
    .word 338
    .word 340
    .word 39
    .word 30
    .word 29
    .word 24
    .word 344
    .word 346
    .word 20
    .word 26
    .word 25
    .word 16
    .word 350
    .word 352
    .word 35
    .word 22
    .word 21
    .word 12
    .word 356
    .word 358
    .word 31
    .word 18
    .word 17
    .word 8
    .word 362
    .word 368
    .word 364
    .word 366
    .word 27
    .word 14
    .word 13
    .word 4
    .word 23
    .word 9
    .word 372
    .word 10
    .word 19
    .word 15
    .word 5
    .word 0
    .word 378
    .word 486
    .word 380
    .word 472
    .word 382
    .word 458
    .word 384
    .word 444
    .word 386
    .word 430
    .word 388
    .word 416
    .word 390
    .word 404
    .word 392
    .word 398
    .word 394
    .word 396
    .word 127
    .word 64
    .word 67
    .word 66
    .word 400
    .word 402
    .word 65
    .word 60
    .word 63
    .word 62
    .word 406
    .word 412
    .word 408
    .word 410
    .word 61
    .word 56
    .word 59
    .word 58
    .word 414
    .word 53
    .word 57
    .word 52
    .word 418
    .word 424
    .word 420
    .word 422
    .word 48
    .word 54
    .word 49
    .word 44
    .word 426
    .word 428
    .word 55
    .word 50
    .word 45
    .word 40
    .word 432
    .word 438
    .word 434
    .word 436
    .word 51
    .word 46
    .word 41
    .word 36
    .word 440
    .word 442
    .word 47
    .word 42
    .word 37
    .word 32
    .word 446
    .word 452
    .word 448
    .word 450
    .word 28
    .word 24
    .word 38
    .word 20
    .word 454
    .word 456
    .word 43
    .word 34
    .word 33
    .word 16
    .word 460
    .word 466
    .word 462
    .word 464
    .word 12
    .word 30
    .word 29
    .word 8
    .word 468
    .word 470
    .word 39
    .word 26
    .word 25
    .word 4
    .word 474
    .word 480
    .word 476
    .word 478
    .word 21
    .word 22
    .word 17
    .word 18
    .word 482
    .word 484
    .word 13
    .word 35
    .word 14
    .word 9
    .word 488
    .word 494
    .word 490
    .word 492
    .word 31
    .word 27
    .word 23
    .word 19
    .word 496
    .word 498
    .word 15
    .word 10
    .word 5
    .word 0
    .word 502
    .word 5
    .word 504
    .word 0
    .word 506
    .word 10
    .word 508
    .word 520
    .word 510
    .word 518
    .word 512
    .word 516
    .word 19
    .word 514
    .word 18
    .word 17
    .word 14
    .word 13
    .word 16
    .word 12
    .word 522
    .word 524
    .word 8
    .word 15
    .word 9
    .word 4
    .word 528
    .word 0
    .word 530
    .word 556
    .word 532
    .word 554
    .word 534
    .word 552
    .word 536
    .word 550
    .word 538
    .word 548
    .word 540
    .word 546
    .word 542
    .word 544
    .word 127
    .word 15
    .word 14
    .word 13
    .word 12
    .word 11
    .word 10
    .word 9
    .word 8
    .word 7
    .word 6
    .word 5
    .word 4
    .word 3
    .word 2
    .word 1
    .word 560
    .word 580
    .word 562
    .word 576
    .word 564
    .word 574
    .word 566
    .word 572
    .word 568
    .word 570
    .word 14
    .word 13
    .word 12
    .word 11
    .word 10
    .word 9
    .word 8
    .word 7
    .word 578
    .word 4
    .word 6
    .word 5
    .word 582
    .word 584
    .word 3
    .word 2
    .word 1
    .word 0
    .word 588
    .word 606
    .word 590
    .word 602
    .word 592
    .word 600
    .word 594
    .word 598
    .word 596
    .word 12
    .word 13
    .word 11
    .word 10
    .word 9
    .word 8
    .word 5
    .word 604
    .word 7
    .word 4
    .word 0
    .word 608
    .word 610
    .word 6
    .word 3
    .word 2
    .word 1
    .word 614
    .word 630
    .word 616
    .word 626
    .word 618
    .word 624
    .word 620
    .word 622
    .word 12
    .word 11
    .word 10
    .word 0
    .word 9
    .word 7
    .word 628
    .word 8
    .word 3
    .word 2
    .word 632
    .word 634
    .word 6
    .word 5
    .word 4
    .word 1
    .word 638
    .word 652
    .word 640
    .word 648
    .word 642
    .word 646
    .word 644
    .word 10
    .word 11
    .word 9
    .word 8
    .word 2
    .word 650
    .word 7
    .word 1
    .word 0
    .word 654
    .word 656
    .word 6
    .word 5
    .word 4
    .word 3
    .word 660
    .word 672
    .word 662
    .word 670
    .word 664
    .word 9
    .word 666
    .word 8
    .word 668
    .word 1
    .word 10
    .word 0
    .word 7
    .word 6
    .word 674
    .word 676
    .word 5
    .word 4
    .word 3
    .word 2
    .word 680
    .word 692
    .word 682
    .word 690
    .word 684
    .word 8
    .word 686
    .word 7
    .word 688
    .word 1
    .word 9
    .word 0
    .word 6
    .word 4
    .word 694
    .word 5
    .word 3
    .word 2
    .word 698
    .word 710
    .word 700
    .word 708
    .word 702
    .word 7
    .word 704
    .word 1
    .word 706
    .word 2
    .word 8
    .word 0
    .word 6
    .word 3
    .word 5
    .word 4
    .word 714
    .word 724
    .word 716
    .word 6
    .word 718
    .word 5
    .word 720
    .word 2
    .word 722
    .word 7
    .word 1
    .word 0
    .word 4
    .word 3
    .word 728
    .word 736
    .word 730
    .word 5
    .word 732
    .word 2
    .word 734
    .word 6
    .word 1
    .word 0
    .word 4
    .word 3
    .word 740
    .word 4
    .word 742
    .word 746
    .word 744
    .word 2
    .word 0
    .word 1
    .word 3
    .word 5
    .word 750
    .word 3
    .word 752
    .word 2
    .word 754
    .word 4
    .word 0
    .word 1
    .word 758
    .word 2
    .word 760
    .word 3
    .word 0
    .word 1
    .word 764
    .word 2
    .word 0
    .word 1
    .word 0
    .word 1
    .word 770
    .word 0
    .word 772
    .word 1
    .word 3
    .word 2
    .word 776
    .word 0
    .word 2
    .word 1
    .word 1
    .word 0
    .word 1
    .word 0
    .word 784
    .word 0
    .word 2
    .word 1
    .word 788
    .word 790
    .word 3
    .word 2
    .word 1
    .word 0
    .word 794
    .word 798
    .word 796
    .word 2
    .word 4
    .word 3
    .word 1
    .word 0
    .word 802
    .word 808
    .word 804
    .word 806
    .word 5
    .word 4
    .word 3
    .word 2
    .word 1
    .word 0
    .word 812
    .word 818
    .word 814
    .word 816
    .word 1
    .word 2
    .word 4
    .word 3
    .word 820
    .word 0
    .word 6
    .word 5
    .word 824
    .word 846
    .word 826
    .word 844
    .word 828
    .word 6
    .word 830
    .word 7
    .word 832
    .word 8
    .word 834
    .word 9
    .word 836
    .word 10
    .word 838
    .word 11
    .word 840
    .word 12
    .word 842
    .word 13
    .word 127
    .word 14
    .word 5
    .word 4
    .word 848
    .word 850
    .word 3
    .word 2
    .word 1
    .word 0
.p2align 2
.equ .Llookup_cavlc_scan_length, 16
.Llookup_cavlc_scan:
    .word 0
    .word 1
    .word 4
    .word 8
    .word 5
    .word 2
    .word 3
    .word 6
    .word 9
    .word 12
    .word 13
    .word 10
    .word 7
    .word 11
    .word 14
    .word 15
.size decode_intra, .-decode_intra
.section .note.GNU-stack,"",%progbits
