module Test;
  // Inputs
  reg [31:0] A;
  reg [31:0] B;
  // Outputs
  wire [31:0] Out;

  // Instantiate the Unit Under Test (UUT)
  FloatingPointAdder uut (
    .A(A),
    .B(B),
    .Out(Out)
  );

  initial begin
    // Initialize Inputs
    A = 0;
    B = 0;
    #200;
    A = 32'b01000001001101100000000000000001; // 11.375
    B = 32'b01000000101100100000010000011011; // 5.56300
    $display("A=%b B=%b Out=%b", A, B, Out);

    #200;
    A = 32'b01000010011011111110101110000101; // 59.979
    B = 32'b01000000110100000000000000000000; // 6.5
    $display("A=%b B=%b Out=%b", A, B, Out);

    #200;
    A = 32'b01000100011110100010000000000000; // 1000.5
    B = 32'b01000100011101010110100111011011; // 981.654
    $display("A=%b B=%b Out=%b", A, B, Out);

    #200;
    A = 32'b01000100000010010111111100101011; // 549.987
    B = 32'b01000000101100100000010000011001; // 5.563
    $display("A=%b B=%b Out=%b", A, B, Out);

    #200 $finish;
  end
endmodule
