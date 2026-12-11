`timescale 1ns/1ps
// Self-checking testbench for bist_fpga_top (small divider values so it simulates quickly).

module tb_bist_fpga;
    reg        clk  = 1'b0;
    reg [6:0]  sw   = 7'b1101110;   // speed 11, FLT 0, golden 1110
    reg        btn0 = 1'b0;
    wire [15:0] led;
    wire [2:0]  RGB0;

    integer errors = 0;
    integer ticks  = 0;

    bist_fpga_top #(.DIV0(8), .DIV1(8), .DIV2(8), .DIV3(8), .DEBOUNCE(16)) dut (
        .clk(clk), .sw(sw), .btn0(btn0), .led(led), .RGB0(RGB0)
    );

    always #5 clk = ~clk;   // 100 MHz

    // count the BIST clocks that actually move the registers
    always @(posedge clk) begin
        if (dut.tick && dut.run_w && !dut.start)
            ticks = ticks + 1;
    end

    task run_test;
        input [3:0] exp_sig;
        input       exp_pass;
        begin
            ticks = 0;
            repeat (6) @(posedge clk);
            btn0 = 1'b1;
            repeat (60) @(posedge clk);
            btn0 = 1'b0;
            wait (dut.run_w === 1'b1);
            wait (dut.finish_w === 1'b1);
            repeat (10) @(posedge clk);
            $display("  SIG3..SIG0 = %b (expected %b), PASS = %b, FAIL = %b, RGB (B G R) = %b, ticks = %0d",
                     led[3:0], exp_sig, led[5], led[6], RGB0, ticks);
            if (led[3:0] !== exp_sig) begin
                $display("  ERROR: wrong signature");
                errors = errors + 1;
            end
            if (led[5] !== exp_pass || led[6] !== ~exp_pass) begin
                $display("  ERROR: wrong PASS/FAIL");
                errors = errors + 1;
            end
            if (ticks != 127) begin
                $display("  ERROR: run was not 127 ticks");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        #200;
        $display("Test 1: good adder, golden 1110 (expect PASS, signature 1110)");
        run_test(4'b1110, 1'b1);

        $display("Test 2: FLT on (expect FAIL, signature 1101)");
        sw[4] = 1'b1;
        run_test(4'b1101, 1'b0);
        sw[4] = 1'b0;

        $display("Test 3: wrong golden 1111 (expect FAIL, signature 1110)");
        sw[3:0] = 4'b1111;
        run_test(4'b1110, 1'b0);
        sw[3:0] = 4'b1110;

        $display("Test 4: good adder again (expect PASS)");
        run_test(4'b1110, 1'b1);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED: %0d error(s)", errors);
        $finish;
    end

    initial begin
        #5000000;
        $display("TIMEOUT: simulation did not finish");
        $finish;
    end
endmodule
