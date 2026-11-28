module lifo_1024x10 (
	clock,
	data, // value to add to stack
	rdreq, // 1 = remove the newest entry (top) on this clock edge (pop)
	sclr, // synchronous clear (active high)
	wrreq, // 1 = add data on this clock edge (push)
	empty,
	full,
	q, // the value that was read
	usedw); // number of entries in the stack

    input clock, rdreq, sclr, wrreq;
    input [9:0] data;
    output empty, full;
    output [9:0] q;
    output [9:0] usedw;

    // sp: number of entries = the next free slot; the top is at sp - 1
    // 11 bits, so that full (1024) and empty (0) are different
    reg [10:0] sp;

    always @(posedge clock) begin
        if (sclr)       sp <= 11'd0;
        else if (wrreq) sp <= sp + 11'd1;
        else if (rdreq) sp <= sp - 11'd1;
    end

    assign empty = (sp == 11'd0);
    assign full  = (sp == 11'd1024);
    assign usedw = sp[9:0];

    // push writes the next free slot, pop reads the top; the RAM registers both on the clock edge
    wire [10:0] top = sp - 11'd1;
    wire [9:0] address = wrreq ? sp[9:0] : top[9:0];
    wire wren = wrreq & ~sclr;

    // 1-port RAM, q unregistered: q is valid the cycle after the address
    ram_1024x10 ram (
        .address(address),
        .clock(clock),
        .data(data),
        .wren(wren),
        .q(q)
    );

endmodule
