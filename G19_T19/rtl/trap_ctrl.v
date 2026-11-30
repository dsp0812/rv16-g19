`default_nettype none
`include "rv16_defs.vh"

module trap_ctrl (
    input  wire        mem_valid,
    input  wire [15:0] mem_pc,
    input  wire        mem_exc,
    input  wire [3:0]  mem_exc_cause,
    input  wire [15:0] mem_exc_tval,
    input  wire        mem_rd, mem_wr, mem_csr_en, mem_mret,
    input  wire [15:0] mem_addr,
    input  wire        mem_stall,
    input  wire        lsu_misaligned, mmu_fault, bus_err, csr_illegal,
    input  wire [1:0]  priv,
    input  wire        mstatus_mie,
    /* verilator lint_off UNUSEDSIGNAL */
    input  wire [15:0] mie, mip,
    /* verilator lint_on UNUSEDSIGNAL */
    input  wire [15:0] mtvec, mepc,
    output reg         trap_take,
    output reg  [15:0] trap_cause, trap_tval,
    output wire [15:0] trap_epc,
    output wire        mret_take,
    output wire        csr_commit,
    output wire        trap_redirect,
    output wire [15:0] trap_redirect_pc,
    output reg         irq_taken
);
    wire        meip_en;
    wire        mtip_en;
    wire        irq_global_en;
    wire        irq_eligible;

    assign meip_en       = mip[`MIE_MEIE] && mie[`MIE_MEIE];
    assign mtip_en       = mip[`MIE_MTIE] && mie[`MIE_MTIE];
    assign irq_global_en = (priv == `PRIV_U) || ((priv == `PRIV_M) && mstatus_mie);
    assign irq_eligible  = mem_valid && !mem_rd && !mem_wr && !mem_mret && !mem_stall && irq_global_en;

    always @* begin
        trap_take  = 1'b0;
        trap_cause = 16'd0;
        trap_tval  = 16'd0;
        irq_taken  = 1'b0;

        if (mem_valid) begin
            if (mem_exc) begin
                trap_take  = 1'b1;
                trap_cause = {12'd0, mem_exc_cause};
                trap_tval  = mem_exc_tval;
            end else if (lsu_misaligned) begin
                trap_take  = 1'b1;
                trap_cause = {12'd0, (mem_wr ? `CAUSE_MISALIGNED_STORE : `CAUSE_MISALIGNED_LOAD)};
                trap_tval  = mem_addr;
            end else if (mmu_fault) begin
                trap_take  = 1'b1;
                trap_cause = {12'd0, (mem_wr ? `CAUSE_STORE_FAULT : `CAUSE_LOAD_FAULT)};
                trap_tval  = mem_addr;
            end else if (bus_err) begin
                trap_take  = 1'b1;
                trap_cause = {12'd0, (mem_wr ? `CAUSE_STORE_FAULT : `CAUSE_LOAD_FAULT)};
                trap_tval  = mem_addr;
            end else if (csr_illegal) begin
                trap_take  = 1'b1;
                trap_cause = {12'd0, `CAUSE_ILLEGAL};
                trap_tval  = 16'd0;
            end else if (irq_eligible && meip_en) begin
                trap_take  = 1'b1;
                trap_cause = `CAUSE_IRQ_EXT;
                trap_tval  = 16'd0;
                irq_taken  = 1'b1;
            end else if (irq_eligible && mtip_en) begin
                trap_take  = 1'b1;
                trap_cause = `CAUSE_IRQ_TIMER;
                trap_tval  = 16'd0;
                irq_taken  = 1'b1;
            end
        end
    end

    assign trap_epc         = mem_pc;
    assign mret_take        = mem_valid && mem_mret && !trap_take;
    assign csr_commit       = mem_valid && mem_csr_en && !trap_take;
    assign trap_redirect    = trap_take || mret_take;
    assign trap_redirect_pc = trap_take ? mtvec : mepc;
endmodule

`default_nettype wire
