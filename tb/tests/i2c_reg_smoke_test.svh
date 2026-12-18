// vplan F2, F3, F4: runs i2c_reg_smoke_seq as the main sequence
class i2c_reg_smoke_test extends i2c_base_test;

  `uvm_component_utils(i2c_reg_smoke_test)

  function new(string name = "i2c_reg_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    i2c_reg_base_seq::type_id::set_type_override(i2c_reg_smoke_seq::get_type());
  endfunction

endclass : i2c_reg_smoke_test
