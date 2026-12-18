// TX 0x10
// TX[7:0] RW
class i2c_tx_reg extends uvm_reg;
  `uvm_object_utils(i2c_tx_reg)

  rand uvm_reg_field TX;

  function new(string name = "i2c_tx_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    TX = uvm_reg_field::type_id::create("TX");
    TX.configure(.parent(this), .size(8), .lsb_pos(0), .access("RW"), .volatile(0), .reset(8'h0),
                 .has_reset(1), .is_rand(1), .individually_accessible(0));
  endfunction

endclass : i2c_tx_reg
