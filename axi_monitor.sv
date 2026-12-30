class axi_monitor extends uvm_monitor;
  `uvm_component_utils(axi_monitor)

  virtual axi_if vif;
  uvm_analysis_port #(axi_event) ap;

  // Track the accepted address and beat index for each active burst.
  int waddr, wsize, wbeats, wburst, wi, wid;
  int raddr, rsize, rbeats, rburst, ri, rid;
  bit writing, reading;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axi_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_monitor needs a virtual interface")
  endfunction

  function void address_event(direction_e dir, int a, int s, int b, int k, int id);
    axi_event e = axi_event::type_id::create("address");
    e.kind      = ADDRESS_ACCEPT;
    e.direction = dir;
    e.addr      = a;
    e.size      = s;
    e.beats     = b;
    e.burst     = k;
    e.id        = id;
    ap.write(e);
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.ACLK);
      if (!vif.ARESETn) begin
        writing = 0;
        reading = 0;
      end else begin
        // Write address, data and response channels.
        if (vif.AWVALID && vif.AWREADY) begin
          if (writing) `uvm_error("MON", "Overlapping write address")
          writing = 1;
          wi      = 0;
          waddr   = vif.AWADDR;
          wsize   = vif.AWSIZE;
          wbeats  = int'(vif.AWLEN) + 1;
          wburst  = vif.AWBURST;
          wid     = vif.AWID;
          address_event(AXI_WRITE, waddr, wsize, wbeats, wburst, wid);
        end

        if (vif.WVALID && vif.WREADY) begin
          axi_event e = axi_event::type_id::create("write_beat");
          if (!writing) `uvm_error("MON", "W without AW")
          e.kind  = WRITE_BEAT;
          e.addr  = beat_addr(waddr, wsize, wbeats, wburst, wi);
          e.size  = wsize;
          e.beats = wbeats;
          e.index = wi;
          e.strb  = vif.WSTRB;
          e.data  = vif.WDATA;
          e.last  = vif.WLAST;
          ap.write(e);
          wi++;
          if (wi == wbeats) writing = 0;
        end

        if (vif.BVALID && vif.BREADY) begin
          axi_event e = axi_event::type_id::create("write_resp");
          e.kind        = WRITE_RESP;
          e.id          = vif.BID;
          e.expected_id = wid;
          e.resp        = vif.BRESP;
          ap.write(e);
        end

        // Read address and data channels.
        if (vif.ARVALID && vif.ARREADY) begin
          if (reading) `uvm_error("MON", "Overlapping read address")
          reading = 1;
          ri      = 0;
          raddr   = vif.ARADDR;
          rsize   = vif.ARSIZE;
          rbeats  = int'(vif.ARLEN) + 1;
          rburst  = vif.ARBURST;
          rid     = vif.ARID;
          address_event(AXI_READ, raddr, rsize, rbeats, rburst, rid);
        end

        if (vif.RVALID && vif.RREADY) begin
          axi_event e = axi_event::type_id::create("read_beat");
          if (!reading) `uvm_error("MON", "R without AR")
          e.kind        = READ_BEAT;
          e.addr        = beat_addr(raddr, rsize, rbeats, rburst, ri);
          e.size        = rsize;
          e.beats       = rbeats;
          e.index       = ri;
          e.id          = vif.RID;
          e.expected_id = rid;
          e.data        = vif.RDATA;
          e.resp        = vif.RRESP;
          e.last        = vif.RLAST;
          ap.write(e);
          ri++;
          if (ri == rbeats) reading = 0;
        end
      end
    end
  endtask
endclass
