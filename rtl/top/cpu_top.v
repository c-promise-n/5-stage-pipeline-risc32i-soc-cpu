`timescale 1ns/1ps
`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Pinfeng_Song
// 
// Create Date: 2026/12/14 22:46
// Design Name: top module of cpu
// Module Name: cpu_top
// Project Name: digital-logic-homework
// Description: 
// Dependencies: 
// 
// Revision:
//  0.0.1 - 已实现基本连线
//        - 部分控制信号在进入被控模块前与valid相与，避免停机时错误信号仍在跑

//
// Additional Comments:
//
//////////////////////////////////////////////////////////////////////////////////

module cpu_top (
    input wire clk,
    input wire rst,

    // Instruction memory interface
    output  wire    [31:0]  inst_addr,
    input   wire    [31:0]  inst_data, 

    // Unified RAM data interface
    output wire [31:0] ram_addr,
    output wire [31:0] ram_wdata,
    output wire [3:0]  ram_wstrb,
    output wire        ram_we,
    input  wire [31:0] ram_rdata,

    // UART MMIO interface
    output wire [31:0] uart_addr,
    output wire [31:0] uart_wdata,
    output wire [3:0]  uart_wstrb,
    output wire        uart_we,
    output wire        uart_re,
    input  wire [31:0] uart_rdata,

    // Exit MMIO interface
    output wire        exit_we,
    output wire [3:0]  exit_wstrb,
    output wire [31:0] exit_wdata
);

// ============================================================
// IF stage signals
// ============================================================
wire [31:0] if_pc;
wire [31:0] if_pc_plus4;
wire [31:0] if_inst_data;
wire        if_valid;

// ============================================================
// ID stage signals
// ============================================================
wire [31:0] id_pc;
wire [31:0] id_pc_plus4;
wire [31:0] id_inst_data;
wire        id_valid;
wire [31:0] id_rs1_data;
wire [31:0] id_rs2_data;
wire [31:0] id_imm;
wire [4:0]  id_rs1_addr;
wire [4:0]  id_rs2_addr;
wire [4:0]  id_rd;
wire [2:0]  id_funct3;
wire [6:0]  id_func7;
wire [6:0]  id_op;
wire [1:0]  id_ctrl_wb_sel;
wire        id_ctrl_mem_write;
wire [3:0]  id_ctrl_alu_ctrl;
wire        id_ctrl_alu_src_a;
wire        id_ctrl_alu_src_b;
wire        id_ctrl_reg_write;
wire        id_ctrl_mem_read;
wire        id_ctrl_jump;
wire        id_ctrl_jalr;
wire        id_ctrl_is_branch;
wire [2:0]  id_ctrl_branch_op;
wire [2:0]  id_ctrl_imm_src;
wire [2:0]  id_ctrl_lsu_func3;
wire        id_ctrl_illegal_inst;
wire        id_ctrl_halt;
wire [1:0]  id_ctrl_halt_code;
wire        id_ctrl_valid_reg_write;
wire        id_ctrl_valid_mem_write;
wire        id_ctrl_valid_mem_read;
wire        id_ctrl_valid_is_branch;
wire        id_ctrl_valid_jump;
wire        id_ctrl_valid_jalr;
wire        id_ctrl_valid_halt;

wire        wb_en;
wire [4:0]  wb_rd;
wire [31:0] wb_data;

// ============================================================
// ID/EX stage signals
// ============================================================
wire        id_ex_valid;
wire [31:0] id_ex_pc;
wire [31:0] id_ex_pc_plus4;
wire [31:0] id_ex_rs1_data;
wire [31:0] id_ex_rs2_data;
wire [4:0]  id_ex_rs1_addr;
wire [4:0]  id_ex_rs2_addr;
wire [31:0] id_ex_imm;
wire [4:0]  id_ex_rd;
wire [2:0]  id_ex_funct3;
wire        id_ex_ctrl_reg_write;
wire        id_ex_ctrl_mem_read;
wire        id_ex_ctrl_mem_write;
wire [1:0]  id_ex_ctrl_wb_sel;
wire        id_ex_ctrl_alu_src_a;
wire        id_ex_ctrl_alu_src_b;
wire [3:0]  id_ex_ctrl_alu_ctrl;
wire        id_ex_ctrl_is_branch;
wire [2:0]  id_ex_ctrl_branch_op;
wire        id_ex_ctrl_jump;
wire        id_ex_ctrl_jalr;
wire        id_ex_ctrl_halt;


