# Spec: apb_i2c

DUT: PULP `apb_i2c` (`dut/apb_i2c/`, commit `84855413`).
A single-master I2C master core with an APB slave interface.

### S1: Ports

| Signal | Dir | Description |
|---|---|---|
| `HCLK` | in | System clock |
| `HRESETn` | in | Asynchronous, active-low reset |
| `PADDR[11:0]` | in | APB address |
| `PWDATA[31:0]` | in | APB write data |
| `PWRITE`, `PSEL`, `PENABLE` | in | APB control |
| `PRDATA[31:0]` | out | APB read data |
| `PREADY` | out | Always `1` (no wait states) |
| `PSLVERR` | out | Always `0` (no error response) |
| `interrupt_o` | out | Interrupt output |
| `scl_pad_i`, `sda_pad_i` | in | Value read from the bus line |
| `scl_pad_o`, `sda_pad_o` | out | Value driven onto the line (always `0`) |
| `scl_padoen_o`, `sda_padoen_o` | out | Output enable, active-low: `0` = pull the line to `0`, `1` = release the line |

### S2: APB access

- A write takes effect in the cycle where `PSEL && PENABLE && PWRITE` is high.
- Read data is generated combinationally from `PADDR`.
- The register is selected by `PADDR[5:2]`. `PADDR[1:0]` and `PADDR[11:6]` are ignored. For example, address `0x40` accesses the same register as `0x00`.
- Undefined offsets (`0x18`–`0x3C`) read as `0`; writes to them have no effect.
- Unused upper bits of registers read as `0`.

### S3: Register map

| Offset | Name | Access | Reset | Fields |
|---|---|---|---|---|
| `0x00` | `PRE` | RW | `0x0000` | `[15:0]` clock prescale value |
| `0x04` | `CTRL` | RW | `0x00` | `[7] EN`, `[6] IEN`, `[5:0]` no function (written and read back) |
| `0x08` | `RX` | RO | `0x00` | `[7:0]` last received byte |
| `0x0C` | `STATUS` | RO | `0x00` | `[7] RXACK`, `[6] BUSY`, `[5] AL`, `[4:2]` always `0`, `[1] TIP`, `[0] IF` |
| `0x10` | `TX` | RW | `0x00` | `[7:0]` byte to transmit |
| `0x14` | `CMD` | RW | `0x00` | `[7] STA`, `[6] STO`, `[5] RD`, `[4] WR`, `[3] ACK`, `[2:1]` no function, `[0] IACK` |

### S4: Clock prescale (`PRE`)

- SCL frequency: `f_SCL = f_HCLK / (5 × (PRE + 1))`.
- `PRE` must only be changed while `EN = 0`.
- The SCL and SDA inputs are synchronized and filtered against short glitches. As a result, the DUT sees a change on the line a few `HCLK` cycles late.

### S5: Core enable (`CTRL.EN`)

- While `EN = 0`, the I2C core is stopped and writes to `CMD` are ignored.
- While `EN = 1`, writes to `CMD` are accepted.
- `EN` must not be cleared while a transfer is in progress.

### S6: Commands (`CMD`)

| Bit | Command | Behavior |
|---|---|---|
| `STA` | START | Generates a START (a repeated START if this master already owns the bus). Does not start a transaction on its own; must be written together with `WR` or `RD`. |
| `WR` | Write | Sends the byte in `TX`, MSB first, then reads the slave's ACK bit into `STATUS.RXACK`. |
| `RD` | Read | Reads 8 bits into `RX`, then sends the value of `CMD.ACK`. |
| `ACK` | ACK value | Bit sent after a read: `0` = ACK, `1` = NACK. |
| `STO` | STOP | Written alone, generates a STOP. Written with `WR`/`RD`, generates a STOP after the byte. |
| `IACK` | Interrupt ack | Clears `STATUS.IF`. |

- If several bits are written at once, they execute in this order: `STA` → `RD`/`WR` → `STO`.
- A new command must not be written before the previous one completes (`TIP = 1`).

### S7: Command bit clearing

- `STA`, `STO`, `RD`, `WR` clear automatically when the command completes or arbitration is lost.
- `IACK` and `CMD[2:1]` return to `0` one cycle after being written.
- `ACK` does not clear by itself.

### S8: Status bits (`STATUS`)

| Bit | Meaning | Set | Clear |
|---|---|---|---|
| `RXACK` | Value read from the line in the last ACK phase | Updated in every ACK phase (`1` = NACK) | — |
| `BUSY` | Bus busy | When a START is seen on the bus | When a STOP is seen on the bus |
| `AL` | Arbitration lost | When the master releases SDA but reads `0`, or an unexpected STOP is seen | On the next write of `STA` |
| `TIP` | Transfer in progress | While `RD` or `WR` is active | When the command completes |
| `IF` | Interrupt flag | When a command completes, or on `AL` | When `IACK` is written |

- On `AL`, the ongoing command is aborted and the master releases the lines.
- A `STO` command on its own does not set `TIP`.

### S9: Interrupt

- `interrupt_o = IF & IEN`, delayed by one `HCLK` cycle.
- While `IEN = 0`, `IF` is still set; only `interrupt_o` is suppressed.

### S10: I2C bus

- The lines are open-drain: the DUT either pulls a line to `0` or releases it. The pull-up is external.
- 7-bit addressing is used. Software writes the address byte (`{addr[6:0], R/W}`) to `TX`, and it is sent as a normal byte.
- Clock stretching is supported: if the slave holds SCL at `0`, the DUT waits.

### S11: Software flows

**Write:**
1. `TX ← {addr, 0}`, `CMD ← STA | WR`
2. Wait until `TIP = 0`, check `RXACK = 0`
3. For each data byte: `TX ← data`, `CMD ← WR`, wait, check `RXACK`
4. On the last byte: `CMD ← WR | STO`

**Read:**
1. `TX ← {addr, 1}`, `CMD ← STA | WR`, wait, check `RXACK`
2. For each byte: `CMD ← RD`, wait, read `RX`
3. On the last byte: `CMD ← RD | ACK | STO` (NACK + STOP)

**Register-pointer read (repeated START):**
1. `{addr, 0}` with `STA | WR`, then the pointer byte with `WR`
2. Without a STOP, `{addr, 1}` with `STA | WR`
3. Continue with the read flow
