`include "assert.vh"
`include "test_timeout.vh"

module testVbsGenerator_es40();
    reg  clk = 0;
    wire sync;
    wire pixel;
    reg [12:0] cAddr = 0;
    reg [7:0] cDataIn = 0;
    reg cStrobe = 0;
    reg cWrite = 0;
    wire [7:0] cDataOut;

    VbsGenerator_es40 uut(
        .clk(clk),
        .sync(sync),
        .pixel(pixel),
        .cAddr(cAddr),
        .cDataIn(cDataIn),
        .cStrobe(cStrobe),
        .cWrite(cWrite),
        .cDataOut(cDataOut)
    );

    parameter SYNC_LENGTH = 29;
    parameter AFTER_SYNC_LENGTH = 512 - 1 - SYNC_LENGTH;

    integer i, j, k;
    integer pixelBit;
    reg pixelDone = 0;
    reg [7:0] expectedPixel;

    always
        #1 clk = ~clk;

    task writeVideoByte;
        input [12:0] address;
        input [7:0] value;
        begin
            @(negedge clk);
            cAddr = address;
            cDataIn = value;
            cWrite = 1;
            cStrobe = 1;
            @(negedge clk);
            cStrobe = 0;
            cWrite = 0;
        end
    endtask

    initial begin
        writeVideoByte(13'h0000, 8'hA5);
        while (!(uut.loadShiftReg && uut.vAddr == 0)) begin
            @(negedge clk);
        end
        expectedPixel = ~8'hA5;
        for (pixelBit = 7; pixelBit >= 0; pixelBit = pixelBit - 1) begin
            @(negedge clk);
            `assert(pixel, expectedPixel[pixelBit]);
        end
        pixelDone = 1;
    end

    initial begin
        for (k = 0; k < 3; k = k + 1) begin
            // 1st line ---------------------------------------
            // _
            //  \___________
            @(negedge clk);
            `assert(sync, 1);

            for (i = 0; i < SYNC_LENGTH; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 0);
            end

            // no 2nd sync toggle

            for (i = 0; i < AFTER_SYNC_LENGTH; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 0);
            end

            // 2nd, 3rd line ----------------------------------
            //   __
            // _/  \________
            for (j = 0; j < 2; j= j + 1) begin
                @(negedge clk);
                `assert(sync, 0);

                // hsync
                for (i = 0; i < SYNC_LENGTH; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 1);
                end

                for (i = 0; i < AFTER_SYNC_LENGTH; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 0);
                end
            end

            // 4th line ---------------------------------------
            //   ___________
            // _/
            @(negedge clk);
            `assert(sync, 0);

            for (i = 0; i < SYNC_LENGTH; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 1);
            end

            // no 2nd sync toggle

            for (i = 0; i < AFTER_SYNC_LENGTH; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 1);
            end

            // 5th line ---------------------------------------
            // _    ________
            //  \__/
            for (j = 0; j < 309; j = j + 1) begin
                @(negedge clk);
                `assert(sync, 1);

                for (i = 0; i < SYNC_LENGTH; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 0);
                end

                // no 2nd sync toggle

                for (i = 0; i < AFTER_SYNC_LENGTH; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 1);
                end
            end
        end

        while (!pixelDone) begin
            @(negedge clk);
        end
        $display("%m: SUCCESS");
        $finish(0);
    end

    initial begin
        $dumpfile("VbsGenerator.vcd");
        $dumpvars(0, uut);
    end
    `TEST_TIMEOUT(1000000)
endmodule
