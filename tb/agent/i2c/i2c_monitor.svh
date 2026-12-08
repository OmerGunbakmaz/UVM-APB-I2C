class i2c_monitor extends uvm_monitor;

  `uvm_component_utils(i2c_monitor)

  uvm_analysis_port #(i2c_item) ap;
  virtual i2c_if vif;

  function new(string name = "i2c_monitor", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (vif == null) `uvm_fatal("i2c_monitor", "vif is null")
  endfunction

  task wait_start();
    forever begin
      @(negedge vif.sda);
      if (vif.scl === 1'b1) return;
    end
  endtask

  task read_byte(output bit [7:0] d, output bit a);
    foreach (d[i]) begin
      @(posedge vif.scl);
      d[i] = vif.sda;
    end
    @(posedge vif.scl);
    a = vif.sda;
  endtask

  task wait_stop_or_sr(output bit is_sr);
    fork
      begin
        forever begin
          @(posedge vif.sda);
          if (vif.scl === 1) begin
            is_sr = 0;
            break;
          end
        end
      end
      begin
        forever begin
          @(negedge vif.sda);
          if (vif.scl === 1) begin
            is_sr = 1;
            break;
          end
        end
      end
    join_any
    disable fork;
  endtask

  virtual task run_phase(uvm_phase phase);
    i2c_item item;
    bit [7:0] temp_data;
    bit ack;
    bit is_sr;
    bit done;
    forever begin
      if (is_sr == 0) wait_start();

      item = i2c_item::type_id::create("item");

      //addres
      read_byte(temp_data, item.addr_ack);
      item.addr = temp_data[7:1];
      item.rw   = temp_data[0];

      //data
      forever begin
        done = 0;
        fork
          read_byte(temp_data, ack);
          begin
            wait_stop_or_sr(is_sr);
            done = 1;
          end
        join_any
        disable fork;
        if (done) break;
        item.data.push_back(temp_data);
        item.ack.push_back(ack);

      end
      item.repeated_start = is_sr;
      ap.write(item);
    end
  endtask

endclass
