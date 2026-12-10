class i2c_monitor extends uvm_monitor;

  `uvm_component_utils(i2c_monitor)

  uvm_analysis_port #(i2c_transaction) trans_ap;
  uvm_analysis_port #(i2c_slave_seq_item) req_ap;  //for sequencer

  virtual i2c_if vif;

  function new(string name = "i2c_monitor", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    trans_ap = new("trans_ap", this);
    req_ap   = new("req_ap", this);
    if (vif == null) `uvm_fatal("i2c_monitor", "vif is null")
  endfunction

  virtual task run_phase(uvm_phase phase);
    i2c_transaction trans_item;
    bit [7:0] temp_data;
    bit ack;
    bit is_sr;
    bit done;
    forever begin
      if (is_sr == 0) vif.wait_start();

      trans_item = i2c_transaction::type_id::create("trans_item");

      //addres
      read_byte(temp_data);

      trans_item.addr = temp_data[7:1];
      trans_item.rw   = temp_data[0];

      publish(I2C_ADDR, temp_data);

      @(posedge vif.scl);
      trans_item.addr_ack = vif.sda;

      if (trans_item.addr_ack == 0 && trans_item.rw == 1) publish(I2C_READ);
      //data
      forever begin
        done = 0;
        fork
          begin
            read_byte(temp_data);
            if (trans_item.rw == 0) begin
              publish(I2C_WRITE, temp_data);
            end

            @(posedge vif.scl);
            ack = vif.sda;

            if (ack == 0 && trans_item.rw == 1) publish(I2C_READ);
          end
          begin
            vif.wait_stop_or_sr(is_sr);
            done = 1;
          end
        join_any
        disable fork;

        if (done) begin
          publish(is_sr ? I2C_SR : I2C_STOP);
          break;
        end

        trans_item.data.push_back(temp_data);
        trans_item.ack.push_back(ack);

      end
      trans_item.repeated_start = is_sr;
      trans_ap.write(trans_item);
    end
  endtask

  task read_byte(output bit [7:0] d);
    foreach (d[i]) begin
      @(posedge vif.scl);
      d[i] = vif.sda;
    end
  endtask

  function void publish(i2c_slave_kind_e kind, bit [7:0] d = 0);
    i2c_slave_seq_item slave_seq_item = i2c_slave_seq_item::type_id::create("slave_seq_item");
    slave_seq_item.kind = kind;
    slave_seq_item.data_in = d;
    req_ap.write(slave_seq_item);
  endfunction

endclass
