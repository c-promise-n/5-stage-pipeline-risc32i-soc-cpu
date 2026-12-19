`timescale 1ns/1ps
`default_nettype none

// Top-level architectural testbench for cpu_top.
// The expected behavior is derived from a known RISC-V program, not by
// inspecting cpu_top's internal pipeline signals.
module cpu_top_tb;

    reg         clk;
    reg         rst;

    wire [31:0] inst_addr;
    wire [31:0] inst_data;

    wire [31:0] ram_addr;
    wire [31:0] ram_wdata;
    wire [3:0]  ram_wstrb;
    wire        ram_we;
    wire [31:0] ram_rdata;

    wire [31:0] uart_addr;
    wire [31:0] uart_wdata;
    wire [3:0]  uart_wstrb;
    wire        uart_we;
    wire        uart_re;
    reg  [31:0] uart_rdata;

    wire        exit_we;
    wire [3:0]  exit_wstrb;
    wire [31:0] exit_wdata;
    wire        exit_valid;
    wire [31:0] exit_code;

    reg [31:0] instruction_rom [0:255];

    cpu_top dut (
        .clk(clk),
        .rst(rst),
        .inst_addr(inst_addr),
        .inst_data(inst_data),
        .ram_addr(ram_addr),
        .ram_wdata(ram_wdata),
        .ram_wstrb(ram_wstrb),
        .ram_we(ram_we),
        .ram_rdata(ram_rdata),
        .uart_addr(uart_addr),
        .uart_wdata(uart_wdata),
        .uart_wstrb(uart_wstrb),
        .uart_we(uart_we),
        .uart_re(uart_re),
        .uart_rdata(uart_rdata),
        .exit_we(exit_we),
        .exit_wstrb(exit_wstrb),
        .exit_wdata(exit_wdata)
    );

    unified_ram #(.WORDS(8192), .INIT_FILE("")) u_ram (
        .clk(clk),
        .if_addr(inst_addr),
        .if_rdata(inst_data),
        .data_addr(ram_addr),
        .data_wdata(ram_wdata),
        .data_wstrb(ram_wstrb),
        .data_we(ram_we),
        .data_rdata(ram_rdata)
    );

    exit_reg u_exit_reg (
        .clk(clk),
        .rst(rst),
        .we(exit_we),
        .wstrb(exit_wstrb),
        .wdata(exit_wdata),
        .exit_valid(exit_valid),
        .exit_code(exit_code)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // I-type ADDI/SUB-independent arithmetic encoding helpers.
    function [31:0] enc_addi;
        input [4:0] rd;
        input [4:0] rs1;
        input [11:0] imm;
        begin
            enc_addi = {imm, rs1, 3'b000, rd, 7'b0010011};
        end
    endfunction

    function [31:0] enc_add;
        input [4:0] rd;
        input [4:0] rs1;
        input [4:0] rs2;
        begin
            enc_add = {7'b0000000, rs2, rs1, 3'b000, rd, 7'b0110011};
        end
    endfunction

    function [31:0] enc_lw;
        input [4:0] rd;
        input [4:0] rs1;
        input [11:0] imm;
        begin
            enc_lw = {imm, rs1, 3'b010, rd, 7'b0000011};
        end
    endfunction

    function [31:0] enc_store;
        input [4:0] rs1;
        input [4:0] rs2;
        input [11:0] imm;
        input [2:0] funct3;
        begin
            enc_store = {imm[11:5], rs2, rs1, funct3, imm[4:0], 7'b0100011};
        end
    endfunction

    function [31:0] enc_lui;
        input [4:0] rd;
        input [19:0] imm;
        begin
            enc_lui = {imm, rd, 7'b0110111};
        end
    endfunction

    function [31:0] enc_beq;
        input [4:0] rs1;
        input [4:0] rs2;
        input [12:0] imm;
        begin
            enc_beq = {imm[12], imm[10:5], rs2, rs1, 3'b000,
                       imm[4:1], imm[11], 7'b1100011};
        end
    endfunction

    integer i;
    integer errors;
    integer timeout;
    integer j;
    reg released;
    integer uart_tx_count;
    reg [7:0] uart_tx_byte;
    reg uart_busy;
    reg uart_tx_seen;

    task chk32;
        input [31:0] got;
        input [31:0] exp;
        input [255:0] name;
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL @%0t [%0s] got=%08h exp=%08h", $time, name, got, exp);
            end else begin
                $display("PASS @%0t [%0s] got=%08h", $time, name, got);
            end
        end
    endtask

    task chk1;
        input got;
        input exp;
        input [255:0] name;
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL @%0t [%0s] got=%b exp=%b", $time, name, got, exp);
            end else begin
                $display("PASS @%0t [%0s] got=%b", $time, name, got);
            end
        end
    endtask

    // UART status is outside the CPU.  On a byte write while busy, the model
    // must not accept the transfer and supplies bit0=1 to the CPU.
    always @(posedge clk) begin
        if (rst) begin
            uart_tx_count <= 0;
            uart_tx_byte <= 8'h00;
            uart_tx_seen <= 1'b0;
        end else begin
            uart_rdata <= {31'd0, uart_busy};

            if (uart_we && uart_wstrb == 4'b0001 &&
                uart_addr == 32'h80000000) begin
                if (!uart_busy) begin
                    uart_tx_seen <= 1'b1;
                    uart_tx_byte <= uart_wdata[7:0];
                    uart_tx_count <= uart_tx_count + 1;
                    uart_busy <= 1'b1;
                end
            end

            if (uart_busy) begin
                // Allow this behavioral UART to become ready after it accepts
                // (or is externally released before a transfer).
            end
        end
    end

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        uart_rdata = 32'h00000001;
        uart_busy = 1'b1;
        uart_tx_count = 0;
        uart_tx_byte = 8'h00;
        uart_tx_seen = 1'b0;
        errors = 0;

        for (i = 0; i < 256; i = i + 1)
            instruction_rom[i] = 32'h00000013;

        // Architectural program:
        //   5 + 7 = 12
        //   store 12 at 0x100, load it back
        //   add 1 => 13
        //   store/load 13 to exercise load-use; branch over the bad store
        //   send byte 13 to UART; write 13 to exit register; halt
        instruction_rom[0]  = enc_addi(5'd1, 5'd0, 12'd5);
        instruction_rom[1]  = enc_addi(5'd2, 5'd0, 12'd7);
        instruction_rom[2]  = enc_add(5'd3, 5'd1, 5'd2);
        instruction_rom[3]  = enc_store(5'd0, 5'd3, 12'd256, 3'b010);
        instruction_rom[4]  = enc_lw(5'd4, 5'd0, 12'd256);
        instruction_rom[5]  = enc_addi(5'd5, 5'd0, 12'd1);
        instruction_rom[6]  = enc_add(5'd6, 5'd4, 5'd5);
        instruction_rom[7]  = enc_store(5'd0, 5'd6, 12'd260, 3'b010);
        instruction_rom[8]  = enc_lw(5'd7, 5'd0, 12'd260);
        instruction_rom[9]  = enc_addi(5'd8, 5'd7, 12'd0); // load-use test
        instruction_rom[10] = enc_beq(5'd8, 5'd6, 13'd8);  // target = 48
        instruction_rom[11] = enc_store(5'd0, 5'd8, 12'd264, 3'b010); // must be flushed
        instruction_rom[12] = enc_lui(5'd2, 20'h80000); // UART status/TX base
        instruction_rom[13] = enc_store(5'd2, 5'd8, 12'd0, 3'b000); // sb
        instruction_rom[14] = enc_lui(5'd10, 20'h80002); // 0x80002000
        instruction_rom[15] = enc_store(5'd10, 5'd8, 12'd16, 3'b010); // sw exit code
        instruction_rom[16] = 32'h00100073; // EBREAK

        #1;
        for (i = 0; i < 17; i = i + 1)
            u_ram.mem[i] = instruction_rom[i];

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        // Keep UART busy while the SB instruction advances into MEM.  This
        // is an external stimulus; it is independent of cpu_top internals.
        uart_busy = 1'b1;

        timeout = 0;
        released = 1'b0;
        while (!exit_valid && timeout < 600) begin
            @(posedge clk);
            #1;
            timeout = timeout + 1;

            if (inst_addr == 32'd52 && !released) begin
                // Hold the external UART busy for several cycles so the SB
                // reaches MEM and remains stalled before being released.
                repeat (8) begin
                    @(posedge clk);
                    #1;
                    timeout = timeout + 1;
                end
                uart_busy = 1'b0;
                released = 1'b1;
            end
        end

        @(posedge clk);
        #1;

        chk1(exit_valid, 1'b1, "Program reached exit register");
        chk32(exit_code, 32'd13, "Exit code is architectural result 13");
        chk32(u_ram.mem[64], 32'h0000000c, "RAM 0x100 contains 12");
        chk32(u_ram.mem[65], 32'h0000000d, "RAM 0x104 contains 13");

        // 0x108 must remain zero: the store at PC+44 is on a flushed branch path.
        chk32(u_ram.mem[66], 32'h00000000,
              "Flushed branch path did not store to 0x108");

        chk1(uart_tx_seen, 1'b1, "UART accepted SB transfer");
        chk32({24'd0, uart_tx_byte}, 32'd13, "UART transmitted architectural byte 13");

        if (errors == 0)
            $display("PASS: cpu_top_tb, 0 errors");
        else
            $display("FAIL: cpu_top_tb, %0d errors", errors);

        $finish;
    end

endmodule

`default_nettype wire
