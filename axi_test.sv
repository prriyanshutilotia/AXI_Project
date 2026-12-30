class axi_test extends uvm_test;
  `uvm_component_utils(axi_test)
  axi_env env;
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env=axi_env::type_id::create("env",this);
  endfunction
  task run_phase(uvm_phase phase);
    axi_init_sequence init_seq;
    axi_smoke_sequence smoke;
    axi_random_sequence random_seq;
    axi_wrap_sequence wrap_seq;
    string test_case;
    int unsigned count;
    phase.raise_objection(this);
    test_case="ALL";
    count=200;
    void'($value$plusargs("AXI_CASE=%s",test_case));
    void'($value$plusargs("AXI_COUNT=%d",count));
    init_seq=axi_init_sequence::type_id::create("init_seq");
    init_seq.start(env.agent.seqr);
    case(test_case)
      "ALL", "SMOKE", "RANDOM", "WRAP": ;
      default: `uvm_fatal("CASE",$sformatf("Unknown AXI_CASE=%s",test_case))
    endcase
    if (test_case=="ALL" || test_case=="SMOKE") begin
      smoke=axi_smoke_sequence::type_id::create("smoke");
      smoke.start(env.agent.seqr);
    end
    if (test_case=="ALL" || test_case=="RANDOM") begin
      random_seq=axi_random_sequence::type_id::create("random_seq");
      random_seq.count=count;
      random_seq.start(env.agent.seqr);
    end
    if (test_case=="WRAP") begin
      wrap_seq=axi_wrap_sequence::type_id::create("wrap_seq");
      wrap_seq.start(env.agent.seqr);
    end
    phase.drop_objection(this);
  endtask
  function void report_phase(uvm_phase phase);
    uvm_report_server server;
    server=uvm_report_server::get_server();
    if (server.get_severity_count(UVM_ERROR)==0 &&
        server.get_severity_count(UVM_FATAL)==0 && env.sb.errors==0)
      `uvm_info("RESULT","AXI TEST PASS",UVM_NONE)
    else
      `uvm_error("RESULT","AXI TEST FAIL")
  endfunction
endclass
