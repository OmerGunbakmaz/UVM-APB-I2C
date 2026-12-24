package i2c_seq_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import apb_agent_pkg::*;
  import i2c_reg_pkg::*;

  `include "i2c_reg_base_seq.svh"
  `include "i2c_reg_smoke_seq.svh"
  `include "i2c_cfg_seq.svh"
  `include "i2c_write_seq.svh"
  `include "i2c_read_seq.svh"

endpackage
