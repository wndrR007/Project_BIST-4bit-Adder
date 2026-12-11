`timescale 1ns/1ps
// Boolean board (Spartan-7 XC7S50CSGA324-1) top level for the BIST demo.
//
//   sw[3:0]  golden signature G3..G0 (set 1110 = sw[3], sw[2], sw[1] up, sw[0] down)
//   sw[4]    FLT: fault switch, inverts S1 of the adder
//   sw[6:5]  speed: 00 = 8 Hz, 01 = 32 Hz, 10 = 256 Hz, 11 = 4 kHz (127 ticks per test)
//   btn0     START
//   led[3:0] SIG0..SIG3      led[4] RUN      led[5] PASS      led[6] FAIL
//   led[7]   heartbeat (toggles on every tick)
//   led[15:8] LFSR Q1..Q8
//   RGB0     red = FAIL, green = PASS, blue = RUN

module bist_fpga_top #(
    parameter DIV0     = 12_500_000,   // sw[6:5] = 00  ->   8 Hz
    parameter DIV1     = 3_125_000,    //           01  ->  32 Hz
    parameter DIV2     = 390_625,      //           10  -> 256 Hz
    parameter DIV3     = 25_000,       //           11  ->   4 kHz
    parameter DEBOUNCE = 1_000_000     // 10 ms at 100 MHz
) (
    input  wire        clk,            // 100 MHz
    input  wire [6:0]  sw,
    input  wire        btn0,
    output wire [15:0] led,
    output wire [2:0]  RGB0
);
    // synchronise the asynchronous inputs
    reg [6:0] sw_s1  = 7'd0, sw_s2 = 7'd0;
    reg [1:0] btn_s  = 2'b00;
    always @(posedge clk) begin
        sw_s1 <= sw;
        sw_s2 <= sw_s1;
        btn_s <= {btn_s[0], btn0};
    end

    // debounce the START button and make a one-cycle pulse
    reg        btn_clean = 1'b0;
    reg        btn_prev  = 1'b0;
    reg [23:0] db_cnt    = 24'd0;
    always @(posedge clk) begin
        if (btn_s[1] == btn_clean)
            db_cnt <= 24'd0;
        else if (db_cnt >= DEBOUNCE - 1) begin
            btn_clean <= btn_s[1];
            db_cnt    <= 24'd0;
        end else
            db_cnt <= db_cnt + 24'd1;
        btn_prev <= btn_clean;
    end
    wire start = btn_clean & ~btn_prev;

    // tick generator (replaces the 555)
    wire [1:0]  speed = sw_s2[6:5];
    wire [23:0] limit = (speed == 2'd0) ? (DIV0 - 1) :
                        (speed == 2'd1) ? (DIV1 - 1) :
                        (speed == 2'd2) ? (DIV2 - 1) : (DIV3 - 1);
    reg [23:0] cnt  = 24'd0;
    reg        tick = 1'b0;
    reg        beat = 1'b0;
    always @(posedge clk) begin
        if (cnt >= limit) begin
            cnt  <= 24'd0;
            tick <= 1'b1;
        end else begin
            cnt  <= cnt + 24'd1;
            tick <= 1'b0;
        end
        if (tick) beat <= ~beat;
    end

    // BIST core
    wire [7:0] lfsr_w;
    wire [3:0] sig_w;
    wire       run_w, done_w, finish_w, pass_w, fail_w;
    bist_core core (
        .clk(clk), .tick(tick), .start(start),
        .flt(sw_s2[4]), .golden(sw_s2[3:0]),
        .lfsr(lfsr_w), .sig(sig_w),
        .run(run_w), .done(done_w), .finish(finish_w),
        .pass(pass_w), .fail(fail_w)
    );

    assign led[3:0]  = sig_w;
    assign led[4]    = run_w;
    assign led[5]    = pass_w;
    assign led[6]    = fail_w;
    assign led[7]    = beat;
    assign led[15:8] = lfsr_w;
    assign RGB0      = {run_w, pass_w, fail_w};
endmodule
