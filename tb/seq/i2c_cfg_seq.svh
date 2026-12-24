// sets PRE and enables the core, other sequences run this first
// does nothing if the core is already enabled (PRE must not change while EN=1) inn spec
class i2c_cfg_seq extends i2c_reg_base_seq;
  `uvm_object_utils(i2c_cfg_seq)


  bit [15:0] prescale = 16'd9;   // SCL = HCLK / (5 * (PRE + 1)), 9 -> 2 MHz with the 100 MHz tb clock

  function new(string name = "i2c_cfg_seq");
    super.new(name);
  endfunction

  virtual task body();
    uvm_status_e status;

    if (regmodel.CTRL.EN.get_mirrored_value()) return;

    write_and_check(regmodel.PRE, prescale);

    regmodel.CTRL.EN.set(1);
    regmodel.CTRL.IEN.set(0);
    regmodel.CTRL.update(status, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), "CTRL update failed")
  endtask

endclass : i2c_cfg_seq
