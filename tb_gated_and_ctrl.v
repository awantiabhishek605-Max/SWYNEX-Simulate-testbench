// tb_gated_and_ctrl.v -- self-checking testbench (Task 03). DUT-agnostic: any module named gated_and_ctrl.
// Three independent checks:
//  A) CSV-driven: expected_output from the supplied file vs DUT observed (+ result CSV written)
//  B) Exhaustive: all 16 input combinations vs an in-testbench reference model
//  C) Data sanity: CSV expected_output vs reference model (flags a wrong row in the data itself)
// Missing fields arrive as 'x' (never silently replaced). Prints "RESULT: PASS" / "RESULT: FAIL".
`timescale 1ns/1ps
module tb_gated_and_ctrl;
    reg reset, enable, a, b; wire out;
    gated_and_ctrl dut(.reset(reset),.enable(enable),.input_a(a),.input_b(b),.out(out));

    reg [1023:0] vecfile, outfile;
    integer fd, ofd, n, total, pass, fail, dfail, efail, i;
    reg [8*8-1:0] id, sr, se, sa, sb, sx;
    reg ok, exp_bit; reg exp_is_notout1; reg model;

    function bitv(input [8*8-1:0] s);       // "0"/"1" -> bit, anything else (incl. "x") -> x
        begin
            if (s[7:0]==8'h30 && s[15:8]==0) bitv = 1'b0;
            else if (s[7:0]==8'h31 && s[15:8]==0) bitv = 1'b1;
            else bitv = 1'bx;
        end
    endfunction
    function refmodel(input r, input e, input x, input y);   // reference model (spec from truth table)
        begin refmodel = (r==1'b0) && (e==1'b1) && (x==1'b1) && (y==1'b1); end
    endfunction

    initial begin
        if (!$value$plusargs("VEC=%s", vecfile)) vecfile = "results/practice.vec";
        if (!$value$plusargs("OUT=%s", outfile)) outfile = "results/observed.csv";
        $dumpfile("results/wave.vcd"); $dumpvars(0, tb_gated_and_ctrl);
        total=0; pass=0; fail=0; dfail=0; efail=0;

        // ---- A) CSV-driven comparison ----
        fd = $fopen(vecfile, "r"); ofd = $fopen(outfile, "w");
        if (fd==0 || ofd==0) begin $display("ERROR: cannot open files"); $display("RESULT: FAIL"); $finish; end
        $fdisplay(ofd, "case_id,reset,enable,input_a,input_b,expected_output,observed_output,status");
        $display("--- A) CSV-driven comparison (%0s) ---", vecfile);
        while (!$feof(fd)) begin
            n = $fscanf(fd, "%s %s %s %s %s %s\n", id, sr, se, sa, sb, sx);
            if (n==6) begin
                reset=bitv(sr); enable=bitv(se); a=bitv(sa); b=bitv(sb);
                #5;
                exp_is_notout1 = (sx == "NOTOUT1");
                if (exp_is_notout1) ok = (out !== 1'b1);
                else                ok = (out === bitv(sx));
                total=total+1; if (ok) pass=pass+1; else fail=fail+1;
                $display("%0s | rst=%b en=%b a=%b b=%b | expected=%0s observed=%b | %0s",
                         id, reset, enable, a, b, sx, out, ok?"PASS":"FAIL");
                $fdisplay(ofd, "%0s,%b,%b,%b,%b,%0s,%b,%0s", id, reset, enable, a, b, sx, out, ok?"PASS":"FAIL");
                // ---- C) data sanity: expected column vs reference model (only fully-defined rows) ----
                if (!exp_is_notout1 && ^{reset,enable,a,b} !== 1'bx) begin
                    model = refmodel(reset,enable,a,b);
                    if (bitv(sx) !== model) begin
                        dfail = dfail+1;
                        $display("  DATA-CHECK: %0s expected_output=%0s disagrees with reference model=%b", id, sx, model);
                    end
                end
                #5;
            end
        end
        $fclose(fd); $fclose(ofd);

        // ---- B) exhaustive check vs reference model ----
        $display("--- B) exhaustive 16-combination check vs reference model ---");
        for (i=0; i<16; i=i+1) begin
            {reset,enable,a,b} = i[3:0]; #5;
            if (out !== refmodel(reset,enable,a,b)) begin
                efail = efail+1;
                $display("EXH FAIL: rst=%b en=%b a=%b b=%b observed=%b model=%b", reset,enable,a,b,out,refmodel(reset,enable,a,b));
            end
            #5;
        end
        $display("exhaustive: 16 combinations, %0d mismatches", efail);

        $display("SUMMARY: csv_total=%0d csv_pass=%0d csv_fail=%0d exhaustive_fail=%0d data_check_fail=%0d",
                 total, pass, fail, efail, dfail);
        if (fail==0 && efail==0 && dfail==0 && total>0) $display("RESULT: PASS");
        else                                            $display("RESULT: FAIL");
        $finish;
    end
endmodule
