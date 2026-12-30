class axi_coverage extends uvm_subscriber #(axi_event);
  `uvm_component_utils(axi_coverage)
  covergroup cg with function sample(int burst, int size, int beats, int dir_);
    option.per_instance=1;
    burst_cp: coverpoint burst { bins fixed_b={0}; bins incr_b={1}; bins wrap_b={2}; }
    size_cp: coverpoint size { bins size_b[]={[0:2]}; }
    len_cp: coverpoint beats {
      bins single={1}; bins short_b={[2:4]}; bins medium_b={[5:8]};
      bins long_b={[9:16]}; bins max_b={256};
    }
    direction_cp: coverpoint dir_ { bins wr={0}; bins rd={1}; }
    burst_size: cross burst_cp,size_cp;
    burst_direction: cross burst_cp,direction_cp;
  endgroup
  covergroup strobes with function sample(bit [3:0] strb);
    option.per_instance=1;
    mask_cp: coverpoint strb { bins masks[]={[0:15]}; }
  endgroup
  function new(string name, uvm_component parent);
    super.new(name,parent); cg=new; strobes=new;
  endfunction
  function void write(axi_event t);
    if (t.kind==ADDRESS_ACCEPT) cg.sample(t.burst,t.size,t.beats,int'(t.direction));
    if (t.kind==WRITE_BEAT) strobes.sample(t.strb);
  endfunction
  function void report_phase(uvm_phase phase);
    `uvm_info("COV",$sformatf("Burst coverage %0.2f%%, strobe coverage %0.2f%%",
      cg.get_inst_coverage(),strobes.get_inst_coverage()),UVM_LOW)
  endfunction
endclass
