module DE10_LITE_VGA_Pattern(
    input        MAX10_CLK1_50,
    input  [1:0] KEY,
    output [9:0] LEDR,
    output [7:0] HEX0,
    output [7:0] HEX1,
    output [7:0] HEX2,
    output [7:0] HEX3,
    output [7:0] HEX4,
    output [7:0] HEX5,
    output [3:0] VGA_R,
    output [3:0] VGA_G,
    output [3:0] VGA_B,
    output       VGA_HS,
    output       VGA_VS
);

wire vga_clk;
wire pll_locked;

assign LEDR = 10'd0;
assign {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0} = {48{1'b1}};

vga_pll u1 (
    .areset(1'b0),
    .inclk0(MAX10_CLK1_50),
    .c0(vga_clk),
    .locked(pll_locked)
);

vga_controller vga_ins (
    .iRST_n(KEY[0] & pll_locked),
    .iVGA_CLK(vga_clk),
    .oBLANK_n(),
    .oHS(VGA_HS),
    .oVS(VGA_VS),
    .oVGA_R(VGA_R),
    .oVGA_G(VGA_G),
    .oVGA_B(VGA_B)
);

endmodule
