// CTRL 0x04
// EN[7] IEN[6] RW
// RSVD[5:0]: spec says reserved, RTL stores them anyway
class i2c_ctrl_reg extends uvm_reg;
  `uvm_object_utils(i2c_ctrl_reg)

  rand uvm_reg_field RSVD;
  rand uvm_reg_field IEN;
  rand uvm_reg_field EN;

  function new(string name = "i2c_ctrl_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    RSVD = uvm_reg_field::type_id::create("RSVD");
    IEN  = uvm_reg_field::type_id::create("IEN");
    EN   = uvm_reg_field::type_id::create("EN");
    RSVD.configure(.parent(this), .size(6), .lsb_pos(0), .access("RW"), .volatile(0), .reset(6'h0),
                   .has_reset(1), .is_rand(0), .individually_accessible(0));
    IEN.configure(.parent(this), .size(1), .lsb_pos(6), .access("RW"), .volatile(0), .reset(1'b0),
                  .has_reset(1), .is_rand(1), .individually_accessible(0));
    EN.configure(.parent(this), .size(1), .lsb_pos(7), .access("RW"), .volatile(0), .reset(1'b0),
                 .has_reset(1), .is_rand(1), .individually_accessible(0));
  endfunction

endclass : i2c_ctrl_reg
