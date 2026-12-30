class axi_driver extends uvm_driver #(axi_seq_item);
  `uvm_component_utils(axi_driver)

  virtual axi_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axi_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_driver needs a virtual interface")
  endfunction

  task run_phase(uvm_phase phase);
    // Drive idle values until reset is released.
    vif.AWVALID = 0;
    vif.WVALID  = 0;
    vif.BREADY  = 0;
    vif.ARVALID = 0;
    vif.RREADY  = 0;
    vif.WLAST   = 0;
    vif.WSTRB   = 0;
    vif.WDATA   = 0;
    vif.AWID    = 0;
    vif.AWADDR  = 0;
    vif.AWLEN   = 0;
    vif.AWSIZE  = 0;
    vif.AWBURST = 0;
    vif.ARID    = 0;
    vif.ARADDR  = 0;
    vif.ARLEN   = 0;
    vif.ARSIZE  = 0;
    vif.ARBURST = 0;

    wait (vif.ARESETn === 1'b1);
    forever begin
      seq_item_port.get_next_item(req);
      if (req.direction == AXI_WRITE)
        drive_write(req);
      else
        drive_read(req);
      seq_item_port.item_done();
    end
  endtask

  task drive_write(axi_seq_item t);
    // Drive on the falling edge and sample handshakes on the rising edge.
    @(negedge vif.ACLK);
    vif.AWID    = t.id;
    vif.AWADDR  = t.addr;
    vif.AWLEN   = t.beats - 1;
    vif.AWSIZE  = t.size;
    vif.AWBURST = t.burst;
    vif.AWVALID = 1;
    do @(posedge vif.ACLK); while (vif.AWREADY !== 1'b1);
    @(negedge vif.ACLK);
    vif.AWVALID = 0;

    for (int i = 0; i < t.beats; i++) begin
      repeat ($urandom_range(0, 2)) @(negedge vif.ACLK);
      vif.WDATA  = t.data[i];
      vif.WSTRB  = t.strb[i];
      vif.WLAST  = (i == t.beats - 1);
      vif.WVALID = 1;
      do @(posedge vif.ACLK); while (vif.WREADY !== 1'b1);
      @(negedge vif.ACLK);
      vif.WVALID = 0;
    end

    // Delay BREADY to exercise response backpressure.
    repeat ($urandom_range(0, 3)) @(negedge vif.ACLK);
    vif.BREADY = 1;
    do @(posedge vif.ACLK); while (vif.BVALID !== 1'b1);
    @(negedge vif.ACLK);
    vif.BREADY = 0;
  endtask

  task drive_read(axi_seq_item t);
    @(negedge vif.ACLK);
    vif.ARID    = t.id;
    vif.ARADDR  = t.addr;
    vif.ARLEN   = t.beats - 1;
    vif.ARSIZE  = t.size;
    vif.ARBURST = t.burst;
    vif.ARVALID = 1;
    do @(posedge vif.ACLK); while (vif.ARREADY !== 1'b1);
    @(negedge vif.ACLK);
    vif.ARVALID = 0;

    for (int i = 0; i < t.beats; i++) begin
      repeat ($urandom_range(0, 3)) @(negedge vif.ACLK);
      vif.RREADY = 1;
      do @(posedge vif.ACLK); while (vif.RVALID !== 1'b1);
      @(negedge vif.ACLK);
      vif.RREADY = 0;
    end
  endtask
endclass
