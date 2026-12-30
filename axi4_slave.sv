module axi4_slave #(
    parameter ADDR_WIDTH = 16,
    parameter DATA_WIDTH = 32,
    parameter ID_WIDTH   = 4,
    parameter MEM_BYTES  = 4096
) (
    input  ACLK,
    input  ARESETn,

    // Write address channel
    input  [ID_WIDTH-1:0]   AWID,
    input  [ADDR_WIDTH-1:0] AWADDR,
    input  [7:0]            AWLEN,
    input  [2:0]            AWSIZE,
    input  [1:0]            AWBURST,
    input                   AWVALID,
    output                  AWREADY,

    // Write data and response channels
    input  [DATA_WIDTH-1:0]   WDATA,
    input  [DATA_WIDTH/8-1:0] WSTRB,
    input                     WLAST,
    input                     WVALID,
    output                    WREADY,
    output logic [ID_WIDTH-1:0] BID,
    output logic [1:0]          BRESP,
    output logic                BVALID,
    input                     BREADY,

    // Read address channel
    input  [ID_WIDTH-1:0]   ARID,
    input  [ADDR_WIDTH-1:0] ARADDR,
    input  [7:0]            ARLEN,
    input  [2:0]            ARSIZE,
    input  [1:0]            ARBURST,
    input                   ARVALID,
    output                  ARREADY,

    // Read data channel
    output logic [ID_WIDTH-1:0] RID,
    output logic [DATA_WIDTH-1:0] RDATA,
    output logic [1:0]          RRESP,
    output logic                RLAST,
    output logic                RVALID,
    input                     RREADY
);
    localparam LANES = DATA_WIDTH / 8;

    logic [7:0] mem [0:MEM_BYTES-1];

    // Each channel supports one outstanding burst.
    logic write_active, read_active;
    logic [ADDR_WIDTH-1:0] write_addr, read_addr;
    logic [ADDR_WIDTH-1:0] write_start, read_start;
    logic [7:0] write_left, read_left;
    logic [7:0] write_len, read_len;
    logic [2:0] write_size, read_size;
    logic [1:0] write_burst, read_burst;
    logic [ID_WIDTH-1:0] write_id, read_id;
    logic write_error, read_error;

    assign AWREADY = !write_active && !BVALID;
    assign WREADY  = write_active;
    assign ARREADY = !read_active && !RVALID;

    // WRAP rolls over at the end of the aligned burst span.
    function [ADDR_WIDTH-1:0] next_addr;
        input [ADDR_WIDTH-1:0] addr, start;
        input [2:0] size;
        input [7:0] len;
        input [1:0] burst;
        logic [ADDR_WIDTH:0] step, span, boundary, candidate;
        begin
            step      = 1 << size;
            span      = step * ({1'b0, len} + 1);
            boundary  = (start / span) * span;
            candidate = ((addr / step) * step) + step;

            case (burst)
                2'b00: next_addr = addr;
                2'b10: next_addr = (candidate >= boundary + span)
                                   ? boundary : candidate;
                default: next_addr = candidate;
            endcase
        end
    endfunction

    // Reject unsupported transfers and bursts crossing a 4 KiB boundary.
    function bad_request;
        input [ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        integer bytes_per, span, last_byte;
        begin
            bytes_per = 1 << size;
            span      = bytes_per * (len + 1);
            last_byte = (addr / bytes_per) * bytes_per + bytes_per - 1;

            if (burst == 1)
                last_byte = (addr / bytes_per) * bytes_per + span - 1;
            if (burst == 2)
                last_byte = (addr / span) * span + span - 1;

            bad_request = size > $clog2(LANES) || burst == 3 ||
                          (burst == 0 && len > 15) ||
                          (burst == 2 &&
                           (!(len == 1 || len == 3 || len == 7 || len == 15) ||
                            addr % bytes_per != 0)) ||
                          addr / 4096 != last_byte / 4096 ||
                          last_byte >= MEM_BYTES;
        end
    endfunction

    integer word_base, read_lane, write_lane;
    logic [DATA_WIDTH-1:0] read_word;

    // Read the entire bus word. The transfer address selects the active lanes.
    always_comb begin
        read_word = 0;
        word_base = (read_addr / LANES) * LANES;
        for (read_lane = 0; read_lane < LANES; read_lane = read_lane + 1) begin
            if (word_base + read_lane < MEM_BYTES)
                read_word[read_lane*8 +: 8] = mem[word_base + read_lane];
        end
    end

    always_ff @(posedge ACLK) begin
        if (!ARESETn) begin
            write_active <= 0;
            read_active  <= 0;
            BVALID <= 0;
            RVALID <= 0;
            RLAST  <= 0;
            BRESP  <= 0;
            RRESP  <= 0;
            BID    <= 0;
            RID    <= 0;
            RDATA  <= 0;
            write_addr <= 0;
            read_addr  <= 0;
            write_start <= 0;
            read_start  <= 0;
            write_left <= 0;
            read_left  <= 0;
            write_len <= 0;
            read_len  <= 0;
            write_size <= 0;
            read_size  <= 0;
            write_burst <= 0;
            read_burst  <= 0;
            write_id <= 0;
            read_id  <= 0;
            write_error <= 0;
            read_error  <= 0;
        end else begin
            // Capture the write address before accepting write data.
            if (BVALID && BREADY)
                BVALID <= 0;

            if (AWVALID && AWREADY) begin
                write_active <= 1;
                write_addr   <= AWADDR;
                write_start  <= AWADDR;
                write_left   <= AWLEN;
                write_len    <= AWLEN;
                write_size   <= AWSIZE;
                write_burst  <= AWBURST;
                write_id     <= AWID;
                write_error  <= bad_request(AWADDR, AWLEN, AWSIZE, AWBURST);
            end

            if (WVALID && WREADY) begin
                // Only write bytes enabled by WSTRB within the transfer.
                if (!write_error) begin
                    for (write_lane = 0; write_lane < LANES; write_lane = write_lane + 1) begin
                        if (WSTRB[write_lane] &&
                            (write_addr / LANES)*LANES + write_lane >= write_addr &&
                            (write_addr / LANES)*LANES + write_lane <
                                (write_addr / (1 << write_size))*(1 << write_size) + (1 << write_size) &&
                            (write_addr / LANES)*LANES + write_lane < MEM_BYTES)
                            mem[(write_addr / LANES)*LANES + write_lane] <= WDATA[write_lane*8 +: 8];
                    end
                end

                if (WLAST || write_left == 0) begin
                    write_active <= 0;
                    BVALID <= 1;
                    BID    <= write_id;
                    BRESP  <= (write_error || (WLAST != (write_left == 0))) ? 2'b10 : 2'b00;
                end else begin
                    write_left <= write_left - 1;
                    write_addr <= next_addr(write_addr, write_start, write_size, write_len, write_burst);
                end
            end

            // Capture the read address independently of the write channel.
            if (ARVALID && ARREADY) begin
                read_active <= 1;
                read_addr   <= ARADDR;
                read_start  <= ARADDR;
                read_left   <= ARLEN;
                read_len    <= ARLEN;
                read_size   <= ARSIZE;
                read_burst  <= ARBURST;
                read_id     <= ARID;
                read_error  <= bad_request(ARADDR, ARLEN, ARSIZE, ARBURST);
            end

            if (RVALID && RREADY) begin
                RVALID <= 0;
                if (RLAST) begin
                    read_active <= 0;
                end else begin
                    read_left <= read_left - 1;
                    read_addr <= next_addr(read_addr, read_start, read_size, read_len, read_burst);
                end
            end

            // Hold the response stable until the master accepts it.
            if (read_active && !RVALID) begin
                RVALID <= 1;
                RID    <= read_id;
                RDATA  <= read_error ? 0 : read_word;
                RRESP  <= read_error ? 2'b10 : 2'b00;
                RLAST  <= read_left == 0;
            end
        end
    end
endmodule

