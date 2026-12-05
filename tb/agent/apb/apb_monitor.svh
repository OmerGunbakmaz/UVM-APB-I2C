class apb_monitor extends uvm_monitor;
  `uvm_component_utils(apb_monitor)

  virtual apb_if vif;
  uvm_analysis_port#(apb_item) ap;

  function new (string name = "apb_monitor",uvm_component parent);
    super.new(name,parent);
  endfunction
  

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap=new("ap",this);
    if (vif == null) begin
      `uvm_fatal("[MON]", "vif is null")
    end
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    apb_item item;
    forever begin
      @(vif.mon_cb);
      
      if(vif.HRESETn == 0)
        continue;
      
      if(vif.mon_cb.PSEL && vif.mon_cb.PENABLE && vif.mon_cb.PREADY)
      begin
        item = apb_item::type_id::create("item");
           
        item.addr   =vif.mon_cb.PADDR;   
        item.write  =vif.mon_cb.PWRITE ;   
      
        item.data   =vif.mon_cb.PWRITE ? vif.mon_cb.PWDATA : vif.mon_cb.PRDATA;   
        ap.write(item);  
      end
      
    end
  endtask : run_phase

endclass
