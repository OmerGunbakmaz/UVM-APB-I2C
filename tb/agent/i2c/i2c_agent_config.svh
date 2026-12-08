class i2c_agent_config extends uvm_object;
  `uvm_object_utils(i2c_agent_config)

  local virtual i2c_if                vif;
  local uvm_active_passive_enum       is_active      = UVM_ACTIVE;
  bit                           [6:0] slave_addr     = 7'h50;
  int                                 nack_byte      = -1;
  bit                                 stretch_enable = 0;
  int                                 stretch_cycles = 0;

  function new(string name = "i2c_agent_config");
    super.new(name);
  endfunction

  //is_active encapsulation

  function void set_is_active(uvm_active_passive_enum value);
    is_active = value;
  endfunction

  function uvm_active_passive_enum get_is_active();
    return is_active;
  endfunction

  //vif encapsulation

  function void set_vif(virtual i2c_if vif);
    if (this.vif != null) `uvm_fatal("i2c_agent_config", "Tried to set vif that is not null")
    this.vif = vif;
  endfunction

  function virtual i2c_if get_vif();
    if (vif == null) `uvm_fatal("i2c_agent_config", "vif has not been set yet")
    return vif;
  endfunction


endclass
