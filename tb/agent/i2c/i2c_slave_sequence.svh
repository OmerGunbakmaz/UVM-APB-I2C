class i2c_slave_sequence extends uvm_sequence #(i2c_slave_seq_item);

  `uvm_object_utils(i2c_slave_sequence)
  `uvm_declare_p_sequencer(i2c_slave_sequencer)

  bit [6:0] slave_addr = 7'h50;
  i2c_mem_model mem_model;


  function new(string name = "i2c_slave_sequence");
    super.new(name);
  endfunction

  task body();
    bit first;
    bit selected;

    if (mem_model == null)
      mem_model = i2c_mem_model::type_id::create(.name("mem_model"), .contxt(get_full_name()));

    forever begin
      p_sequencer.slave_req_fifo.get(req);
      case (req.kind)
        I2C_ADDR: begin
          selected = (req.data_in[7:1] == slave_addr) ? 1 : 0;
          first = 1;
          req.ack = selected;
        end
        I2C_WRITE: begin
          if (selected) begin
            if (first) begin
              mem_model.set_ptr(req.data_in);
              first = 0;
            end else mem_model.write_byte(req.data_in);
            req.ack = 1;
          end
        end
        I2C_READ: begin
          if (selected) req.data_out = mem_model.read_byte();
        end
        default: selected = 0;  // I2C_SR and I2C_STOP
      endcase
      if (selected) begin
        start_item(req);
        finish_item(req);
      end
    end

  endtask

endclass
