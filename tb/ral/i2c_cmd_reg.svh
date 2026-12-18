// CMD 0x14
// STA[7] STO[6] RD[5] WR[4] ACK[3] IACK[0] RW
// STA/STO/RD/WR/IACK clear themselves -> volatile, use write() not update()
// writes ignored while CTRL.EN=0
class i2c_cmd_reg extends uvm_reg;
  `uvm_object_utils(i2c_cmd_reg)

  rand uvm_reg_field IACK;
  rand uvm_reg_field ACK;
  rand uvm_reg_field WR;
  rand uvm_reg_field RD;
  rand uvm_reg_field STO;
  rand uvm_reg_field STA;

  function new(string name = "i2c_cmd_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    IACK = uvm_reg_field::type_id::create("IACK");
    ACK  = uvm_reg_field::type_id::create("ACK");
    WR   = uvm_reg_field::type_id::create("WR");
    RD   = uvm_reg_field::type_id::create("RD");
    STO  = uvm_reg_field::type_id::create("STO");
    STA  = uvm_reg_field::type_id::create("STA");
    IACK.configure(.parent(this), .size(1), .lsb_pos(0), .access("RW"), .volatile(1),
                   .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
    ACK.configure(.parent(this), .size(1), .lsb_pos(3), .access("RW"), .volatile(0),
                  .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
    WR.configure(.parent(this), .size(1), .lsb_pos(4), .access("RW"), .volatile(1),
                 .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
    RD.configure(.parent(this), .size(1), .lsb_pos(5), .access("RW"), .volatile(1),
                 .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
    STO.configure(.parent(this), .size(1), .lsb_pos(6), .access("RW"), .volatile(1),
                  .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
    STA.configure(.parent(this), .size(1), .lsb_pos(7), .access("RW"), .volatile(1),
                  .reset(1'b0), .has_reset(1), .is_rand(1), .individually_accessible(0));
  endfunction

endclass : i2c_cmd_reg