wire [1:0]  forward_rs1;
wire [1:0]  forward_rs2;
wire [1:0]  forward_store;
wire [31:0] ex_rs1_fwd;
wire [31:0] ex_rs2_fwd;
wire [31:0] ex_alu_a;
wire [31:0] ex_alu_b;
wire [31:0] ex_store_data;
wire [31:0] ex_alu_result;
wire        ex_alu_zero;
wire        ex_branch_taken;
wire        ex_branch_taken_raw;
wire [31:0] ex_branch_target;

// ============================================================
// MEM stage signals
// ============================================================
wire        ex_mem_valid;
wire [31:0] ex_mem_pc;
wire [31:0] ex_mem_pc_plus4;
wire [31:0] ex_mem_alu_result;
wire [31:0] ex_mem_store_data;
wire [4:0]  ex_mem_rd;
wire [2:0]  ex_mem_funct3;
wire        ex_mem_ctrl_reg_write;
wire        ex_mem_ctrl_mem_read;
wire        ex_mem_ctrl_mem_write;
wire [1:0]  ex_mem_ctrl_wb_sel;
wire        ex_mem_ctrl_halt;
wire        mem_stage_valid;
wire [31:0] mem_stage_pc_plus4;
wire [31:0] mem_stage_alu_result;
wire [4:0]  mem_stage_rd;
wire [2:0]  mem_stage_funct3;
wire        mem_stage_reg_write;
wire [1:0]  mem_stage_wb_sel;
wire        mem_stage_from_uart;
wire [31:0] mem_stage_uart_rdata;
wire        wb_pipe_valid;
wire [31:0] wb_pipe_pc_plus4;
wire [31:0] wb_pipe_alu_result;
wire [4:0]  wb_pipe_rd;
wire [2:0]  wb_pipe_funct3;
wire        wb_pipe_reg_write;
wire [1:0]  wb_pipe_sel;
wire        wb_pipe_from_uart;
wire [31:0] wb_pipe_uart_rdata;
wire        mem_stall;



// ============================================================
// WB stage signals
// ============================================================
wire [31:0] mem_wb_wdata;

// ============================================================
// Pipeline control signals
// ============================================================
wire        pc_write_hazard;
wire        halt_detect;
wire        pc_write;
reg         halt_reg;
wire        halt_hazard;
wire        flush_if_id_hazard;
wire        flush_if_id;
wire        flush_id_ex_hazard;
wire        flush_id_ex;
wire        stall_if_id_hazard;
wire        stall_if_id;

//---------------------------------------
// IF
pc_fetch U_PC (
    .clk(clk),
    .rst(rst),
    .pc_ctrl(ex_branch_taken),
    .pc_write(pc_write),
    .pc_target(ex_branch_target),
    .pc_o(if_pc),
    .pc_plus4_o(if_pc_plus4)
);
assign inst_addr = if_pc;
assign if_inst_data = inst_data;
assign if_valid = ~rst;

//---------------------------------------
// IF_ID
if_id U_IF_ID (
    //input
    .if_valid(if_valid),
    .if_pc(if_pc),
    .if_pc_plus4(if_pc_plus4),
    .if_inst(if_inst_data),
    .clk(clk),
    .rst(rst),
    .flush(flush_if_id),
    .stall(stall_if_id),
    //output
    .if_id_pc(id_pc),
    .if_id_pc_plus4(id_pc_plus4),
    .if_id_inst(id_inst_data),
    .if_id_valid(id_valid)
);

//---------------------------------------
// ID
assign id_rs1_addr = id_inst_data[19:15];
assign id_rs2_addr = id_inst_data[24:20];
assign id_rd       = id_inst_data[11:7];
assign id_funct3   = id_inst_data[14:12];
assign id_func7    = id_inst_data[31:25];
assign id_op       = id_inst_data[6:0];

control_unit U_CONTROL (
    .op(id_op),
    .func3(id_funct3),
    .func7(id_func7),
    .inst_20(id_inst_data[20]),
    .result_src(id_ctrl_wb_sel),
    .mem_write(id_ctrl_mem_write),
    .alu_control(id_ctrl_alu_ctrl),
    .alu_srcA(id_ctrl_alu_src_a),
    .alu_srcB(id_ctrl_alu_src_b),
    .imm_src(id_ctrl_imm_src),
    .reg_write(id_ctrl_reg_write),
    .lsu_read(id_ctrl_mem_read),
    .lsu_func3(id_ctrl_lsu_func3),
    .jump(id_ctrl_jump),
    .jalr(id_ctrl_jalr),
    .is_branch(id_ctrl_is_branch),
    .branch_op(id_ctrl_branch_op),
    .illegal_inst(id_ctrl_illegal_inst),
    .halt(id_ctrl_halt),
    .halt_code(id_ctrl_halt_code)
);

