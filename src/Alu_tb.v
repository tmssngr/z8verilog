module testAlu();

`include "assert.vh"
`include "test_timeout.vh"
`include "alu.vh"
`include "flags.vh"
`define assertOut(value)     if (out      !== value) begin $display("ASSERTION FAILED in %m: out(%h) != value"  , out     ); $fatal(1, "Assertion failed"); end
`define assertFlags(value)   if (outFlags !== value) begin $display("ASSERTION FAILED in %m: flags(%b) != value", outFlags); $fatal(1, "Assertion failed"); end

    reg clk = 0;
    reg [4:0] mode;
    reg [7:0] a, b, flags;
    wire [7:0] out, outFlags;

    Alu uut(
        .mode(mode),
        .a(a),
        .b(b),
        .flags(flags),
        .out(out),
        .outFlags(outFlags)
    );

    always
        #1 clk = ~clk;

    task checkAlu;
        input [4:0] testMode;
        input [7:0] testA;
        input [7:0] testB;
        input [7:0] testFlags;
        input [7:0] expectedOut;
        input [7:0] expectedFlags;
        begin
            mode = testMode;
            a = testA;
            b = testB;
            flags = testFlags;
            @(negedge clk);
            `assertOut(expectedOut);
            `assertFlags(expectedFlags);
        end
    endtask

    initial begin
        flags <= 0;
        mode <= ALU2_ADD;
        a <= 'h15;
        b <= 'h27;
        @(negedge clk);
        `assertOut('h3c);
        `assertFlags(8'b0000_0000);

        mode <= ALU1_DA;
        a <= out;
        flags <= outFlags;
        @(negedge clk);
        `assertOut('h42);
        `assertFlags(8'b0000_0000);
        mode <= ALU1_DA_H;
        a <= out;
        flags <= outFlags;
        @(negedge clk);
        `assertOut('h42);
        `assertFlags(8'b0000_0000);

        mode <= ALU2_SUB;
        a <= 'h15;
        b <= 'h27;
        @(negedge clk);
        `assertOut('hEE);
        // c_sv dh__
        `assertFlags(8'b1011_1100);

        mode <= ALU1_DA;
        a <= out;
        flags <= outFlags;
        @(negedge clk);
        `assertOut('hE8);
        `assertFlags(8'b1011_1100);
        mode <= ALU1_DA_H;
        a <= out;
        flags <= outFlags;
        @(negedge clk);
        `assertOut('h88);
        `assertFlags(8'b1011_1100);

        // Directed edge cases for operations not covered above.
        checkAlu(ALU2_ADC, 8'h7F, 8'h00, FLAG_C,
                 8'h80, FLAG_S | FLAG_V | FLAG_H);
        checkAlu(ALU2_ADD, 8'hFF, 8'h01, FLAG_NONE,
                 8'h00, FLAG_C | FLAG_Z | FLAG_H);
        checkAlu(ALU2_SBC, 8'h10, 8'h01, FLAG_C,
                 8'h0E, FLAG_D | FLAG_H);
        checkAlu(ALU2_AND, 8'hF0, 8'h3C, FLAG_NONE,
                 8'h30, FLAG_NONE);
        checkAlu(ALU2_OR, 8'h80, 8'h01, FLAG_NONE,
                 8'h81, FLAG_S);
        checkAlu(ALU2_XOR, 8'hA5, 8'hA5, FLAG_NONE,
                 8'h00, FLAG_Z);
        checkAlu(ALU2_CP, 8'h09, 8'h09, FLAG_D,
                 8'h00, FLAG_Z | FLAG_D);

        checkAlu(ALU1_INC, 8'h7F, 8'h00, FLAG_NONE,
                 8'h80, FLAG_S | FLAG_V);
        checkAlu(ALU1_DEC, 8'h00, 8'h00, FLAG_NONE,
                 8'hFF, FLAG_S);
        checkAlu(ALU1_RLC, 8'h01, 8'h00, FLAG_C,
                 8'h03, FLAG_NONE);
        checkAlu(ALU1_RL, 8'h01, 8'h00, FLAG_NONE,
                 8'h02, FLAG_NONE);
        checkAlu(ALU1_RRC, 8'h01, 8'h00, FLAG_C,
                 8'h80, FLAG_C | FLAG_S);
        checkAlu(ALU1_RR, 8'h80, 8'h00, FLAG_C,
                 8'h40, FLAG_NONE);
        checkAlu(ALU1_SRA, 8'h81, 8'h00, FLAG_NONE,
                 8'hC0, FLAG_C | FLAG_S);
        checkAlu(ALU1_SWAP, 8'hAB, 8'h00, FLAG_NONE,
                 8'hBA, FLAG_S);
        checkAlu(ALU1_COM, 8'h00, 8'h00, FLAG_NONE,
                 8'hFF, FLAG_S);
        checkAlu(ALU1_CLR, 8'hFF, 8'h00,
                 FLAG_C | FLAG_Z | FLAG_S | FLAG_V | FLAG_D | FLAG_H,
                 8'h00, FLAG_C | FLAG_Z | FLAG_S | FLAG_V | FLAG_D | FLAG_H);
        checkAlu(ALU1_LD, 8'hA5, 8'h00, FLAG_C | FLAG_Z,
                 8'hA5, FLAG_C | FLAG_Z);

        $display("%m: SUCCESS");
        $finish(0);
    end

    initial begin
        $dumpfile("Alu.vcd");
        $dumpvars(0, uut);
    end
    `TEST_TIMEOUT(10000)
endmodule
