interface apb_if (
    input logic HCLK,
    input logic HRESETn
);

  logic [ADDR_WIDTH-1:0] PADDR;
  logic [          31:0] PWDATA;
  logic                  PWRITE;
  logic                  PSEL;
  logic                  PENABLE;
  logic [          31:0] PRDATA;
  logic                  PREADY;
  logic                  PSLVERR;

  logic                  irq;

  clocking drv_cb @(posedge HCLK);
    default input #1step output #1;
    output PADDR, PWDATA, PWRITE, PSEL, PENABLE;
    input PRDATA, PREADY, PSLVERR;
  endclocking

  clocking mon_cb @(posedge HCLK);
    default input #1step;
    input PADDR, PWDATA, PWRITE, PSEL, PENABLE, PRDATA, PREADY, PSLVERR, irq;
  endclocking

  modport drv_mp(clocking drv_cb, input HCLK, HRESETn);
  modport mon_mp(clocking mon_cb, input HCLK, HRESETn);

  property sel_before_enable;
    @(drv_cb) disable iff (!HRESETn) $rose(
        PSEL
    ) |-> !PENABLE;
  endproperty
  property enable_after_sel;
    @(drv_cb) disable iff (!HRESETn) PSEL |=> PENABLE;
  endproperty
endinterface : apb_if
