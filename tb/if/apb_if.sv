interface apb_if #(
    parameter int ADDR_WIDTH = 12
) (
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

  //Properties
  //protocol assertions
  property p_enable_needs_sel;
    @(posedge HCLK) disable iff (!HRESETn) PENABLE |-> PSEL;
  endproperty

  property p_setup_to_access;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && !PENABLE) |=> PENABLE;
  endproperty

  property p_paddr_stable;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PENABLE) |-> $stable(
        PADDR
    );
  endproperty

  property p_pwdata_stable;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PENABLE && PWRITE) |-> $stable(
        PWDATA
    );
  endproperty

  property p_pwrite_stable;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PENABLE) |-> $stable(
        PWRITE
    );
  endproperty

  property p_no_abort;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && !(PENABLE && PREADY)) |=> PSEL;
  endproperty

  // X checks
  property p_ctrl_known;
    @(posedge HCLK) disable iff (!HRESETn) !$isunknown(
        {PSEL, PENABLE}
    );
  endproperty

  property p_addr_known;
    @(posedge HCLK) disable iff (!HRESETn) PSEL |-> !$isunknown(
        {PADDR, PWRITE}
    );
  endproperty

  property p_pwdata_known;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PWRITE) |-> !$isunknown(
        PWDATA
    );
  endproperty

  property p_prdata_known;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PENABLE && PREADY && !PWRITE) |-> !$isunknown(
        PRDATA
    );
  endproperty

  property p_pready_known;
    @(posedge HCLK) disable iff (!HRESETn) (PSEL && PENABLE) |-> !$isunknown(
        {PREADY, PSLVERR}
    );
  endproperty

  // Assertions
  a_enable_needs_sel :
  assert property (p_enable_needs_sel)
  else $error("APB: PENABLE high without PSEL");
  a_setup_to_access :
  assert property (p_setup_to_access)
  else $error("APB: SETUP phase not followed by ACCESS phase");
  a_paddr_stable :
  assert property (p_paddr_stable)
  else $error("APB: PADDR changed during ACCESS phase");
  a_pwdata_stable :
  assert property (p_pwdata_stable)
  else $error("APB: PWDATA changed during write ACCESS phase");
  a_pwrite_stable :
  assert property (p_pwrite_stable)
  else $error("APB: PWRITE changed during ACCESS phase");
  a_no_abort :
  assert property (p_no_abort)
  else $error("APB: PSEL dropped before PREADY (transfer abandoned)");
  a_ctrl_known :
  assert property (p_ctrl_known)
  else $error("APB: PSEL/PENABLE is X/Z");
  a_addr_known :
  assert property (p_addr_known)
  else $error("APB: PADDR/PWRITE is X/Z while PSEL is high");
  a_pwdata_known :
  assert property (p_pwdata_known)
  else $error("APB: PWDATA is X/Z during write");
  a_prdata_known :
  assert property (p_prdata_known)
  else $error("APB: PRDATA is X/Z when read data is taken");
  a_pready_known :
  assert property (p_pready_known)
  else $error("APB: PREADY/PSLVERR is X/Z during ACCESS phase");

endinterface : apb_if
