module lfsr(clock, resetn, seed, load, register);
    
    input clock, load, resetn;
    input [9:0] seed;

    output reg [9:0] register;

    always @(posedge clock) begin
        if (!resetn) begin
            register <= 10'd1;
        end else if (load) begin
            register <= (seed == 10'd0) ? 10'd1 : seed; // 0 would lock the LFSR
        end else if (register == 10'd0) begin
            register <= 10'd1;                          // FPGA power-up value is 0
        end else begin
            register <= {register[0] ^ register[3], register[9:1]};
        end
    end
endmodule