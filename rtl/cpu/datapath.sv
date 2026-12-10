`timescale 1ns/1ps
module datapath#(
    parameter integer PROGADDR_START = 'h0
)(
    input logic clk,
    input logic resetn,
    //CONTROL SIGNALS
    input logic [3 : 0] reg_strb,
    input logic [11 : 0] alu_controlvec,
    input logic aluoutwrite,
    input logic reg_sign,
    input logic memoutsrc,
    input logic pcwrite,
    input logic irwrite,
    input logic [1 : 0] regsrc,
    input logic [1 : 0] srcasel,
    input logic [2 : 0] srcbsel,
    input logic pcsrc,
    input logic [2 : 0] immsrc,
    output logic [31 : 0] instr,
    output logic alu_zeroflag,
    input logic ar_bypass,
    output logic [1 : 0]memstrb,
    //BUS INTERFACE
    native_if bus
);
    logic [4 : 0] reg_addr_a, reg_addr_b, reg_addr_c;
    logic [31 : 0] reg_data_a, reg_data_b, reg_data_c, alu_srca, alu_srcb, alu_result_next, alu_result, alu_result_reg;
    logic [31 : 0] pc, pc_next, rf_out [2], rf_out_next[2], imm_sext, rdata_strb;

    regfile #(
        .STACKADDR('hffff)
    ) regfile_instance (
        .clk(clk),
        .resetn(resetn),
        .addr_a(reg_addr_a),
        .addr_b(reg_addr_b),
        .addr_c(reg_addr_c),
        .data_a(reg_data_a),
        .data_b(reg_data_b),
        .data_c(reg_data_c),
        .strb(reg_strb),
        .sign(reg_sign)
    );

    alu alu_instance (
        .srca(alu_srca),
        .srcb(alu_srcb),
        .result(alu_result_next),
        .controlvec(alu_controlvec),
        .zeroflag(alu_zeroflag),
        .srcc(pc)
    );

    //
    // Datapath clocked
    //
    always_ff @(posedge clk) begin
        //PC DATA
        if(pcwrite) pc <= pc_next;

        //IR DATA
        if(irwrite) instr <= bus.rdata;

        //ALU OUT
        if(aluoutwrite) alu_result_reg <= alu_result_next;

        //REGFILE DATA
        rf_out <= rf_out_next;
    end
    //
    // Datapath combinational
    //
    always_comb begin
        // ALU SIGNALS
        case(srcasel)
            0: alu_srca = pc;
            1: alu_srca = rf_out[0];
            default: /*2*/ alu_srca = imm_sext;
        endcase
        alu_result = ar_bypass ? alu_result_next : alu_result_reg;

        // REGFILE SIGNALS
        reg_addr_a = instr[19 : 15];
        reg_addr_b = instr[24 : 20];
        reg_addr_c = instr[11 : 7];
        case(regsrc)
            0: reg_data_c = rdata_strb;
            
            1: reg_data_c = alu_result;
            
            default: /*2*/ reg_data_c = pc;
        endcase

        case(srcbsel)
            0: alu_srcb = rf_out[1];
            1: alu_srcb = 4; //for PC incrementation
            2: alu_srcb = imm_sext;
            3: alu_srcb = 12;
            default: /*4*/ alu_srcb = alu_result_reg;
        endcase

        // PC SIGNALS
        pc_next = pcsrc ? PROGADDR_START : alu_result;

        // REGFILE SIGNALS
        rf_out_next[0] = reg_data_a;
        rf_out_next[1] = reg_data_b;
    end 
    //
    // Strobe decoder (read)
    //
    always_comb begin
        case(bus.addr[1:0])
            0: rdata_strb = bus.rdata;
            1: rdata_strb = {8'b0, bus.rdata[31 : 8]};
            2: rdata_strb = {16'b0, bus.rdata[31 : 16]};
            3: rdata_strb = {24'b0, bus.rdata[31 : 24]};
        endcase
    end
    //
    // Strobe decoder (write)
    //
    always_comb begin
        case(bus.addr[1:0])
            0: bus.wdata = rf_out[1];
            1: bus.wdata = {rf_out[1][31 - 8 : 0], 8'b0};
            2: bus.wdata = {rf_out[1][31 - 16 : 0], 16'b0};
            3: bus.wdata = {rf_out[1][31 - 24 : 0], 24'b0};
        endcase
    end
    //
    // Immediate decoder
    //
    always_comb begin
        case(immsrc)
            0: begin
                imm_sext = {{20{instr[31]}}, instr[31 : 20]}; //I TYPE
            end
            1: begin
                imm_sext = {{20{instr[31]}}, instr[31 : 25], instr[11 : 7]}; //S TYPE
            end
            2: begin
                imm_sext = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11 : 8], 1'b0}; //B TYPE
            end
            3: begin
                imm_sext = {{12{instr[31]}}, instr[31 : 12]}; //U TYPE
            end
            4: begin
                imm_sext = {{12{instr[31]}}, instr[19 : 12], instr[20], instr[30 : 21], 1'b0}; // J TYPE
            end
        endcase
    end
    

    // BUS SIGNALS
    assign bus.addr = memoutsrc ? alu_result : pc;
    assign memstrb = bus.addr[1 : 0];
endmodule
