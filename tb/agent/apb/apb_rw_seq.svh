class apb_rw_seq extends uvm_sequence #(apb_seq_item);
  `uvm_object_utils(apb_rw_seq)

  rand bit [ADDR_WIDTH-1:0] addr;
  rand bit [          31:0] data;
  rand bit                  write;

  constraint addr_align {addr[1:0] == 2'b00;}

  function new(string name = "apb_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    req = apb_seq_item::type_id::create("req");
    start_item(req);
    if (!req.randomize() with {
          addr == local:: addr;
          data == local:: data;
          write == local:: write;
        })
      `uvm_error("apb_rw_seq", "req randomization failed")
    finish_item(req);
    data = req.data;
  endtask

endclass : apb_rw_seq
