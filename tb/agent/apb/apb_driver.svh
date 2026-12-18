class apb_driver extends uvm_driver #(apb_seq_item);
  `uvm_component_utils(apb_driver)

  virtual apb_if vif;

  function new(string name = "apb_driver", uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (vif == null) begin
      `uvm_fatal("apb_driver", "vif is null")
    end
  endfunction

  task run_phase(uvm_phase phase);
    vif.drv_cb.PSEL    <= 0;
    vif.drv_cb.PENABLE <= 0;
    wait (vif.HRESETn);
    forever begin
      seq_item_port.get_next_item(req);
      drive(req);
      seq_item_port.item_done();
    end
  endtask

  task drive(apb_seq_item item);
    @(vif.drv_cb);
    vif.drv_cb.PSEL   <= 1'b1;
    vif.drv_cb.PWRITE <= item.write;
    vif.drv_cb.PADDR  <= item.addr;
    vif.drv_cb.PWDATA <= item.write ? item.data : 32'd0;

    @(vif.drv_cb);
    vif.drv_cb.PENABLE <= 1'b1;

    @(vif.drv_cb);
    while (!vif.drv_cb.PREADY) @(vif.drv_cb);

    vif.drv_cb.PSEL    <= 1'b0;
    vif.drv_cb.PENABLE <= 1'b0;
    if (item.write == 0) item.data = vif.drv_cb.PRDATA;
    vif.drv_cb.PWRITE <= 1'b0;
  endtask

endclass
