module search_core(clock, resetn, start, algorithm, start_cell, current_cell, success, fail,
                   maze_addr, maze_data, maze_wren, maze_cell_code, bt_path_len);
    parameter WAIT_CYCLES = 25_000_000;

    localparam BFS = 1'b0, DFS = 1'b1;

    input clock, resetn;

    // start: 1 for (at least) one cycle to start a new search from start_cell
    // algorithm: BFS = 0, DFS = 1
    input start, algorithm;
    input [9:0] start_cell;

    // current_cell: the cell being expanded, for the top level to highlight
    // success: stays 1 once the goal is found; fail: stays 1 once every reachable cell was visited
    output [9:0] current_cell;
    output success, fail;

    // maze_ram port A
    output [13:0] maze_addr;
    output [2:0] maze_data;
    output maze_wren;
    input [2:0] maze_cell_code;

    output wire [11:0] bt_path_len;

    wire wait_counter_pulse;
    counter #(.W(25)) wait_counter (
        .resetn(resetn),
        .clock(clock),
        .init(25'd0),
        .limit(WAIT_CYCLES - 1),
        .step(25'd1),
        .enable(1'b1),
        .z(),
        .pulse(wait_counter_pulse)
    );


    wire bt_path_len_increment;
    counter #(.W(12)) bt_path_len_counter (
        .resetn(resetn),
        .clock(clock),
        .init(12'd1), // the path length = # of cell in between + 1
        .limit(12'd1024),
        .step(12'd1),
        .enable(bt_path_len_increment),
        .z(bt_path_len),
        .pulse()
    );


    reg algorithm_hold;
    always @(posedge clock) begin
        if (start) begin
            algorithm_hold <= algorithm;
        end
    end
    
    wire [9:0] lifo_q, fifo_q;
    wire fifo_empty, lifo_empty;

    wire sclr, rdreq, wrreq, empty;
    wire [9:0] data, q;

    fifo_1024x10 queue (
        .clock(clock),
        .data(data),
        .rdreq(rdreq & (algorithm_hold == BFS)),
        .sclr(sclr),
        .wrreq(wrreq & (algorithm_hold == BFS)),
        .empty(fifo_empty),
        .full(),
        .q(fifo_q),
        .usedw()
    );

    lifo_1024x10 stack (
        .clock(clock),
        .data(data),
        .rdreq(rdreq & (algorithm_hold == DFS)),
        .sclr(sclr),
        .wrreq(wrreq & (algorithm_hold == DFS)),
        .empty(lifo_empty),
        .full(),
        .q(lifo_q),
        .usedw()
    );

    wire parent_wren;
    wire [9:0] parent_addr;
    wire [1:0] parent_data, parent_q;
    parent_ram parents (
        .address(parent_addr),
        .clock(clock),
        .data(parent_data),
        .wren(parent_wren),
        .q(parent_q)
    );

    bfs_dfs bfs (
        .clock(clock),
        .resetn(resetn),
        .half_second_pulse(wait_counter_pulse),
        .start(start),
        .start_cell(start_cell),
        .current_cell(current_cell),
        .success(success),
        .fail(fail),
        .sclr(sclr),
        .rdreq(rdreq),
        .wrreq(wrreq),
        .data(data),
        .q(algorithm_hold ? lifo_q : fifo_q),
        .empty(algorithm_hold ? lifo_empty : fifo_empty),
        .address_a(maze_addr),
        .data_a(maze_data),
        .wren_a(maze_wren),
        .q_a(maze_cell_code),
        .parent_addr(parent_addr),
        .parent_data(parent_data),
        .parent_wren(parent_wren),
        .parent_q(parent_q),
        .bt_path_len_increment(bt_path_len_increment)
    );
endmodule
