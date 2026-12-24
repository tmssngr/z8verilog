    begin : jtc4k_checks
        integer bit_index;
        reg [7:0] expected_pixel_byte;

        // The first non-default pixel-shifter load is F8; pixels are inverted MSB first.
        expected_pixel_byte = 8'hF8;
        while (uut.vramRead !== 1'b1 ||
               uut.memAddr !== 16'hFE38 ||
               uut.memDataRead !== expected_pixel_byte) begin
            cpuStep();
        end
        while (uut.pixels !== expected_pixel_byte) begin
            cpuStep();
        end

        for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
            `assert(sync, 1'b1);
            `assert(pixel, ~expected_pixel_byte[bit_index]);
            if (bit_index != 0) begin
                repeat (2) begin
                    cpuStep();
                end
            end
        end

        // Check FF -> 00, Z set, the taken branch, and the FD reload.
        while (uut.proc.fetchState !== FETCH_SECOND2 ||
               uut.proc.pc !== 16'h0B1D ||
               uut.proc.first !== 8'h5E ||
               uut.proc.registers[8'h55] !== 8'hFF) begin
            cpuStep();
        end
        chk_inc_r(4'h5, 8'h55, 8'h00, FLAG_Z | FLAG_D);
        chk_jr_true(JC_Z, 8'h08, 16'h0B27);
        chk_ld_r_IM(4'h5, 8'hFD, 8'h55);

        // Check FD -> FE, Z clear, and the untaken branch.
        while (uut.proc.fetchState !== FETCH_SECOND2 ||
               uut.proc.pc !== 16'h0B1D ||
               uut.proc.first !== 8'h5E ||
               uut.proc.registers[8'h55] !== 8'hFD) begin
            cpuStep();
        end
        chk_inc_r(4'h5, 8'h55, 8'hFE, FLAG_S | FLAG_D);
        chk_jr_false(JC_Z, 8'h08, 16'h0B1F);
    end
