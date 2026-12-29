OUTPUT_FORMAT(elf32-littlearm)
OUTPUT_ARCH(arm)
ENTRY(plugin_start)
PHDRS { text PT_LOAD FLAGS(5); ro PT_LOAD FLAGS(4); data PT_LOAD FLAGS(6); dynamic PT_DYNAMIC FLAGS(6); }
SECTIONS {
  . = 0;
  .text : { KEEP(*(.text.header)) *(.text .text.*) *(.plt .plt.*) } :text
  . = ALIGN(4096);
  .rodata : { *(.rodata .rodata.*) } :ro
  .hash : { *(.hash) } :ro
  .dynsym : { *(.dynsym) } :ro
  .dynstr : { *(.dynstr) } :ro
  .rel.dyn : { *(.rel.dyn) } :ro
  .rel.plt : { *(.rel.plt) } :ro
  .ARM.exidx : { *(.ARM.exidx*) } :ro
  . = ALIGN(4096);
  .data : { *(.data .data.*) *(.got .got.*) } :data
  .dynamic : { *(.dynamic) } :data :dynamic
  __bss_start = .;
  .bss (NOLOAD) : { *(.bss .bss.* COMMON) } :data
  __bss_end = .;
  /DISCARD/ : { *(.comment) *(.note*) *(.ARM.attributes) *(.eh_frame*) }
}
