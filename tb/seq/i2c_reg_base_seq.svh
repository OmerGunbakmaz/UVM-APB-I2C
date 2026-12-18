class i2c_reg_base_seq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(i2c_reg_base_seq)

  i2c_reg_block regmodel;

  function new(string name = "i2c_reg_base_seq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (regmodel == null) `uvm_fatal(get_type_name(), "regmodel is null")
  endtask

  virtual task body();  //going to be overrided by eachh seqq
  endtask

  task write_and_check(uvm_reg rg, uvm_reg_data_t value);
    uvm_status_e status;
    rg.write(status, value, .parent(this));
    if (status != UVM_IS_OK)
      `uvm_error(get_type_name(), $sformatf("%s write failed", rg.get_name()))
    rg.mirror(status, UVM_CHECK, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), $sformatf("%s read failed", rg.get_name()))
  endtask

  task apb_write(bit [ADDR_WIDTH-1:0] addr, bit [31:0] data);
    apb_rw_seq rw = apb_rw_seq::type_id::create("rw");
    rw.addr  = addr;
    rw.data  = data;
    rw.write = 1;
    rw.start(m_sequencer, this);
  endtask

  task apb_read(bit [ADDR_WIDTH-1:0] addr, output bit [31:0] data);
    apb_rw_seq rw = apb_rw_seq::type_id::create("rw");
    rw.addr  = addr;
    rw.data  = 0;
    rw.write = 0;
    rw.start(m_sequencer, this);
    data = rw.data;
  endtask

endclass : i2c_reg_base_seq
