# Verification Plan: apb_i2c

DUT: PULP `apb_i2c` (`dut/apb_i2c/`, commit `84855413`).
Spec: [spec.md](spec.md). Features below refer to spec items as `S1`, `S2`, ...

Testbench: UVM 1.2. APB master agent (active), I2C slave agent (reactive), RAL model, scoreboard, functional coverage, and SVA in the interfaces.

## 1. Features

| ID | Feature | Spec | How it is checked | Coverage | Test(s) |
|---|---|---|---|---|---|
| F1 | Register reset values | S3 | RAL `hw_reset` sequence compares every register to its reset value | `i2c_reg_coverage`: read of each register after reset | `i2c_reg_builtin_test` |
| F2 | RW register access (`PRE`, `CTRL`, `TX`) | S3 | RAL `bit_bash` (`CMD` excluded); write/read-back with mirror check | `i2c_reg_coverage`: write + read of each register | `i2c_reg_builtin_test`, `i2c_reg_smoke_test` |
| F3 | RO registers (`RX`, `STATUS`) ignore writes | S3 | Write random value, read back, compare to mirror | `i2c_reg_coverage`: write to RO registers | `i2c_reg_smoke_test` |
| F4 | Address decode: `PADDR[5:2]` only, aliasing, undefined offsets read `0` | S2 | Directed accesses to aliased and undefined addresses, compare `PRDATA` | `i2c_reg_coverage`: aliased / undefined address bins | `i2c_reg_smoke_test` |
| F5 | APB protocol (SETUP → ACCESS, signals stable during ACCESS, no abandoned transfer, no `X`) | S2 | SVA in `apb_if` | Assertion cover | all |
| F6 | `CMD` writes ignored while `EN = 0` | S5 | Register callback (`i2c_reg_cbs`) predicts the gate; read-back mismatch and no bus activity seen by I2C monitor | `i2c_reg_coverage`: `CMD` write × `EN` | `i2c_cmd_gate_test` |
| F7 | `CMD` bits self-clear (`STA/STO/RD/WR` on done, `IACK` after one cycle) | S7 | Register callback models the clearing; read `CMD` after command completes | `i2c_reg_coverage`: `CMD` read after completion | `i2c_cmd_gate_test`, `i2c_write_test` |
| F8 | Write transfer: START, address + W, data bytes MSB first, STOP | S6, S10, S11 | Scoreboard builds expected transaction from APB `TX`/`CMD` writes and compares with I2C monitor | `i2c_coverage`: `rw`, byte count, address range | `i2c_write_test` |
| F9 | Read transfer: slave data reaches `RX`; master sends ACK / NACK per `CMD.ACK` | S6, S11 | Scoreboard compares `i2c_mem_model` byte with APB `RX` read; I2C monitor checks master ACK/NACK | `i2c_coverage`: `rw`, byte count, master ACK/NACK | `i2c_read_test` |
| F10 | Slave NACK is reported in `STATUS.RXACK` | S6, S8 | Sequence reads `RXACK`; scoreboard compares with the ACK the slave drove | `i2c_coverage`: NACK × byte position (address / data) | `i2c_nack_test` |
| F11 | Repeated START | S6, S11 | I2C monitor sees START without STOP in between; scoreboard checks both parts | `i2c_coverage`: repeated start yes/no | `i2c_rep_start_test` |
| F12 | Clock stretching | S10 | Slave holds SCL low; data still matches in scoreboard | `i2c_coverage`: stretch yes/no | `i2c_stretch_test` |
| F13 | SCL frequency follows `PRE` | S4 | I2C monitor measures SCL high/low time; must be ≥ the value from the formula (stretching makes it longer) | `i2c_coverage`: `PRE` small / medium | `i2c_random_test` |
| F14 | `TIP` and `BUSY` status | S8 | Sequences poll `TIP`; `BUSY` compared with I2C monitor START/STOP | `i2c_reg_coverage`: `STATUS` values read | `i2c_write_test`, `i2c_read_test` |
| F15 | `IF` set on completion, cleared by `IACK` | S8 | Read `STATUS.IF` after a command and after `IACK` | `i2c_reg_coverage`: `IACK` write | `i2c_irq_test` |
| F16 | `interrupt_o = IF & IEN`, one cycle late | S9 | SVA in DUT-side checker; IRQ test checks `interrupt_o` with `IEN = 0` and `1` | Assertion cover; `IEN` × `IF` | `i2c_irq_test` |
| F17 | Arbitration lost | S8 | Slave pulls SDA low while DUT releases it; check `AL = 1`, `CMD[7:4] = 0`, `IF = 1`, then `AL` clears on next `STA` | `i2c_coverage`: AL seen | `i2c_al_test` |
| F18 | I2C bus rules: SDA changes only while SCL low (except START/STOP), no `X` | S10 | SVA in `i2c_if` | Assertion cover | all |

