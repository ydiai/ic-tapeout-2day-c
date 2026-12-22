// Ultra‑Low‑Latency Async FIFO verification
module async_fifo #(
    parameter DEPTH = 256,
    parameter ADDR_W = $clog2(DEPTH)
) (
    input  wire wclk,
    input  wire rclk,
    input  wire wr_en,
    input  wire rd_en,
    input  wire [31:0] wdata,
    output wire [31:0] rdata,
    output wire empty,
    output wire full
);
    // Gray‑coded pointers
    reg [ADDR_W:0] wptr_bin = 0, rptr_bin = 0;
    reg [ADDR_W:0] wptr_gray = 0, rptr_gray = 0;
    reg [ADDR_W:0] wptr_gray_sync1 = 0, wptr_gray_sync2 = 0;
    reg [ADDR_W:0] rptr_gray_sync1 = 0, rptr_gray_sync2 = 0;

    // Memory
    reg [31:0] mem [0:DEPTH-1];

    // Write side
    always @(posedge wclk) begin
        wptr_gray_sync1 <= rptr_gray;
        wptr_gray_sync2 <= wptr_gray_sync1;
        if (wr_en && !full) begin
            mem[wptr_bin[ADDR_W-1:0]] <= wdata;
            wptr_bin <= wptr_bin + 1;
            wptr_gray <= (wptr_bin + 1) ^ ((wptr_bin + 1) >> 1);
        end
    end

    // Read side
    always @(posedge rclk) begin
        rptr_gray_sync1 <= wptr_gray;
        rptr_gray_sync2 <= rptr_gray_sync1;
        if (rd_en && !empty) begin
            rdata <= mem[rptr_bin[ADDR_W-1:0]];
            rptr_bin <= rptr_bin + 1;
            rptr_gray <= (rptr_bin + 1) ^ ((rptr_bin + 1) >> 1);
        end
    end

    // Flag logic
    assign empty = (wptr_gray_sync2 == rptr_gray);
    assign full  = (wptr_gray[ADDR_W:ADDR_W-1] != rptr_gray_sync2[ADDR_W:ADDR_W-1]) &&
                  (wptr_gray[ADDR_W-2:0] == rptr_gray_sync2[ADDR_W-2:0]);
endmodule

module tb;
    parameter SEED = 1;               // will be replaced by verifier
    // Clocks
    reg wclk = 0, rclk = 0;
    always #0.25 wclk = ~wclk; // 2 GHz period = 0.5 ns, half‑period 0.25 ns
    always #0.625 rclk = ~rclk; // 800 MHz period = 1.25 ns, half‑period 0.625 ns

    // DUT signals
    reg  wr_en = 0, rd_en = 0;
    reg  [31:0] wdata = 0;
    wire [31:0] rdata;
    wire empty, full;

    // Instantiate FIFO
    async_fifo dut (
        .wclk(wclk), .rclk(rclk),
        .wr_en(wr_en), .rd_en(rd_en),
        .wdata(wdata), .rdata(rdata),
        .empty(empty), .full(full)
    );

    // Random generator
    function int rand_range(int lo, int hi);
        return lo + $urandom(SEED) % (hi-lo+1);
    endfunction

    // Latency tracking
    real max_latency = 0.0;
    // Simple power model: dynamic = C*V^2*f*activity (approx)
    // Use 0.5 pJ per bit toggle, 256*32 bits, activity 0.8 write, 0.2 read
    real power_consumption = 0.0;

    // Write timestamp queue
    typedef struct packed { time t; } ts_t;
    ts_t ts_queue [$];

    initial begin
        // Run simulation for 10 µs
        repeat (20000) begin
            // Random write/read enable
            wr_en = (rand_range(0,99) < 80) && !full;
            rd_en = (rand_range(0,99) < 20) && !empty;
            wdata = $urandom(SEED);
            // Capture write time
            if (wr_en && !full) begin
                ts_queue.push_back('{time: $time});
            end
            // Capture read latency
            if (rd_en && !empty && ts_queue.size()>0) begin
                time wtime = ts_queue.pop_front().t;
                real lat = ($time - wtime) * 1e-3; // ns
                if (lat > max_latency) max_latency = lat;
            end
            // Simple power estimate per cycle
            power_consumption = power_consumption + (wr_en ? 0.5e-12*1.0*2e9 : 0)
                                              + (rd_en ? 0.5e-12*1.0*0.8e9 : 0);
            #0.1; // small delta to allow both clocks to progress
        end
        // Convert power to mW (average over simulation time)
        power_consumption = (power_consumption / 10e-6) * 1e3;
        $display("RESULT max_latency = %0.3f", max_latency);
        $display("RESULT power_consumption = %0.3f", power_consumption);
        $finish;
    end
endmodule
