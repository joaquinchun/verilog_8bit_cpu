; fibonacci: shows 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, then halts.
; R0 = previous term, R1 = current term (the one shown), R2 and R3 = scratch.
; the delay borrows R0, so prev is saved in RAM 0x00 while it runs.

    LDI R0, 0 ; prev = 0
    LDI R1, 1 ; cur = 1
loop:
    ST R1, [0xF2] ; show cur
    LDI R2, 233
    CMP R1, R2 ; Z = 1 when cur is 233
    JZ done ; stop before making the next term

    ST R0, [0x00] ; save prev
    LDI R0, 32 ; delay: 32 x 256 x 256 loops, about 0.5 s
d0:
    LDI R2, 0
d1:
    LDI R3, 0
d2:
    ADDI R3, 255 ; R3 - 1
    JNZ d2
    ADDI R2, 255
    JNZ d1
    ADDI R0, 255
    JNZ d0
    LD R0, [0x00] ; restore prev

    MOV R2, R1 ; old = cur
    ADD R1, R0 ; cur = cur + prev
    MOV R0, R2 ; prev = old
    JMP loop

done:
    HALT ; display keeps 233