assign id_ctrl_valid_reg_write = id_valid & id_ctrl_reg_write;
assign id_ctrl_valid_mem_write = id_valid & id_ctrl_mem_write;
assign id_ctrl_valid_mem_read  = id_valid & id_ctrl_mem_read;
assign id_ctrl_valid_is_branch = id_valid & id_ctrl_is_branch;
assign id_ctrl_valid_jump      = id_valid & id_ctrl_jump;
assign id_ctrl_valid_jalr      = id_valid & id_ctrl_jalr;
assign id_ctrl_valid_halt      = id_valid & id_ctrl_halt;

imm_ext U_IMM_EXT (
    .imm_src(id_ctrl_imm_src),
    .instr_i(id_inst_data[31:7]),
    .imm_ext_o(id_imm)
);

regfile U_REGFILE (
    .clk(clk),
    .write_en(wb_en),
    .ReadReg1(id_rs1_addr),
    .ReadReg2(id_rs2_addr),
    .WriteReg(wb_rd),
    .WriteData(wb_data),
    .ReadData1(id_rs1_data),
    .ReadData2(id_rs2_data)
);

//---------------------------------------
// ID_EX
id_ex U_ID_EX (
    .clk(clk),
    .rst(rst),
    .flush(flush_id_ex),
    .stall(mem_stall),
    .id_valid(id_valid),
    .id_pc(id_pc),
    .id_pc_plus4(id_pc_plus4),
    .id_rs1_data(id_rs1_data),
    .id_rs2_data(id_rs2_data),
    .id_rs1_addr(id_rs1_addr),
    .id_rs2_addr(id_rs2_addr),
    .id_imm(id_imm),
    .id_rd(id_rd),
    .id_funct3(id_funct3),
    .id_ctrl_reg_write(id_ctrl_valid_reg_write),
    .id_ctrl_mem_read(id_ctrl_valid_mem_read),
    .id_ctrl_mem_write(id_ctrl_valid_mem_write),
    .id_ctrl_wb_sel(id_ctrl_wb_sel),
    .id_ctrl_alu_src_a(id_ctrl_alu_src_a),
    .id_ctrl_alu_src_b(id_ctrl_alu_src_b),
    .id_ctrl_alu_ctrl(id_ctrl_alu_ctrl),
    .id_ctrl_is_branch(id_ctrl_valid_is_branch),
    .id_ctrl_branch_op(id_ctrl_branch_op),
    .id_ctrl_jump(id_ctrl_valid_jump),
    .id_ctrl_jalr(id_ctrl_valid_jalr),
    .id_ctrl_halt(id_ctrl_valid_halt),
    .id_ex_valid(id_ex_valid),
    .id_ex_pc(id_ex_pc),
    .id_ex_pc_plus4(id_ex_pc_plus4),
    .id_ex_rs1_data(id_ex_rs1_data),
    .id_ex_rs2_data(id_ex_rs2_data),
    .id_ex_rs1_addr(id_ex_rs1_addr),
    .id_ex_rs2_addr(id_ex_rs2_addr),
    .id_ex_imm(id_ex_imm),
    .id_ex_rd(id_ex_rd),
    .id_ex_funct3(id_ex_funct3),
    .id_ex_ctrl_reg_write(id_ex_ctrl_reg_write),
    .id_ex_ctrl_mem_read(id_ex_ctrl_mem_read),
    .id_ex_ctrl_mem_write(id_ex_ctrl_mem_write),
    .id_ex_ctrl_wb_sel(id_ex_ctrl_wb_sel),
    .id_ex_ctrl_alu_src_a(id_ex_ctrl_alu_src_a),
    .id_ex_ctrl_alu_src_b(id_ex_ctrl_alu_src_b),
    .id_ex_ctrl_alu_ctrl(id_ex_ctrl_alu_ctrl),
    .id_ex_ctrl_is_branch(id_ex_ctrl_is_branch),
    .id_ex_ctrl_branch_op(id_ex_ctrl_branch_op),
    .id_ex_ctrl_jump(id_ex_ctrl_jump),
    .id_ex_ctrl_jalr(id_ex_ctrl_jalr),
    .id_ex_ctrl_halt(id_ex_ctrl_halt)
);

