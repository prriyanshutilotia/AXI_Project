interface axi_if(input logic ACLK);
  logic ARESETn;
  logic [3:0] AWID, BID, ARID, RID;
  logic [15:0] AWADDR, ARADDR;
  logic [7:0] AWLEN, ARLEN;
  logic [2:0] AWSIZE, ARSIZE;
  logic [1:0] AWBURST, ARBURST, BRESP, RRESP;
  logic AWVALID, AWREADY, WVALID, WREADY, WLAST;
  logic BVALID, BREADY, ARVALID, ARREADY, RVALID, RREADY, RLAST;
  logic [31:0] WDATA, RDATA;
  logic [3:0] WSTRB;
endinterface
