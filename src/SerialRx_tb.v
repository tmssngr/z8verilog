`include "assert.vh"
`include "test_timeout.vh"

module testSerialRx();
  reg clk = 0;
  reg serialIn = 1;

  localparam BIT_DELAY = 3;

  wire [7:0] data;
  wire       dataReady;
  SerialRx #(
    .counterBits(2),
    .delay(BIT_DELAY)
  ) uut(
    .clk(clk),
    .serialIn(serialIn),
    .data(data),
    .dataReady(dataReady)
  );

  task sendBit;
    input value;
    begin
      serialIn = value;
      repeat (BIT_DELAY) begin
        @(negedge clk);
      end
    end
  endtask

  task sendFrame;
    input [7:0] value;
    input stopBit;
    integer bitIndex;
    begin
      sendBit(1'b0);
      for (bitIndex = 0; bitIndex < 8; bitIndex = bitIndex + 1) begin
        sendBit(value[bitIndex]);
      end
      serialIn = stopBit;
      wait (uut.state == 0);
      serialIn = 1'b1;
      @(negedge clk);
    end
  endtask

  task idleLine;
    begin
      serialIn = 1'b1;
      repeat (BIT_DELAY) begin
        @(negedge clk);
      end
    end
  endtask

  always
    #1  clk = ~clk;

  initial begin
    @(negedge clk);
    `assert(dataReady, 0);

    sendFrame(8'h65, 1'b1);
    `assert(data, 8'b0110_0101);
    `assert(dataReady, 1);

    idleLine();

    // A low stop bit is a framing error and must not assert dataReady.
    sendFrame(8'hA5, 1'b0);
    `assert(dataReady, 0);

    // Return to idle high, then verify a valid frame is recovered.
    idleLine();
    `assert(dataReady, 0);
    sendFrame(8'h3C, 1'b1);
    `assert(data, 8'h3C);
    `assert(dataReady, 1);

    sendBit(1'b0); // the next start bit clears dataReady
    `assert(dataReady, 0);

    $display("%m: SUCCESS");
    $finish(0);
  end

  initial begin
    $dumpfile("SerialRx.vcd");
    $dumpvars(0, testSerialRx);
  end
    `TEST_TIMEOUT(10000)
endmodule
