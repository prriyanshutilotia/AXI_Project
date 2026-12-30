class axi_seq_item extends uvm_sequence_item;
  rand direction_e direction;
  rand burst_e burst;
  rand bit [3:0] id;
  rand bit [15:0] addr;
  rand bit [2:0] size;
  rand int unsigned beats;
  bit [31:0] data[];
  bit [3:0] strb[];
  constraint legal_c {
    size inside {[0:2]};
    addr inside {[0:3071]};
    if (burst == WRAP) {
      beats inside {2,4,8,16};
      (addr % (1 << size)) == 0;
    } else if (burst == FIXED) beats inside {[1:16]};
    else beats inside {[1:16]};
  }
  `uvm_object_utils_begin(axi_seq_item)
    `uvm_field_enum(direction_e,direction,UVM_DEFAULT)
    `uvm_field_enum(burst_e,burst,UVM_DEFAULT)
    `uvm_field_int(id,UVM_DEFAULT)
    `uvm_field_int(addr,UVM_DEFAULT)
    `uvm_field_int(size,UVM_DEFAULT)
    `uvm_field_int(beats,UVM_DEFAULT)
    `uvm_field_array_int(data,UVM_DEFAULT)
    `uvm_field_array_int(strb,UVM_DEFAULT)
  `uvm_object_utils_end
  function new(string name="axi_seq_item"); super.new(name); endfunction
  function void post_randomize();
    data = new[beats];
    strb = new[beats];
    foreach (data[i]) begin
      data[i] = $urandom;
      strb[i] = legal_strobe(beat_addr(addr,size,beats,burst,i),size) & $urandom;
    end
  endfunction
endclass

typedef enum {WRITE_BEAT, READ_BEAT, WRITE_RESP, ADDRESS_ACCEPT} event_kind_e;
class axi_event extends uvm_object;
  `uvm_object_utils(axi_event)
  event_kind_e kind;
  direction_e direction;
  int addr, size, beats, burst, index;
  bit [3:0] id, expected_id, strb;
  logic [31:0] data;
  logic [1:0] resp;
  logic last;
  function new(string name="axi_event"); super.new(name); endfunction
endclass
