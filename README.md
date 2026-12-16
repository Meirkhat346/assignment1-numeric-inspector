# Numeric Data Inspector

## A. Assignment 1

[src/numeric_inspector.asm](src/numeric_inspector.asm)

There’s a 5 next to -29 in the last screenshot below. I didn’t enter a 5 anywhere in the program. It’s what was left over when I divided 125 by 8. The rest of the exercise was to copy the numbers I’d been given, add, subtract and multiply the same pair of numbers and try adding 8 to a negative number as well.

## B. SASM on Windows

I’m on Windows and used the copy of NASM that came with SASM (Intel syntax). Worth checking which little circle is ticked under Settings > Build. Mine was on x86. I could assemble the whole thing like that, surprisingly enough, but it crashed as soon as I ran it. It ran fine on x64.

    .data    initial numbers
    .bss     7 copies and 6 results, each resq 1 (8 bytes)
    .text    instructions from main to ret

`global main` lets the linker find `main:`. The runtime calls it and `ret` takes us back. A couple of lines from main

```asm
mov rcx, [first_number]
mov [first_copy], rcx
```

I can get rid of the 125 in rcx now if I like. There’ll still be a 125 in both places in memory, even after I’ve used rcx for something else. A register like rcx is a space in the processor itself where you can keep an address or a number. RIP’s a bit different as it tells the processor where to fetch the next instruction from. Generally you just go down the file fetching, decoding and executing one instruction after another. You wouldn’t want to do that after a ret though. You want to go back to whoever called you.

## C. Numbers

    name           type  bytes  bits   value
    byte_value     db      1      8    0x2A
    word_value     dw      2     16    0x1234
    dword_value    dd      4     32    0x12345678
    qword_value    dq      8     64    0x1122334455667788
    first_number   dq      8     64    125
    second_number  dq      8     64    8
    signed_number  dq      8     64    -37

The b, w, d and q in db, dw, dd and dq stand for byte, word, doubleword and quadword. I make that 39 bytes altogether. I haven’t counted MULTIPLIER in there as it’s just another name for 3 (equ). You could go and change what’s stored at first_number for instance, but there’s nowhere to go and look up the 3 in memory.

**42 in three bases**

    decimal (10)   42         4 tens + 2
    binary   (2)   00101010   32 + 8 + 2
    hex     (16)   2A         2 sixteens + 10

It’s the same idea as units, tens, hundreds etc. except you go up in powers of two for binary and sixteen for hex. Splitting 00101010 down the middle gives you 0010 and 1010, i.e. 2 and A.

**Why all the Fs in RAX?**

    37        00100101
    flip      11011010
    add 1     11011011   = DB in hex

That’s two’s complement. If you’re wondering how 11011011 can be negative when it adds up to 219, it depends on how you’re reading it. Unsigned, yes it’s 219. Signed, you have to count the 128 as minus 128 and you’re left with -37. Now put another 56 ones on the left to make up the 64 bits and you get all those Fs.

**Byte order**

    R11                  1122334455667788
    from 0x403017 up     88 77 66 55 44 33 22 11

It’s the 88 that’s at the lowest address. That’s little endian. x86-64 kept it that way for compatibility with the older x86 machines.

## D. My results

**Before the first add**

I only wanted the 2A out of the first byte. What about the other seven bytes of r8? With movzx they’re all zero. Same goes for the six spare bytes of r9. A plain mov copies whatever size you ask it to, although writing to r10d happens to clear the top half of r10 as well.

![Registers](docs/screenshots/registers.jpg)

Compare R8 to R11 with the two lines below. I got 42, 4660, 305419896 and 1234605616436508552 in both. Then 125, 8 and -37 from RCX, RDX and RAX.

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

I did the signed sum first since RAX already had -37 in it. For the others I put 125 back in RAX each time.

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

I kept looking for a line for the quotient. Turns out it’s there next to 1000 on the line called product. I’d been reading straight down the left hand side and completely missed every other answer.

In C I’d have written a / b for division and a % b for the remainder. It hadn’t occurred to me that I’d have both answers sitting there after just one div. It took a bit of working backwards from there to see what to do with the 8, as I needed rdx clear before I could divide and that’s exactly where I’d left the 8.
