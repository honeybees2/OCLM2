/* Linker script bare-metal para BeagleBone Black (carregado pelo U-Boot em 0x82000000) */
ENTRY(_start)

SECTIONS
{
    . = 0x82000000;
    .text : { *(.text*) }
    .rodata : { *(.rodata*) }
    .data : { *(.data*) }
    .bss : { *(.bss*) *(COMMON) }
}
