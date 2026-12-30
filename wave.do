# Open the Wave pane in the GUI. Batch simulation can still log the signals.
if {![batch_mode]} {view wave}
log -r sim:/tb_top/bus/*
add wave -noupdate -divider {Clock and reset}
add wave -noupdate sim:/tb_top/clk sim:/tb_top/bus/ARESETn
add wave -noupdate -divider {Write address}
foreach sig {AWID AWADDR AWLEN AWSIZE AWBURST AWVALID AWREADY} {
  add wave -noupdate -radix hex sim:/tb_top/bus/$sig
}
add wave -noupdate -divider {Write data}
foreach sig {WDATA WSTRB WLAST WVALID WREADY} {
  add wave -noupdate -radix hex sim:/tb_top/bus/$sig
}
add wave -noupdate -divider {Write response}
foreach sig {BID BRESP BVALID BREADY} {
  add wave -noupdate -radix hex sim:/tb_top/bus/$sig
}
add wave -noupdate -divider {Read address}
foreach sig {ARID ARADDR ARLEN ARSIZE ARBURST ARVALID ARREADY} {
  add wave -noupdate -radix hex sim:/tb_top/bus/$sig
}
add wave -noupdate -divider {Read data}
foreach sig {RID RDATA RRESP RLAST RVALID RREADY} {
  add wave -noupdate -radix hex sim:/tb_top/bus/$sig
}
if {![batch_mode]} {update}
