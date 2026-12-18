class i2c_reg_block extends uvm_reg_block;
  `uvm_object_utils(i2c_reg_block)

  rand i2c_pre_reg  PRE;
  rand i2c_ctrl_reg CTRL;
  i2c_rx_reg        RX;
  i2c_status_reg    STATUS;
  rand i2c_tx_reg   TX;
  rand i2c_cmd_reg  CMD;

  uvm_reg_map       apb_map;

  function new(string name = "i2c_reg_block");
    super.new(name, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    PRE    = i2c_pre_reg::type_id::create("PRE");
    CTRL   = i2c_ctrl_reg::type_id::create("CTRL");
    RX     = i2c_rx_reg::type_id::create("RX");
    STATUS = i2c_status_reg::type_id::create("STATUS");
    TX     = i2c_tx_reg::type_id::create("TX");
    CMD    = i2c_cmd_reg::type_id::create("CMD");

    PRE.configure(this);
    PRE.build();
    CTRL.configure(this);
    CTRL.build();
    RX.configure(this);
    RX.build();
    STATUS.configure(this);
    STATUS.build();
    TX.configure(this);
    TX.build();
    CMD.configure(this);
    CMD.build();

    apb_map = create_map("apb_map", 'h0, 4, UVM_LITTLE_ENDIAN, 1);
    default_map = apb_map;
    apb_map.add_reg(PRE, 'h00, "RW");
    apb_map.add_reg(CTRL, 'h04, "RW");
    apb_map.add_reg(RX, 'h08, "RO");
    apb_map.add_reg(STATUS, 'h0C, "RO");
    apb_map.add_reg(TX, 'h10, "RW");
    apb_map.add_reg(CMD, 'h14, "RW");

    uvm_resource_db#(bit)::set({"REG::", CMD.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1);
    uvm_resource_db#(bit)::set({"REG::", CMD.get_full_name()}, "NO_REG_ACCESS_TEST", 1);
  endfunction

endclass
