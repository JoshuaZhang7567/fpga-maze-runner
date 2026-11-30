// Randomized DFS (recursive backtracker) that carves a 32x32 maze in maze_ram; one step per pulse
// Rooms are the cells with odd x and y (1..29); the cells between two rooms are walls that can be opened
// Cell number = {y[4:0], x[4:0]}; a room that is still WALL has not been visited yet
module generator_fsm(
    clock, resetn, pulse, start, start_cell, rand_dir, load_seed, current_cell, done,
    sclr, rdreq, wrreq, data, q, empty,
    address_a, data_a, wren_a, q_a);

    // path is relative to this file; wall_codes.vh is in the repo root
    `include "../../wall_codes.vh"

    input clock, resetn;
    input pulse; // 1 for one clock cycle per step
    input start;
    input [9:0] start_cell;  // must be a room (odd x and y)
    input [1:0] rand_dir;    // random direction from the LFSR
    output load_seed;        // hold the LFSR at the seed until carving starts
    output [9:0] current_cell; // the room being expanded, for top.v to highlight
    output done;

    // LIFO (1024x10, showahead off: q is valid the cycle after rdreq)
    output reg sclr, rdreq, wrreq;
    output reg [9:0] data;
    input [9:0] q;
    input empty;

    // maze_ram port A: read a cell, and write WALL/OPEN (q_a is valid the cycle after address_a)
    output reg [13:0] address_a;
    output reg [2:0] data_a;
    output reg wren_a;
    input [2:0] q_a;

    localparam  IDLE       = 4'd0,
                FILL       = 4'd1, // write WALL to every cell
                CLEAR      = 4'd2, // empty the LIFO
                PUSH_START = 4'd3, // open + push the start room
                WAIT       = 4'd4, // wait for the pulse, then pop
                POP        = 4'd5, // q is valid: save it, pick a random first direction
                ADDR       = 4'd6, // send the neighbour room's address to the RAM
                CHECK      = 4'd7, // q_a is valid: unvisited -> carve, else try the next direction
                CARVE_WALL = 4'd8, // push the current room back, open the wall in between
                CARVE_ROOM = 4'd9, // open + push the neighbour room
                DONE       = 4'd10;

    localparam N = 2'd0, S = 2'd1, E = 2'd2, W = 2'd3;

    reg [3:0] current_state, next_state;
    reg [9:0] popped; // the room being expanded (also the address counter in FILL)
    reg [1:0] dir;    // which neighbour: N, S, E, W
    reg [1:0] tries;  // how many directions were already checked

    assign current_cell = popped;

    // the neighbour room 2 cells away in direction dir, the wall in between, and whether the room is inside the maze
    wire [4:0] x = popped[4:0];
    wire [4:0] y = popped[9:5];
    reg [9:0] nb, nb_wall;
    reg nb_inside;
    always @(*) begin
        case (dir)
            N: begin
                nb = popped - 10'd64;
                nb_wall = popped - 10'd32;
                nb_inside = (y > 5'd1);
            end
            S: begin
                nb = popped + 10'd64;
                nb_wall = popped + 10'd32;
                nb_inside = (y < 5'd28);
            end
            E: begin
                nb = popped + 10'd2;
                nb_wall = popped + 10'd1;
                nb_inside = (x < 5'd28);
            end
            default: begin
                nb = popped - 10'd2;
                nb_wall = popped - 10'd1;
                nb_inside = (x > 5'd1);
            end
        endcase
    end

    wire unvisited = (current_state == CHECK) & nb_inside & (q_a == CODE_WALL);

    // Next state logic
    always @(*) begin
        case (current_state)
            IDLE:       next_state = start ? FILL : IDLE;
            FILL:       next_state = (popped == 10'd1023) ? CLEAR : FILL;
            CLEAR:      next_state = PUSH_START;
            PUSH_START: next_state = WAIT;
            WAIT: begin
                if (!pulse)     next_state = WAIT;
                else if (empty) next_state = DONE;
                else            next_state = POP;
            end
            POP:   next_state = ADDR;
            ADDR:  next_state = CHECK;
            CHECK: begin
                if (unvisited)          next_state = CARVE_WALL;
                else if (tries == 2'd3) next_state = WAIT; // dead end: the next pop backtracks
                else                    next_state = ADDR;
            end
            CARVE_WALL: next_state = CARVE_ROOM;
            CARVE_ROOM: next_state = WAIT;
            DONE: next_state = DONE; // stay until reset
            default: next_state = IDLE;
        endcase
    end

    // Output logic
    always @(*) begin
        sclr  = 1'b0;
        rdreq = 1'b0;
        wrreq = 1'b0;
        data  = 10'd0;
        address_a  = 14'd0;
        data_a     = 3'd0;
        wren_a     = 1'b0;

        case (current_state)
            FILL: begin
                address_a = {4'd0, popped};
                wren_a    = 1'b1;
                data_a    = CODE_WALL;
            end
            CLEAR: sclr = 1'b1;
            PUSH_START: begin
                wrreq     = 1'b1;
                data      = start_cell;
                address_a = {4'd0, start_cell};
                wren_a    = 1'b1;
                data_a    = CODE_OPEN;
            end
            WAIT: rdreq = pulse & ~empty;
            ADDR: address_a = {4'd0, nb};
            CHECK: address_a = {4'd0, nb};
            CARVE_WALL: begin
                wrreq     = 1'b1;               // push the current room back, it may have more neighbours
                data      = popped;
                address_a = {4'd0, nb_wall};    // and open the wall in between
                wren_a    = 1'b1;
                data_a    = CODE_OPEN;
            end
            CARVE_ROOM: begin
                wrreq     = 1'b1;               // push the neighbour room, it is expanded next
                data      = nb;
                address_a = {4'd0, nb};         // and open it
                wren_a    = 1'b1;
                data_a    = CODE_OPEN;
            end
            default: ;
        endcase
    end

    assign done = (current_state == DONE);
    assign load_seed = (current_state == IDLE);

    // FFs
    always @(posedge clock) begin
        if (!resetn) begin
            current_state <= IDLE;
            popped <= 10'd0;
            dir <= N;
            tries <= 2'd0;
        end else begin
            current_state <= next_state;
            if (current_state == IDLE)
                popped <= 10'd0;                // FILL starts at cell 0
            else if (current_state == FILL)
                popped <= popped + 10'd1;
            else if (current_state == CLEAR)
                popped <= start_cell;           // current_cell shows the start until the first pop
            else if (current_state == POP) begin
                popped <= q;
                dir <= rand_dir;
                tries <= 2'd0;
            end
            else if (current_state == CHECK && !unvisited) begin
                dir <= dir + 2'd1;
                tries <= tries + 2'd1;
            end
        end
    end
endmodule
