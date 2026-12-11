`timescale 1ns/1ps
// BIST core, single clock domain, clock-enable style (no gated clocks).
// Same behaviour as the breadboard circuit: one "tick" = one falling edge of the 555 clock.
//
//   lfsr[0] = Q1 ... lfsr[7] = Q8       (7-stage LFSR with XNOR feedback, Q8 is a delayed copy of Q7)
//   adder inputs: A = Q1..Q4, B = Q5..Q8, carry-in 0   (the circuit under test)
//   S1 is inverted when flt = 1 (fault injection)
//   parity of S1..S4 and C4 is XORed with SIG0 and SIG3 and shifted into the 4-bit signature register
//   the test stops by itself after 127 patterns

module bist_core (
    input  wire       clk,
    input  wire       tick,       // one-cycle enable: one BIST clock per tick
    input  wire       start,      // one-cycle pulse: clear everything and begin a test
    input  wire       flt,        // fault switch
    input  wire [3:0] golden,     // golden signature, golden[0] = G0 ... golden[3] = G3
    output wire [7:0] lfsr,       // Q8..Q1
    output wire [3:0] sig,        // SIG3..SIG0
    output wire       run,
    output wire       done,
    output wire       finish,     // test is over: done and not run
    output wire       pass,
    output wire       fail
);
    reg [7:0] lfsr_r = 8'h00;
    reg [3:0] sig_r  = 4'h0;
    reg       run_r  = 1'b0;
    reg       done_r = 1'b0;

    // circuit under test: 4-bit adder
    wire [3:0] a   = lfsr_r[3:0];
    wire [3:0] b   = lfsr_r[7:4];
    wire [4:0] sum = {1'b0, a} + {1'b0, b};     // sum[3:0] = S4..S1, sum[4] = C4

    // response compaction and signature feedback
    wire s1f    = sum[0] ^ flt;
    wire parity = s1f ^ sum[1] ^ sum[2] ^ sum[3] ^ sum[4];
    wire din    = parity ^ sig_r[0] ^ sig_r[3];

    // pattern generator feedback: XNOR of Q1 and Q7
    wire fb = ~(lfsr_r[0] ^ lfsr_r[6]);

    // end-of-test decode: Q1..Q5 = 0, Q6 = 1, Q7 = 1  (state 0000011)
    wire end_state = (lfsr_r[6:0] == 7'b1100000);

    always @(posedge clk) begin
        if (start) begin
            lfsr_r <= 8'h00;
            sig_r  <= 4'h0;
            run_r  <= 1'b1;
            done_r <= 1'b0;
        end else if (tick) begin
            if (run_r) begin
                lfsr_r <= {lfsr_r[6:0], fb};
                sig_r  <= {sig_r[2:0], din};
            end
            if (end_state) done_r <= 1'b1;
            if (done_r)    run_r  <= 1'b0;
        end
    end

    assign lfsr   = lfsr_r;
    assign sig    = sig_r;
    assign run    = run_r;
    assign done   = done_r;
    assign finish = done_r & ~run_r;
    assign pass   = finish & (sig_r == golden);
    assign fail   = finish & (sig_r != golden);
endmodule
