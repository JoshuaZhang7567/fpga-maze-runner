module hex_display(algorithm, HEX2, HEX1, HEX0);
    input algorithm;            // BFS = 0, DFS = 1
    output [6:0] HEX2, HEX1, HEX0;

    localparam BFS = 1'b0, DFS = 1'b1;

    localparam SEG_B = 7'b0000011;
    localparam SEG_D = 7'b0100001;
    localparam SEG_F = 7'b0001110;
    localparam SEG_S = 7'b0010010;

    assign HEX2 = (algorithm == DFS) ? SEG_D : SEG_B;
    assign HEX1 = SEG_F;
    assign HEX0 = SEG_S;
endmodule
