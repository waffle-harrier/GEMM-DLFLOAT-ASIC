`timescale 1ns/1ps
module controller #(
    parameter int N        = 2,
    parameter int PIPE_LAT = 1      // PE multiply-register latency (see pe.sv)
)(
    input  logic clk,
    input  logic rst,
    input  logic start,
    output logic clear,
    output logic running,           // high for 3N-2 feed cycles + PIPE_LAT drain cycles
    output logic done
);
    typedef enum logic [1:0] {IDLE, CLEAR_ACC, COMPUTE, DONE_STATE} state_t;
    state_t state, next_state;
    int cycle_count;

    localparam int FEED_CYCLES    = (3 * N) - 2;
    localparam int COMPUTE_CYCLES = FEED_CYCLES + PIPE_LAT;   // changed vs. INT design

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            cycle_count <= 0;
        end else begin
            state <= next_state;
            cycle_count <= (state == COMPUTE) ? cycle_count + 1 : 0;
        end
    end

    always_comb begin
        next_state = state;
        clear = 1'b0; running = 1'b0; done = 1'b0;
        case (state)
            IDLE:       if (start) next_state = CLEAR_ACC;
            CLEAR_ACC:  begin clear = 1'b1; next_state = COMPUTE; end
            COMPUTE:    begin running = 1'b1;
                              if (cycle_count == COMPUTE_CYCLES - 1) next_state = DONE_STATE; end
            DONE_STATE: begin done = 1'b1; next_state = IDLE; end
        endcase
    end

`ifdef FORMAL
    // ---- properties (SymbiYosys / JasperGold) ----
    logic f_init = 1'b1;
    always_ff @(posedge clk) f_init <= 1'b0;
    always_comb if (f_init) assume (rst);          // start in reset

    always_comb if (!f_init) begin
        assert (!(running && done));
        assert (!(clear && running));
        assert (!(clear && done));
        assert (state != COMPUTE || (cycle_count >= 0 && cycle_count < COMPUTE_CYCLES));
        assert (running == (state == COMPUTE));
    end
    always_ff @(posedge clk) if (!f_init && !$past(rst)) begin
        if ($past(state) == IDLE && !$past(start)) assert (state == IDLE);          // no spurious start
        if ($past(state) == DONE_STATE)            assert (state == IDLE);          // done is a 1-cycle pulse
        if ($past(clear))                          assert (state == COMPUTE);       // clear -> compute
    end
    // Procedural equivalent of the two concurrent SVA properties.
    // A start must produce done exactly COMPUTE_CYCLES+2 clocks later.
    logic f_latency_pending;
    integer f_latency_count;

    always_ff @(posedge clk) begin
        if (rst) begin
            f_latency_pending <= 1'b0;
            f_latency_count <= 0;
        end else if (!f_init) begin
            if (!f_latency_pending && state == IDLE && start) begin
                f_latency_pending <= 1'b1;
                f_latency_count <= 1;
            end else if (f_latency_pending) begin
                if (f_latency_count == COMPUTE_CYCLES + 2) begin
                    assert (done);
                    f_latency_pending <= 1'b0;
                    f_latency_count <= 0;
                end else begin
                    assert (!done);
                    f_latency_count <= f_latency_count + 1;
                end
            end

            // A done pulse must correspond to a previously accepted start
            // and occur at the exact expected latency.
            if (done) begin
                assert (f_latency_pending);
                assert (f_latency_count == COMPUTE_CYCLES + 2);
            end
        end
    end
`endif
endmodule
