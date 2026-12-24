# Verification Plan: apb_i2c

DUT: PULP `apb_i2c` (`dut/apb_i2c/`, commit `84855413`).
Spec: [spec.md](spec.md). Features below refer to spec items as `S1`, `S2`, ...

Testbench: UVM 1.2. APB master agent (active), I2C slave agent (reactive), RAL model with explicit predictor, scoreboard, functional coverage, and SVA in the interfaces.

## 1. Features

| ID | Feature | Spec | How it is checked | Coverage | Test(s) |
|---|---|---|---|---|---|
| F1 | RW register access (`PRE`, `CTRL`, `TX`) | S3 | Write `0`, `F`, `5`, `A` patterns, read back, compare to the RAL mirror | `i2c_reg_coverage`: write + read of each register | `i2c_reg_smoke_test` |
| F2 | RO registers (`RX`, `STATUS`) ignore writes | S3 | Read, write all ones, read again, value must not change | `i2c_reg_coverage`: write to RO registers | `i2c_reg_smoke_test` |
| F3 | Address decode: `PADDR[5:2]` only, aliasing, undefined offsets read `0` | S2 | `0x40` must read `PRE`; `0x18`, `0x1C`, `0x20`, `0x3C` written with all ones must read `0`; mirror check afterwards | `i2c_reg_coverage`: aliased / undefined address bins | `i2c_reg_smoke_test` |
| F4 | APB protocol (SETUP → ACCESS, signals stable during ACCESS, no abandoned transfer, no `X`) | S2 | SVA in `apb_if` | Assertion pass | all |
| F5 | Write transfer: START, address + W, data bytes, STOP | S6, S10, S11 | Scoreboard: address byte and every `TX` byte sent with `CMD.WR` must appear on the bus in order | `i2c_coverage`: `rw`, byte count | `i2c_write_test` |
| F6 | Read transfer: slave data reaches `RX`; master ACKs every byte, NACKs the last | S6, S11 | Scoreboard: every byte on the bus must match the value software reads from `RX`; slave memory is filled by a write first | `i2c_coverage`: `rw`, byte count, master NACK on last byte | `i2c_read_test` |
| F7 | Repeated START | S6, S11 | Read sequence sends pointer, then repeated START + address R; scoreboard checks both parts | `i2c_coverage`: repeated START yes / no | `i2c_read_test` |
| F8 | `TIP` and `BUSY` | S8 | Sequences poll `TIP` after every byte and `BUSY` after STOP; `uvm_error` if they never clear | `i2c_reg_coverage`: `STATUS` reads | `i2c_write_test`, `i2c_read_test` |
| F9 | I2C bus rules: SDA stable while SCL is high inside a byte (STOP / repeated START only at a byte boundary), no `X` | S10 | SVA in `i2c_if` | Assertion pass | all |

## 2. Coverage model

### `i2c_coverage` (sampled from the I2C monitor)

| Coverpoint | Bins |
|---|---|
| `rw` | write, read |
| byte count | 0 (address NACK), 1, 2–4, 5+ |
| address | low (`0x00`–`0x0F`), mid, high (`0x70`–`0x7F`) |
| address ACK / NACK | ACK, NACK |
| last byte ACK / NACK | write: slave answer, read: master answer |
| repeated START | yes, no |
| Cross | `rw` × byte count, `rw` × last byte ACK / NACK, `rw` × repeated START |

### `i2c_reg_coverage` (sampled from the APB monitor)

| Coverpoint | Bins |
|---|---|
| register × access | each register, aliased address, undefined offset × read / write |
| `CMD` value | `STA\|WR`, `WR`, `WR\|STO`, `RD`, `RD\|ACK`, `RD\|ACK\|STO`, `STO` |
| `CMD` write × `EN` | `EN = 0`, `EN = 1` |
| `CTRL` | `EN` × `IEN` |

### Assertions

- `apb_if`: `PENABLE` only one cycle after `PSEL`; `PADDR`/`PWRITE`/`PWDATA` stable during access; no abandoned transfer; no `X` after reset.
- `i2c_if` (sampled with `HCLK`): SDA stable while SCL is high inside a byte, STOP / repeated START only on the first SCL high after a finished byte; `scl`/`sda` never `X`.

### Known coverage holes

The bins above describe the full bus behavior. With the three tests below some of them are not hit:

- address low / high, address NACK, byte count 0: only the TB slave (`0x50`) is addressed.
- slave NACK on a data byte: the TB slave ACKs every byte.
- read with ACK on the last byte, read ending in a repeated START: the read sequence always NACKs the last byte and ends with STOP.
- `CMD` values `WR|STO`, `RD|ACK|STO`, and `CMD` write with `EN = 0`: the sequences send STOP as a separate command and always enable the core first.

These would be closed by NACK, random and `CMD`-gate tests (see section 4).

## 3. Test list

| Test | Description | Features |
|---|---|---|
| `i2c_reg_smoke_test` | RW patterns on `PRE`, `CTRL`, `TX`; write to RO registers; aliased and undefined addresses | F1, F2, F3 |
| `i2c_write_test` | Random pointer and 1–8 random data bytes written to slave `0x50` | F5, F8 |
| `i2c_read_test` | Fill slave memory with a write, then pointer, repeated START and read back 1–8 bytes | F6, F7, F8 |

All tests run with the APB and I2C assertions enabled (F4, F9).

## 4. Out of scope

Not verified in this project:

- Register reset values and RAL built-in sequences (`hw_reset`, `bit_bash`).
- `CMD` writes ignored while `EN = 0`; `CMD` bit self-clearing.
- Slave NACK reported in `STATUS.RXACK` (NACK test).
- Clock stretching.
- SCL frequency for different `PRE` values.
- Arbitration lost (`AL`).
- Interrupt: `STATUS.IF`, `IACK`, `interrupt_o`.
- Random multi-transaction test with several seeds.
- 10-bit addressing, multi-master operation.
- Real pad timing (rise/fall times, setup/hold in ns), glitch filter behavior.
- Software rule violations (spec "must" rules): changing `PRE` while `EN = 1`, clearing `EN` during a transfer, writing `CMD` while `TIP = 1`.

## 5. Open questions

1. `CTRL[5:0]` and `CMD[2:1]` have no function but `CTRL[5:0]` is stored and read back. Is this intended, or should they read `0`?
2. `PADDR[11:6]` is not decoded, so registers alias every `0x40`. Intended?
3. `STA` alone does nothing; `STA | STO` (no `RD`/`WR`) goes into a write. Is this defined behavior?
4. `STO` alone does not set `TIP`. How should software wait for a standalone STOP (`IF` or `BUSY`)?
