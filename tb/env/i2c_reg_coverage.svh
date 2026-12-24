class i2c_reg_coverage extends uvm_subscriber #(apb_seq_item);
  `uvm_component_utils(i2c_reg_coverage)

  typedef enum {
    R_PRE,
    R_CTRL,
    R_RX,
    R_STATUS,
    R_TX,
    R_CMD,
    R_ALIAS,   // a register seen again above 0x40 (DUT only decodes PADDR[5:2])
    R_UNDEF    // 0x18 - 0x3C, reads 0
  } reg_e;

  i2c_reg_block regmodel;
  bit           en;  // CTRL.EN as last written

  covergroup access_cg with function sample (reg_e r, bit write);
    option.per_instance = 1;
    cp_reg: coverpoint r;
    cp_dir: coverpoint write {bins read = {0}; bins write = {1};}
    x_reg_dir: cross cp_reg, cp_dir;
  endgroup

  // CMD bits: STA 80, STO 40, RD 20, WR 10, ACK 08 (IACK not covered, interrupt is out of scope)
  covergroup cmd_cg with function sample (bit [7:0] cmd, bit en);
    option.per_instance = 1;
    cp_cmd: coverpoint cmd {
      bins sta_wr = {8'h90};
      bins wr = {8'h10};
      bins wr_sto = {8'h50};
      bins rd = {8'h20};
      bins rd_nack = {8'h28};
      bins rd_nack_sto = {8'h68};
      bins sto = {8'h40};
    }
    cp_en: coverpoint en {bins disabled = {0}; bins enabled = {1};}
  endgroup

  covergroup ctrl_cg with function sample (bit en, bit ien);
    option.per_instance = 1;
    cp_en: coverpoint en;
    cp_ien: coverpoint ien;
    x_en_ien: cross cp_en, cp_ien;
  endgroup

  function new(string name = "i2c_reg_coverage", uvm_component parent);
    super.new(name, parent);
    access_cg = new();
    cmd_cg    = new();
    ctrl_cg   = new();
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    if (regmodel == null) `uvm_fatal(get_type_name(), "regmodel is null")
  endfunction

  function reg_e decode(bit [ADDR_WIDTH-1:0] addr);
    uvm_reg rg = regmodel.apb_map.get_reg_by_offset(addr);
    if (rg == regmodel.PRE) return R_PRE;
    if (rg == regmodel.CTRL) return R_CTRL;
    if (rg == regmodel.RX) return R_RX;
    if (rg == regmodel.STATUS) return R_STATUS;
    if (rg == regmodel.TX) return R_TX;
    if (rg == regmodel.CMD) return R_CMD;
    // not in the map: alias if the low 6 bits hit a register, otherwise undefined
    if (regmodel.apb_map.get_reg_by_offset(addr[5:0]) != null) return R_ALIAS;
    return R_UNDEF;
  endfunction

  function void write(apb_seq_item t);
    reg_e r = decode(t.addr);
    access_cg.sample(r, t.write);

    if (!t.write) return;
    if (r == R_CTRL) begin
      en = t.data[regmodel.CTRL.EN.get_lsb_pos()];
      ctrl_cg.sample(en, t.data[regmodel.CTRL.IEN.get_lsb_pos()]);
    end else if (r == R_CMD) begin
      cmd_cg.sample(t.data[7:0], en);
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_type_name(), $sformatf(
              "access %0.1f%%  cmd %0.1f%%  ctrl %0.1f%%",
              access_cg.get_coverage(),
              cmd_cg.get_coverage(),
              ctrl_cg.get_coverage()
              ), UVM_LOW)
  endfunction

endclass : i2c_reg_coverage
