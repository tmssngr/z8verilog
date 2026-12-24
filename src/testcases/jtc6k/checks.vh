    begin : jtc6k_checks
    fork
    begin : jtc6k_cpu_checks
        // Check TM 55,#20 and the taken JR Z.
        while (!(uut.proc.fetchState == FETCH_SECOND2 &&
                  uut.proc.pc == 16'h18FB &&
                  uut.proc.first == 8'h76 &&
                  uut.proc.registers[8'h55] == 8'h57)) begin
            cpuStep();
        end
        chk_alu2_R_IM(ALU2_TM, 8'h55, 8'h20,
                      8'h55, 8'h57, FLAG_Z);
        chk_jr_true(JC_Z, 8'h03, 16'h1902);

        // Wait for the instruction following LDE Irr0,r2 and check FC00.
        while (!(uut.proc.fetchState == FETCH_SECOND2 &&
                  uut.proc.pc == 16'h1884 &&
                  uut.proc.first == 8'h3C &&
                  uut.proc.rp == 4'h6 &&
                  uut.proc.registers[8'h62] == 8'h20)) begin
            cpuStep();
        end
        `assertRam(16'hFC00, 8'h20);
        chk_ld_r_IM(4'h3, 8'h00, 8'h63);
        chk_ld_r_IM(4'h1, 8'h05, 8'h61);
        chk_rcf();

        // Check the first two rotates, then the final DJNZ state.
        chk_alu1(ALU1_RRC, 8'hE2, 8'h62, 8'h10, FLAG_NONE);
        chk_alu1(ALU1_RRC, 8'hE3, 8'h63, 8'h00, FLAG_Z);
        while (!(uut.proc.fetchState == FETCH_SECOND2 &&
                  uut.proc.pc == 16'h188F &&
                  uut.proc.first == 8'h02 &&
                  uut.proc.registers[8'h61] == 8'h00)) begin
            cpuStep();
        end
        `assertRegister(8'h62, 8'h01);
        `assertRegister(8'h61, 8'h00);
        `assertRegister(8'h63, 8'h00);

        // Check the plane-mask write and the following VBS write.
        while (uut.planeMask !== 4'hD) begin
            cpuStep();
        end
        `assert(uut.planeMask, 4'hD);
        while (uut.vbs.ram.ram0.memory[11'h000] !== 8'hFF) begin
            cpuStep();
        end
        `assert(uut.vbs.ram.ram0.memory[11'h000], 8'hFF);
    end

    begin : jtc6k_video_checks
        integer bit_index;
        reg [7:0] expected_pixel_byte;

        // The first VBS byte is 00, so its first eight pixels are one.
        while (!(uut.vbs.loadShiftReg &&
                  uut.vbs.vAddr == 13'h000 &&
                  uut.vbs.vData == 8'h00)) begin
            @(negedge clk);
        end
        @(negedge clk);
        expected_pixel_byte = 8'h00;
        for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
            `assert(sync, 1'b1);
            `assert(pixel, ~expected_pixel_byte[bit_index]);
            if (bit_index != 0) begin
                @(negedge clk);
            end
        end

        // After the plane-mask write, check a later FF byte at VBS address 0.
        while (!(uut.planeMask == 4'hD &&
                  uut.vbs.loadShiftReg &&
                  uut.vbs.vAddr == 13'h000 &&
                  uut.vbs.vData == 8'hFF)) begin
            @(negedge clk);
        end
        @(negedge clk);
        expected_pixel_byte = 8'hFF;
        for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
            `assert(sync, 1'b1);
            `assert(pixel, ~expected_pixel_byte[bit_index]);
            if (bit_index != 0) begin
                @(negedge clk);
            end
        end
    end
    join
    end
