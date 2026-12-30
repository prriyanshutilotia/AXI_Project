# Run from Questa's Transcript with: do run.do
onerror {abort}
transcript on
catch {quit -sim}
set project_root [pwd]
if {![file exists [file join $project_root axi4_slave.sv]]} {
    set project_root [file dirname [file normalize [info script]]]
}
cd $project_root
if {[info exists env(UVM_HOME)]} {
    set uvm_src [file join $env(UVM_HOME) src]
} else {
    set questa_root [file dirname [file dirname [info nameofexecutable]]]
    set uvm_src [file join $questa_root verilog_src uvm-1.2 src]
}
if {![file exists [file join $uvm_src uvm_pkg.sv]]} {
    error "UVM source not found. Set UVM_HOME to the UVM 1.2 directory containing src."
}
if {![file exists work]} {vlib work}
vmap work work
vlog -sv +define+UVM_NO_DPI "+incdir+$uvm_src" [file join $uvm_src uvm_pkg.sv]
vlog -sv +cover=bcesft axi4_slave.sv
vlog -sv +define+UVM_NO_DPI "+incdir+$uvm_src" +incdir+. top.svh
if {[batch_mode]} {
    set sim_options [list -wlf "axi_batch_[pid].wlf" -wlfdeleteonquit]
} else {
    set sim_options [list -wlf axi_gui.wlf]
}
if {![info exists axi_case]} {set axi_case ALL}
if {![info exists axi_count]} {set axi_count 200}
eval vsim -onfinish stop -coverage -voptargs=+acc $sim_options work.tb_top +AXI_CASE=$axi_case +AXI_COUNT=$axi_count
do wave.do
run -all
if {![batch_mode]} {wave zoom full}
coverage save axi4_coverage.ucdb
coverage report -cvg -details -output coverage.txt


