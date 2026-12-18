class i2c_slave_sequencer extends uvm_sequencer #(i2c_slave_seq_item);
  `uvm_component_utils(i2c_slave_sequencer)

  uvm_tlm_analysis_fifo #(i2c_slave_seq_item) slave_req_fifo;

  function new(string name = "i2c_slave_sequencer", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    slave_req_fifo = new("slave_req_fifo", this);
  endfunction
endclass
