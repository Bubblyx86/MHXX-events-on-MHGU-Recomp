.syntax unified
.arm
.section .text.header,"ax"
.global plugin_start
plugin_start:
    b .Lreturn
    .word __mod0 - . + 4
    .word 0, 0
    .space 0x70
.Lreturn:
    bx lr
.section .rodata.mod0,"a"
.align 2
.global __mod0
__mod0:
    .ascii "MOD0"
    .word _DYNAMIC - __mod0
    .word __bss_start - __mod0
    .word __bss_end - __mod0
    .word 0, 0, 0
