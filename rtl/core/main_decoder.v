`timescale 1ns/1ps
//////////////////////////////////////////////////////////////////////////////////
// Engineer: Pinfeng_Song
// 
// Create Date: 2026/11/22 12:14
// Design Name: main decoer for control_unit module
// Module Name: main_decoder
// Project Name: digital-logic-homework
// Description: 
// ID模块的子模块，ID的主译码器
//
// Dependencies: defines.vh
// 
// Revision:
// - Revision 0.0.1: 2026/11/12
//      根据参考书P294和P259实现主译码器,imm_src采用三位，为了适配I,S,B,U,J五种指令
// - Revusion 0.0.2: 2026/11/28
//      添加了op码的校验功能，输出illegal_op
//      添加了LOAD、STORE、BRANCH和JALR指令的func3校验功能
// Additional Comments:
//
//////////////////////////////////////////////////////////////////////////////////

`include "defines.vh"
module main_decoder (
    input [6:0] op,
    input [2:0] func3,
    input inst_20,          //inst[20], to tell diff between ECALL and EBREAK
    
    output reg branch,      //active high
    output reg [1:0] result_src,
    // 00: ALU result
    // 01: Read Data
    // 10: PC plus 4
    output reg mem_write,   //active high
    output reg alu_srcA,    //1'b1:choose pc, 1'b0: choose rd1
    output reg alu_srcB,    //1'b1:choose immext, 1'b0: choose rd2
    output reg [2:0] imm_src,//refer to defines.vh
    output reg reg_write,   //active high
    output reg [1:0] alu_op,
    //same as book P260
    //00: error
    //[do not use] 01: branch instru, use func3 to calculate branch_op
    //01: add, do NOT consider func3 and func7
    //10: op and opim instru, consider func3 and func7
    //11: pass B
    output reg lsu_read,    //active high, control lsu mode
    output reg jump,        //active high. if JAL or JALR, active
    output reg jalr,        //active high. if JALR, active

    output reg illegal_op,  //active high
    output reg illegal_func,//active high
    output reg [1:0] halt         //active high
);
    always @(*) begin
        case (op)
        `INST_LOAD: begin
            illegal_op = 1'b0;
            if (func3 == `FUNC3_E_LOAD_1 |
                func3 == `FUNC3_E_LOAD_2 |
                func3 == `FUNC3_E_LOAD_3 )
            begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end else begin
                branch = 1'b0;
                result_src = 2'b01;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b1;
                imm_src = `IMMSRC_I;
                reg_write = 1'b1;
                alu_op = `ALU_OP_ADD;
                lsu_read = 1'b1;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b00;
            end
        end

        `INST_OP_IMM: begin
            branch = 1'b0;
            result_src = 2'b00;
            mem_write= 1'b0;
            alu_srcA = 1'b0;
            alu_srcB = 1'b1;
            imm_src = `IMMSRC_I;
            reg_write = 1'b1;
            alu_op = `ALU_OP_OP;
            lsu_read = 1'b0;
            jump = 1'b0;
            jalr = 1'b0;
            illegal_op = 1'b0;
            illegal_func = 1'b0;
            halt = 2'b00;
        end

        `INST_AUIPC: begin
            branch = 1'b0;
            result_src = 2'b00;
            mem_write = 1'b0;
            alu_srcA = 1'b1;
            alu_srcB = 1'b1;
            imm_src = `IMMSRC_U;
            reg_write = 1'b1;
            alu_op = `ALU_OP_ADD;
            lsu_read = 1'b0;
            jump = 1'b0;
            jalr = 1'b0;
            illegal_op = 1'b0;
            illegal_func = 1'b0;
            halt = 2'b00;
        end

        `INST_STORE: begin
            illegal_op = 1'b0;
            if (func3 == `FUNC3_C_STORE_1 |
                func3 == `FUNC3_C_STORE_2 |
                func3 == `FUNC3_C_STORE_3 )
            begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b1;
                alu_srcA = 1'b0;
                alu_srcB = 1'b1;
                imm_src = `IMMSRC_S;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ADD;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b00;
            end else begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end
        end

        `INST_OP: begin
            branch = 1'b0;
            result_src = 2'b00;
            mem_write = 1'b0;
            alu_srcA = 1'b0;
            alu_srcB = 1'b0;
            imm_src = `IMMSRC_0;
            reg_write = 1'b1;
            alu_op = `ALU_OP_OP;
            lsu_read = 1'b0;
            jump = 1'b0;
            jalr = 1'b0;
            illegal_op = 1'b0;
            illegal_func = 1'b0;
            halt = 2'b00;
        end

        `INST_LUI: begin
            branch = 1'b0;
            result_src = 2'b00;
            mem_write = 1'b0;
            alu_srcA = 1'b0;
            alu_srcB = 1'b1;
            imm_src = `IMMSRC_U;
            reg_write = 1'b1;
            alu_op = `ALU_OP_PASSB;
            lsu_read = 1'b0;
            jump = 1'b0;
            jalr = 1'b0;
            illegal_op = 1'b0;
            illegal_func = 1'b0;
            halt = 2'b00;
        end

        `INST_BRANCH: begin
            illegal_op = 1'b0;
            if (func3 == `FUNC3_E_BRANCH_1 |
                func3 == `FUNC3_E_BRANCH_2 )
            begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end else begin
                branch = 1'b1;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_B;
                reg_write = 1'b0;
                alu_op = `ALU_OP_PASSB;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b00;
            end
        end

        `INST_JALR: begin
            illegal_op = 1'b0;
            if (func3 == `FUNC3_C_JALR)begin
                branch = 1'b0;
                result_src = 2'b10;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b1;
                imm_src = `IMMSRC_I;
                reg_write = 1'b1;
                alu_op = `ALU_OP_PASSB;
                lsu_read = 1'b0;
                jump = 1'b1;
                jalr = 1'b1;
                illegal_func = 1'b0;
                halt = 2'b00;
            end else begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end
        end
        `INST_JAL: begin
            branch = 1'b0;
            result_src = 2'b10;
            mem_write = 1'b0;
            alu_srcA = 1'b0;
            alu_srcB = 1'b0;
            imm_src = `IMMSRC_J;
            reg_write = 1'b1;
            alu_op = `ALU_OP_PASSB;
            lsu_read = 1'b0;
            jump = 1'b1;
            jalr = 1'b0;
            illegal_op = 1'b0;
            illegal_func = 1'b0;
            halt = 2'b00;
        end
        `INST_SYSTEM: begin
            if (func3 == `FUNC3_C_SYSTEM) begin
                if (inst_20) begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_PASSB;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_op = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b10;
                end
                else begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_PASSB;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_op = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b01;
                end
            end
            else begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_op = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end
        end

        `INST_MISCMEM: begin
            if (func3 == `FUNC3_C_MISCMEM_1 | func3 == `FUNC3_C_MISCMEM_2) begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_PASSB;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_op = 1'b0;
                illegal_func = 1'b0;
                halt = 2'b00;
            end else begin
                branch = 1'b0;
                result_src = 2'b00;
                mem_write = 1'b0;
                alu_srcA = 1'b0;
                alu_srcB = 1'b0;
                imm_src = `IMMSRC_0;
                reg_write = 1'b0;
                alu_op = `ALU_OP_ERROR;
                lsu_read = 1'b0;
                jump = 1'b0;
                jalr = 1'b0;
                illegal_op = 1'b0;
                illegal_func = 1'b1;
                halt = 2'b11;
            end
        end

        default: begin
            branch = 1'b0;
            result_src = 2'b00;
            mem_write = 1'b0;
            alu_srcA = 1'b0;
            alu_srcB = 1'b0;
            imm_src = `IMMSRC_0;
            reg_write = 1'b0;
            alu_op = `ALU_OP_ERROR;
            lsu_read = 1'b0;
            jump = 1'b0;
            jalr = 1'b0;
            illegal_op = 1'b1;
            illegal_func = 1'b0;
            halt = 2'b11;
        end
        endcase

    end
endmodule
 