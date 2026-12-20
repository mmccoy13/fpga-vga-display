`timescale 1ps/1ps

module vga_controller_tb;

localparam H_ACTIVE = 1920;
localparam H_FRONT  = 88;
localparam H_SYNC   = 44;
localparam H_BACK   = 148;
localparam H_TOTAL  = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

localparam V_ACTIVE = 1080;
localparam V_FRONT  = 4;
localparam V_SYNC   = 5;
localparam V_BACK   = 36;
localparam V_TOTAL  = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

localparam NUM_FRAMES = 3;
localparam CLK_PERIOD = 6736;

reg clk = 1'b0;
reg rst_n = 1'b0;

wire blank_n, hs, vs;
wire [3:0] r, g, b;

vga_controller dut (
    .iRST_n(rst_n),
    .iVGA_CLK(clk),
    .oBLANK_n(blank_n),
    .oHS(hs),
    .oVS(vs),
    .oVGA_B(b),
    .oVGA_G(g),
    .oVGA_R(r)
);

always #(CLK_PERIOD/2) clk = ~clk;

function [3:0] quant;
    input [7:0] fine;
    input [3:0] d;
    begin
        quant = (fine[7:4] == 4'hF) ? 4'hF : fine[7:4] + (fine[3:0] > d);
    end
endfunction

integer errors = 0;
integer cyc = 0;
integer frames = 0;
integer hs_rise = -1;
integer vs_rise = -1;
integer hs_lines = 0;
integer active_lines = 0;
integer active_px = 0;
integer line_px = 0;
integer first_active = -1;
integer x = 0;
integer y = -1;
reg hs_d = 1'b0, vs_d = 1'b0, bl_d = 1'b0;
reg monitor_on = 1'b0;

reg [11:0] ex;
reg [10:0] ey;
reg [7:0] ef;
reg [3:0] dith, er, eg, eb;

task fail;
    input [8*64-1:0] msg;
    input integer got;
    input integer exp;
    begin
        errors = errors + 1;
        if (errors <= 20)
            $display("ERROR @cyc %0d frame %0d: %0s got %0d expected %0d", cyc, frames, msg, got, exp);
    end
endtask

always @(posedge clk) begin
    #1;
    if (monitor_on) begin
        if (hs && !hs_d) begin
            if (hs_rise >= 0 && cyc - hs_rise != H_TOTAL) fail("line period", cyc - hs_rise, H_TOTAL);
            hs_rise = cyc;
        end
        if (!hs && hs_d && hs_rise >= 0 && cyc - hs_rise != H_SYNC) fail("hsync width", cyc - hs_rise, H_SYNC);

        if (vs && !vs_d) begin
            if (vs_rise >= 0) begin
                if (cyc - vs_rise != H_TOTAL * V_TOTAL) fail("frame period", cyc - vs_rise, H_TOTAL * V_TOTAL);
                if (hs_lines != V_TOTAL) fail("lines per frame", hs_lines, V_TOTAL);
                if (active_lines != V_ACTIVE) fail("active lines", active_lines, V_ACTIVE);
                if (active_px != H_ACTIVE * V_ACTIVE) fail("active pixels", active_px, H_ACTIVE * V_ACTIVE);
                if (first_active - vs_rise != (V_SYNC + V_BACK) * H_TOTAL + H_SYNC + H_BACK)
                    fail("first pixel offset", first_active - vs_rise, (V_SYNC + V_BACK) * H_TOTAL + H_SYNC + H_BACK);
                $display("frame %0d done: %0d lines, %0d active lines, %0d active pixels", frames, hs_lines, active_lines, active_px);
            end
            frames = frames + 1;
            hs_lines = 0;
            vs_rise = cyc;
            active_lines = 0;
            active_px = 0;
            first_active = -1;
            y = -1;
        end
        if (hs && !hs_d) hs_lines = hs_lines + 1;
        if (!vs && vs_d && vs_rise >= 0 && cyc - vs_rise != V_SYNC * H_TOTAL) fail("vsync width", cyc - vs_rise, V_SYNC * H_TOTAL);

        if (blank_n && !bl_d) begin
            if (hs_rise >= 0 && cyc - hs_rise != H_SYNC + H_BACK) fail("hsync to active", cyc - hs_rise, H_SYNC + H_BACK);
            if (first_active < 0) first_active = cyc;
            x = 0;
            y = y + 1;
            line_px = 0;
            active_lines = active_lines + 1;
        end
        if (!blank_n && bl_d && line_px != H_ACTIVE) fail("pixels per line", line_px, H_ACTIVE);

        if (blank_n) begin
            ex = x;
            ey = y;
            ef = frames;
            dith = {ex[0] ^ ey[0], ex[1] ^ ey[1], 2'b00};
            er = quant(ex[8:1] + ef, dith);
            eg = quant(ey[8:1] - ef[6:0], dith);
            eb = quant(ex[7:0] + ey[7:0], dith);
            if (r !== er) fail("red", r, er);
            if (g !== eg) fail("green", g, eg);
            if (b !== eb) fail("blue", b, eb);
            x = x + 1;
            line_px = line_px + 1;
            active_px = active_px + 1;
        end else if ({r, g, b} !== 12'h000) begin
            fail("rgb during blank", {r, g, b}, 0);
        end

        if (dut.frame_count !== frames) fail("frame_count", dut.frame_count, frames);

        cyc = cyc + 1;
    end
    hs_d = hs;
    vs_d = vs;
    bl_d = blank_n;
end

initial begin
    repeat (10) @(posedge clk);
    @(negedge clk);
    rst_n = 1'b1;
    @(posedge clk);
    monitor_on = 1'b1;
    wait (frames == NUM_FRAMES);
    repeat (10) @(posedge clk);
    $display("pixel clock %.4f MHz, line %.3f us, refresh %.3f Hz",
             1.0e6 / CLK_PERIOD, H_TOTAL * CLK_PERIOD / 1.0e6, 1.0e12 / (1.0 * H_TOTAL * V_TOTAL * CLK_PERIOD));
    if (errors == 0) $display("PASS: %0d frames of 1920x1080 verified", NUM_FRAMES);
    else $display("FAIL: %0d errors", errors);
    $finish;
end

initial begin
    #(64'd100_000_000_000);
    $display("FAIL: timeout");
    $finish;
end

endmodule
