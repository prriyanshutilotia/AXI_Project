package axi_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  typedef enum bit {AXI_WRITE, AXI_READ} direction_e;
  typedef enum bit [1:0] {FIXED=0, INCR=1, WRAP=2} burst_e;

  function automatic int beat_addr(int start, int size, int beats, int burst, int n);
    int step, span, base;
    step = 1 << size;
    span = step * beats;
    base = (start / span) * span;
    case (burst)
      0: return start;
      1: return n == 0 ? start : (start / step) * step + n * step;
      2: return base + ((start - base + n * step) % span);
      default: return start;
    endcase
  endfunction

  function automatic bit [3:0] legal_strobe(int addr, int size);
    bit [3:0] mask;
    int base, limit_;
    base = (addr / 4) * 4;
    limit_ = (addr / (1 << size) + 1) * (1 << size);
    for (int i=0; i<4; i++)
      mask[i] = base+i >= addr && base+i < limit_;
    return mask;
  endfunction

  `include "axi_seq_item.sv"
  `include "axi_sequencer.sv"
  `include "axi_driver.sv"
  `include "axi_monitor.sv"
  `include "axi_coverage.sv"
  `include "axi_scoreboard.sv"
  `include "axi_agent.sv"
  `include "axi_env.sv"
  `include "axi_sequences.sv"
  `include "axi_test.sv"
endpackage
