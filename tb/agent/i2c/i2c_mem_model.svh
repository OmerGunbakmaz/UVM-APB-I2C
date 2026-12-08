class i2c_mem_model extends uvm_object;
  `uvm_object_utils(i2c_mem_model)


  bit [7:0] mem [256];
  bit [7:0] ptr;


  function new(string name = "i2c_mem_model");
    super.new(name);
  endfunction

  function void set_ptr(bit [7:0] p);
    ptr = p;
  endfunction

  function void write_byte(bit [7:0] d);
    mem[ptr] = d;
    ptr++;
  endfunction

  function bit [7:0] read_byte();
    bit [7:0] temp = mem[ptr];
    ptr++;
    return temp;
  endfunction

endclass
