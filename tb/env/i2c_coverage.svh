// vplan 2: i2c_coverage, sampled from the I2C monitor (what really happened on the bus)
class i2c_coverage extends uvm_subscriber #(i2c_transaction);
  `uvm_component_utils(i2c_coverage)

  covergroup trans_cg with function sample (
      bit rw, int unsigned n_bytes, bit [6:0] addr, bit addr_nack, bit last_nack, bit rep_start
  );
    option.per_instance = 1;
    cp_rw: coverpoint rw {bins write = {0}; bins read = {1};}
    cp_bytes: coverpoint n_bytes {
      bins none = {0};  // address NACK
      bins one = {1};
      bins few = {[2 : 4]};
      bins many = {[5 : $]};
    }
    cp_addr: coverpoint addr {
      bins low = {[7'h00 : 7'h0F]};
      bins mid = {[7'h10 : 7'h6F]};
      bins high = {[7'h70 : 7'h7F]};
    }
    cp_addr_nack: coverpoint addr_nack {bins ack = {0}; bins nack = {1};}
    // write: slave answer to the last byte, read: master answer (NACK ends the read)
    cp_last_nack: coverpoint last_nack iff (n_bytes > 0) {bins ack = {0}; bins nack = {1};}
    cp_rep_start: coverpoint rep_start {bins no = {0}; bins yes = {1};}

    x_rw_bytes: cross cp_rw, cp_bytes;
    x_rw_last_nack: cross cp_rw, cp_last_nack;
    x_rw_rep_start: cross cp_rw, cp_rep_start;
  endgroup

  function new(string name = "i2c_coverage", uvm_component parent);
    super.new(name, parent);
    trans_cg = new();
  endfunction

  function void write(i2c_transaction t);
    bit last_nack = (t.ack.size() > 0) ? t.ack[$] : 0;
    trans_cg.sample(t.rw, t.data.size(), t.addr, t.addr_ack, last_nack, t.repeated_start);
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_type_name(), $sformatf("i2c coverage %0.1f%%", trans_cg.get_coverage()), UVM_LOW)
  endfunction

endclass : i2c_coverage
