# Assignment 1 · Numeric Data Inspector

## A. Project overview

[Source](src/numeric_inspector.asm) · [Register dump](docs/screenshots/registers.jpg) · [Memory dump](docs/screenshots/memory.jpg) · [Results](docs/screenshots/results.jpg)

[numeric_inspector.asm](src/numeric_inspector.asm) copies seven integers from .data to .bss via registers, then does the arithmetic in registers. No scanf, no printf. To see the answer to 125 / 8 I had to stop one line short of returning zero.

## B. Environment and program structure

My first attempt assembled fine and crashed two seconds later. I'd left SASM on x86. I'd assumed that writing bits 64 at the top would take care of that. It didn't. After switching to x64 I got a successful run at 20:42:44 (Windows, NASM, Intel syntax).

- .data — input, 39 bytes in all (1 + 2 + 4 + 4 × 8).
- .bss — scratch space, 13 × resq 1 = 104 bytes.
- .text — the instructions. The linker sees main thanks to global main. Execution of this function starts at main: and ends with ret.

Take a look at mov [first_copy], rcx. In this run RCX (a register inside the processor) held 125. The square brackets mean write to memory, in this case at 0x407050. I could then reuse RCX and still find 125 there. General purpose registers can hold addresses too. RIP has a specific job, keeping track of which instruction comes next as the CPU fetches, decodes and executes code. A jump or a return changes where it goes next.

## C. Data representation

| Name | NASM | Unit | Bytes | Bits | Hex | Decimal |
|---|---|---|---:|---:|---|---:|
| byte_value | db | byte | 1 | 8 | 2A | 42 |
| word_value | dw | word | 2 | 16 | 1234 | 4660 |
| dword_value | dd | doubleword | 4 | 32 | 12345678 | 305419896 |
| qword_value | dq | quadword | 8 | 64 | 1122334455667788 | 1234605616436508552 |
| first_number | dq | quadword | 8 | 64 | 7D | 125 |
| second_number | dq | quadword | 8 | 64 | 08 | 8 |
| signed_number | dq | quadword | 8 | 64 | FFFFFFFFFFFFFFDB | −37 |

db, dw, dd and dq tell NASM how much space to give each value. What about MULTIPLIER? I left it out of the byte count. It's an equ, i.e. another name for 3 at assembly time. Unlike first_number it has no storage to read or overwrite. Multiplying by it would give 375, the wrong answer for this task.

**One byte, three bases**

```text
decimal       42 = 4 × 10 + 2
binary  00101010 = 1 × 32 + 1 × 8 + 1 × 2
hex           2A = 2 × 16 + 10
                  0010 1010
                     2    A
```

Each position is worth a power of the base (10, 2 or 16). Four binary digits fit one hex digit.

**Why does DB mean −37 here?**

```text
  0010 0101    37
  1101 1010    invert all eight bits
  1101 1011    add one (two's complement)
+ 0000 1000     8
  ---------
  1110 0011    E3
```

Unsigned, DB is 219. Signed, the top bit contributes −128 instead of +128, so 219 − 256 = −37. The same calculation for E3 gives 227 − 256 = −29. In a 64-bit signed copy the extra 56 bits are all ones.

**Little-endian check**

| Address offset from 0x403017 | +0 | +1 | +2 | +3 | +4 | +5 | +6 | +7 |
|---|---|---|---|---|---|---|---|---|
| `x/8xb &qword_value` | 88 | 77 | 66 | 55 | 44 | 33 | 22 | 11 |

x86-64 inherited least-significant-byte-first ordering from earlier x86 processors. Keeping that layout preserves compatibility. At the very same address I can read 88 as a byte, 7788 as a word or 1122334455667788 as a quadword (all hex).

## D. Implementation and results

### Stop 1 · Before ADD at 0x401547

| Register | Loaded (hex) | Copy address | Saved (decimal) |
|---|---|---|---:|
| R8 | 2A | 407030 | 42 |
| R9 | 1234 | 407038 | 4660 |
| R10 | 12345678 | 407040 | 305419896 |
| R11 | 1122334455667788 | 407048 | 1234605616436508552 |
| RCX | 7D | 407050 | 125 |
| RDX | 8 | 407058 | 8 |
| RAX | FFFFFFFFFFFFFFDB | 407060 | −37 |

`movzx` widens the byte and word with leading zeros. A plain `mov` copies the specified width. The slightly odd line is `mov r10d, [dword_value]`. Writing the 32-bit subregister automatically zeroes the top half of R10. An 8-bit write would leave 56 old bits behind.

![Registers after the seven loads](docs/screenshots/registers.jpg)
![Copies and individual bytes of qword_value](docs/screenshots/memory.jpg)

### Stop 2 · Before XOR at 0x401592

| Saved at (hex) | Label | Instruction | Expected | Actual |
|---|---|---|---:|---:|
| 407068 | sum | ADD 125 + 8 | 133 | 133 |
| 407070 | difference | SUB 125 − 8 | 117 | 117 |
| 407078 | product | IMUL 125 × 8 | 1000 | 1000 |
| 407080 | quotient | DIV 125 ÷ 8 | 15 | 15 |
| 407088 | remainder | DIV 125 mod 8 | 5 | 5 |
| 407090 | signed_sum | ADD −37 + 8 | −29 | −29 |

I started at the bottom of this table. RAX already held −37. ADD works on the same bits for signed and unsigned addition. For ADD, SUB and IMUL on the positive inputs I copied 125 back into RAX before each operation.

Here is where the 8 went.

```asm
mov rax, rcx     ; 125
mov rcx, rdx     ; 8 is now safe in RCX
xor edx, edx     ; high half of RDX:RAX = 0
div rcx          ; RAX = 15, RDX = 5
```

Check by hand: 8 × 15 + 5 = 125, with 0 ≤ 5 < 8. GDB shows two results per line. The 15 next to 1000 belongs to the quotient.

![Division registers, six memory slots and signed_sum in hex](docs/screenshots/results.jpg)

## E. Assemble and run

1. Open `src/numeric_inspector.asm` in SASM. Under Settings → Build choose NASM (Intel syntax) and x64. Look for `-f win64` and `-m64`.
2. Press F9. Check the build log. No input is needed.
3. Set breakpoints on the first `add rax, rdx` and the last `xor eax, eax`. Start debugging. SASM inserted a frame setup instruction in the screenshots, so line numbers may differ.
4. In the GDB field leave the print-expression box unchecked. Run these commands one at a time. Continue between stops.

| Stop | GDB command | Readout |
|---|---|---|
| 1 | `i r r8 r9 r10 r11 rcx rdx rax` | Registers |
| 1 | `x/7gd &byte_copy` | Seven 64-bit copies |
| 1 | `x/8xb &qword_value` | Eight bytes in address order |
| 2 | `i r rax rdx` | Quotient and remainder |
| 2 | `x/6gd &sum` | Six results |
| 2 | `x/gx &signed_sum` | FFFFFFFFFFFFFFE3 |

## F. Reflection

One thing I missed at first in the dump was the 15. Look at the line labelled product. There's 1000 and right beside it there's 15. Why would the product have two values? It doesn't. GDB prints a pair of quadwords on every line and labels just the first one. The 15 is eight bytes further on, at 0x407080.

I'd normally write a / b and a % b separately. In assembly I only needed one div, yet I spent more time on those four lines than on the other sums. Clearing RDX a line too soon would have left me dividing by zero. The order of those two instructions matters even though neither one does the division.