## 2. Coverage model

### `i2c_coverage` (sampled from I2C monitor)

| Coverpoint | Bins |
|---|---|
| `rw` | read, write |
| byte count | 1, 2–4, 5+ |
| address | low (`0x00`–`0x0F`), mid, high (`0x70`–`0x7F`) |
| slave ACK/NACK × byte position | ACK/NACK on address, ACK/NACK on data |
| master ACK/NACK (read) | ACK on non-last byte, NACK on last byte |
| repeated START | yes, no |
| clock stretch | yes, no |
| `PRE` | small (≤ 4), medium |
| Cross | `rw` × byte count, `rw` × repeated START |

### `i2c_reg_coverage` (sampled from APB / RAL)

| Coverpoint | Bins |
|---|---|
| register × access | each register × read / write |
| `CMD` value | `STA\|WR`, `WR`, `WR\|STO`, `RD`, `RD\|ACK`, `RD\|ACK\|STO`, `STO`, `IACK` |
| `CMD` write × `EN` | `EN = 0`, `EN = 1` |
| `CTRL` | `EN` × `IEN` |
| address decode | aliased address, undefined offset |

### Assertions

- `apb_if`: `PENABLE` only one cycle after `PSEL`; `PADDR`/`PWRITE`/`PWDATA` stable during access; no `X` after reset.
- `i2c_if`: SDA stable while SCL high except START/STOP; `scl`/`sda` never `X`.
- DUT side: `interrupt_o` equals `IF & IEN` of the previous cycle.

Goal: 100% functional coverage and all assertions covered. Any hole is either closed or explained in this file.

## 3. Test list

| Test | Description | Features |
|---|---|---|
| `i2c_reg_smoke_test` | Write/read each register through RAL; RO write; aliased and undefined addresses | F2, F3, F4 |
| `i2c_reg_builtin_test` | `uvm_reg_hw_reset_seq` + `uvm_reg_bit_bash_seq` (`CMD` excluded) | F1, F2 |
| `i2c_cmd_gate_test` | `CMD` write with `EN = 0` and `EN = 1`; self-clear check | F6, F7 |
| `i2c_write_test` | Write of 1 and N bytes to slave | F8, F14 |
| `i2c_read_test` | Read of 1 and N bytes from slave | F9, F14 |
| `i2c_nack_test` | Slave NACK on address, then on a data byte; sequence ends with STOP | F10 |
| `i2c_rep_start_test` | Write pointer, repeated START, read | F11 |
| `i2c_stretch_test` | Slave stretches SCL on every byte | F12 |
| `i2c_irq_test` | `IEN = 1` and `IEN = 0`; `interrupt_o` rise and clear with `IACK` | F15, F16 |
| `i2c_al_test` | Forced arbitration loss | F17 |
| `i2c_random_test` | Random address, `rw`, byte count, NACK position, stretch, `PRE`; many transactions, several seeds | F8–F13 |

All tests run with the APB and I2C assertions enabled (F5, F18).

## 4. Bug injection

RTL copy in `dut_bugs/`; the original `dut/` is not modified. Each bug is enabled with a define.

| Define | Bug | Must be caught by |
|---|---|---|
| `BUG_CMD_NO_EN_GATE` | `CMD` writes accepted while `EN = 0` | `i2c_cmd_gate_test` (RAL mirror mismatch / unexpected bus activity) |
| `BUG_IACK_NO_CLEAR` | `IACK` does not clear `IF` | `i2c_irq_test` |
| `BUG_TX_LSB_FIRST` | Byte controller shifts out LSB first | Scoreboard data compare in `i2c_write_test` |

## 5. Out of scope

- 10-bit addressing.
- Multi-master operation and clock synchronization, except the single forced AL case in `i2c_al_test`.
- Real pad timing (rise/fall times, setup/hold in ns).
- Glitch filter behavior.
- Software rule violations (spec "must" rules): changing `PRE` while `EN = 1`, clearing `EN` during a transfer, writing `CMD` while `TIP = 1`.

## 6. Open questions

1. `CTRL[5:0]` and `CMD[2:1]` have no function but `CTRL[5:0]` is stored and read back. Is this intended, or should they read `0`? (Affects RAL model and `bit_bash`.)
2. `PADDR[11:6]` is not decoded, so registers alias every `0x40`. Intended?
3. `STA` alone does nothing; `STA | STO` (no `RD`/`WR`) goes into a write. Is this defined behavior?
4. `STO` alone does not set `TIP`. How should software wait for a standalone STOP (`IF` or `BUSY`)?
