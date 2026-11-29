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

// Display hexadecimal number on 7-segment display
module seg7_decoder_hex(d, display);
    input [3:0] d;
    output [6:0] display;

    assign display[0] = (~d[3] & ~d[2] & ~d[1] & d[0]) | (~d[3] & d[2] & ~d[1] & ~d[0]) | (d[3] & d[2] & ~d[1] & d[0]) | (d[3] & ~d[2] & d[1] & d[0]);
    assign display[1] = (~d[3] & d[2] & ~d[1] & d[0]) | (d[3] & d[2] & ~d[1] & ~d[0]) | (d[3] & d[1] & d[0]) | (d[2] & d[1] & ~d[0]);
    assign display[2] = (~d[3] & ~d[2] & d[1] & ~d[0]) | (d[3] & d[2] & ~d[1] & ~d[0]) | (d[3] & d[2] & d[1]);
    assign display[3] = (~d[3] & ~d[2] & ~d[1] & d[0]) | (~d[3] & d[2] & ~d[1] & ~d[0]) | (d[2] & d[1] & d[0]) | (d[3] & ~d[2] & d[1] & ~d[0]);
    assign display[4] = (~d[3] & d[0]) | (~d[3] & d[2] & ~d[1]) | (~d[2] & ~d[1] & d[0]);
    assign display[5] = (d[3] & d[2] & ~d[1] & d[0]) | (~d[3] & ~d[2] & d[0]) | (~d[3] & d[1] & d[0]) | (~d[3] & ~d[2] & d[1]);
    assign display[6] = (~d[3] & ~d[2] & ~d[1]) | (~d[3] & d[2] & d[1] & d[0]) | (d[3] & d[2] & ~d[1] & ~d[0]);
endmodule
