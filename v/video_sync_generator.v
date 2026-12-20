module video_sync_generator(
    input reset,
    input vga_clk,
    output reg blank_n,
    output reg HS,
    output reg VS,
    output reg [11:0] curr_h_cnt,
    output reg [10:0] curr_v_cnt
);

parameter H_ACTIVE     = 1920;
parameter H_FRONT      = 88;
parameter H_SYNC       = 44;
parameter H_BACK       = 148;
parameter H_TOTAL      = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

parameter V_ACTIVE     = 1080;
parameter V_FRONT      = 4;
parameter V_SYNC       = 5;
parameter V_BACK       = 36;
parameter V_TOTAL      = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

parameter H_START      = H_SYNC + H_BACK;
parameter V_START      = V_SYNC + V_BACK;

reg [11:0] h_cnt;
reg [10:0] v_cnt;

always @(negedge vga_clk or posedge reset)
begin
  if (reset) begin
     h_cnt <= 12'd0;
     v_cnt <= 11'd0;
  end else begin
      if (h_cnt == H_TOTAL-1) begin
         h_cnt <= 12'd0;
         if (v_cnt == V_TOTAL-1)
            v_cnt <= 11'd0;
         else
            v_cnt <= v_cnt + 11'd1;
      end else
         h_cnt <= h_cnt + 12'd1;
  end
end

wire cHD = (h_cnt < H_SYNC);
wire cVD = (v_cnt < V_SYNC);

wire hori_valid = (h_cnt >= H_START) && (h_cnt < H_START + H_ACTIVE);
wire vert_valid = (v_cnt >= V_START) && (v_cnt < V_START + V_ACTIVE);
wire cDEN = hori_valid && vert_valid;

always @(negedge vga_clk)
begin
  HS <= cHD;
  VS <= cVD;
  blank_n <= cDEN;
  curr_h_cnt <= hori_valid ? (h_cnt - H_START) : 12'd0;
  curr_v_cnt <= vert_valid ? (v_cnt - V_START) : 11'd0;
end

endmodule
