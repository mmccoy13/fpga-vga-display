module vga_controller(
    input iRST_n,
    input iVGA_CLK,
    output reg oBLANK_n,
    output reg oHS,
    output reg oVS,
    output [3:0] oVGA_B,
    output [3:0] oVGA_G,
    output [3:0] oVGA_R
);

wire [11:0] h_pixel;
wire [10:0] v_pixel;
wire cBLANK_n, cHS, cVS;
wire rst = ~iRST_n;

video_sync_generator LTM_ins (
    .vga_clk(iVGA_CLK),
    .reset(rst),
    .blank_n(cBLANK_n),
    .HS(cHS),
    .VS(cVS),
    .curr_h_cnt(h_pixel),
    .curr_v_cnt(v_pixel)
);

reg vs_d;
reg [11:0] frame_count;

always @(posedge iVGA_CLK) begin
    vs_d <= cVS;
    if (!iRST_n) frame_count <= 12'd0;
    else if (cVS && !vs_d) frame_count <= frame_count + 12'd1;
end

reg [7:0] r_fine, g_fine, b_fine;

always @(posedge iVGA_CLK) begin
    if (cBLANK_n) begin
        r_fine <= h_pixel[8:1] + frame_count[7:0];
        g_fine <= v_pixel[8:1] - frame_count[6:0];
        b_fine <= h_pixel[7:0] + v_pixel[7:0];
    end else begin
        {r_fine, g_fine, b_fine} <= 24'h0;
    end
end

wire [3:0] dither_bit = {h_pixel[0] ^ v_pixel[0], h_pixel[1] ^ v_pixel[1], 2'b00};

assign oVGA_R = (r_fine[7:4] == 4'hF) ? 4'hF : r_fine[7:4] + (r_fine[3:0] > dither_bit);
assign oVGA_G = (g_fine[7:4] == 4'hF) ? 4'hF : g_fine[7:4] + (g_fine[3:0] > dither_bit);
assign oVGA_B = (b_fine[7:4] == 4'hF) ? 4'hF : b_fine[7:4] + (b_fine[3:0] > dither_bit);

always @(posedge iVGA_CLK) begin
    oHS <= cHS;
    oVS <= cVS;
    oBLANK_n <= cBLANK_n;
end

endmodule
