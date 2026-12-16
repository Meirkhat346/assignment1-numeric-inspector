# Assignment 1. Numeric Data Inspector

## A. Task

[Source code](src/numeric_inspector.asm)

Copy 7 numbers, check if any bits got lost, do the maths with 125, 8 and -37. All the answers are in memory. Nothing to type in or print out.

## B. Setup and code

Windows, SASM, NASM (Intel syntax), x64. First run crashed. Fixed it in Settings > Build by switching x86 to x64. Just putting `bits 64` in the file wasn't enough.

- .data = the 7 numbers
- .bss = 7 copies + 6 answers, 8 bytes each (`resq 1`)
- .text = code. `global main` lets the linker find `main:` where the runtime calls the function. `ret` returns to the caller.

Example from my file

```asm
mov rcx, [first_number]
mov [first_copy], rcx
```

Same 125 in three places now. Two addresses in memory and one register in the CPU. RCX is a general purpose register, handy for keeping a number or an address. RIP points to the next instruction. The CPU fetches an instruction, decodes it, runs it and moves on unless e.g. a jump sends it somewhere else.

## C. Numbers

    name           type  bytes  bits   value
    byte_value     db      1      8    0x2A
    word_value     dw      2     16    0x1234
    dword_value    dd      4     32    0x12345678
    qword_value    dq      8     64    0x1122334455667788
    first_number   dq      8     64    125
    second_number  dq      8     64    8
    signed_number  dq      8     64    -37

db, dw, dd, dq define a byte, word, doubleword and quadword respectively. A variable has an address and I can change its value. `MULTIPLIER equ 3` is a constant. NASM knows it means 3, no bytes reserved for it.

**42 in three bases**

    decimal (10)   42         4 tens + 2
    binary   (2)   00101010   32 + 8 + 2
    hex     (16)   2A         2 sixteens + 10

Each step to the left multiplies the place value by the base. Quick check for hex, 0010 is 2 and 1010 is A.

**Why all the Fs in RAX?**

    37        00100101
    flip      11011010
    add 1     11011011   = DB in hex

That's how to get -37 in two's complement. Read the same byte unsigned and it's 219. Signed, that first bit is worth -128 rather than 128. For 64 bits fill the rest on the left with ones, hence FFFFFFFFFFFFFFDB.

**Byte order**

    R11                  1122334455667788
    from 0x403017 up     88 77 66 55 44 33 22 11

Low byte first (little endian). x86-64 kept the old x86 order for compatibility. So even a one byte read at the start gets the low 8 bits, 0x88.

## D. My results

**Before the first add**

`movzx` copies the byte and word and puts zeros in the unused bits. `mov` just copies the given size. One useful detail, writing to R10D also clears the top 32 bits of R10.

![Registers](docs/screenshots/registers.jpg)

Compare R8 to R11 with the first two lines below. I got 42, 4660, 305419896 and 1234605616436508552 in both. Then 125, 8 and -37 from RCX, RDX and RAX.

![Copies and byte order](docs/screenshots/memory.jpg)

**Before xor eax, eax**

| What I did | Expected | Got |
|---|---:|---:|
| add 125 + 8 | 133 | 133 |
| sub 125 - 8 | 117 | 117 |
| imul 125 × 8 | 1000 | 1000 |
| div 125 / 8 | 15 | 15 |
| remainder | 5 | 5 |
| add -37 + 8 | -29 | -29 |

I actually did the last one first since RAX already had -37 in it. For the others I put 125 back in RAX each time.

    mov rax, rcx    ; 125
    mov rcx, rdx    ; save the 8
    xor edx, edx    ; now RDX:RAX is 0:125
    div rcx         ; 15 in RAX, 5 in RDX

Check, 8 × 15 + 5 = 125. Last line in the screenshot is -29 in hex (0xffffffffffffffe3).

![Answers in memory](docs/screenshots/results.jpg)

## E. Run it

Open `src/numeric_inspector.asm` in SASM, select NASM and x64, press F9. For debugging use these two breakpoints. Enter one line at a time in the GDB box with Print off.

First `add rax, rdx`

    i r r8 r9 r10 r11 rcx rdx rax
    x/7gd &byte_copy
    x/8xb &qword_value

Continue to `xor eax, eax`

    i r rax rdx
    x/6gd &sum
    x/gx &signed_sum

## F. Reflection

I kept looking for a separate line for the quotient. Turns out it's right there next to 1000 on the line called product. GDB shows two numbers per line so the second one is already eight bytes further along in memory.

In C I'd use / and % separately. Here one div gave me both answers. The tricky bit for me was the 8. I needed RDX for the top half of the dividend but that's also where I'd put the 8. Swap the two lines before div and I'd be dividing by zero.
