
interface i2c_if;

  wire  scl;
  wire  sda;

  logic scl_drive_low = 1'b0;
  logic sda_drive_low = 1'b0;

  assign scl = scl_drive_low ? 1'b0 : 1'bz;
  assign sda = sda_drive_low ? 1'b0 : 1'bz;

  pullup (scl);
  pullup (sda);

endinterface : i2c_if
