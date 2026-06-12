module Mux(
    input  In0,
    input  In1,
    input  S,
    output Out
    );
wire w1,w2;
and(w1, ~S, In0);
and(w2,  S, In1);
or (Out, w1, w2);
endmodule


module HalfAdder(
    input A,
    input B,
    output S,
    output C
    );
xor(S, A, B);
and(C, A, B);
endmodule


module FullAdder(
    input A,
    input B,
    input Cin,
    output S,
    output Cout
    );
wire w1, w2, w3;
xor(w1, A, B);
xor(S, w1, Cin);
and(w2, w1, Cin);
and(w3, A, B);
or(Cout, w3, w2);
endmodule


module HalfSubtractor(
    input A,
    input B,
    output D,
    output Bout
    );
xor(D, A, B);
and(Bout, ~A, B);
endmodule


module FullSubtractor(
    input A,
    input B,
    input Bin,
    output D,
    output Bout
    );
wire w1;
assign D = A ^ B ^ Bin;
// Bout = (~A & B) | (Bin & ~(A ^ B))
assign Bout = ((~A) & B) | (Bin & (~(A ^ B)));
endmodule


module Subtractor_8Bit(
    input  [7:0] A,
    input  [7:0] B,
    output [7:0] D,
    output      Bout
    );
wire [7:0] w;

HalfSubtractor H1(A[0], B[0], D[0], w[0]);
FullSubtractor F1(A[1], B[1], w[0], D[1], w[1]);
FullSubtractor F2(A[2], B[2], w[1], D[2], w[2]);
FullSubtractor F3(A[3], B[3], w[2], D[3], w[3]);
FullSubtractor F4(A[4], B[4], w[3], D[4], w[4]);
FullSubtractor F5(A[5], B[5], w[4], D[5], w[5]);
FullSubtractor F6(A[6], B[6], w[5], D[6], w[6]);
FullSubtractor F7(A[7], B[7], w[6], D[7], w[7]);

assign Bout = w[7];
endmodule


module Complement2s(
    input  [7:0] A,
    output [7:0] Out
    );
