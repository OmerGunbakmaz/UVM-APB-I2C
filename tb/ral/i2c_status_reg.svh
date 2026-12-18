// STATUS 0x0C
// RXACK[7] BUSY[6] AL[5] TIP[1] IF[0] RO, volatile
class i2c_status_reg extends uvm_reg;
  `uvm_object_utils(i2c_status_reg)

  uvm_reg_field IF;
  uvm_reg_field TIP;
  uvm_reg_field AL;
  uvm_reg_field BUSY;
  uvm_reg_field RXACK;

  function new(string name = "i2c_status_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    IF    = uvm_reg_field::type_id::create("IF");
    TIP   = uvm_reg_field::type_id::create("TIP");
    AL    = uvm_reg_field::type_id::create("AL");
    BUSY  = uvm_reg_field::type_id::create("BUSY");
    RXACK = uvm_reg_field::type_id::create("RXACK");
    IF.configure(.parent(this), .size(1), .lsb_pos(0), .access("RO"), .volatile(1), .reset(1'b0),
                 .has_reset(1), .is_rand(0), .individually_accessible(0));
    TIP.configure(.parent(this), .size(1), .lsb_pos(1), .access("RO"), .volatile(1), .reset(1'b0),
                  .has_reset(1), .is_rand(0), .individually_accessible(0));
    AL.configure(.parent(this), .size(1), .lsb_pos(5), .access("RO"), .volatile(1), .reset(1'b0),
                 .has_reset(1), .is_rand(0), .individually_accessible(0));
    BUSY.configure(.parent(this), .size(1), .lsb_pos(6), .access("RO"), .volatile(1), .reset(1'b0),
                   .has_reset(1), .is_rand(0), .individually_accessible(0));
    RXACK.configure(.parent(this), .size(1), .lsb_pos(7), .access("RO"), .volatile(1), .reset(1'b0),
                    .has_reset(1), .is_rand(0), .individually_accessible(0));
  endfunction

endclass : i2c_status_reg
