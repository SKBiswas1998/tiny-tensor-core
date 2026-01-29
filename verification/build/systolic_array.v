`timescale 1ns/1ns
module processing_element(input wire clk,input wire rst_n,input wire enable,input wire clear_acc,input wire signed[7:0]weight_in,input wire weight_load,output wire signed[7:0]weight_out,input wire signed[7:0]act_in,output wire signed[7:0]act_out,input wire signed[31:0]psum_in,output wire signed[31:0]psum_out);
reg signed[7:0]weight_reg,act_reg;reg signed[31:0]acc_reg;wire signed[15:0]product;assign product=weight_reg*act_reg;
always@(posedge clk or negedge rst_n)begin if(!rst_n)begin weight_reg<=0;act_reg<=0;acc_reg<=0;end else if(enable)begin if(weight_load)weight_reg<=weight_in;act_reg<=act_in;if(clear_acc)acc_reg<=0;else acc_reg<=psum_in+product;end end
assign weight_out=weight_reg;assign act_out=act_reg;assign psum_out=acc_reg;endmodule
module systolic_array_4x4(input wire clk,input wire rst_n,input wire enable,input wire clear_acc,input wire weight_load,input wire signed[7:0]weight_col0,weight_col1,weight_col2,weight_col3,input wire signed[7:0]act_row0,act_row1,act_row2,act_row3,output wire signed[31:0]result_col0,result_col1,result_col2,result_col3);
wire signed[7:0]w_0_0,w_0_1,w_0_2,w_0_3,w_1_0,w_1_1,w_1_2,w_1_3,w_2_0,w_2_1,w_2_2,w_2_3,w_3_0,w_3_1,w_3_2,w_3_3;
wire signed[7:0]a_0_0,a_0_1,a_0_2,a_0_3,a_1_0,a_1_1,a_1_2,a_1_3,a_2_0,a_2_1,a_2_2,a_2_3,a_3_0,a_3_1,a_3_2,a_3_3;
wire signed[31:0]p_0_0,p_0_1,p_0_2,p_0_3,p_1_0,p_1_1,p_1_2,p_1_3,p_2_0,p_2_1,p_2_2,p_2_3,p_3_0,p_3_1,p_3_2,p_3_3;
processing_element pe_0_0(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(weight_col0),.weight_load(weight_load),.weight_out(w_0_0),.act_in(act_row0),.act_out(a_0_0),.psum_in(32'sd0),.psum_out(p_0_0));
processing_element pe_0_1(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(weight_col1),.weight_load(weight_load),.weight_out(w_0_1),.act_in(a_0_0),.act_out(a_0_1),.psum_in(32'sd0),.psum_out(p_0_1));
processing_element pe_0_2(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(weight_col2),.weight_load(weight_load),.weight_out(w_0_2),.act_in(a_0_1),.act_out(a_0_2),.psum_in(32'sd0),.psum_out(p_0_2));
processing_element pe_0_3(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(weight_col3),.weight_load(weight_load),.weight_out(w_0_3),.act_in(a_0_2),.act_out(a_0_3),.psum_in(32'sd0),.psum_out(p_0_3));
processing_element pe_1_0(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_0_0),.weight_load(weight_load),.weight_out(w_1_0),.act_in(act_row1),.act_out(a_1_0),.psum_in(p_0_0),.psum_out(p_1_0));
processing_element pe_1_1(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_0_1),.weight_load(weight_load),.weight_out(w_1_1),.act_in(a_1_0),.act_out(a_1_1),.psum_in(p_0_1),.psum_out(p_1_1));
processing_element pe_1_2(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_0_2),.weight_load(weight_load),.weight_out(w_1_2),.act_in(a_1_1),.act_out(a_1_2),.psum_in(p_0_2),.psum_out(p_1_2));
processing_element pe_1_3(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_0_3),.weight_load(weight_load),.weight_out(w_1_3),.act_in(a_1_2),.act_out(a_1_3),.psum_in(p_0_3),.psum_out(p_1_3));
processing_element pe_2_0(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_1_0),.weight_load(weight_load),.weight_out(w_2_0),.act_in(act_row2),.act_out(a_2_0),.psum_in(p_1_0),.psum_out(p_2_0));
processing_element pe_2_1(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_1_1),.weight_load(weight_load),.weight_out(w_2_1),.act_in(a_2_0),.act_out(a_2_1),.psum_in(p_1_1),.psum_out(p_2_1));
processing_element pe_2_2(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_1_2),.weight_load(weight_load),.weight_out(w_2_2),.act_in(a_2_1),.act_out(a_2_2),.psum_in(p_1_2),.psum_out(p_2_2));
processing_element pe_2_3(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_1_3),.weight_load(weight_load),.weight_out(w_2_3),.act_in(a_2_2),.act_out(a_2_3),.psum_in(p_1_3),.psum_out(p_2_3));
processing_element pe_3_0(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_2_0),.weight_load(weight_load),.weight_out(w_3_0),.act_in(act_row3),.act_out(a_3_0),.psum_in(p_2_0),.psum_out(p_3_0));
processing_element pe_3_1(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_2_1),.weight_load(weight_load),.weight_out(w_3_1),.act_in(a_3_0),.act_out(a_3_1),.psum_in(p_2_1),.psum_out(p_3_1));
processing_element pe_3_2(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_2_2),.weight_load(weight_load),.weight_out(w_3_2),.act_in(a_3_1),.act_out(a_3_2),.psum_in(p_2_2),.psum_out(p_3_2));
processing_element pe_3_3(.clk(clk),.rst_n(rst_n),.enable(enable),.clear_acc(clear_acc),.weight_in(w_2_3),.weight_load(weight_load),.weight_out(w_3_3),.act_in(a_3_2),.act_out(a_3_3),.psum_in(p_2_3),.psum_out(p_3_3));
assign result_col0=p_3_0;assign result_col1=p_3_1;assign result_col2=p_3_2;assign result_col3=p_3_3;endmodule
