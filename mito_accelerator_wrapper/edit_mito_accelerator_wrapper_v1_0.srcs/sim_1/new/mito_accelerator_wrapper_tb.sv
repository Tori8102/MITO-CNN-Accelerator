`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2024 10:27:13 PM
// Design Name: 
// Module Name: mito_accelerator_wrapper_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1 ns / 1 ps

module mito_accelerator_wrapper_tb;

// Parameters
parameter integer C_S00_AXI_DATA_WIDTH = 32;
parameter integer C_S00_AXI_ADDR_WIDTH = 6;

// Inputs
reg s00_axi_aclk;
reg s00_axi_aresetn;
reg [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_awaddr;
reg [2 : 0] s00_axi_awprot;
reg s00_axi_awvalid;
reg [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_wdata;
reg [(C_S00_AXI_DATA_WIDTH/8)-1 : 0] s00_axi_wstrb;
reg s00_axi_wvalid;
reg s00_axi_bready;
reg [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_araddr;
reg [2 : 0] s00_axi_arprot;
reg s00_axi_arvalid;
reg s00_axi_rready;

// Outputs
wire s00_axi_awready;
wire s00_axi_wready;
wire [1 : 0] s00_axi_bresp;
wire s00_axi_bvalid;
wire s00_axi_arready;
wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_rdata;
wire [1 : 0] s00_axi_rresp;
wire s00_axi_rvalid;

// Instantiate the Unit Under Test (UUT)
mito_accelerator_wrapper # (
    .C_S00_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
    .C_S00_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
) uut (
    .s00_axi_aclk(s00_axi_aclk),
    .s00_axi_aresetn(s00_axi_aresetn),
    .s00_axi_awaddr(s00_axi_awaddr),
    .s00_axi_awprot(s00_axi_awprot),
    .s00_axi_awvalid(s00_axi_awvalid),
    .s00_axi_awready(s00_axi_awready),
    .s00_axi_wdata(s00_axi_wdata),
    .s00_axi_wstrb(s00_axi_wstrb),
    .s00_axi_wvalid(s00_axi_wvalid),
    .s00_axi_wready(s00_axi_wready),
    .s00_axi_bresp(s00_axi_bresp),
    .s00_axi_bvalid(s00_axi_bvalid),
    .s00_axi_bready(s00_axi_bready),
    .s00_axi_araddr(s00_axi_araddr),
    .s00_axi_arprot(s00_axi_arprot),
    .s00_axi_arvalid(s00_axi_arvalid),
    .s00_axi_arready(s00_axi_arready),
    .s00_axi_rdata(s00_axi_rdata),
    .s00_axi_rresp(s00_axi_rresp),
    .s00_axi_rvalid(s00_axi_rvalid),
    .s00_axi_rready(s00_axi_rready)
);

initial begin
    // Initialize Inputs
    s00_axi_aclk = 0;
    s00_axi_aresetn = 0;
    s00_axi_awaddr = 0;
    s00_axi_awprot = 0;
    s00_axi_awvalid = 0;
    s00_axi_wdata = 0;
    s00_axi_wstrb = 0;
    s00_axi_wvalid = 0;
    s00_axi_bready = 0;
    s00_axi_araddr = 0;
    s00_axi_arprot = 0;
    s00_axi_arvalid = 0;
    s00_axi_rready = 0;

    // Wait 100 ns for global reset to finish
    #100;
    
    // Add stimulus here
    s00_axi_aresetn = 1;
    #10;
    
    // Write transaction
    s00_axi_awaddr = 6'b000001;
    s00_axi_awvalid = 1;
    s00_axi_wdata = 32'hDEADBEEF;
    s00_axi_wvalid = 1;
    s00_axi_wstrb = 4'b1111;
    #10;
    s00_axi_awvalid = 0;
    s00_axi_wvalid = 0;
    
    // Wait for write response
    while (!s00_axi_bvalid) #10;
    s00_axi_bready = 1;
    #10;
    s00_axi_bready = 0;

	#10; 
    // Write transaction
    s00_axi_awaddr = 6'b000002;
    s00_axi_awvalid = 1;
    s00_axi_wdata = $random;
    s00_axi_wvalid = 1;
    s00_axi_wstrb = 4'b1111;
    #10;
    s00_axi_awvalid = 0;
    s00_axi_wvalid = 0;
    
    // Wait for write response
    while (!s00_axi_bvalid) #10;
    s00_axi_bready = 1;
    #10;
    s00_axi_bready = 0;
    

    // Read transaction
    s00_axi_araddr = 6'b000001;
    s00_axi_arvalid = 1;
    #10;
    s00_axi_arvalid = 0;
    
    // Wait for read data
    while (!s00_axi_rvalid) #10;
    s00_axi_rready = 1;
    #10;
    s00_axi_rready = 0;
end

// Clock generation
always #5 s00_axi_aclk = ~s00_axi_aclk;

endmodule
