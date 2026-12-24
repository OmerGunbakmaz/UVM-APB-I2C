`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_i2c)

class i2c_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(i2c_scoreboard)

  uvm_analysis_imp_apb #(apb_seq_item, i2c_scoreboard)    apb_imp;
  uvm_analysis_imp_i2c #(i2c_transaction, i2c_scoreboard) i2c_imp;

  i2c_reg_block regmodel;  // only used to decode addresses and bit positions

  bit           en;
  bit     [7:0] last_tx;
  int unsigned  rd_pending;

  bit     [7:0] exp_addr_q [$];  // sta && wr
  bit     [7:0] exp_wr_q   [$];  // wr
  bit     [7:0] rx_q       [$];
  bit     [7:0] bus_rd_q   [$];  // read data seen on the bus

  int unsigned  n_checked;
  int unsigned  n_errors;

  function new(string name = "i2c_scoreboard", uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    apb_imp = new("apb_imp", this);
    i2c_imp = new("i2c_imp", this);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    if (regmodel == null) `uvm_fatal(get_type_name(), "regmodel is null")
  endfunction

  //APB
  function void write_apb(apb_seq_item t);
    uvm_reg rg = regmodel.apb_map.get_reg_by_offset(t.addr, !t.write);
    if (rg == null) return;

    if (t.write) begin
      if (rg == regmodel.CTRL) en = t.data[regmodel.CTRL.EN.get_lsb_pos()];
      else if (rg == regmodel.TX) last_tx = t.data[7:0];
      else if (rg == regmodel.CMD && en) cmd_written(t.data);
    end else if (rg == regmodel.RX && rd_pending > 0) begin
      rd_pending--;
      rx_q.push_back(t.data[7:0]);
      compare_reads();
    end
  endfunction

  function void cmd_written(uvm_reg_data_t cmd);
    bit sta = cmd[regmodel.CMD.STA.get_lsb_pos()];
    bit wr = cmd[regmodel.CMD.WR.get_lsb_pos()];
    bit rd = cmd[regmodel.CMD.RD.get_lsb_pos()];

    if (wr && sta) exp_addr_q.push_back(last_tx);
    else if (wr) exp_wr_q.push_back(last_tx);
    else if (rd) rd_pending++;
  endfunction

  //I2C 
  function void write_i2c(i2c_transaction t);
    bit [7:0] exp;

    if (exp_addr_q.size() == 0) begin
      sb_error($sformatf("unexpected transfer on the bus: %s", t.convert2string()));
      return;
    end
    exp = exp_addr_q.pop_front();
    compare_byte("address", exp, {t.addr, t.rw});

    // address NACK: slave is not there, no data phase to check
    if (t.addr_ack) return;

    foreach (t.data[i]) begin
      if (t.rw == 0) begin
        if (exp_wr_q.size() == 0) begin
          sb_error($sformatf("write byte 0x%02h on the bus, no TX write for it", t.data[i]));
          continue;
        end
        compare_byte("write data", exp_wr_q.pop_front(), t.data[i]);
      end else begin
        bus_rd_q.push_back(t.data[i]);
      end
    end
    compare_reads();
  endfunction

  // the last RX read usually comes after STOP, so reads are matched byte by byte
  function void compare_reads();
    while (rx_q.size() > 0 && bus_rd_q.size() > 0) compare_byte("read data", bus_rd_q.pop_front(), rx_q.pop_front());
  endfunction

  //helpers
  function void compare_byte(string what, bit [7:0] exp, bit [7:0] act);
    n_checked++;
    if (exp !== act) sb_error($sformatf("%s mismatch: exp 0x%02h act 0x%02h", what, exp, act));
    else `uvm_info(get_type_name(), $sformatf("%s ok: 0x%02h", what, act), UVM_HIGH)
  endfunction

  function void sb_error(string msg);
    n_errors++;
    `uvm_error(get_type_name(), msg)
  endfunction

  // nothing may be left over at the end of the test
  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (exp_addr_q.size()) sb_error($sformatf("%0d address(es) never seen on the bus", exp_addr_q.size()));
    if (exp_wr_q.size()) sb_error($sformatf("%0d write byte(s) never seen on the bus", exp_wr_q.size()));
    if (bus_rd_q.size()) sb_error($sformatf("%0d read byte(s) never read from RX", bus_rd_q.size()));
    if (rx_q.size()) sb_error($sformatf("%0d RX read(s) with no byte on the bus", rx_q.size()));
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_type_name(), $sformatf("checked %0d, errors %0d", n_checked, n_errors), UVM_LOW)
  endfunction

endclass : i2c_scoreboard
