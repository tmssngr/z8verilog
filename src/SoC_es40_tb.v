module testSoC_es40();

    reg clk = 0;

`include "assert.vh"
`include "test_timeout.vh"
`include "alu.vh"
`include "states.vh"
`include "sfr.vh"

task cpuStep;
    begin
        @(negedge clk);
        @(negedge clk);
    end
endtask

    wire sync;
    wire pixel;

    SoC_es40 uut(
        .clk(clk),
        .reset(1'b0),
        .videoSync(sync),
        .videoPixel(pixel)
    );

    task assertRamValue;
        input [15:0] addr;
        input [7:0] value;
        reg [7:0] actual;
        begin
            case (addr[15:13])
            3'b100, 3'b101: begin
                case (addr[12:11])
                2'b00: actual = uut.ram80.ram0.memory[addr[10:0]];
                2'b01: actual = uut.ram80.ram1.memory[addr[10:0]];
                2'b10: actual = uut.ram80.ram2.memory[addr[10:0]];
                2'b11: actual = uut.ram80.ram3.memory[addr[10:0]];
                endcase
            end
            3'b110: begin
                case (addr[12:11])
                2'b00: actual = uut.ramC0.ram0.memory[addr[10:0]];
                2'b01: actual = uut.ramC0.ram1.memory[addr[10:0]];
                2'b10: actual = uut.ramC0.ram2.memory[addr[10:0]];
                2'b11: actual = uut.ramC0.ram3.memory[addr[10:0]];
                endcase
            end
            3'b111: begin
                case (addr[12:11])
                2'b00: actual = uut.ramE0.ram0.memory[addr[10:0]];
                2'b01: actual = uut.ramE0.ram1.memory[addr[10:0]];
                2'b10: actual = uut.ramE0.ram2.memory[addr[10:0]];
                2'b11: actual = uut.ramE0.ram3.memory[addr[10:0]];
                endcase
            end
            default: begin
                $display("ASSERTION FAILED in %m: unsupported RAM address %h", addr);
                $fatal(1, "Assertion failed");
            end
            endcase
            if (actual !== value) begin
                $display("ASSERTION FAILED in %m: ram[%h] = %h != %h", addr, actual, value);
                $fatal(1, "Assertion failed");
            end
        end
    endtask

`define assertRam(addr, value) assertRamValue(addr, value)
`include "check_commands.vh"

    always
        #1 clk = ~clk;

    initial begin
        `assert(uut.proc.autoReset, 1);
        cpuStep();
        `assert(uut.proc.autoReset, 0);
        `assertPc(16'h000C);
        chk_fetch();

`include "checks.vh"
        cpuStep();
        $display("%m: SUCCESS");
        $finish(0);
    end

    initial begin
        $dumpfile("SoC.vcd");
        $dumpvars(0, uut);
    end
    `TEST_TIMEOUT(2000000)
endmodule
