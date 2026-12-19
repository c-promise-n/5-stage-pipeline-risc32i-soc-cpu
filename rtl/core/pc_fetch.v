`timescale 1ns/1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Pinfeng_Song
// 
// Create Date: 2026/11/18 22:23
// Design Name: pc module
// Module Name: pc
// Project Name: digital-logic-homework
// Target Devices: 
// Tool Versions: 
// Description: 
// a pc module for risc 32i pipline cpu 
//
// Dependencies: 
// 
// Revision:
// - Revision 0.0.1: 2026/11/18 
//      a pc module according to P284 of reference book.
//      包含pc模块前端的数据选择器与一个加法器，未复用ALU的加法器
// - Revision 0.0.2: 2026/12/8
//      加入pc_write使能端，配合hazard单元
//
//
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module pc_fetch (
    input clk,
    input rst,  //active high
    input pc_ctrl,      
    // control signal from controller
    //1'b0 for using +4 pc
    // 1'b1 for using input pc target,
    input pc_write, //active high

    input [31:0] pc_target,    
    // input target pc, in use when J-tpye instruction
    output reg [31:0] pc_o,
    output [31:0] pc_plus4_o
    // 32 bits pc signal
);

    assign pc_plus4_o = pc_o + 32'd4;
    always @(posedge clk) begin
        if (rst) 
            pc_o <= 32'b0;
        else if (pc_write == 1'b1) begin
            if (pc_ctrl == 1'b1)
                pc_o <= pc_target;
            else 
                pc_o <= pc_plus4_o;
        end
        else 
            pc_o <= pc_o;
    end
endmodule
 