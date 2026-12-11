class i2c_agent extends uvm_agent;

  `uvm_component_utils(i2c_agent)

  i2c_slave_driver                     driver;
  i2c_monitor                          monitor;
  i2c_slave_sequencer                  sequencer;
  i2c_agent_config                     cfg;
  virtual i2c_if                       vif;
  uvm_analysis_port #(i2c_transaction) agent_ap;

  function new(string name = "i2c_agent", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(i2c_agent_config)::get(this, "", "i2c_config", cfg))
      `uvm_fatal("i2c_agent", "i2c_config has not been set")

    is_active   = cfg.get_is_active();
    vif         = cfg.get_vif();

    monitor     = i2c_monitor::type_id::create("monitor", this);
    monitor.vif = vif;

    if (is_active) begin
      sequencer  = i2c_slave_sequencer::type_id::create("sequencer", this);
      driver     = i2c_slave_driver::type_id::create("driver", this);
      driver.vif = vif;
      driver.cfg = cfg;
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent_ap = monitor.trans_ap;
    if (is_active) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
      monitor.req_ap.connect(sequencer.req_fifo.analysis_export);
    end
  endfunction

endclass
