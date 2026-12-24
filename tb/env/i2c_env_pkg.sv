package i2c_env_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import apb_agent_pkg::*;
  import i2c_agent_pkg::*;
  import i2c_reg_pkg::*;

  `include "i2c_env_config.svh"
  `include "i2c_scoreboard.svh"
  `include "i2c_coverage.svh"
  `include "i2c_reg_coverage.svh"
  `include "i2c_env.svh"

endpackage
