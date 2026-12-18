// RX 0x08
// RX[7:0] RO, volatile
class i2c_rx_reg extends uvm_reg;
  `uvm_object_utils(i2c_rx_reg)

  uvm_reg_field RX;

  function new(string name = "i2c_rx_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    RX = uvm_reg_field::type_id::create("RX");
    RX.configure(.parent(this), .size(8), .lsb_pos(0), .access("RO"), .volatile(1), .reset(8'h0),
                 .has_reset(1), .is_rand(0), .individually_accessible(0));
  endfunction

endclass : i2c_rx_reg
