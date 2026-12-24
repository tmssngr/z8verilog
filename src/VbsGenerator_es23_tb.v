`include "assert.vh"
`include "test_timeout.vh"

module testVbsGenerator_es23();
    reg  clk = 0;
    wire sync;
    wire pixel;
    reg [10:0] addr = 0;
    reg [7:0] dataIn = 0;
    reg strobe = 0;
    reg write = 0;
    wire [7:0] dataOut;

    VbsGenerator_es23 uut(
        .clk(clk),
        .clkEnable(1'b1),
        .sync(sync),
        .pixel(pixel),
        .addr(addr),
        .dataIn(dataIn),
        .strobe(strobe),
        .write(write),
        .dataOut(dataOut)
    );

    integer i, j, k;
    integer pixelBit;
    reg pixelDone = 0;
    reg [7:0] expectedPixel;

    always
        #1 clk = ~clk;

    task writeVideoByte;
        input [10:0] address;
        input [7:0] value;
        begin
            @(negedge clk);
            addr = address;
            dataIn = value;
            write = 1;
            strobe = 1;
            @(negedge clk);
            strobe = 0;
            write = 0;
        end
    endtask

    initial begin
        writeVideoByte(11'h000, 8'hA5);
        while (!(uut.loadShiftReg && uut.videoAddr == 0)) begin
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

            for (i = 0; i < 14; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 0);
            end

            // no 2nd sync toggle

            for (i = 0; i < 241; i = i + 1) begin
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
                for (i = 0; i < 14; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 1);
                end

                for (i = 0; i < 241; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 0);
                end
            end

            // 4th line ---------------------------------------
            //   ___________
            // _/
            @(negedge clk);
            `assert(sync, 0);

            for (i = 0; i < 14; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 1);
            end

            // no 2nd sync toggle

            for (i = 0; i < 241; i = i + 1) begin
                @(negedge clk);
                `assert(sync, 1);
            end

            // 5th line ---------------------------------------
            // _    ________
            //  \__/
            for (j = 0; j < 309; j = j + 1) begin
                @(negedge clk);
                `assert(sync, 1);

                for (i = 0; i < 14; i = i + 1) begin
                    @(negedge clk);
                    `assert(sync, 0);
                end

                // no 2nd sync toggle

                for (i = 0; i < 241; i = i + 1) begin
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
