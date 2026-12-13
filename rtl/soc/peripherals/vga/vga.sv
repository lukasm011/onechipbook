`define STROBED_WRITE(MEM, BUS, ADDR_WIDTH, BPC, BPW) \
    for(int i = 0; i < BPW; i++) begin \
        if(BUS.wstrb[i]) MEM[BUS.addr[ADDR_WIDTH - 1 + 2 : 2]][(i + 1) * BPC - 1 -: BPC] <= BUS.wdata[(i + 1) * BPC - 1 -: BPC]; \
    end
                    
`define STROBED_REG_WRITE(REG, BUS, BPC, BPW) \
    for(int i = 0; i < BPW; i++) begin \
        if(BUS.wstrb[i]) REG[(i + 1) * BPC - 1 -: BPC] <= BUS.wdata[(i + 1) * BPC - 1 -: BPC]; \
    end

`define STROBED_READ(MEM, BUS, ADDR_WIDTH, BPC, BPW, DEST) \
    for(int i = 0; i < BPW; i++) begin \
        if(BUS.wstrb[i]) MEM[BUS.addr[ADDR_WIDTH - 1 + 2 : 2]][(i + 1) * BPC - 1 -: BPC] <= BUS.wdata[(i + 1) * BPC - 1 -: BPC]; \
    end
                    
`define STROBED_REG_READ(REG, BUS, BPC, BPW) \
    for(int i = 0; i < BPW; i++) begin \
        if(BUS.wstrb[i]) REG[(i + 1) * BPC - 1 -: BPC] <= BUS.wdata[(i + 1) * BPC - 1 -: BPC]; \
    end

module vga #(
    parameter int CLK_FREQ = 27_000_000,
    parameter int VGA_FREQ = 27_000_000,
    parameter int DISP_X = 1024,
    parameter int DISP_Y = 768,
    parameter int BITS_PER_COLOR = 6
) (
    input logic clk,
    input logic resetn,
    output logic [BITS_PER_COLOR - 1 : 0] red, green , blue,
    output logic hsync,
    output logic vsync,
    native_if bus
);
    /**************************/
    /*      REGISTERS         */
    /*0x0: General Conrol     */
    /*0x4: Status             */
    /*0x8 -> SIZE: Framebuffer*/
    /**************************/

    localparam int CONTROL_ADDR = 0;
    localparam int STATUS_ADDR = 6;
    localparam int BYTE_SIZE = 6; //Set for M4K BSRAM
    localparam int BYTES_PER_WORD = 6; //Set for M4K BSRAM

    localparam int BUFSIZE = DISP_X*DISP_Y*3*BITS_PER_COLOR / (BYTE_SIZE * BYTES_PER_WORD);

    logic [31 : 0] regs [0 : 1]; //General control and status register
    logic [31 : 0] mem [0 : BUFSIZE - 1];
    logic next_svalid;
    //
    // I/O Handling
    //
    always_ff @(posedge clk) begin
        //
        //Next values
        //
        bus.svalid <= next_svalid;

        if(bus.mvalid && !bus.svalid) begin
            case(bus.addr)
                CONTROL_ADDR: begin
                    `STROBED_REG_WRITE(regs[CONTROL_ADDR / 4], bus, BITS_PER_COLOR, BYTES_PER_WORD)
                end
                STATUS_ADDR: begin
                    `STROBED_REG_WRITE(regs[STATUS_ADDR / 4], bus, BITS_PER_COLOR, BYTES_PER_WORD)
                end
                default: begin
                    //writing to framebuffer
                    `STROBED_WRITE(mem, bus, $clog2(BUFSIZE * BYTES_PER_WORD), BITS_PER_COLOR, BYTES_PER_WORD)
                end
            endcase          
        end
    end
    always_comb begin
        //
        // Default values
        //
        next_svalid = 0;

        if(bus.mvalid && !bus.svalid) begin
            next_svalid = 1;
        end
        
    end
    //
    // Clock generation
    //
    logic [$clog2(CLK_FREQ/VGA_FREQ) - 1 : 0] clk_ctr;
    logic vga_clk;
    always_ff @(posedge clk) begin
        vga_clk = 0;
        clk_ctr <= clk_ctr + 1;
        if(clk_ctr == CLK_FREQ/VGA_FREQ - 1 || ~resetn) begin
            clk_ctr = 0;
            vga_clk = 1;
        end
    end
    //
    // Displaying
    //
    localparam int FRONT_PORCH_X = 24;
    localparam int SYNC_PULSE_X = 136;
    localparam int BACK_PORCH_X = 160;
    localparam int LEN_X = DISP_X + FRONT_PORCH_X + SYNC_PULSE_X + BACK_PORCH_X;
    localparam int FRONT_PORCH_Y = 3;
    localparam int SYNC_PULSE_Y = 6;
    localparam int BACK_PORCH_Y = 29;
    localparam int LEN_Y = DISP_Y + FRONT_PORCH_Y + SYNC_PULSE_Y + BACK_PORCH_Y;
    
    logic [$clog2(LEN_X) - 1 : 0] dx;
    logic [$clog2(LEN_Y) - 1 : 0] dy;

    logic [$clog2(BUFSIZE * BYTES_PER_WORD) - 1 : 0] addr;

    logic [3*BITS_PER_COLOR - 1 : 0] pixel;

    logic [BITS_PER_COLOR - 1 : 0] red_next, green_next, blue_next;

    typedef enum {VIS, FP, SYNC, BP} state_t;
    
    state_t statex, next_statex, statey, next_statey;

    always_ff @(posedge clk) begin
        red <= red_next;
        green <= green_next;
        blue <= blue_next;
    end

    always_comb begin
        if(~resetn) begin
            next_statex = VIS;
            next_statey = VIS;
        end
        else begin
            case(statey)
                VIS: begin
                    case(statex)
                        VIS: begin
                            `STROBED_READ(mem, bus, $clog2(BUFSIZE * BYTES_PER_WORD), BITS_PER_COLOR, BYTES_PER_WORD, pixel)
                            red_next = pixel[BITS_PER_COLOR - 1 : 0];
                            green_next = pixel[BITS_PER_COLOR - 1 : 0];
                            blue_next = pixel[BITS_PER_COLOR - 1 : 0];
                            dx_
                        end
                        FP: begin
                            
                        end
                        
                end
                
            endcase
        end
        
    end
    


endmodule