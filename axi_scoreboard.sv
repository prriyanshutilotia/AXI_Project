class axi_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axi_scoreboard)

  uvm_analysis_imp #(axi_event, axi_scoreboard) imp;
  byte unsigned memory[4096];
  int unsigned writes, reads, responses, errors;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    imp = new("imp", this);
    foreach (memory[i]) memory[i] = 0;
  endfunction

  // Update the byte reference model on accepted writes and check reads.
  function void write(axi_event e);
    int base;
    logic [31:0] expected;

    base = (e.addr / 4) * 4;
    case (e.kind)
      WRITE_BEAT: begin
        if (e.last !== (e.index == e.beats - 1)) begin
          errors++;
          `uvm_error("WLAST", "Incorrect WLAST")
        end
        if ((e.strb & ~legal_strobe(e.addr, e.size)) != 0) begin
          errors++;
          `uvm_error("WSTRB", "Strobe outside transfer lanes")
        end
        if (base < 0 || base + 3 >= 4096) begin
          errors++;
          `uvm_error("ADDR", "Write outside memory")
        end else begin
          for (int j = 0; j < 4; j++) begin
            if (e.strb[j])
              memory[base + j] = e.data[j*8 +: 8];
          end
        end
        writes++;
      end
      READ_BEAT: begin
        if (base < 0 || base + 3 >= 4096) begin
          errors++;
          `uvm_error("ADDR", "Read outside memory")
        end else begin
          for (int j = 0; j < 4; j++)
            expected[j*8 +: 8] = memory[base + j];
          if (e.data !== expected) begin
            errors++;
            `uvm_error("DATA", $sformatf("addr=%h got=%h expected=%h", e.addr, e.data, expected))
          end
        end
        if (e.last !== (e.index == e.beats - 1) || e.resp !== 0 || e.id !== e.expected_id) begin
          errors++;
          `uvm_error("R", "Incorrect RLAST, RRESP or RID")
        end
        reads++;
      end
      WRITE_RESP: begin
        if (e.resp !== 0 || e.id !== e.expected_id) begin
          errors++;
          `uvm_error("B", "Incorrect BRESP or BID")
        end
        responses++;
      end
      default: ;
    endcase
  endfunction
  function void report_phase(uvm_phase phase);
    `uvm_info("SCOREBOARD",
      $sformatf("Write beats=%0d Read beats=%0d Responses=%0d Errors=%0d",
                writes, reads, responses, errors), UVM_LOW)
  endfunction
endclass
