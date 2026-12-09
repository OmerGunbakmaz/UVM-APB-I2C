class i2c_slave_driver extends uvm_driver #(i2c_slave_seq_item);

  `uvm_component_utils(i2c_slave_driver)

  virtual i2c_if   vif;
  i2c_agent_config cfg;

  function new(string name = "i2c_slave_driver", uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (vif == null) `uvm_fatal("i2c_slave_driver", "vif is null")
    if (cfg == null) `uvm_fatal("i2c_slave_driver", "cfg is null")

  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      seq_item_port.get_next_item(req);
      drive(req);
      seq_item_port.item_done();
    end
  endtask

  task drive(i2c_slave_seq_item item);
    if (vif.scl !== 0) @(negedge vif.scl);
    if (item.kind == I2C_WRITE || item.kind == I2C_ADDR) begin
      send_ack(item.ack);
    end else if (item.kind == I2C_READ) begin
      send_byte(item.data_out);
    end else `uvm_error("i2c_slave_driver", "wrong transaction kind to stimulate");
  endtask

  task send_ack(bit ack);
    vif.sda_drive_low = ack;
    @(negedge vif.scl);
    vif.sda_drive_low = 1'b0;
  endtask

  task send_byte(input [7:0] d);
    foreach (d[i]) begin
      vif.sda_drive_low = d[i] ? 1'b0 : 1'b1;
      @(negedge vif.scl);
    end
    vif.sda_drive_low = 1'b0;
  endtask

endclass
