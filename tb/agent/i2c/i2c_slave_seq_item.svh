class i2c_slave_seq_item extends uvm_sequence_item;

  `uvm_object_utils(i2c_slave_seq_item)

  i2c_slave_kind_e kind;
  bit [7:0] data_in;
  bit ack;
  bit [7:0] data_out;

  function string convert2string();
    return $sformatf(
        "kind = %s ,  data_in = 0x%0h , ack = %0b ,  data_out = 0x%0h",
        kind.name(),
        data_in,
        ack,
        data_out
    );
  endfunction

  function new(string name = "i2c_slave_seq_item");
    super.new(name);
  endfunction

endclass
