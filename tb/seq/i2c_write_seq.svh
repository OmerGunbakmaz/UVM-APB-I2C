// vplan F8, F14
// START, address + W, memory pointer, data bytes, STOP
// the tb slave takes the first data byte as its memory pointe r  
class i2c_write_seq extends i2c_reg_base_seq;
  `uvm_object_utils(i2c_write_seq)

  rand bit [6:0] addr;
  rand bit [7:0] mem_addr;
  rand bit [7:0] data[];

  constraint c_addr {soft addr == 7'h50;}  // address of the tb slave can be changed by randomize with{ } 
  constraint c_size {data.size() inside {[1 : 8]};}

  bit nack;  // result: 1 if the slave NACKed address or data

  function new(string name = "i2c_write_seq");
    super.new(name);
  endfunction

  virtual task body();
    i2c_cfg_seq cfg = i2c_cfg_seq::type_id::create("cfg");
    cfg.regmodel = regmodel;
    cfg.start(m_sequencer, this);

    `uvm_info(get_type_name(), $sformatf("write addr 0x%02h ptr 0x%02h data %p", addr, mem_addr, data), UVM_MEDIUM)

    i2c_start(addr, 0, nack);
    if (nack) begin
      `uvm_error(get_type_name(), $sformatf("slave 0x%02h NACKed its address", addr))
      i2c_stop();
      return;
    end

    i2c_write_byte(mem_addr, nack);
    foreach (data[i]) begin
      if (nack) break;
      i2c_write_byte(data[i], nack);
    end
    if (nack) `uvm_error(get_type_name(), "slave NACKed a data byte")

    i2c_stop();
  endtask

endclass : i2c_write_seq
