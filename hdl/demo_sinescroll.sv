// Project F: Sine Scroller (Arty Pmod VGA)
// (C)2022 Will Green, open source hardware released under the MIT License
// Learn more at https://projectf.io/posts/sinescroll/

`default_nettype none
`timescale 1ns / 1ps

module demo_sinescroll (
    input wire pixel_clk,
    input wire beam_active,
    input wire v_sync,
    input wire h_sync,
    input wire frame_start,
    input wire line_start,
    input wire signed [globals_pkg::COORD_BITS-1:0] beam_x,
    input wire signed [globals_pkg::COORD_BITS-1:0] beam_y,
    output logic [globals_pkg::COLOR_BITS-1:0] red,
    output logic [globals_pkg::COLOR_BITS-1:0] green,
    output logic [globals_pkg::COLOR_BITS-1:0] blue
);
  import globals_pkg::*;

  // aliases begin
  logic sys_clk, rst_sys, pix_clk, de, frame, line;
  always_comb begin
    rst_sys = 0;
    sys_clk = pixel_clk;
    pix_clk = pixel_clk;
    de = beam_active;
    frame = frame_start;
    line = line_start;
  end
  // aliases end

  // colour parameters
  localparam logic [3:0] CIDXW = 4'd4;  // colour index width (bits)
  localparam string PAL_FILE = "sweetie16_4b_0.mem";  // palette file, index 0 is transparent

  // framebuffer (FB)
  localparam logic signed [globals_pkg::COORD_BITS-1:0] FB_WIDTH = globals_pkg::COORD_BITS'(320);  // framebuffer width in pixels
  localparam logic signed [globals_pkg::COORD_BITS-1:0] FB_HEIGHT = globals_pkg::COORD_BITS'(180);  // framebuffer height in pixels
  localparam logic [5:0] FB_SCALE = 6'd2;  // framebuffer display scale (1-63)
  localparam logic signed [globals_pkg::COORD_BITS-1:0] FB_OFFX = globals_pkg::COORD_BITS'(0);  // horizontal offset
  localparam logic signed [globals_pkg::COORD_BITS-1:0] FB_OFFY = globals_pkg::COORD_BITS'(60);  // vertical offset
  localparam logic [15:0] FB_PIXELS = 16'(FB_WIDTH * FB_HEIGHT);  // total pixels in buffer
  localparam integer FB_ADDRW = $clog2(FB_PIXELS);  // address width
  localparam logic [5:0] FB_DATAW = 6'd4;  // colour bits per pixel

  // pixel read and write addresses and colours
  logic [FB_ADDRW-1:0] fb_addr_write, fb_addr_clear, fb_addr_render;
  logic [FB_ADDRW-1:0] fb_addr_read;
  logic [FB_DATAW-1:0] fb_colr_write, fb_colr_clear, fb_colr_render;
  logic [FB_DATAW-1:0] fb_colr_read, fb_colr_read_0, fb_colr_read_1;
  logic fb_we;  // framebuffer write enable

  // buffer selection
  logic fb_front;

  // framebuffer memories
  bram_sdp #(
      .WIDTH (FB_DATAW),
      .DEPTH (FB_PIXELS),
      .INIT_F("")
  ) bram_inst_0 (
      .write_clk(sys_clk),
      .read_clk(sys_clk),
      .we(fb_we && fb_front),
      .addr_write(fb_addr_write),
      .addr_read(fb_addr_read),
      .data_in(fb_colr_write),
      .data_out(fb_colr_read_0)
  );

  bram_sdp #(
      .WIDTH (FB_DATAW),
      .DEPTH (FB_PIXELS),
      .INIT_F("")
  ) bram_inst_1 (
      .write_clk(sys_clk),
      .read_clk(sys_clk),
      .we(fb_we && !fb_front),
      .addr_write(fb_addr_write),
      .addr_read(fb_addr_read),
      .data_in(fb_colr_write),
      .data_out(fb_colr_read_1)
  );

  // display flags in system clock domain
  logic frame_sys, line_sys, line0_sys;
  xd xd_frame (
      .src_clk (pix_clk),
      .dst_clk (sys_clk),
      .flag_src(frame),
      .flag_dst(frame_sys)
  );
  xd xd_line (
      .src_clk (pix_clk),
      .dst_clk (sys_clk),
      .flag_src(line),
      .flag_dst(line_sys)
  );
  xd xd_line0 (
      .src_clk (pix_clk),
      .dst_clk (sys_clk),
      .flag_src(line && beam_y == FB_OFFY),
      .flag_dst(line0_sys)
  );

  //
  // draw in framebuffer
  //

  logic render_start;
  logic render_done;

  // framebuffer state machine
  typedef enum {
    IDLE,
    INIT,
    CLEAR,
    DRAW,
    DONE
  } state_t;
  state_t state;
  always_ff @(posedge sys_clk) begin
    case (state)
      INIT: begin
        state <= CLEAR;
        fb_front <= ~fb_front;  // swap buffers
        fb_addr_clear <= FB_ADDRW'(0);
        fb_colr_clear <= 'h0;
      end
      CLEAR: begin
        fb_addr_clear <= fb_addr_clear + FB_ADDRW'(1);
        if (fb_addr_clear == FB_PIXELS - 16'd1) begin
          state <= DRAW;
          render_start <= 1;
        end
      end
      DRAW: begin
        state <= render_done ? DONE : DRAW;
        render_start <= 0;
      end
      DONE: state <= IDLE;
      default: if (frame_sys) state <= INIT;  // IDLE
    endcase
    if (rst_sys) state <= IDLE;
  end

  always_ff @(posedge sys_clk) begin
    fb_addr_write <= (state == CLEAR) ? fb_addr_clear : fb_addr_render;
    fb_colr_write <= (state == CLEAR) ? fb_colr_clear : fb_colr_render;
  end

  // render message
  localparam string GREET_FILE = "sinescroll_greet.mem";
  localparam string FONT_FILE  = "outline-font-32x32.mem";
  localparam string SIN_FILE   = "sine_table_64x8.mem";
  logic char_pix;
  logic drawing;  // actively drawing
  logic clip;  // location is clipped
  logic signed [globals_pkg::COORD_BITS-1:0] drx, dry;  // draw coordinates
  render_sinescroll #(
      .GREET_FILE(GREET_FILE),
      .FONT_FILE (FONT_FILE),
      .SIN_FILE  (SIN_FILE),
      .SIN_SHIFT (4'd2)
  ) render_instance (
      .pixel_clk(sys_clk),
      .rst(rst_sys),
      .oe(1'b1),
      .start(render_start),
      .x(drx),
      .y(dry),
      .pix(char_pix),
      .drawing,
      .done(render_done)
  );

  // calculate pixel address in framebuffer (three-cycle latency)
  bitmap_addr #(
      .ADDRW(FB_ADDRW)
  ) bitmap_addr_instance (
      .pixel_clk(sys_clk),
      .bmpw(FB_WIDTH),
      .bmph(FB_HEIGHT),
      .x(drx),
      .y(dry),
      .offx(globals_pkg::COORD_BITS'(0)),
      .offy(globals_pkg::COORD_BITS'(0)),
      .addr(fb_addr_render),
      .clip
  );

  // delay write enable to match address calculation
  localparam integer LAT_ADDR = 3;  // latency (cycles)
  logic [LAT_ADDR-1:0] fb_we_sr;
  always_ff @(posedge sys_clk) begin
    fb_we_sr <= {drawing, fb_we_sr[LAT_ADDR-1:1]};
    if (rst_sys) fb_we_sr <= 3'd0;
    fb_we <= (state == CLEAR) || (fb_we_sr[0] && !clip);  // check for clipping
  end

  // delay pixel colour to match address calculation
  logic [LAT_ADDR-1:0] char_pix_sr;
  always_ff @(posedge sys_clk) begin
    char_pix_sr <= {char_pix, char_pix_sr[LAT_ADDR-1:1]};
    if (rst_sys) char_pix_sr <= 3'd0;
    fb_colr_render <= char_pix_sr[0] ? 'h3 : 'h0;
  end

  //
  // read framebuffer for display output via linebuffer
  //

  // select buffer to read
  always_ff @(posedge sys_clk) fb_colr_read <= fb_front ? fb_colr_read_1 : fb_colr_read_0;

  // count lines for scaling via linebuffer
  logic [5:0] cnt_lb_line;
  always_ff @(posedge sys_clk) begin
    if (line0_sys) cnt_lb_line <= 6'd0;
    else if (line_sys) begin
      cnt_lb_line <= (cnt_lb_line == FB_SCALE - 6'd1) ? 6'd0 : cnt_lb_line + 6'd1;
    end
  end

  // which screen lines need linebuffer?
  logic lb_line;
  always_ff @(posedge sys_clk) begin
    if (line0_sys) lb_line <= 1;  // enable from beam_y==0
    if (frame_sys) lb_line <= 0;  // disable at frame start
  end

  // enable linebuffer input
  logic lb_en_in;
  logic signed [globals_pkg::COORD_BITS-1:0] cnt_lbx;  // horizontal pixel counter
  always_comb lb_en_in = (lb_line && cnt_lb_line == 6'd0 && cnt_lbx < FB_WIDTH);

  // calculate framebuffer read address for linebuffer
  always_ff @(posedge sys_clk) begin
    if (line_sys) begin  // reset horizontal counter at start of line
      cnt_lbx <= 16'd0;
    end else if (lb_en_in) begin  // increment address when LB enabled
      fb_addr_read <= fb_addr_read + FB_ADDRW'(1);
      cnt_lbx <= cnt_lbx + 16'd1;
    end
    if (frame_sys) fb_addr_read <= FB_ADDRW'(0);  // reset address at frame start
  end

  // enable linebuffer output
  logic lb_en_out;
  localparam logic signed [globals_pkg::COORD_BITS-1:0] LAT_LB = globals_pkg::COORD_BITS'(4);  // latency compensation: lb_en_out+1, DB+1, LB+1, CLUT+1
  always_ff @(posedge pix_clk) begin
    lb_en_out <= (beam_y >= FB_OFFY && beam_y < (FB_HEIGHT * FB_SCALE) + FB_OFFY
            && beam_x >= FB_OFFX - LAT_LB && beam_x < (FB_WIDTH * FB_SCALE) + FB_OFFX - LAT_LB);
  end

  // display linebuffer
  logic [FB_DATAW-1:0] lb_colr_out;
  linebuffer_simple #(
      .DATAW(FB_DATAW),
      .LEN  (FB_WIDTH)
  ) linebuffer_instance (
      .sys_clk,
      .pix_clk,
      .line,
      .line_sys,
      .en_in(lb_en_in),
      .en_out(lb_en_out),
      .scale(FB_SCALE),
      .data_in(fb_colr_read),
      .data_out(lb_colr_out)
  );

  // colour lookup table (CLUT)
  logic [globals_pkg::CHAN_x3_BITS-1:0] fb_pix_colr;
  clut_simple #(
      .CIDXW(CIDXW),
      .INIT_PAL(1'd1),
      .F_PAL(PAL_FILE)
  ) clut_instance (
      .write_clk(pix_clk),
      .read_clk(pix_clk),
      .we(0),
      .cidx_write(CIDXW'(0)),
      .cidx_read(lb_colr_out),
      .colr_in(globals_pkg::CHAN_x3_BITS'(0)),
      .colr_out(fb_pix_colr)
  );

  // paint screen
  logic paint_area;  // area of screen to paint
  logic [globals_pkg::CHAN_x1_BITS-1:0] paint_r, paint_g, paint_b;  // colour channels
  always_comb begin
    paint_area = (beam_y >= FB_OFFY && beam_y < (FB_HEIGHT * FB_SCALE) + FB_OFFY
            && beam_x >= FB_OFFX && beam_x < FB_WIDTH * FB_SCALE + FB_OFFX);
    {paint_r, paint_g, paint_b} = (de && paint_area) ? fb_pix_colr : globals_pkg::CHAN_x3_BITS'(0);
  end

  // VGA Pmod output
  always_ff @(posedge pixel_clk) begin
    red <= globals_pkg::COLOR_BITS'({2{paint_r}});  // double signal width (assumes CHAN_x1_BITS=4)
    green <= globals_pkg::COLOR_BITS'({2{paint_g}});
    blue <= globals_pkg::COLOR_BITS'({2{paint_b}});
  end
endmodule
