class i2c_transaction extends uvm_sequence_item;

  `uvm_object_utils(i2c_transaction)

  bit [6:0] addr;
  bit [7:0] data           [$];
  bit       rw;
  bit       ack            [$];
  bit       addr_ack;
  bit       repeated_start;



  function string convert2string();
    return $sformatf(
        "addr = 0x%0h , data = %p ,rw  = %0b ,ack = %p , addr_ack = %0b, repeated_start = %0b",
        addr,
        data,
        rw,
        ack,
        addr_ack,
        repeated_start
    );
  endfunction

  function new(string name = "i2c_transaction");
    super.new(name);
  endfunction




endclass