//---------------------------------------
// EX
forward U_FORWARD (
    .ex_mem_rd(ex_mem_rd),
    .wb_rd(wb_rd),
    .id_ex_rs1_addr(id_ex_rs1_addr),
    .id_ex_rs2_addr(id_ex_rs2_addr),
    .ex_mem_ctrl_reg_write(ex_mem_valid & ex_mem_ctrl_reg_write),
    .ex_mem_ctrl_mem_read(ex_mem_valid & ex_mem_ctrl_mem_read),
    .wb_en(wb_en),
    .forward_rs1(forward_rs1),
    .forward_rs2(forward_rs2),
    .forward_store(forward_store)
);

forward_mux U_FORWARD_MUX (
    .id_ex_rs1_data(id_ex_rs1_data),
    .id_ex_rs2_data(id_ex_rs2_data),
    .ex_mem_alu_result(ex_mem_alu_result),
    .mem_wb_wdata(mem_wb_wdata),
    .forward_rs1(forward_rs1),
    .forward_rs2(forward_rs2),
    .forward_store(forward_store),
    .ctrl_alu_sel_pc(id_ex_ctrl_alu_src_a),
    .id_ex_pc(id_ex_pc),
    .ctrl_alu_sel_imm(id_ex_ctrl_alu_src_b),
    .id_ex_imm(id_ex_imm),
    .ex_rs1_fwd(ex_rs1_fwd),
    .ex_rs2_fwd(ex_rs2_fwd),
    .ex_alu_a(ex_alu_a),
    .ex_alu_b(ex_alu_b),
    .ex_store_data(ex_store_data)
);

