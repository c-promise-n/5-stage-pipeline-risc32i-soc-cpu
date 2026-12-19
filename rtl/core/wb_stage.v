//=============================================================================
//  File    : wb_stage.v
//  Module  : wb_stage
//  Brief   : WB 级：load 扩展 + 写回数据选择
//  Author  : 边思源
//  Rev     : 4.0                                          2026-12-16
//-----------------------------------------------------------------------------
//  load_ext 直接使用 unified_ram 的同步输出寄存器或锁存的 UART 读数据。
//  wb_sel 负责最终选择 ALU / load / PC+4；未映射 load 行为返回0。
//  顶层连线：
//    wb_* 来自 mem_wb.wb_*；wb_from_uart/wb_uart_rdata 来自 mem_wb；
//    wb_ram_rdata 来自 mem_wb（stall 时已保持的 RAM load 数据）；
//    write_en/write_reg/write_data 接 B 组 regfile.write_en/WriteReg/WriteData；
//    write_data 同时接 forward_mux.mem_wb_wdata。
//=============================================================================
`timescale 1ns/1ps

module wb_stage (
    input  wire        wb_valid,
    input  wire [31:0] wb_pc_plus4,
    input  wire [31:0] wb_alu_result,
    input  wire [4:0]  wb_rd,
    input  wire [2:0]  wb_funct3,
    input  wire        wb_reg_write,
    input  wire [1:0]  wb_sel,
    input  wire        wb_from_uart,
    input  wire [31:0] wb_uart_rdata,
    input  wire [31:0] wb_ram_rdata,

    output wire        write_en,
    output wire [4:0]  write_reg,
    output wire [31:0] write_data
);

    wire load_from_ram = (wb_sel == 2'b01) && (wb_alu_result[31:15] == 17'd0);
    wire [31:0] raw_load_data = wb_from_uart ? wb_uart_rdata :
                            load_from_ram ? wb_ram_rdata : 32'b0;
    wire [31:0] load_data;

    load_ext u_load_ext (
        .mem_rdata (raw_load_data),
        .funct3    (wb_funct3),
        .addr_off  (wb_alu_result[1:0]),
        .load_data (load_data)
    );

    wb_mux u_wb_mux (
        .alu_result (wb_alu_result),
        .mem_data   (load_data),
        .pc_plus4   (wb_pc_plus4),
        .wb_sel     (wb_sel),
        .wb_data    (write_data)
    );

    assign write_en     = wb_valid && wb_reg_write;
    assign write_reg    = wb_rd;

endmodule
