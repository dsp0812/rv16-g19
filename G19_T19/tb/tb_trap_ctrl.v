`default_nettype none
`timescale 1ns/1ps
`include "rv16_defs.vh"

module tb_trap_ctrl;
    reg         mem_valid;
    reg  [15:0] mem_pc;
    reg         mem_exc;
    reg  [3:0]  mem_exc_cause;
    reg  [15:0] mem_exc_tval;
    reg         mem_rd, mem_wr, mem_csr_en, mem_mret;
    reg  [15:0] mem_addr;
    reg         mem_stall;
    reg         lsu_misaligned, mmu_fault, bus_err, csr_illegal;
    reg  [1:0]  priv;
    reg         mstatus_mie;
    reg  [15:0] mie, mip, mtvec, mepc;

    wire        trap_take;
    wire [15:0] trap_cause, trap_tval, trap_epc;
    wire        mret_take, csr_commit, trap_redirect;
    wire [15:0] trap_redirect_pc;
    wire        irq_taken;

    integer errors;

    trap_ctrl dut (
        .mem_valid(mem_valid), .mem_pc(mem_pc),
        .mem_exc(mem_exc), .mem_exc_cause(mem_exc_cause), .mem_exc_tval(mem_exc_tval),
        .mem_rd(mem_rd), .mem_wr(mem_wr), .mem_csr_en(mem_csr_en), .mem_mret(mem_mret),
        .mem_addr(mem_addr), .mem_stall(mem_stall),
        .lsu_misaligned(lsu_misaligned), .mmu_fault(mmu_fault), .bus_err(bus_err), .csr_illegal(csr_illegal),
        .priv(priv), .mstatus_mie(mstatus_mie),
        .mie(mie), .mip(mip), .mtvec(mtvec), .mepc(mepc),
        .trap_take(trap_take), .trap_cause(trap_cause), .trap_tval(trap_tval),
        .trap_epc(trap_epc), .mret_take(mret_take), .csr_commit(csr_commit),
        .trap_redirect(trap_redirect), .trap_redirect_pc(trap_redirect_pc), .irq_taken(irq_taken)
    );

    task clear_inputs;
        begin
            mem_valid = 1'b0; mem_pc = 16'h0020;
            mem_exc = 1'b0; mem_exc_cause = 4'd0; mem_exc_tval = 16'd0;
            mem_rd = 1'b0; mem_wr = 1'b0; mem_csr_en = 1'b0; mem_mret = 1'b0;
            mem_addr = 16'h0104; mem_stall = 1'b0;
            lsu_misaligned = 1'b0; mmu_fault = 1'b0; bus_err = 1'b0; csr_illegal = 1'b0;
            priv = `PRIV_M; mstatus_mie = 1'b1;
            mie = 16'd0; mip = 16'd0; mtvec = 16'h0100; mepc = 16'h0040;
            #1;
        end
    endtask

    task check_cond(input integer test_id, input exp_trap, input [15:0] exp_cause, input [15:0] exp_tval, input exp_irq);
        begin
            #1;
            if (trap_take !== exp_trap || trap_cause !== exp_cause || trap_tval !== exp_tval || irq_taken !== exp_irq) begin
                errors = errors + 1;
                $display("FAIL T19-%0d: got trap=%b cause=%h tval=%h irq=%b", test_id, trap_take, trap_cause, trap_tval, irq_taken);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_trap_ctrl.vcd");
        $dumpvars(0, tb_trap_ctrl);
        errors = 0;

        $display("Running T19-1");
        clear_inputs(); mem_valid = 1'b1; mem_exc = 1'b1; mem_exc_cause = `CAUSE_ILLEGAL; mem_exc_tval = 16'h0000;
        check_cond(1, 1'b1, 16'h0002, 16'h0000, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_rd = 1'b1; lsu_misaligned = 1'b1;
        check_cond(1, 1'b1, 16'h0004, 16'h0104, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_wr = 1'b1; lsu_misaligned = 1'b1;
        check_cond(1, 1'b1, 16'h0006, 16'h0104, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_rd = 1'b1; mmu_fault = 1'b1;
        check_cond(1, 1'b1, 16'h0005, 16'h0104, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_wr = 1'b1; bus_err = 1'b1;
        check_cond(1, 1'b1, 16'h0007, 16'h0104, 1'b0);

        clear_inputs(); mem_valid = 1'b1; csr_illegal = 1'b1;
        check_cond(1, 1'b1, 16'h0002, 16'h0000, 1'b0);

        $display("Running T19-2");
        clear_inputs(); mem_valid = 1'b1; mem_exc = 1'b1; mem_exc_cause = `CAUSE_BREAKPOINT; mem_exc_tval = 16'h0020; lsu_misaligned = 1'b1;
        check_cond(2, 1'b1, 16'h0003, 16'h0020, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_rd = 1'b1; lsu_misaligned = 1'b1; mmu_fault = 1'b1; bus_err = 1'b1; csr_illegal = 1'b1;
        check_cond(2, 1'b1, 16'h0004, 16'h0104, 1'b0);

        $display("Running T19-3");
        clear_inputs(); mem_valid = 1'b1; mie = (16'h1 << `MIE_MTIE) | (16'h1 << `MIE_MEIE); mip = mie;
        check_cond(3, 1'b1, `CAUSE_IRQ_EXT, 16'h0000, 1'b1);

        clear_inputs(); mem_valid = 1'b1; mie = (16'h1 << `MIE_MTIE); mip = (16'h1 << `MIE_MTIE); mstatus_mie = 1'b0;
        check_cond(3, 1'b0, 16'h0000, 16'h0000, 1'b0);

        clear_inputs(); mem_valid = 1'b1; priv = `PRIV_U; mstatus_mie = 1'b0; mie = (16'h1 << `MIE_MTIE); mip = (16'h1 << `MIE_MTIE);
        check_cond(3, 1'b1, `CAUSE_IRQ_TIMER, 16'h0000, 1'b1);

        $display("Running T19-4");
        clear_inputs(); mem_valid = 1'b1; mem_rd = 1'b1; mie = (16'h1 << `MIE_MEIE); mip = (16'h1 << `MIE_MEIE);
        check_cond(4, 1'b0, 16'h0000, 16'h0000, 1'b0);

        clear_inputs(); mem_valid = 1'b1; mem_stall = 1'b1; mie = (16'h1 << `MIE_MEIE); mip = (16'h1 << `MIE_MEIE);
        check_cond(4, 1'b0, 16'h0000, 16'h0000, 1'b0);

        clear_inputs(); mem_valid = 1'b0; mie = (16'h1 << `MIE_MEIE); mip = (16'h1 << `MIE_MEIE);
        check_cond(4, 1'b0, 16'h0000, 16'h0000, 1'b0);

        $display("Running T19-5");
        clear_inputs(); mem_valid = 1'b1; mem_mret = 1'b1; mem_csr_en = 1'b1; csr_illegal = 1'b1;
        #1;
        if (mret_take !== 1'b0 || csr_commit !== 1'b0) errors = errors + 1;

        clear_inputs(); mem_valid = 1'b1; mem_mret = 1'b1; mem_csr_en = 1'b1;
        #1;
        if (mret_take !== 1'b1 || csr_commit !== 1'b1) errors = errors + 1;

        $display("Running T19-6");
        clear_inputs(); mem_valid = 1'b1; csr_illegal = 1'b1;
        #1;
        if (trap_redirect !== 1'b1 || trap_redirect_pc !== 16'h0100) errors = errors + 1;

        clear_inputs(); mem_valid = 1'b1; mem_mret = 1'b1;
        #1;
        if (trap_redirect !== 1'b1 || trap_redirect_pc !== 16'h0040) errors = errors + 1;

        $display("Running T19-7");
        begin : exh_blk
            integer i;
            reg [13:0] v;
            for (i = 0; i < 16384; i = i + 1) begin
                v = i[13:0];
                mem_valid      = v[0];
                mem_exc        = v[1];
                mem_rd         = v[2];
                mem_wr         = v[3];
                mem_csr_en     = v[4];
                mem_mret       = v[5];
                mem_stall      = v[6];
                lsu_misaligned = v[7];
                mmu_fault      = v[8];
                bus_err        = v[9];
                csr_illegal    = v[10];
                mstatus_mie    = v[11];
                priv           = v[12] ? `PRIV_M : `PRIV_U;
                mie            = v[13] ? 16'h0880 : 16'h0000;
                mip            = 16'h0880;
                mem_pc         = 16'h0020;
                mem_addr       = 16'h0104;
                mem_exc_cause  = `CAUSE_BREAKPOINT;
                mem_exc_tval   = 16'h0020;
                mtvec          = 16'h0100;
                mepc           = 16'h0040;
                #1;
                if (trap_take === 1'bx || mret_take === 1'bx || csr_commit === 1'bx || trap_redirect === 1'bx)
                    errors = errors + 1;
            end
        end


        $display("Running T19-8");
        clear_inputs(); mem_valid = 1'b1; mem_pc = 16'h0088; mem_mret = 1'b1; mepc = 16'h0060;
        #1;
        if (mret_take !== 1'b1 || trap_redirect !== 1'b1 || trap_redirect_pc !== 16'h0060 || trap_epc !== 16'h0088 || csr_commit !== 1'b0) begin
            $display("FAIL T19-8a: mret=%b redir=%b pc=%h epc=%h csr=%b", mret_take, trap_redirect, trap_redirect_pc, trap_epc, csr_commit);
            errors = errors + 1;
        end

        clear_inputs(); mem_valid = 1'b1; mem_pc = 16'h0090; mem_csr_en = 1'b1; mtvec = 16'h0120;
        #1;
        if (csr_commit !== 1'b1 || trap_take !== 1'b0 || trap_redirect !== 1'b0 || trap_epc !== 16'h0090) begin
            $display("FAIL T19-8b: csr=%b trap=%b redir=%b epc=%h", csr_commit, trap_take, trap_redirect, trap_epc);
            errors = errors + 1;
        end

        clear_inputs(); mem_valid = 1'b1; mem_pc = 16'h0098; mem_mret = 1'b1; mem_csr_en = 1'b1; mem_exc = 1'b1; mem_exc_cause = `CAUSE_BREAKPOINT; mtvec = 16'h0140; mepc = 16'h0070;
        #1;
        if (trap_take !== 1'b1 || mret_take !== 1'b0 || csr_commit !== 1'b0 || trap_redirect !== 1'b1 || trap_redirect_pc !== 16'h0140) begin
            $display("FAIL T19-8c: trap=%b mret=%b csr=%b redir=%b pc=%h", trap_take, mret_take, csr_commit, trap_redirect, trap_redirect_pc);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule
`default_nettype wire
