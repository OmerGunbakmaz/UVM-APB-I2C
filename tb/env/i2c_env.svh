class i2c_env extends uvm_env;

  `uvm_component_utils(i2c_env)

  apb_agent      agent_apb;
  i2c_agent      agent_i2c;
  i2c_env_config env_cfg;

  function new(string name = "i2c_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(i2c_env_config)::get(this, "", "env_cfg", env_cfg))
      `uvm_fatal("i2c_env", "couldnt get the env_cfg")
    if (env_cfg.apb_cfg == null) `uvm_fatal("i2c_env", "apb_cfg is null")
    if (env_cfg.i2c_cfg == null) `uvm_fatal("i2c_env", "i2c_cfg is null")

    uvm_config_db#(apb_agent_config)::set(this, "agent_apb", "apb_config", env_cfg.apb_cfg);
    uvm_config_db#(i2c_agent_config)::set(this, "agent_i2c", "i2c_config", env_cfg.i2c_cfg);

    agent_apb = apb_agent::type_id::create("agent_apb", this);
    agent_i2c = i2c_agent::type_id::create("agent_i2c", this);
  endfunction

endclass : i2c_env
