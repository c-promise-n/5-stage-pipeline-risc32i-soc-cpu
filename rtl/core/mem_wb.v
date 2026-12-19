//=============================================================================
//  File    : mem_wb.v
//  Module  : mem_wb
//  Brief   : MEM/WB 流水线寄存器
//  Author  : 边思源
//  Rev     : 5.0                                          2026-12-19
//-----------------------------------------------------------------------------
//  RAM 数据由 unified_ram 的同步输出寄存器提供；UART 读数据在 MEM 周期
//  有效，在本寄存器时钟沿锁存。WB 被 stall 时，在首个 stall 时钟沿锁存当前
//  RAM 读数据并保持，防止 BRAM 输出变化导致写回数据串拍。
//  顶层连线：
//    clk/rst/flush/stall 接顶层控制；
//    mem_* 接 mem_stage.mem_*；mem_from_uart/mem_uart_rdata 接 mem_stage 同名端口；
//    wb_* 接 wb_stage.wb_*；wb_from_uart/wb_uart_rdata 接 wb_stage 同名端口；
//    ram_rdata 接 unified_ram.data_rdata；wb_ram_rdata 接 wb_stage.ram_rdata。
//=============================================================================
`timescale 1ns/1ps

module mem_wb (
    input  wire        clk,
    input  wire        rst,
    input  wire        flush,
    input  wire        stall,

    input  wire        mem_valid,
    input  wire [31:0] mem_pc_plus4,
    input  wire [31:0] mem_alu_result,
    input  wire [4:0]  mem_rd,
    input  wire [2:0]  mem_funct3,
    input  wire        mem_reg_write,
    input  wire [1:0]  mem_wb_sel,
    input  wire        mem_from_uart,
    input  wire [31:0] mem_uart_rdata,
    input  wire [31:0] ram_rdata,

    output reg         wb_valid,
    output reg  [31:0] wb_pc_plus4,
    output reg  [31:0] wb_alu_result,
    output reg  [4:0]  wb_rd,
    output reg  [2:0]  wb_funct3,
    output reg         wb_reg_write,
    output reg  [1:0]  wb_sel,
    output reg         wb_from_uart,
    output reg  [31:0] wb_uart_rdata,
    output wire [31:0] wb_ram_rdata
);

    always @(posedge clk) begin
        if (rst) begin
            wb_valid      <= 1'b0;
            wb_pc_plus4   <= 32'd0;
            wb_alu_result <= 32'd0;
            wb_rd         <= 5'd0;
            wb_funct3     <= 3'd0;
            wb_reg_write  <= 1'b0;
            wb_sel        <= 2'd0;
            wb_from_uart  <= 1'b0;
            wb_uart_rdata <= 32'd0;
        end else begin
            if (flush)
                wb_valid <= 1'b0;
            else if (stall)
                wb_valid <= wb_valid;
            else
                wb_valid <= mem_valid;

            if (flush) begin
                wb_reg_write <= 1'b0;
                wb_sel       <= 2'd0;
                wb_from_uart <= 1'b0;
            end else if (!stall) begin
                wb_reg_write <= mem_reg_write;
                wb_sel       <= mem_wb_sel;
                wb_from_uart <= mem_from_uart;
            end

            if (!stall && !flush) begin
                wb_pc_plus4   <= mem_pc_plus4;
                wb_alu_result <= mem_alu_result;
                wb_rd         <= mem_rd;
                wb_funct3     <= mem_funct3;
                wb_uart_rdata <= mem_uart_rdata;
            end
        end
    end

    reg [31:0] ram_rdata_hold;
    reg        ram_rdata_held;

    assign wb_ram_rdata = ram_rdata_held ? ram_rdata_hold : ram_rdata;

    always @(posedge clk) begin
        if (rst) begin
            ram_rdata_held <= 1'b0;
            ram_rdata_hold <= 32'd0;
        end else if (flush || !stall) begin
            ram_rdata_held <= 1'b0;
        end else if (stall && !ram_rdata_held && wb_valid) begin
            ram_rdata_held <= 1'b1;
            ram_rdata_hold <= ram_rdata;
        end
    end
endmodule
