`timescale 1ns/1ps
module tb_top;
  import uvm_pkg::*;
  import axi_pkg::*;
  localparam time CLK_HALF_PERIOD = 5;
  localparam int RESET_CYCLES = 5;
  localparam time SIM_TIMEOUT = 20_000_000;
  bit clk=0;
  always #(CLK_HALF_PERIOD) clk=~clk;
  axi_if bus(clk);
  initial begin
    bus.ARESETn=0;
    repeat(RESET_CYCLES) @(negedge clk);
    bus.ARESETn=1;
  end
  axi4_slave dut (
    .ACLK(clk), .ARESETn(bus.ARESETn),
    .AWID(bus.AWID), .AWADDR(bus.AWADDR), .AWLEN(bus.AWLEN),
    .AWSIZE(bus.AWSIZE), .AWBURST(bus.AWBURST),
    .AWVALID(bus.AWVALID), .AWREADY(bus.AWREADY),
    .WDATA(bus.WDATA), .WSTRB(bus.WSTRB), .WLAST(bus.WLAST),
    .WVALID(bus.WVALID), .WREADY(bus.WREADY),
    .BID(bus.BID), .BRESP(bus.BRESP), .BVALID(bus.BVALID), .BREADY(bus.BREADY),
    .ARID(bus.ARID), .ARADDR(bus.ARADDR), .ARLEN(bus.ARLEN),
    .ARSIZE(bus.ARSIZE), .ARBURST(bus.ARBURST),
    .ARVALID(bus.ARVALID), .ARREADY(bus.ARREADY),
    .RID(bus.RID), .RDATA(bus.RDATA), .RRESP(bus.RRESP),
    .RLAST(bus.RLAST), .RVALID(bus.RVALID), .RREADY(bus.RREADY)
  );
  initial begin
    uvm_config_db#(virtual axi_if)::set(null,"*","vif",bus);
    run_test("axi_test");
  end
  axi_assert_checker checks (
    .clk(clk), .resetn(bus.ARESETn),
    .awvalid(bus.AWVALID), .awready(bus.AWREADY),
    .wvalid(bus.WVALID), .wready(bus.WREADY),
    .bvalid(bus.BVALID), .bready(bus.BREADY),
    .arvalid(bus.ARVALID), .arready(bus.ARREADY),
    .rvalid(bus.RVALID), .rready(bus.RREADY),
    .aw_payload({bus.AWID,bus.AWADDR,bus.AWLEN,bus.AWSIZE,bus.AWBURST}),
    .w_payload({bus.WDATA,bus.WSTRB,bus.WLAST}),
    .b_payload({bus.BID,bus.BRESP}),
    .ar_payload({bus.ARID,bus.ARADDR,bus.ARLEN,bus.ARSIZE,bus.ARBURST}),
    .r_payload({bus.RID,bus.RDATA,bus.RRESP,bus.RLAST})
  );
  initial begin
    #(SIM_TIMEOUT);
    $fatal(1,"AXI simulation timeout");
  end
endmodule