alu U_ALU (
    .src_a(ex_alu_a),
    .src_b(ex_alu_b),
    .alu_ctrl(id_ex_valid ? id_ex_ctrl_alu_ctrl : 4'd0),
    .result(ex_alu_result),
    .zero(ex_alu_zero)
);

branch_unit U_BRANCH (
    .rs1_data(ex_rs1_fwd),
    .rs2_data(ex_rs2_fwd),
    .branch_op(id_ex_ctrl_branch_op),
    .is_branch(id_ex_ctrl_is_branch),
    .jump(id_ex_ctrl_jump),
    .jalr(id_ex_ctrl_jalr),
    .inst_pc(id_ex_pc),
    .imm(id_ex_imm),
    .target(ex_branch_target),
    .taken(ex_branch_taken_raw)
);
assign ex_branch_taken = id_ex_valid & ex_branch_taken_raw;

//---------------------------------------
// EX_MEM
ex_mem U_EX_MEM (
    .clk(clk),
    .rst(rst),
    .flush(1'b0),
    .stall(mem_stall),
    .ex_valid(id_ex_valid),
    .ex_pc(id_ex_pc),
    .ex_pc_plus4(id_ex_pc_plus4),
    .ex_alu_result(ex_alu_result),
    .ex_store_data(ex_store_data),
    .ex_rd(id_ex_rd),
    .ex_funct3(id_ex_funct3),
    .ex_ctrl_reg_write(id_ex_ctrl_reg_write),
    .ex_ctrl_mem_read(id_ex_ctrl_mem_read),
    .ex_ctrl_mem_write(id_ex_ctrl_mem_write),
    .ex_ctrl_wb_sel(id_ex_ctrl_wb_sel),
    .ex_ctrl_halt(id_ex_ctrl_halt),
    .ex_mem_valid(ex_mem_valid),
    .ex_mem_pc(ex_mem_pc),
    .ex_mem_pc_plus4(ex_mem_pc_plus4),
    .ex_mem_alu_result(ex_mem_alu_result),
    .ex_mem_store_data(ex_mem_store_data),
    .ex_mem_rd(ex_mem_rd),
    .ex_mem_funct3(ex_mem_funct3),
    .ex_mem_ctrl_reg_write(ex_mem_ctrl_reg_write),
    .ex_mem_ctrl_mem_read(ex_mem_ctrl_mem_read),
    .ex_mem_ctrl_mem_write(ex_mem_ctrl_mem_write),
    .ex_mem_ctrl_wb_sel(ex_mem_ctrl_wb_sel),
    .ex_mem_ctrl_halt(ex_mem_ctrl_halt)
);

//---------------------------------------
// MEM
mem_stage U_MEM_STAGE (
    .valid(ex_mem_valid),
    .pc_plus4(ex_mem_pc_plus4),
    .alu_result(ex_mem_alu_result),
    .store_data(ex_mem_store_data),
    .rd(ex_mem_rd),
    .funct3(ex_mem_funct3),
    .reg_write(ex_mem_valid & ex_mem_ctrl_reg_write),
    .mem_read(ex_mem_valid & ex_mem_ctrl_mem_read),
    .mem_write(ex_mem_valid & ex_mem_ctrl_mem_write),
    .wb_sel(ex_mem_ctrl_wb_sel),
    .ram_addr(ram_addr),
    .ram_wdata(ram_wdata),
    .ram_wstrb(ram_wstrb),
    .ram_we(ram_we),
    .uart_addr(uart_addr),
    .uart_wdata(uart_wdata),
    .uart_wstrb(uart_wstrb),
    .uart_we(uart_we),
    .uart_re(uart_re),
    .uart_rdata(uart_rdata),
    .exit_we(exit_we),
    .exit_wstrb(exit_wstrb),
    .exit_wdata(exit_wdata),
    .mem_valid(mem_stage_valid),
    .mem_pc_plus4(mem_stage_pc_plus4),
    .mem_alu_result(mem_stage_alu_result),
    .mem_rd(mem_stage_rd),
    .mem_funct3(mem_stage_funct3),
    .mem_reg_write(mem_stage_reg_write),
    .mem_wb_sel(mem_stage_wb_sel),
    .mem_from_uart(mem_stage_from_uart),
    .mem_uart_rdata(mem_stage_uart_rdata),
    .mem_stall(mem_stall)
);

//---------------------------------------
// MEM_WB
mem_wb U_MEM_WB (
    .clk(clk),
    .rst(rst),
    .flush(1'b0),
    .stall(mem_stall),
    .mem_valid(mem_stage_valid),
    .mem_pc_plus4(mem_stage_pc_plus4),
    .mem_alu_result(mem_stage_alu_result),
    .mem_rd(mem_stage_rd),
    .mem_funct3(mem_stage_funct3),
    .mem_reg_write(mem_stage_reg_write),
    .mem_wb_sel(mem_stage_wb_sel),
    .mem_from_uart(mem_stage_from_uart),
    .mem_uart_rdata(mem_stage_uart_rdata),
    .wb_valid(wb_pipe_valid),
    .wb_pc_plus4(wb_pipe_pc_plus4),
    .wb_alu_result(wb_pipe_alu_result),
    .wb_rd(wb_pipe_rd),
    .wb_funct3(wb_pipe_funct3),
    .wb_reg_write(wb_pipe_reg_write),
    .wb_sel(wb_pipe_sel),
    .wb_from_uart(wb_pipe_from_uart),
    .wb_uart_rdata(wb_pipe_uart_rdata)
);

//---------------------------------------
// WB
wb_stage U_WB_STAGE (
    .wb_valid(wb_pipe_valid),
    .wb_pc_plus4(wb_pipe_pc_plus4),
    .wb_alu_result(wb_pipe_alu_result),
    .wb_rd(wb_pipe_rd),
    .wb_funct3(wb_pipe_funct3),
    .wb_reg_write(wb_pipe_reg_write),
    .wb_sel(wb_pipe_sel),
    .wb_from_uart(wb_pipe_from_uart),
    .wb_uart_rdata(wb_pipe_uart_rdata),
    .ram_rdata(ram_rdata),
    .write_en(wb_en),
    .write_reg(wb_rd),
    .write_data(wb_data)
);
assign mem_wb_wdata = wb_data;





// hazard
assign halt_detect = id_ctrl_valid_halt & ~ex_branch_taken;
always @(posedge clk) begin
    if (rst)
        halt_reg <= 1'b0;
    else if (halt_detect)
        halt_reg <= 1'b1;
end
assign halt_hazard = halt_reg | halt_detect;

hazard U_HAZARD (
    .id_ex_ctrl_mem_read(id_ex_valid & id_ex_ctrl_mem_read),
    .id_ex_rd(id_ex_rd),
    .if_id_rs1_addr(id_valid ? id_rs1_addr : 5'd0),
    .if_id_rs2_addr(id_valid ? id_rs2_addr : 5'd0),
    .redirect(ex_branch_taken),
    .halt(halt_hazard),
    .stall_if_id(stall_if_id_hazard),
    .flush_if_id(flush_if_id_hazard),
    .flush_id_ex(flush_id_ex_hazard),
    .pc_write(pc_write_hazard)
);

assign pc_write = pc_write_hazard & ~mem_stall;
assign flush_if_id = flush_if_id_hazard & ~mem_stall;
assign flush_id_ex = flush_id_ex_hazard & ~mem_stall;
assign stall_if_id = stall_if_id_hazard | mem_stall;

endmodule
`default_nettype wire
 