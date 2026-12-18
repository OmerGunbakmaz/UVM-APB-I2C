// PRE 0x00
// PRE[15:0] RW
class i2c_pre_reg extends uvm_reg;
  `uvm_object_utils(i2c_pre_reg)

  rand uvm_reg_field PRE;

  function new(string name = "i2c_pre_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    PRE = uvm_reg_field::type_id::create("PRE");
    PRE.configure(.parent(this), .size(16), .lsb_pos(0), .access("RW"), .volatile(0),
                  .reset(16'h0), .has_reset(1), .is_rand(1), .individually_accessible(0));
  endfunction

endclass : i2c_pre_reg