wire [7:0] w;
assign w = ~A;            // one's complement
// add 1
wire [7:0] c;
HalfAdder H0(w[0], 1'b1, Out[0], c[0]);
genvar i;
generate
  for (i=1; i<8; i=i+1) begin : comp_add
    FullAdder F(w[i], 1'b0, c[i-1], Out[i], c[i]);
  end
endgenerate
endmodule


module Sub_Result(
    input  [7:0] A,
    input  [7:0] B,
    output [7:0] Out,
    output      b
    );
wire [7:0] d;
wire [7:0] d1;
wire bor;
Subtractor_8Bit S(A, B, d, bor);
Complement2s C(d, d1);
assign Out = (bor == 1'b1) ? d1 : d;
assign b = bor;
endmodule


module Mux_8(
    input  [7:0] A,
    input  [7:0] B,
    input       C,
    output [7:0] Out
    );
genvar j;
generate
  for (j=0; j<8; j=j+1) begin : mux8
    Mux m(A[j], B[j], C, Out[j]);
  end
endgenerate
endmodule


module Mux24(
    input  [23:0] A,
    input  [23:0] B,
    input         S,
    output [23:0] Out
    );
genvar i;
generate
  for (i=0; i<24; i=i+1) begin : mux24_gen
    Mux m(A[i], B[i], S, Out[i]);
  end
endgenerate
endmodule


module Adder_24Bit(
    input  [23:0] A,
    input  [23:0] B,
    output [23:0] Out,
    output       Cout
    );
wire [23:0] Cin;
HalfAdder H1(A[0], B[0], Out[0], Cin[0]);
genvar j;
generate
  for (j=1; j<24; j=j+1) begin : fa_chain
    FullAdder F(A[j], B[j], Cin[j-1], Out[j], Cin[j]);
  end
endgenerate
assign Cout = Cin[23];
endmodule


module ControlledIncrementor(
    input        A,       // control to add 1 if A == 1
    input  [7:0] Z,
    output [7:0] Out
    );
wire [7:0] w;
wire [7:0] Cin;
assign w = {8{A}}; // if A==1 then w = 8'b111.. else 0

HalfAdder H0(Z[0], w[0], Out[0], Cin[0]);
genvar k;
generate
  for (k=1; k<8; k=k+1) begin : inc_chain
    FullAdder F(Z[k], w[k], Cin[k-1], Out[k], Cin[k]);
  end
endgenerate
endmodule


// Right barrel shifter for 24-bit word (shifts right by 0..23)
module BarrelShifter(
    input  [23:0] In,
    output [23:0] Out,
    input  [4:0]  Shift   // binary shift amount (0..23)
    );
wire [23:0] stage0;
wire [23:0] stage1;
wire [23:0] stage2;
wire [23:0] stage3;
genvar s0, s1, s2, s3;

// stage0: shift by 1 (if Shift[0]==1)
generate
  for (s0=0; s0<23; s0=s0+1) begin : st0
    Mux m0(In[s0], In[s0+1], Shift[0], stage0[s0]);
  end
  // last bit becomes 0 when shifted
  Mux m0_last(In[23], 1'b0, Shift[0], stage0[23]);
endgenerate

// stage1: shift by 2 (if Shift[1]==1)
generate
  for (s1=0; s1<22; s1=s1+1) begin : st1
    Mux m1(stage0[s1], stage0[s1+2], Shift[1], stage1[s1]);
  end
  Mux m1_22(stage0[22], 1'b0, Shift[1], stage1[22]);
  Mux m1_23(stage0[23], 1'b0, Shift[1], stage1[23]);
endgenerate

// stage2: shift by 4 (if Shift[2]==1)
generate
  for (s2=0; s2<20; s2=s2+1) begin : st2
    Mux m2(stage1[s2], stage1[s2+4], Shift[2], stage2[s2]);
  end
  for (s2=20; s2<24; s2=s2+1) begin : st2_tail
    Mux m2_tail(stage1[s2], 1'b0, Shift[2], stage2[s2]);
  end
endgenerate

// stage3: shift by 8 (if Shift[3]==1)
generate
  for (s3=0; s3<16; s3=s3+1) begin : st3
    Mux m3(stage2[s3], stage2[s3+8], Shift[3], stage3[s3]);
  end
  for (s3=16; s3<24; s3=s3+1) begin : st3_tail
    Mux m3_tail(stage2[s3], 1'b0, Shift[3], stage3[s3]);
  end
endgenerate

// final stage: shift by 16 (if Shift[4]==1)
generate
  for (s0=0; s0<8; s0=s0+1) begin : st4
    Mux m4(stage3[s0], stage3[s0+16], Shift[4], Out[s0]);
  end
  for (s0=8; s0<24; s0=s0+1) begin : st4_tail
    Mux m4_tail(stage3[s0], 1'b0, Shift[4], Out[s0]);
  end
endgenerate

endmodule


// Floating point adder (single-precision style inputs/outputs)
module FloatingPointAdder(
    input  [31:0] A,
    input  [31:0] B,
    output [31:0] Out
    );

wire [22:0] MA; 
wire [22:0] MB; 
wire [7:0]  EA; 
wire [7:0]  EB;

assign MA = A[22:0];
assign MB = B[22:0];
assign EA = A[30:23];
assign EB = B[30:23];

// Form 24-bit mantissas with implicit leading 1
wire [23:0] MA24 = {1'b1, MA};
wire [23:0] MB24 = {1'b1, MB};

// exponent difference and borrow
wire [7:0] Modulo;
wire Borrow;
Sub_Result subtract(EA, EB, Modulo, Borrow);

// inputs to right shifter and adder (24-bit)
wire [23:0] mux1out;
wire [23:0] mux2out;
Mux24 rightshiftertop(MB24, MA24, Borrow, mux1out); // choose the mantissa with smaller exponent to shift
Mux24 addertop(MA24, MB24, Borrow, mux2out);       // other mantissa (aligned)

// shift amount (lower 5 bits of Modulo)
wire [4:0] shiftdiff;
assign shiftdiff = Modulo[4:0];

// right shift the smaller mantissa by shiftdiff
wire [23:0] outshift;
BarrelShifter rightshift(mux1out, outshift, shiftdiff);

// 24-bit adder (adds aligned mantissas)
wire [23:0] adderout;
wire cout;
Adder_24Bit A1(mux2out, outshift, adderout, cout);

// pick max exponent
wire [7:0] maxexp;
Mux_8 expmax(EA, EB, Borrow, maxexp);

// if carry from adder, increment exponent
wire [7:0] expfinal;
ControlledIncrementor finexp(cout, maxexp, expfinal);

// if carry, normalize by shifting right by 1
wire [4:0] select;
assign select = {4'b0000, cout}; // shift by 1 only when cout==1

wire [23:0] finalM;
BarrelShifter finalshifter(adderout, finalM, select);

// assemble result (assume positive results; sign handling not implemented)
assign Out[31]   = 1'b0;
assign Out[30:23]= expfinal;
assign Out[22:0] = finalM[22:0];

endmodule
