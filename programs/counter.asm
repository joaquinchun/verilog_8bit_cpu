    LDI R0, 252
show_count:
    ST R0, [0xF2]
delay:
    LDI R1, 0
    LDI R2, 0
    LDI R3, 0
tick:
    ADDI R1, 1
    JNZ tick
    ADDI R2, 1
    JNZ tick
    ADDI R3, 1
    JNZ tick
    LDI R1, 10
    CMP R0, R1
    JZ done
    ADDI R0, 1
    JZ wrap
    JMP show_count
wrap:
    ST R0, [0xF2]
    LDI R1, 0
    LDI R2, 0
    LDI R3, 0
zero_tick:
    ADDI R1, 1
    JNZ zero_tick
    ADDI R2, 1
    JNZ zero_tick
    ADDI R3, 1
    JNZ zero_tick
    LDI R1, 170
    ST R1, [0xF2]
    JMP delay
done:
    HALT
