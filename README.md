# UVM APB-I2C Verification

UVM testbench for the PULP [`apb_i2c`](https://github.com/pulp-platform/apb_i2c) I2C master core. Internship learning project.

The DUT is programmed through its APB registers with a RAL model; a reactive I2C slave in the testbench answers on the bus.

**Run it online:** [EDA Playground](https://www.edaplayground.com/x/Ea96) (Cadence Xcelium, UVM 1.2)<br>
Select a test with `+UVM_TESTNAME=<test>` in Run options, add `-coverage U -covoverwrite` for coverage.

Documents: [spec.md](spec.md) (DUT behavior), [vplan.md](vplan.md) (features, coverage, out of scope), [dut/README.md](dut/README.md) (RTL source, unmodified).

The PULP repository has no specification of its own, so [spec.md](spec.md) is based on the OpenCores I2C master core specification (R. Herveille), which the core comes from. The APB-specific parts (address decode, `PREADY` / `PSLVERR`) were taken from the `apb_i2c` RTL. [vplan.md](vplan.md) was prepared with the help of an AI assistant (Claude).

## Architecture

```mermaid
flowchart TB
    SEQ["main sequence<br/>(i2c_*_test)"]
    RAL["RAL model"]

    subgraph APB["apb_agent"]
        direction LR
        ASQR["sequencer"] --> ADRV["driver"]
        AMON["monitor"]
    end

    subgraph TOP["tb_top"]
        direction LR
        AIF["apb_if"] <--> DUT["apb_i2c (DUT)"] <--> IIF["i2c_if"]
    end

    subgraph I2C["i2c_agent (reactive slave)"]
        direction LR
        IMON["monitor"] --> ISEQ["slave sequence"] --> IDRV["driver"]
    end

    SCB["scoreboard"]
    COV["coverage"]

    SEQ --> RAL --> ASQR
    ADRV --> AIF
    AIF --> AMON
    IIF --> IMON
    IDRV --> IIF
    AMON -. "predictor" .-> RAL
    AMON --> SCB
    IMON --> SCB
    AMON --> COV
    IMON --> COV

    classDef comp fill:#4b5563,stroke:#9ca3af,color:#f3f4f6
    classDef dut fill:#1f2937,stroke:#cbd5e1,stroke-width:2px,color:#f9fafb
    class SEQ,RAL,ASQR,ADRV,AMON,IMON,ISEQ,IDRV,SCB,COV,AIF,IIF comp
    class DUT dut

    style APB fill:#3f4650,stroke:#9ca3af,color:#e5e7eb
    style I2C fill:#3f4650,stroke:#9ca3af,color:#e5e7eb
    style TOP fill:#2b2f36,stroke:#6b7280,color:#e5e7eb
```

## Design notes

- **Reactive slave:** the I2C monitor sends a request for every address / data byte to a FIFO in the slave sequencer; the slave sequence decides the answer (ACK, read data from the memory model) and the driver only drives SDA.
- **RAL** mirror is updated by an explicit predictor from the APB monitor, so accesses that bypass the RAL API (raw `apb_write` / `apb_read`) are also tracked.
- **Sequences** share one base sequence with the register flow helpers (`i2c_start`, `i2c_write_byte`, `i2c_read_byte`, `i2c_stop`) and `TIP` / `BUSY` polling with a timeout. The read sequence fills the slave memory with the write sequence first.
- **Scoreboard** builds the expected bus traffic from APB `TX` / `CMD` writes and compares it with the I2C monitor: address byte, write data, and read data against `RX` reads.
- **Tests** share one base test; each test picks its main sequence with a factory override.
- **Assertions:** `apb_if` checks the APB protocol and `X` values; `i2c_if` (sampled with `HCLK`) checks that SDA is stable while SCL is high inside a byte and that the bus is never `X`.

## Results

| Test | What it does |
|---|---|
| i2c_reg_smoke_test | RW patterns on `PRE` / `CTRL` / `TX`, writes to RO registers, aliased and undefined addresses |
| i2c_write_test | Writes a pointer and 1–8 random bytes to slave `0x50` |
| i2c_read_test | Fills the slave memory with a write, then reads the same bytes back after a repeated START |

| Test | Scoreboard checks | I2C coverage | Register coverage (access / cmd / ctrl) |
|---|---|---|---|
| i2c_reg_smoke_test | 0 (no I2C traffic) | – | 95.8% / 0% / 100% |
| i2c_write_test | 8/8 pass | 35.6% | 66.7% / 46.4% / 41.7% |
| i2c_read_test | 11/11 pass | 66.2% | 72.9% / 60.7% / 41.7% |

Coverage numbers are per test, not merged. Known coverage holes and features that were not verified are listed in [vplan.md](vplan.md).

## Design decisions and references

| Decision | Source |
|---|---|
| Reactive I2C slave (see design notes). Difference from the paper: the request FIFO lives in the slave sequencer and is read through `p_sequencer`, not in the env. | [1] |
| Shaped sequences (random control fields set with `randomize() with`, result fields such as `nack` / `rdata` read after `start`) and hierarchical sequences (the read sequence starts the write sequence) | [2] |
| Passing virtual interfaces and config objects from `tb_top` and the test through the UVM resource / configuration database | [3] |
| Agent / env / config object structure, naming, RAL integration with an explicit predictor, factory override of the main sequence per test | [4] |

1. C. E. Cummings, S. D'Onofrio, J. Wilcox, H. Chambers, "Advanced UVM, Multi-Interface, Reactive Stimulus Techniques", DVCon 2021.
2. M. Peryer, "Seven Separate Sequence Styles Speed Stimulus Scenarios", DVCon 2013.
3. C. E. Cummings, H. Chambers, M. Glasser, "The Untapped Power of UVM Resources and Why Engineers Should Use the uvm_resource_db API", DVCon 2023.
4. Siemens Verification Academy, UVM Cookbook.
