// vplan F2, F3, F4
class i2c_reg_smoke_seq extends i2c_reg_base_seq;
  `uvm_object_utils(i2c_reg_smoke_seq)

  function new(string name = "i2c_reg_smoke_seq");
    super.new(name);
  endfunction

  virtual task body();
    check_rw_regs();  //F2
    check_ro_regs();  //F3
    check_address_decode();  //F4
  endtask

  task check_rw_regs();
    uvm_reg_data_t patterns[] = '{'h0000_0000, 'hFFFF_FFFF, 'h5555_5555, 'hAAAA_AAAA};
    uvm_reg        rw_regs [] = '{regmodel.PRE, regmodel.CTRL, regmodel.TX};
    foreach (rw_regs[r]) foreach (patterns[p]) write_and_check(rw_regs[r], patterns[p]);
    write_and_check(regmodel.CTRL, 'h0);  // leave the core disabled
  endtask

  task check_ro_regs();
    uvm_reg ro_regs[] = '{regmodel.RX, regmodel.STATUS};
    bit [31:0] val_before, val_after;
    foreach (ro_regs[r]) begin
      apb_read(ro_regs[r].get_address(), val_before);  //first read and then write to see if the ro register changedd
      apb_write(ro_regs[r].get_address(), 'hFFFF_FFFF);
      apb_read(ro_regs[r].get_address(), val_after);
      if (val_after != val_before)
        `uvm_error(get_type_name(), $sformatf(
                   "%s changed after write: 0x%0h -> 0x%0h", ro_regs[r].get_name(), val_before, val_after))
    end
  endtask

  task check_address_decode();
    bit [31:0] data;
    uvm_status_e status;

    apb_read('h40, data);  //cause the dut reads [5:2] bits of the addr which means h40 means h00 for dthe dut
    if (data != regmodel.PRE.get_mirrored_value())
      `uvm_error(get_type_name(), $sformatf("0x40 read 0x%0h, PRE is 0x%0h", data, regmodel.PRE.get_mirrored_value()))

    // unused offsets
    check_unused('h18);
    check_unused('h1C);
    check_unused('h20);
    check_unused('h3C);

    //degistimi diye
    regmodel.mirror(status, UVM_CHECK, .parent(this));
  endtask

  task check_unused(bit [ADDR_WIDTH-1:0] addr);
    bit [31:0] data;
    apb_write(addr, 'hFFFF_FFFF);
    apb_read(addr, data);
    if (data != 0) `uvm_error(get_type_name(), $sformatf("unused offset 0x%0h read 0x%0h", addr, data))
  endtask

endclass : i2c_reg_smoke_seq
