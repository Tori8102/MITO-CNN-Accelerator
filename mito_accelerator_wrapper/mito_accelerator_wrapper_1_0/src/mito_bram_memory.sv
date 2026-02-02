`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2024 04:00:00 PM
// Design Name: 
// Module Name: 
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


// *******************************************************************************************
// ** INPUT FEATURE MAP BRAM MEMORY **
module bram_memory_ifm 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
   (
    input                                           clk, 
    input               [ADDRESS_IFM_LENGTH-1:0]    addr_ifm_write, 
    input               [ADDRESS_IFM_LENGTH-1:0]    addr_ifm_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [REGISTER_WIDTH-1:0]        bram_data_in,
    output logic        [REGISTER_WIDTH-1:0]        bram_data_out
   );

    logic [REGISTER_WIDTH-1:0] ifm_memory [(1<<ADDRESS_IFM_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable == 1'b1) 
            begin
                ifm_memory[addr_ifm_write] <= bram_data_in;
                // $monitor("%t - Check data ifm: %d - %h - %d - %d - %d", $realtime, addr_ifm_write - 1, ifm_memory[addr_ifm_write - 1], ifm_memory[addr_ifm_write - 1][23:16], ifm_memory[addr_ifm_write - 1][15:8], ifm_memory[addr_ifm_write - 1][7:0]);
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= ifm_memory[addr_ifm_read];
            end     
        end
    end
endmodule
// *******************************************************************************************


// *******************************************************************************************
// ** WEIGHT BRAM MEMORY **
module bram_memory_wgt 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
(
    input                                           clk, 
    input               [ADDRESS_WGT_LENGTH-1:0]    addr_wgt_write, 
    input               [ADDRESS_WGT_LENGTH-1:0]    addr_wgt_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [REGISTER_WIDTH-1:0]        bram_data_in,
    output logic        [REGISTER_WIDTH-1:0]        bram_data_out
);

    logic [REGISTER_WIDTH-1:0] wgt_memory [(1<<ADDRESS_WGT_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable == 1'b1) 
            begin
                wgt_memory[addr_wgt_write] <= bram_data_in;
                // // $monitor("%t - Check data wgt: %d - %h - %d - %d - %d", $realtime, addr_wgt_write - 1, wgt_memory[addr_wgt_write - 1], $signed(wgt_memory[addr_wgt_write - 1][23:16]), $signed(wgt_memory[addr_wgt_write - 1][15:8]), $signed(wgt_memory[addr_wgt_write - 1][7:0]));
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= wgt_memory[addr_wgt_read];
                // // // $monitor("%t - Read data wgt: %d - %h", $realtime, addr_wgt_read - 1, wgt_memory[addr_wgt_read - 1]);
            end     
        end
    end
endmodule
// *******************************************************************************************


// *******************************************************************************************
// ** BIAS BRAM MEMORY **
module bram_memory_bias 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
(
    input                                           clk, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_bias_write, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_bias_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [BIAS_DATA_WIDTH-1:0]       bram_data_in,
    output logic        [BIAS_DATA_WIDTH-1:0]       bram_data_out
);

    logic [BIAS_DATA_WIDTH-1:0] bias_memory [(1<<ADDRESS_BIAS_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable == 1'b1) 
            begin
                bias_memory[addr_bias_write] <= bram_data_in;
                // $monitor("%t - Check data bias: %d - %h - %d", $realtime, addr_bias_write - 1, bias_memory[addr_bias_write - 1], $signed(bias_memory[addr_bias_write - 1]));
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= bias_memory[addr_bias_read];
                // $monitor("%t - Read data bias: %d - %h", $realtime, addr_bias_read - 1, bias_memory[addr_bias_read - 1]);
            end     
        end
    end
endmodule
// *******************************************************************************************


// *******************************************************************************************
// ** QUANTIZATION BRAM MEMORY **
module bram_memory_quantization 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
(
    input                                           clk, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_quantization_write, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_quantization_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [BIAS_DATA_WIDTH-1:0]       bram_data_in,
    output logic        [BIAS_DATA_WIDTH-1:0]       bram_data_out
);

    logic [BIAS_DATA_WIDTH-1:0] quantization_memory [(1<<ADDRESS_BIAS_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable == 1'b1) 
            begin
                quantization_memory[addr_quantization_write] <= bram_data_in;
                // $monitor("%t - Check data quantization: %d - %h - %d - %d", $realtime, addr_quantization_write - 1, quantization_memory[addr_quantization_write - 1], $signed(quantization_memory[addr_quantization_write - 1][23:16]), $signed(quantization_memory[addr_quantization_write - 1][15:0]));
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= quantization_memory[addr_quantization_read];
                // // // // // $monitor("%t - Read data quantization: %d - %h", $realtime, addr_quantization_read - 1, quantization_memory[addr_quantization_read - 1]);
            end     
        end
    end
endmodule
// *******************************************************************************************


// *******************************************************************************************
// ** MAX POOLING BRAM MEMORY **
module bram_memory_pooling 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
(
    input                                           clk, 
    input               [ADDRESS_POOL_LENGTH-1:0]   addr_pooling_write, 
    input               [ADDRESS_POOL_LENGTH-1:0]   addr_pooling_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [OUTPUT_OFM_WIDTH-1:0]      bram_data_in,
    output logic        [OUTPUT_OFM_WIDTH-1:0]      bram_data_out
);

    logic [OUTPUT_OFM_WIDTH-1:0] pooling_memory [(1<<ADDRESS_POOL_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable) 
            begin
                pooling_memory[addr_pooling_write] <= bram_data_in;
                // // // $monitor("%t: Check var - %d, %h",$realtime, addr_pooling_write-1, pooling_memory[addr_pooling_write-1]);
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= pooling_memory[addr_pooling_read];
                
            end     
        end
    end
endmodule
// *******************************************************************************************


// *******************************************************************************************
// ** OFM BRAM MEMORY **
module bram_memory_ofm 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13,
    parameter           BIAS_DATA_WIDTH             = 32,
    parameter           OUTPUT_OFM_WIDTH            = 8
   )
(
    input                                           clk, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_ofm_write, 
    input               [ADDRESS_BIAS_LENGTH-1:0]   addr_ofm_read, 
    input                                           bram_enable,
    input                                           write_enable, 
    input                                           read_enable,
    input               [BIAS_DATA_WIDTH-1:0]       bram_data_in,
    output logic        [BIAS_DATA_WIDTH-1:0]       bram_data_out
);

    logic [BIAS_DATA_WIDTH-1:0] ofm_memory [(1<<ADDRESS_BIAS_LENGTH)-1:0];

    always @(posedge clk)
    begin
        if (bram_enable == 1'b1) 
        begin
            if (write_enable == 1'b1) 
            begin
                ofm_memory[addr_ofm_write] <= bram_data_in;
                // $monitor("%t - Check data ofm: %d - %h - %d", $realtime, addr_ofm_write - 1, ofm_memory[addr_ofm_write - 1], $signed(ofm_memory[addr_ofm_write - 1]));
            end
            if (read_enable == 1'b1) 
            begin
                bram_data_out <= ofm_memory[addr_ofm_read];
            end     
        end
    end
endmodule
// *******************************************************************************************