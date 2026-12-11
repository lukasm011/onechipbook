ENTRY(_start)
SECTIONS
{
    . = PROGSTART;
    .text : {*(.text)}
}