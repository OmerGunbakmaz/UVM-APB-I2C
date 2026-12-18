package apb_agent_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  parameter int ADDR_WIDTH = 12;

  `include "apb_seq_item.svh"
  typedef uvm_sequencer#(apb_seq_item) apb_sequencer;

  `include "apb_driver.svh"
  `include "apb_monitor.svh"
  `include "apb_agent_config.svh"
  `include "apb_agent.svh"
  `include "apb_rw_seq.svh"
  `include "reg2apb_adapter.svh"

endpackage
