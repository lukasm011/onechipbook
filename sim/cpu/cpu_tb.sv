`timescale 1ns/1ps


module cpu_tb;
    logic clk, resetn;
    native_if bus();
    parameter int PROGSTART = 16384;
    string WAVEFORM = "waveform.fst";
    cpu_top #(
        .PROGADDR_START(PROGSTART)
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .bus(bus)
    );

    dummy_mem #(
        .MEM_WORDS(10_000_000)
    ) dummy_mem_instance (
        .clk(clk),
        .resetn(resetn),
        .bus(bus)
    );

    task assert_reset();
        resetn = 0;
        repeat(5) @(posedge clk);
        resetn = 1;
    endtask

    always #5 clk <= ~clk;
    initial begin
        static integer progsize = 0, override = 0;
        if($value$plusargs("PROGSIZE=%d", progsize))
            $display("PROGSIZE OF %d RECEIVED", progsize);
        else
            progsize = 44; //default value
        if($value$plusargs("WAVEFORM=%s", WAVEFORM))
            $display("WAVEFORM FILE OF %s RECEIVED", WAVEFORM);
        $dumpfile(WAVEFORM);
        $dumpvars;
        clk = 0;
        resetn = 1;
        assert_reset();
        if($value$plusargs("OVERRIDE=%d", override)) begin
            //OVERRIDE INSTRUCTIONS AND RUN FOR A CERTAIN NUMBER OF CLOCK CYCLES
            for(integer i = 0; i < override; i++) begin
                if(dut.datapath_instance.regfile_instance.strb) $display("0x%h", dut.datapath_instance.pc-4);
                @(posedge clk);
            end
        end
        else begin
            //NORMAL EXECUTION
            while(dut.datapath_instance.pc < progsize || dut.controller_instance.state != 0 /*fetch state*/) begin
                @(posedge clk);
            end
            for(integer i = 1; i < 32; i++) begin
                $display("%d: %h", i, dut.datapath_instance.regfile_instance.registers[i]);
            end
        end
        $finish;
    end
endmodule
