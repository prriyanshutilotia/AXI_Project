module axi_assert_checker (
  input logic clk, resetn,
  input logic awvalid, awready, wvalid, wready, bvalid, bready,
  input logic arvalid, arready, rvalid, rready,
  input logic [32:0] aw_payload, ar_payload,
  input logic [36:0] w_payload,
  input logic [5:0] b_payload,
  input logic [38:0] r_payload
);
  import uvm_pkg::*;
  property aw_stable;
    @(posedge clk) disable iff (!resetn)
      awvalid && !awready |=> awvalid && $stable(aw_payload);
  endproperty
  property w_stable;
    @(posedge clk) disable iff (!resetn)
      wvalid && !wready |=> wvalid && $stable(w_payload);
  endproperty
  property b_stable;
    @(posedge clk) disable iff (!resetn)
      bvalid && !bready |=> bvalid && $stable(b_payload);
  endproperty
  property ar_stable;
    @(posedge clk) disable iff (!resetn)
      arvalid && !arready |=> arvalid && $stable(ar_payload);
  endproperty
  property r_stable;
    @(posedge clk) disable iff (!resetn)
      rvalid && !rready |=> rvalid && $stable(r_payload);
  endproperty
  assert property (aw_stable) else uvm_report_error("AXI_AW","AW changed while stalled");
  assert property (w_stable)  else uvm_report_error("AXI_W","W changed while stalled");
  assert property (b_stable)  else uvm_report_error("AXI_B","B changed while stalled");
  assert property (ar_stable) else uvm_report_error("AXI_AR","AR changed while stalled");
  assert property (r_stable)  else uvm_report_error("AXI_R","R changed while stalled");
endmodule
