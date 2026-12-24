`include "assert.vh"
`include "test_timeout.vh"

module testPs2Rx();
    reg clk = 0;
    reg reset = 0;
    reg ps2Clk = 1;
    reg ps2Data = 1;

    localparam BIT_DELAY = 3;

    wire [7:0] data;
    wire       dataReady;
    wire       error;
    Ps2Rx #(
        .counterBits(2),
        .minClk(2),
        .maxClk(4),
        .readAt(1)
    ) uut(
        .clk(clk),
        .clkEnable(1'b1),
        .ps2Clk(ps2Clk),
        .ps2Data(ps2Data),
        .reset(reset),
        .data(data),
        .dataReady(dataReady),
        .error(error)
    );

    always
        #1  clk = ~clk;

    task clkPulse;
        begin
            @(negedge clk);
            ps2Clk = 0;
            repeat (BIT_DELAY) @(negedge clk);
            ps2Clk = 1;
            repeat (BIT_DELAY - 1) @(negedge clk);
        end
    endtask

    task sendFrame;
        input [7:0] value;
        input parityBit;
        input stopBit;
        integer bitIndex;
        begin
            ps2Data = 0;
            clkPulse();
            for (bitIndex = 0; bitIndex < 8; bitIndex = bitIndex + 1) begin
                ps2Data = value[bitIndex];
                clkPulse();
            end
            ps2Data = parityBit;
            clkPulse();
            ps2Data = stopBit;
            clkPulse();
            repeat (BIT_DELAY) @(negedge clk);
        end
    endtask

    initial begin
        @(negedge clk);
        `assert(dataReady, 0);
        @(negedge clk);

        sendFrame(8'h65, 1'b1, 1'b1);
        `assert(data, 8'h65);
        `assert(dataReady, 1);
        `assert(error, 0);

        ps2Data = 0;
        ps2Clk = 0;
        @(negedge clk);
        `assert(dataReady, 0);

        ps2Clk = 1;
        reset = 1;
        @(negedge clk);
        reset = 0;
        @(negedge clk);
        `assert(dataReady, 0);
        `assert(error, 0);

        // Odd parity is required; this frame has the wrong parity bit.
        sendFrame(8'h65, 1'b0, 1'b1);
        `assert(dataReady, 0);
        `assert(error, 1);

        // A low stop bit is also a framing error.
        sendFrame(8'h65, 1'b1, 1'b0);
        `assert(dataReady, 0);
        `assert(error, 1);

        // A following valid frame must recover and be accepted.
        sendFrame(8'h3C, 1'b1, 1'b1);
        `assert(data, 8'h3C);
        `assert(dataReady, 1);
        `assert(error, 0);

        $display("%m: SUCCESS");
        $finish(0);
    end

    initial begin
        $dumpfile("Ps2Rx.vcd");
        $dumpvars(0, testPs2Rx);
    end
    `TEST_TIMEOUT(10000)
endmodule
