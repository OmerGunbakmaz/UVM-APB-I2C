class apb_agent extends uvm_agent;

  `uvm_component_utils(apb_agent)
  apb_driver driver;
  apb_monitor monitor;
  apb_sequencer sequencer;
  apb_agent_config cfg;
  virtual apb_if vif;
  uvm_analysis_port #(apb_seq_item) agent_ap;

  function new(string name = "apb_agent", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(apb_agent_config)::get(this, "", "apb_config", cfg))
      `uvm_fatal("apb_agent", "apb_config has not been set")

    is_active = cfg.get_is_active();
    vif = cfg.get_vif();
    monitor = apb_monitor::type_id::create("monitor", this);


    if (is_active) begin
      driver = apb_driver::type_id::create("driver", this);
      sequencer = apb_sequencer::type_id::create("sequencer", this);
      driver.vif = vif;
    end
    monitor.vif = vif;
  endfunction


  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent_ap = monitor.ap;
    if (is_active) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction
endclass




