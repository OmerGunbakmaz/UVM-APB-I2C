`include "uvm_macros.svh"

module tb_top;

  import uvm_pkg::*;
  import i2c_test_pkg::*;
  logic clk;
  logic rst_n;

  initial begin
    clk = 0;
    forever #5 clk <= ~clk;
  end

  initial begin
    rst_n = 0;
    repeat (3) @(posedge clk);
    #4;
    rst_n = 1;
  end

  apb_if apb_bus (
      .HCLK(clk),
      .HRESETn(rst_n)
  );

  i2c_if i2c_bus (
      .clk  (clk),
      .rst_n(rst_n)
  );
  //i2c pull
  pullup (i2c_bus.scl);
  pullup (i2c_bus.sda);

  logic scl_pad_o, scl_padoen_o;
  logic sda_pad_o, sda_padoen_o;

  apb_i2c u_dut (
      .HCLK(clk),
      .HRESETn(rst_n),
      .PADDR(apb_bus.PADDR),
      .PWDATA(apb_bus.PWDATA),
      .PWRITE(apb_bus.PWRITE),
      .PSEL(apb_bus.PSEL),
      .PENABLE(apb_bus.PENABLE),
      .PRDATA(apb_bus.PRDATA),
      .PREADY(apb_bus.PREADY),
      .PSLVERR(apb_bus.PSLVERR),
      .interrupt_o(apb_bus.irq),
      .scl_pad_i(i2c_bus.scl),
      .scl_pad_o(scl_pad_o),
      .scl_padoen_o(scl_padoen_o),
      .sda_pad_i(i2c_bus.sda),
      .sda_pad_o(sda_pad_o),
      .sda_padoen_o(sda_padoen_o)
  );


  assign i2c_bus.scl = scl_padoen_o ? 1'bz : scl_pad_o;
  assign i2c_bus.sda = sda_padoen_o ? 1'bz : sda_pad_o;

  initial begin

    uvm_config_db#(virtual apb_if)::set(null, "uvm_test_top", "apb_vif", apb_bus);
    uvm_config_db#(virtual i2c_if)::set(null, "uvm_test_top", "i2c_vif", i2c_bus);

    run_test();
  end

endmodule
