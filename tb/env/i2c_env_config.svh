class i2c_env_config extends uvm_object;

  `uvm_object_utils(i2c_env_config)

  apb_agent_config apb_cfg;
  i2c_agent_config i2c_cfg;
  i2c_reg_block    regmodel;

  bit has_scoreboard = 1;
  bit has_coverage   = 1;

  function new(string name = "i2c_env_config");
    super.new(name);
  endfunction

endclass
