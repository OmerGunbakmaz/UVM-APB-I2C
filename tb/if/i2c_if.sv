// I2C bus interface. scl/sda are open-drain wires:
//  - DUT side is connected in tb_top (padoen/pad_o -> 0 or 'z')
//  - slave agent side pulls low through *_drive_low
//  - pullup(scl)/pullup(sda) are placed in tb_top
// I2C is asynchronous to HCLK: no clocking block, monitor works on scl/sda edges.
interface i2c_if;

  wire  scl;
  wire  sda;
  
  logic scl_drive_low = 1'b0;
  logic sda_drive_low = 1'b0;

  assign scl = scl_drive_low ? 1'b0 : 1'bz;
  assign sda = sda_drive_low ? 1'b0 : 1'bz;



endinterface : i2c_if
