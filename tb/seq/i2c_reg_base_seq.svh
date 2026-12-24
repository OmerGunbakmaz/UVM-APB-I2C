class i2c_reg_base_seq extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(i2c_reg_base_seq)

  i2c_reg_block regmodel;
  int unsigned  max_polls = 10_000;  // STATUS reads before giving up

  function new(string name = "i2c_reg_base_seq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (regmodel == null) `uvm_fatal(get_type_name(), "regmodel is null")
  endtask

  virtual task body();  //going to be overrided by eachh seqq
  endtask

  task write_and_check(uvm_reg rg, uvm_reg_data_t value);  //with ral
    uvm_status_e status;
    rg.write(status, value, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), $sformatf("%s write failed", rg.get_name()))
    rg.mirror(status, UVM_CHECK, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), $sformatf("%s read failed", rg.get_name()))
  endtask

  task apb_write(bit [ADDR_WIDTH-1:0] addr, bit [31:0] data);  //without ral
    apb_rw_seq rw = apb_rw_seq::type_id::create("rw");
    rw.addr  = addr;
    rw.data  = data;
    rw.write = 1;
    rw.start(m_sequencer, this);
  endtask

  task apb_read(bit [ADDR_WIDTH-1:0] addr, output bit [31:0] data);
    apb_rw_seq rw = apb_rw_seq::type_id::create("rw");
    rw.addr  = addr;
    rw.data  = 0;
    rw.write = 0;
    rw.start(m_sequencer, this);
    data = rw.data;
  endtask

  // wait until the byte transfer is done, rxack = 1 means slave NACKed
  task wait_tip(output bit rxack);
    uvm_status_e   status;
    uvm_reg_data_t val;
    repeat (max_polls) begin
      regmodel.STATUS.read(status, val, .parent(this));
      if (!val[regmodel.STATUS.TIP.get_lsb_pos()]) begin
        rxack = val[regmodel.STATUS.RXACK.get_lsb_pos()];
        return;
      end
    end
    `uvm_error(get_type_name(), $sformatf("TIP still 1 after %0d polls", max_polls))
    rxack = 1;
  endtask

  // wait until STOP is done and the bus is idle
  task wait_bus_free();
    uvm_status_e   status;
    uvm_reg_data_t val;
    repeat (max_polls) begin
      regmodel.STATUS.read(status, val, .parent(this));
      if (!val[regmodel.STATUS.BUSY.get_lsb_pos()]) return;
    end
    `uvm_error(get_type_name(), $sformatf("BUSY still 1 after %0d polls", max_polls))
  endtask

  // RAL write with status check
  task reg_write(uvm_reg rg, uvm_reg_data_t value);
    uvm_status_e status;
    rg.write(status, value, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), $sformatf("%s write failed", rg.get_name()))
  endtask

  // RAL read with status check
  task reg_read(uvm_reg rg, output uvm_reg_data_t value);
    uvm_status_e status;
    rg.read(status, value, .parent(this));
    if (status != UVM_IS_OK) `uvm_error(get_type_name(), $sformatf("%s read failed", rg.get_name()))
  endtask

  //I2C master 
  // CMD value from field names, so no magic numbers in the sequences
  function uvm_reg_data_t cmd(bit sta = 0, bit sto = 0, bit rd = 0, bit wr = 0, bit nack = 0);
    uvm_reg_data_t v = 0;
    v[regmodel.CMD.STA.get_lsb_pos()] = sta;
    v[regmodel.CMD.STO.get_lsb_pos()] = sto;
    v[regmodel.CMD.RD.get_lsb_pos()]  = rd;
    v[regmodel.CMD.WR.get_lsb_pos()]  = wr;
    v[regmodel.CMD.ACK.get_lsb_pos()] = nack;
    return v;
  endfunction

  // START (or repeated START) + address byte
  task i2c_start(bit [6:0] addr, bit rw, output bit nack);
    reg_write(regmodel.TX, {addr, rw});
    reg_write(regmodel.CMD, cmd(.sta(1), .wr(1)));
    wait_tip(nack);
  endtask

  task i2c_write_byte(bit [7:0] data, output bit nack);
    reg_write(regmodel.TX, data);
    reg_write(regmodel.CMD, cmd(.wr(1)));
    wait_tip(nack);
  endtask

  // last = 1: master NACKs this byte, slave stops sending
  task i2c_read_byte(bit last, output bit [7:0] data);
    bit            unused;
    uvm_reg_data_t val;
    reg_write(regmodel.CMD, cmd(.rd(1), .nack(last)));
    wait_tip(unused);  // RXACK has no meaning on a read byte
    reg_read(regmodel.RX, val);
    data = val[7:0];
  endtask

  task i2c_stop();
    reg_write(regmodel.CMD, cmd(.sto(1)));
    wait_bus_free();
  endtask

endclass : i2c_reg_base_seq
