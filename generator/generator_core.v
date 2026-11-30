// Maze generator: generator_fsm + its LIFO + the LFSR that picks random directions
module generator_core(clock, resetn, start, seed, current_cell, done,
                      maze_addr, maze_data, maze_wren, maze_cell_code);
    parameter WAIT_CYCLES = 1_000_000; // 20 ms per step: about 450 steps, so ~9 s to carve the maze

    localparam START_CELL = {5'd1, 5'd1}; // carving starts in room (1, 1)

    input clock, resetn;

    // start: 1 for (at least) one cycle to carve a new maze
    input start;
    input [9:0] seed; // the same seed always carves the same maze

    // current_cell: the room being expanded, for the top level to highlight
    // done: stays 1 once every room is carved
    output [9:0] current_cell;
    output done;

    // maze_ram port A
    output [13:0] maze_addr;
    output [2:0] maze_data;
    output maze_wren;
    input [2:0] maze_cell_code;

    // held at 0 until carving starts, so the steps always line up with the LFSR the same way
    wire wait_counter_pulse;
    wire load_seed;
    counter #(.W(25)) wait_counter (
        .resetn(resetn & ~load_seed),
        .clock(clock),
        .init(25'd0),
        .limit(WAIT_CYCLES - 1),
        .step(25'd1),
        .enable(1'b1),
        .z(),
        .pulse(wait_counter_pulse)
    );

    // the LFSR holds the seed until carving starts, then steps every clock
    wire [9:0] random;
    lfsr rng (
        .clock(clock),
        .resetn(resetn),
        .seed(seed),
        .load(load_seed),
        .register(random)
    );

    wire sclr, rdreq, wrreq, empty;
    wire [9:0] data, q;

    lifo_1024x10 stack (
        .clock(clock),
        .data(data),
        .rdreq(rdreq),
        .sclr(sclr),
        .wrreq(wrreq),
        .empty(empty),
        .full(),
        .q(q),
        .usedw()
    );

    generator_fsm generator (
        .clock(clock),
        .resetn(resetn),
        .pulse(wait_counter_pulse),
        .start(start),
        .start_cell(START_CELL),
        .rand_dir(random[1:0]),
        .load_seed(load_seed),
        .current_cell(current_cell),
        .done(done),
        .sclr(sclr),
        .rdreq(rdreq),
        .wrreq(wrreq),
        .data(data),
        .q(q),
        .empty(empty),
        .address_a(maze_addr),
        .data_a(maze_data),
        .wren_a(maze_wren),
        .q_a(maze_cell_code)
    );
endmodule
