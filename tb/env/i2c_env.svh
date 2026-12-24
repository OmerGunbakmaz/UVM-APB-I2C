class i2c_env extends uvm_env;

  `uvm_component_utils(i2c_env)

  apb_agent                         agent_apb;
  i2c_agent                         agent_i2c;
  i2c_env_config                    env_cfg;

  reg2apb_adapter                   adapter;
  uvm_reg_predictor #(apb_seq_item) predictor;
  i2c_scoreboard                    scoreboard;
  i2c_coverage                      i2c_cov;
  i2c_reg_coverage                  reg_cov;

  function new(string name = "i2c_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(i2c_env_config)::get(this, "", "env_cfg", env_cfg))
      `uvm_fatal("i2c_env", "couldnt get the env_cfg")
    if (env_cfg.apb_cfg == null) `uvm_fatal("i2c_env", "apb_cfg is null")
    if (env_cfg.i2c_cfg == null) `uvm_fatal("i2c_env", "i2c_cfg is null")
    if (env_cfg.regmodel == null) `uvm_fatal("i2c_env", "regmodel is null")

    uvm_config_db#(apb_agent_config)::set(this, "agent_apb", "apb_config", env_cfg.apb_cfg);
    uvm_config_db#(i2c_agent_config)::set(this, "agent_i2c", "i2c_config", env_cfg.i2c_cfg);

    agent_apb = apb_agent::type_id::create("agent_apb", this);
    agent_i2c = i2c_agent::type_id::create("agent_i2c", this);

    adapter   = reg2apb_adapter::type_id::create("adapter");
    predictor = uvm_reg_predictor#(apb_seq_item)::type_id::create("predictor", this);

    if (env_cfg.has_scoreboard) begin
      scoreboard = i2c_scoreboard::type_id::create("scoreboard", this);
      scoreboard.regmodel = env_cfg.regmodel;
    end

    if (env_cfg.has_coverage) begin
      i2c_cov = i2c_coverage::type_id::create("i2c_cov", this);
      reg_cov = i2c_reg_coverage::type_id::create("reg_cov", this);
      reg_cov.regmodel = env_cfg.regmodel;
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // explicit prediction: the mirror follows what the APB monitor sees on the bus
    predictor.map     = env_cfg.regmodel.apb_map;
    predictor.adapter = adapter;
    agent_apb.agent_ap.connect(predictor.bus_in);

    // register accesses go out through the APB sequencer
    if (env_cfg.apb_cfg.get_is_active() == UVM_ACTIVE)
      env_cfg.regmodel.apb_map.set_sequencer(agent_apb.sequencer, adapter);

    if (env_cfg.has_scoreboard) begin
      agent_apb.agent_ap.connect(scoreboard.apb_imp);
      agent_i2c.agent_ap.connect(scoreboard.i2c_imp);
    end

    if (env_cfg.has_coverage) begin
      agent_i2c.agent_ap.connect(i2c_cov.analysis_export);
      agent_apb.agent_ap.connect(reg_cov.analysis_export);
    end
  endfunction

endclass : i2c_env
