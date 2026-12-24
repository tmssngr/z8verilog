    begin : jtc4k_es23_checks
        integer bit_index;
        reg [7:0] expected_pixel_byte;

        // Check the first initialized VBS byte; later entries may still be X.
        expected_pixel_byte = 8'hFF;
        while (!(uut.vbs.loadShiftReg &&
                  uut.vbs.videoAddr == 11'h000 &&
                  uut.vbs.memory[0] === 8'hFF)) begin
            cpuStep();
        end
        for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
            `assert(sync, 1'b1);
            `assert(pixel, ~expected_pixel_byte[bit_index]);
            if (bit_index != 0) begin
                cpuStep();
            end
        end

        // Check TM 6D,#FF and the taken JR Z at 0864.
        while (!(uut.proc.fetchState == FETCH_SECOND2 &&
                  uut.proc.pc == 16'h085B &&
                  uut.proc.first == 8'h76 &&
                  uut.proc.registers[8'h03] == 8'h7F)) begin
            cpuStep();
        end
        chk_3byteOp(8'h76, 8'h6D, 8'hFF);
            `assertOpType(OP_ALU2);
            `assert(uut.proc.register, 8'h6D);
            `assertOpState(OPSTATE0);
        cpuStep();
            `assert(uut.proc.aluB, 8'hFF);
            `assertOpState(OPSTATE1);
        cpuStep();
            `assertOpState(OPSTATE2);
        cpuStep();
            `assertOpState(OPSTATE3);
        cpuStep();
            `assertOpState(OPSTATE4);
        cpuStep();
            assertCommandFinished();
            `assertFlags(FLAG_Z);
        chk_jr_true(JC_Z, 8'h05, 16'h0864);
        chk_alu2_R_IM(ALU2_AND, 8'h03, 8'h3F,
                      8'h03, 8'h3F, FLAG_NONE);
    end
