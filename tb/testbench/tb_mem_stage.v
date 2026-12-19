//=============================================================================
//  File    : tb_mem_stage.v
//  Module  : tb_mem_stage
//  Brief   : MEM/WB 流水链路集成测试
//  Author  : 边思源
//  Rev     : 5.0                                          2026-12-17
//=============================================================================
//  本文件仅用于仿真，不参与顶层例化；顶层连线说明见对应 RTL 文件头。
`timescale 1ns/1ps

module tb_mem_stage;
    reg clk = 0;
    always #5 clk = ~clk;

    reg         rst;
    reg         valid;
    reg  [31:0] pc_plus4, alu_result, store_data;
    reg  [4:0]  rd;
    reg  [2:0]  funct3;
    reg         reg_write, mem_read, mem_write;
    reg  [1:0]  wb_sel;
    reg  [31:0] uart_rdata;

    wire [31:0] ram_addr, ram_wdata, ram_rdata;
    wire [3:0]  ram_wstrb;
    wire        ram_we;
    wire [31:0] uart_addr, uart_wdata;
    wire [3:0]  uart_wstrb;
    wire        uart_we, uart_re;
    wire        exit_we;
    wire [3:0]  exit_wstrb;
    wire [31:0] exit_wdata;
    wire        exit_valid;
    wire [31:0] exit_code;
    wire [31:0] unused_if_rdata;

    wire        mem_valid;
    wire [31:0] mem_pc_plus4, mem_alu_result;
    wire [4:0]  mem_rd;
    wire [2:0]  mem_funct3;
    wire        mem_reg_write;
    wire [1:0]  mem_wb_sel;
    wire        mem_from_uart;
    wire [31:0] mem_uart_rdata;
    wire        mem_stall;

    wire        wb_valid;
    wire [31:0] wb_pc_plus4, wb_alu_result;
    wire [4:0]  wb_rd;
    wire [2:0]  wb_funct3;
    wire        wb_reg_write;
    wire [1:0]  wb_sel_out;
    wire        wb_from_uart;
    wire [31:0] wb_uart_rdata;
    wire [31:0] wb_ram_rdata;

    wire        write_en;
    wire [4:0]  write_reg;
    wire [31:0] write_data;

    unified_ram #(.WORDS(8192)) u_ram (
        .clk(clk),
        .if_addr(32'b0), .if_rdata(unused_if_rdata),
        .data_addr(ram_addr), .data_wdata(ram_wdata),
        .data_wstrb(ram_wstrb), .data_we(ram_we),
        .data_rdata(ram_rdata)
    );

    mem_stage u_mem_stage (
        .valid(valid), .pc_plus4(pc_plus4),
        .alu_result(alu_result), .store_data(store_data),
        .rd(rd), .funct3(funct3), .reg_write(reg_write),
        .mem_read(mem_read), .mem_write(mem_write),
        .wb_sel(wb_sel),
        .ram_addr(ram_addr), .ram_wdata(ram_wdata),
        .ram_wstrb(ram_wstrb), .ram_we(ram_we),
        .uart_addr(uart_addr), .uart_wdata(uart_wdata),
        .uart_wstrb(uart_wstrb), .uart_we(uart_we),
        .uart_re(uart_re), .uart_rdata(uart_rdata),
        .exit_we(exit_we), .exit_wstrb(exit_wstrb), .exit_wdata(exit_wdata),
        .mem_valid(mem_valid), .mem_pc_plus4(mem_pc_plus4),
        .mem_alu_result(mem_alu_result), .mem_rd(mem_rd),
        .mem_funct3(mem_funct3), .mem_reg_write(mem_reg_write),
        .mem_wb_sel(mem_wb_sel),
        .mem_from_uart(mem_from_uart), .mem_uart_rdata(mem_uart_rdata),
        .mem_stall(mem_stall)
    );

    mem_wb u_mem_wb (
        .clk(clk), .rst(rst), .flush(1'b0), .stall(mem_stall),
        .mem_valid(mem_valid), .mem_pc_plus4(mem_pc_plus4),
        .mem_alu_result(mem_alu_result), .mem_rd(mem_rd),
        .mem_funct3(mem_funct3), .mem_reg_write(mem_reg_write),
        .mem_wb_sel(mem_wb_sel),
        .mem_from_uart(mem_from_uart), .mem_uart_rdata(mem_uart_rdata),
        .ram_rdata(ram_rdata),
        .wb_valid(wb_valid), .wb_pc_plus4(wb_pc_plus4),
        .wb_alu_result(wb_alu_result), .wb_rd(wb_rd),
        .wb_funct3(wb_funct3), .wb_reg_write(wb_reg_write),
        .wb_sel(wb_sel_out),
        .wb_from_uart(wb_from_uart), .wb_uart_rdata(wb_uart_rdata),
        .wb_ram_rdata(wb_ram_rdata)
    );

    wb_stage u_wb_stage (
        .wb_valid(wb_valid), .wb_pc_plus4(wb_pc_plus4),
        .wb_alu_result(wb_alu_result), .wb_rd(wb_rd),
        .wb_funct3(wb_funct3), .wb_reg_write(wb_reg_write),
        .wb_sel(wb_sel_out),
        .wb_from_uart(wb_from_uart), .wb_uart_rdata(wb_uart_rdata),
        .wb_ram_rdata(wb_ram_rdata),
        .write_en(write_en), .write_reg(write_reg),
        .write_data(write_data)
    );

    exit_reg u_exit (
        .clk(clk), .rst(rst),
        .we(exit_we), .wstrb(exit_wstrb), .wdata(exit_wdata),
        .exit_valid(exit_valid), .exit_code(exit_code)
    );

    integer errors = 0;
    task chk1(input got, input exp);
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("    FAIL got=%b exp=%b", got, exp);
            end else $display("    ok %b", got);
        end
    endtask
    task chk32(input [31:0] got, input [31:0] exp);
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("    FAIL got=%08h exp=%08h", got, exp);
            end else $display("    ok %08h", got);
        end
    endtask

    task drive(input [31:0] a, input [31:0] sd, input [2:0] f,
               input [4:0] r, input rw, input mw, input [1:0] sel);
        begin
            valid = 1'b1; pc_plus4 = 32'h0;
            alu_result = a; store_data = sd; funct3 = f; rd = r;
            reg_write = rw; mem_read = (sel == 2'b01); mem_write = mw;
            wb_sel = sel;
        end
    endtask

    task drive_invalid_store(input [31:0] a, input [31:0] sd);
        begin
            valid = 1'b0; pc_plus4 = 32'h0;
            alu_result = a; store_data = sd; funct3 = 3'b010; rd = 5'd0;
            reg_write = 1'b0; mem_read = 1'b0; mem_write = 1'b1;
            wb_sel = 2'b00;
        end
    endtask

    task tick;
        begin @(posedge clk); #1; end
    endtask

    initial begin
        rst = 1;
        valid = 0; pc_plus4 = 0; alu_result = 0; store_data = 0;
        funct3 = 0; rd = 0; reg_write = 0; mem_read = 0; mem_write = 0;
        wb_sel = 0; uart_rdata = 32'h0000_0000;
        tick;
        rst = 0;
        $display("=== tb_mem_stage start ===");

        $display("case1: store two RAM words for consecutive-load test");
        drive(32'h100, 32'h1111_1111, 3'b010, 5'd0, 1'b0, 1'b1, 2'b00);
        #1;
        chk1(ram_we, 1'b1);
        tick;
        drive(32'h104, 32'h2222_2222, 3'b010, 5'd0, 1'b0, 1'b1, 2'b00);
        tick;
        chk1(write_en, 1'b0);

        $display("case1b: invalid store must not write RAM/UART/exit");
        drive_invalid_store(32'h100, 32'hDEADBEEF);
        #1; chk1(ram_we, 1'b0); chk1(uart_we, 1'b0); chk1(exit_we, 1'b0);
        drive_invalid_store(32'h8000_0000, 32'h1234_5678);
        #1; chk1(ram_we, 1'b0); chk1(uart_we, 1'b0); chk1(exit_we, 1'b0);
        drive_invalid_store(32'h8000_2010, 32'h0000_0005);
        #1; chk1(ram_we, 1'b0); chk1(uart_we, 1'b0); chk1(exit_we, 1'b0);
        tick;
        chk1(exit_valid, 1'b0);

        $display("case2: two back-to-back lw to x5/x6 (no RAM stall)");
        drive(32'h100, 32'h0, 3'b010, 5'd5, 1'b1, 1'b0, 2'b01);
        tick;
        chk1(write_en, 1'b1);
        chk32(write_reg, 32'h5);
        chk32(write_data, 32'h1111_1111);
        drive(32'h104, 32'h0, 3'b010, 5'd6, 1'b1, 1'b0, 2'b01);
        tick;
        chk1(write_en, 1'b1);
        chk32(write_reg, 32'h6);
        chk32(write_data, 32'h2222_2222);

        $display("case3: sb @0x106 then lb/lbu");
        drive(32'h106, 32'h80, 3'b000, 5'd0, 1'b0, 1'b1, 2'b00);
        tick;
        drive(32'h106, 32'h0, 3'b000, 5'd7, 1'b1, 1'b0, 2'b01);
        tick;
        chk32(write_data, 32'hFFFF_FF80);
        drive(32'h106, 32'h0, 3'b100, 5'd8, 1'b1, 1'b0, 2'b01);
        tick;
        chk32(write_data, 32'h0000_0080);

        $display("case4: sh @0x10C then lh");
        drive(32'h10C, 32'hABCD, 3'b001, 5'd0, 1'b0, 1'b1, 2'b00);
        tick;
        drive(32'h10C, 32'h0, 3'b001, 5'd9, 1'b1, 1'b0, 2'b01);
        tick;
        chk32(write_data, 32'hFFFF_ABCD);

        $display("case5a: UART word write does not wait (wstrb=1111)");
        uart_rdata = 32'h0000_0001;
        drive(32'h8000_0000, 32'h1234_5678, 3'b010, 5'd0, 1'b0, 1'b1, 2'b00);
        #1;
        chk1(uart_we, 1'b1);
        chk32(uart_wstrb, 32'h0000_000F);
        chk1(mem_stall, 1'b0);
        tick;

        $display("case5b: UART byte write busy, previous WB load stays valid");
        drive(32'h100, 32'h0, 3'b010, 5'd10, 1'b1, 1'b0, 2'b01);
        tick;
        chk32(write_reg, 32'hA);
        chk32(write_data, 32'h1111_1111);
        uart_rdata = 32'h0000_0001;
        drive(32'h8000_0000, 32'h0000_00AB, 3'b000, 5'd0, 1'b0, 1'b1, 2'b00);
        #1;
        chk1(uart_we, 1'b1);
        chk32(uart_wstrb, 32'h0000_0001);
        chk1(mem_stall, 1'b1);
        chk1(write_en, 1'b1);
        chk32(write_reg, 32'hA);
        chk32(write_data, 32'h1111_1111);
        tick;
        chk1(write_en, 1'b1);
        chk32(write_reg, 32'hA);
        chk32(write_data, 32'h1111_1111);
        uart_rdata = 32'h0000_0000;
        #1;
        chk1(mem_stall, 1'b0);
        tick;
        chk1(write_en, 1'b0);

        $display("case5c: lw @0x8000_0000 (UART read)");
        uart_rdata = 32'h1234_5678;
        drive(32'h8000_0000, 32'h0, 3'b010, 5'd11, 1'b1, 1'b0, 2'b01);
        #1;
        chk1(uart_re, 1'b1);
        chk1(mem_from_uart, 1'b1);
        chk1(mem_stall, 1'b0);
        tick;
        chk1(write_en, 1'b1);
        chk32(write_data, 32'h1234_5678);

        $display("case6: sw 5 @0x8000_2010");
        drive(32'h8000_2010, 32'h5, 3'b010, 5'd0, 1'b0, 1'b1, 2'b00);
        #1;
        chk1(exit_we, 1'b1);
        chk1(ram_we, 1'b0);
        chk1(uart_we, 1'b0);
        tick;
        chk1(exit_valid, 1'b1);
        chk32(exit_code, 32'h5);

        $display("case7: jal pc+4=0x104");
        drive(32'h108, 32'h0, 3'b000, 5'd1, 1'b1, 1'b0, 2'b10);
        pc_plus4 = 32'h104;
        tick;
        chk1(write_en, 1'b1);
        chk32(write_data, 32'h104);

        $display("case8: addi x10 = 8");
        drive(32'h8, 32'h0, 3'b000, 5'd10, 1'b1, 1'b0, 2'b00);
        tick;
        chk32(write_data, 32'h8);

        $display("case9: unmapped load -> 0");
        drive(32'hC000_0000, 32'h0, 3'b010, 5'd12, 1'b1, 1'b0, 2'b01);
        #1;
        chk1(mem_stall, 1'b0);
        tick;
        chk32(write_data, 32'h0);

        $display("=== %0d errors ===", errors);
        if (errors == 0) begin
            $display("PASS tb_mem_stage");
            $finish;
        end else begin
            $display("FAIL tb_mem_stage");
            $fatal(1);
        end
    end
endmodule
