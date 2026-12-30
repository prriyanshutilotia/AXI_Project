class axi_base_sequence extends uvm_sequence #(axi_seq_item);
  `uvm_object_utils(axi_base_sequence)
  function new(string name="axi_base_sequence");
    super.new(name);
  endfunction

  task send_item(axi_seq_item t);
    start_item(t);
    finish_item(t);
  endtask
  task make_pair(int addr, int size, int beats, burst_e burst, bit zero_fill=0);
    axi_seq_item w, r;
    w = axi_seq_item::type_id::create("write");
    w.direction = AXI_WRITE;
    w.addr      = addr;
    w.size      = size;
    w.beats     = beats;
    w.burst     = burst;
    w.id        = $urandom_range(0, 15);
    w.data      = new[beats];
    w.strb      = new[beats];
    foreach (w.data[i]) begin
      w.data[i] = zero_fill ? 0 : $urandom;
      w.strb[i] = legal_strobe(beat_addr(addr, size, beats, burst, i), size);
    end
    send_item(w);
    r = axi_seq_item::type_id::create("read");
    r.direction = AXI_READ;
    r.addr      = addr;
    r.size      = size;
    r.beats     = beats;
    r.burst     = burst;
    r.id        = w.id;
    send_item(r);
  endtask
endclass

class axi_init_sequence extends axi_base_sequence;
  `uvm_object_utils(axi_init_sequence)
  function new(string name="axi_init_sequence"); super.new(name); endfunction
  task body();
    // Initialize all bytes through the bus before read comparisons.
    for (int a = 0; a < 4096; a += 1024)
      make_pair(a, 2, 256, INCR, 1);
  endtask
endclass

class axi_smoke_sequence extends axi_base_sequence;
  `uvm_object_utils(axi_smoke_sequence)
  function new(string name="axi_smoke_sequence"); super.new(name); endfunction
  task body();
    make_pair('h100, 2, 4, FIXED);
    make_pair('h120, 2, 8, INCR);
    // Last beat of a 16-byte region, then rollover to its base.
    make_pair('h10c, 2, 4, WRAP);
    make_pair('h222, 1, 8, WRAP);
    make_pair('h303, 2, 4, INCR);
    make_pair('h203, 0, 8, INCR);
  endtask
endclass

class axi_wrap_sequence extends axi_base_sequence;
  `uvm_object_utils(axi_wrap_sequence)
  function new(string name="axi_wrap_sequence"); super.new(name); endfunction
  task body();
    make_pair('h10c, 2, 4, WRAP);
    make_pair('h222, 1, 8, WRAP);
  endtask
endclass

class axi_random_sequence extends axi_base_sequence;
  `uvm_object_utils(axi_random_sequence)
  int unsigned count=200;
  function new(string name="axi_random_sequence"); super.new(name); endfunction
  task body();
    repeat(count) begin
      axi_seq_item w, r;
      w = axi_seq_item::type_id::create("random_write");
      if (!w.randomize() with { direction == AXI_WRITE; })
        `uvm_fatal("RAND", "Randomization failed")
      send_item(w);
      r = axi_seq_item::type_id::create("random_read");
      r.copy(w);
      r.direction = AXI_READ;
      send_item(r);
    end
  endtask
endclass
