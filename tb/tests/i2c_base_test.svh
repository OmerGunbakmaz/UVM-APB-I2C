class i2c_base_test extends uvm_test;

  `uvm_component_utils(i2c_base_test)

  i2c_env env;
  i2c_env_config env_cfg;
  apb_agent_config apb_cfg;
  i2c_agent_config i2c_cfg;
  i2c_reg_block    regmodel;


  function new(string name = "i2c_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    virtual i2c_if i2c_vif;
    virtual apb_if apb_vif;

    super.build_phase(phase);
    //there s actually no need for env_cfg for this project specifically but
    //used anyway for it to be more conventional according to uvm cookbook 
    if (!uvm_config_db#(virtual i2c_if)::get(this, "", "i2c_vif", i2c_vif))
      `uvm_fatal("i2c_base_test", "i2c_vif is null");

    if (!uvm_config_db#(virtual apb_if)::get(this, "", "apb_vif", apb_vif))
      `uvm_fatal("i2c_base_test", "apb_vif is null");

    apb_cfg = apb_agent_config::type_id::create("apb_cfg");
    i2c_cfg = i2c_agent_config::type_id::create("i2c_cfg");
    env_cfg = i2c_env_config::type_id::create("env_cfg");

    apb_cfg.set_vif(apb_vif);
    apb_cfg.set_is_active(UVM_ACTIVE);

    i2c_cfg.set_vif(i2c_vif);
    i2c_cfg.set_is_active(UVM_ACTIVE);

    env_cfg.apb_cfg = apb_cfg;
    env_cfg.i2c_cfg = i2c_cfg;

    regmodel = i2c_reg_block::type_id::create("regmodel");
    regmodel.build();
    regmodel.lock_model();
    regmodel.reset();
    env_cfg.regmodel = regmodel;

    uvm_config_db#(i2c_env_config)::set(this, "env", "env_cfg", env_cfg);

    env = i2c_env::type_id::create("env", this);
  endfunction

  // derived tests pick the scenario with a factory override of i2c_reg_base_seq.
  virtual task run_phase(uvm_phase phase);
    i2c_slave_sequence slave_seq;
    i2c_reg_base_seq   main_seq;
    super.run_phase(phase);

    if (i2c_cfg.get_is_active() == UVM_ACTIVE) begin
      slave_seq = i2c_slave_sequence::type_id::create("slave_seq");
      fork
        slave_seq.start(
            env.agent_i2c.sequencer); //i had to put this one out of the objection cause its forever.but gonna use ways to stop when the transaction ends in apb sequences.  
      join_none
    end

    main_seq = i2c_reg_base_seq::type_id::create("main_seq");
    main_seq.regmodel = regmodel;

    if (!main_seq.randomize()) `uvm_fatal("i2c_base_test", "main_seq randomize failed")
    `uvm_info("i2c_base_test", $sformatf("main seq: %s", main_seq.get_type_name()), UVM_LOW)

    phase.raise_objection(this);

    // let the monitors and the scoreboard see the last transfer before the phase ends
    phase.get_objection().set_drain_time(this, 1us);
    main_seq.start(env.agent_apb.sequencer);

    phase.drop_objection(this);
  endtask

endclass : i2c_base_test
