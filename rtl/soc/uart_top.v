`timescale 1ns/1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer: Pinfeng_Song
// 
// Create Date: 2026/12/09 10:36
// Design Name: uart_top module
// Module Name: uart_reg
// Project Name: digital-logic-homework
// Description: 
// uart top模块的顶层，负责将uart_reg和uart_top连接，并负责与总线的通信
//
// Dependencies:uart_reg.v, uart_tx.v, uart_reg.v
// 
// Revision:
// - Revision 0.0.1: 2026/12/9
//      （输出）状态寄存器反应当前uart的状态，目前只实现tx有关部分：
//      rdata[0]:TX_BUSY, 1'b1 busy, 1'b0 avaiable
//      其余位默认置0
//
// Additional Comments:
// 当地址不为0x8000_0000 or 0x8000_0004时，不输出tx，同时invalid_addr变为1
// 当strb不为0001时，不输出tx，invalid_strb为1
// 默认传入时钟频率为100MHz，如不一致需要更改uart_baud_gen中的参数
//////////////////////////////////////////////////////////////////////////////////

module uart_top (
    input clk_100MHz,
    input rst,

    input [31:0] addr,
    input [31:0] wdata,
    input [3:0] strb,
    input bus_we,
    input bus_re,
    output [31:0] rdata,
    output invalid_addr,    //if addr is not 0x8000_0000 or 0x8000_0004, active
    output invalid_strb,

    output tx_o
);
    parameter BAUD_RATE = 115200;

    wire tx_busy;
    wire tx_valid_pulse;
    wire[7:0] tx_data;
    uart_reg U1 (
        .clk(clk_100MHz),
        .rst(rst),
        .addr(addr),
        .wdata(wdata),
        .strb(strb),
        .bus_we(bus_we),
        .bus_re(bus_re),
        .rdata(rdata),
        .invalid_addr(invalid_addr),
        .invalid_strb(invalid_strb),

        .tx_busy(tx_busy),
        .tx_valid_pulse(tx_valid_pulse),
        .tx_data(tx_data)
    );

    uart_tx 
    #(
        .BAUD_RATE(BAUD_RATE)
    ) U2(
        .clk_100MHz(clk_100MHz),
        .rst(rst),
        .tx_data(tx_data),
        .tx_valid_pulse(tx_valid_pulse),
        .tx_o(tx_o),
        .tx_busy(tx_busy)
    );


endmodule