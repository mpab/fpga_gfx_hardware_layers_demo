`timescale 1ns / 1ps

module top_hdmi_ (
    (* X_INTERFACE_PARAMETER = "FREQ_HZ 125000000" *)
    input wire sys_125M_clk,  // 125MHz
    input wire sys_rst_n,
    output wire [2:0] hdmi_tx_d_p,
    output wire [2:0] hdmi_tx_d_n,
    //
    (* X_INTERFACE_PARAMETER = "FREQ_HZ 100000000" *)
    output wire hdmi_tx_clk_p,
    //
    (* X_INTERFACE_PARAMETER = "FREQ_HZ 100000000" *)
    output wire hdmi_tx_clk_n
);
  //TODO: wire up switches and buttons
  reg [1:0] res_sel;
  reg [1:0] demo_sel;
  top_hdmi hdmi (
      .sys_125M_clk(sys_125M_clk),
      .sys_rst_n(sys_rst_n),
      .res_sel(res_sel),
      .demo_sel(demo_sel),
      .hdmi_tx_d_p(hdmi_tx_d_p),
      .hdmi_tx_d_n(hdmi_tx_d_n),
      .hdmi_tx_clk_p(hdmi_tx_clk_p),
      .hdmi_tx_clk_n(hdmi_tx_clk_n)
  );
endmodule  // top_hdmi_
