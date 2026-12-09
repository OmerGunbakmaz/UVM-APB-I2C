class apb_seq_item extends uvm_sequence_item;
  
  `uvm_object_utils(apb_seq_item)

  rand bit [ADDR_WIDTH-1:0] addr;
  rand bit [31:0]           data; // read or write data
  rand bit                  write;

  constraint addr_align { addr[1:0] == 2'b00;}
    
  virtual function string convert2string();
      return $sformatf("ADDR = 0x%0h DATA = 0x%0h WRITE = %0b",
        addr,
        data,
        write
      );
  endfunction



  function new(string name = "apb_seq_item");
    super.new(name);
  endfunction

endclass
