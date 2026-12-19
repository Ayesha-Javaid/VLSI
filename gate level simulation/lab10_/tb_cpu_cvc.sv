`timescale 1ns / 100ps

module cpu_test;

reg            rst_;
reg [12*8:1]   testfile;
reg [31:0]     test_number;
reg            halted_flag;

wire clk, alu_clk, cntrl_clk, fetch, halt;
wire load_ir;

`define PERIOD 10
reg master_clk = 1'b1;

reg [3:0] count;
wire s0, s1, s2;

always
    #(`PERIOD/2) master_clk = ~master_clk;

always @(posedge master_clk or negedge rst_)
   if (~rst_)
     count <= 3'b0;
   else
     count <= count + 1;

assign cntrl_clk = ~count[0];
assign clk  = count[1];
assign fetch = ~count[3];
assign alu_clk = ~(count == 4'hc);

cpu     cpu1    (
                .halt  (halt  ),
                .load_ir(load_ir),
                .clk   (clk   ),
                .alu_clk   (alu_clk),
                .cntrl_clk   (cntrl_clk),
                .fetch (fetch ),
                .rst_  (rst_  )
                );

`ifdef SDF_TEST
initial
begin
$sdf_annotate("delays_physical.sdf",cpu_test.cpu1,,"sdf.log","MAXIMUM");
end
`endif

  initial
    cpu_test.cpu1.sram_macro0.mem[0] = 8'h00;
assign s0 = cpu_test.cpu1.\cntl.state[0] ;
assign s1 = cpu_test.cpu1.\cntl.state[1] ;
assign s2 = cpu_test.cpu1.\cntl.state[2] ;

initial
  $monitor("T=%t  rst_=%b  halt=%b  load_ir=%b  state=%b",
           $time, rst_, halt, load_ir, {s2, s1, s0});

  initial
  begin
    $dumpfile("cpu_test.vcd");
    $dumpvars(0, cpu_test);
  end

  initial
    $timeformat ( -9, 1, " ns", 12 );

  `define HALT_TIMEOUT 100000

  initial
    forever
      begin
        test_number = 1;

        rst_ = 1;
        repeat (2) @(negedge master_clk);
        rst_ = 0;
        repeat (2) @(negedge master_clk);
        rst_ = 1;

        halted_flag = 0;

        begin : wait_for_halt_or_timeout
          fork
            begin
              @(posedge halt);
              halted_flag = 1;
              $display ( "%t    Halt asserted.", $time );
              disable wait_for_halt_or_timeout;
            end
            begin
              #(`HALT_TIMEOUT);
              $display ( "%t    TIMEOUT: halt never asserted within %0d ns.",
                          $time, `HALT_TIMEOUT );
              disable wait_for_halt_or_timeout;
            end
          join
        end

        if ( halted_flag )
          $display ( "\nCPU TEST %0d PASSED (halt asserted at %t)",
                      test_number, $time );
        else
          $display ( "\nCPU TEST %0d FAILED (timed out waiting for halt)",
                      test_number );

        $finish;
      end

endmodule