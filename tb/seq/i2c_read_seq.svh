// vplan F9, F11, F14
// fills the slave memory with a write, then reads it back:
// START, address + W, pointer, repeated START, address + R, n bytes (last one NACKed), STOP
class i2c_read_seq extends i2c_reg_base_seq;
  `uvm_object_utils(i2c_read_seq)

  rand bit     [6:0] addr;
  rand bit     [7:0] mem_addr;
  rand int unsigned  n_bytes;

  constraint c_addr {soft addr == 7'h50;}
  constraint c_size {n_bytes inside {[1 : 8]};}

  bit          [7:0] rdata[$];  // result: bytes read from RX

  function new(string name = "i2c_read_seq");
    super.new(name);
  endfunction

  virtual task body();
    i2c_write_seq wr = i2c_write_seq::type_id::create("wr");
    bit           nack;
    bit     [7:0] d;

    // put known data into the slave first, otherwise every read returns 0
    wr.regmodel = regmodel;
    if (!wr.randomize() with {
          addr == local::addr;
          mem_addr == local::mem_addr;
          data.size() == local::n_bytes;
        })
      `uvm_fatal(get_type_name(), "write seq randomize failed")
    wr.start(m_sequencer, this);

    `uvm_info(get_type_name(), $sformatf("read addr 0x%02h ptr 0x%02h n %0d", addr, mem_addr, n_bytes
              ), UVM_MEDIUM)

    i2c_start(addr, 0, nack);
    if (nack) begin
      `uvm_error(get_type_name(), $sformatf("slave 0x%02h NACKed its address", addr))
      i2c_stop();
      return;
    end
    i2c_write_byte(mem_addr, nack);

    i2c_start(addr, 1, nack);  // repeated START, no STOP before it
    if (nack) begin
      `uvm_error(get_type_name(), $sformatf("slave 0x%02h NACKed the read address", addr))
      i2c_stop();
      return;
    end

    repeat (n_bytes) begin
      i2c_read_byte(rdata.size() == n_bytes - 1, d);
      rdata.push_back(d);
    end
    i2c_stop();

    `uvm_info(get_type_name(), $sformatf("read data %p", rdata), UVM_MEDIUM)
  endtask

endclass : i2c_read_seq
