package i2c_agent_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "i2c_transaction.svh"

  typedef enum {
    I2C_ADDR,
    I2C_WRITE,
    I2C_READ,
    I2C_STOP,
    I2C_SR
  } i2c_slave_kind_e;

  `include "i2c_slave_seq_item.svh"
  `include "i2c_mem_model.svh"
  `include "i2c_agent_config.svh"
  `include "i2c_monitor.svh"
  `include "i2c_slave_sequencer.svh"
  `include "i2c_slave_driver.svh"
  `include "i2c_slave_sequence.svh"
  `include "i2c_agent.svh"





endpackage


