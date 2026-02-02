`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/28/2024 09:42:48 AM
// Design Name: 
// Module Name: mito_ofm_buffer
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

// `include "common/common_define.svh"
// ***********************************************************************
// ** MODULE OFM BUFFER **
module mito_ofm_buffer
  #(
    parameter       REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter       HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter       QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter       NUM_DATA_PER_REG                = 4,
    parameter       OUTPUT_OFM_WIDTH                = 8,                                    // Output OFM width
    parameter       PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter       NUM_OF_MAX_WGT_3D               = 3,
    parameter       NUM_OF_MAX_IFM_3D               = 3,
    parameter       MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    parameter       POOLING_OUTPUT_SIZE             = 13,
    parameter       ADDRESS_BIAS_LENGTH             = 8,
    parameter       PAIR_LAYER                      = 8'b00000000, 
    parameter       CONVOLUTIONAL                   = 8'b00001111,
    parameter       FULLY_CONNECTED                 = 8'b11111111
   )
    // --- I/O ---                  
   (input logic                                     clk, 
    input logic                                     rst_n, 
    input logic                                     reset_wback_buffer,
    input logic     [QUARTER_REGISTER_WIDTH-1:0]    mode_layer,
    input logic     [HALF_REGISTER_WIDTH-1:0]       dimension_3rd_ifm,
    input logic                                     type_of_dimension,
    input logic     [HALF_REGISTER_WIDTH-1:0]       dimension_1st_out_pooling,
    input logic                                     ready_write_back_load_data_signal,
    input logic                                     ready_write_back_write_signal,
    input logic signed     [OUTPUT_OFM_WIDTH-1:0]   activation_input                    [MAX_DATA_PN_OUTPUT-1:0],
    input logic signed     [OUTPUT_OFM_WIDTH-1:0]   max_pooling_input                   [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE-1:0],
    output bit                                      loading_data_into_bram,
    output bit                                      write_back_load_data_flag,
    output bit                                      write_back_done_write_flag,
    output bit                                      write_back_data_flag,
    output bit      [REGISTER_WIDTH-1:0]            ofm_output,
    output bit      [NUM_DATA_PER_REG-1:0]          strobe_data_reg_output           
   );

    // Local buffers
    logic           [OUTPUT_OFM_WIDTH-1:0]          output_buffer                       [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE-1:0];
    logic           [REGISTER_WIDTH-1:0]            ofm_bram_in;
    logic           [REGISTER_WIDTH-1:0]            ofm_bram_out;

    // Counter machine
    bit             [HALF_REGISTER_WIDTH-1:0]       next_counter_write_data;

    // Bram
    bit             [ADDRESS_BIAS_LENGTH-1:0]       address_ofm_write;
    bit             [ADDRESS_BIAS_LENGTH-1:0]       address_ofm_read;
    bit                                             enable_write_bram;


    logic           [1:0]                           threshold_3rd;
    logic           [QUARTER_REGISTER_WIDTH-1:0]    threshold_pooling;
    logic           [HALF_REGISTER_WIDTH-1:0]       threshold_counter;


    bram_memory_ofm
        bram_ofm
                    (
                    .clk                            (clk),
                    .addr_ofm_write                 (address_ofm_write),
                    .addr_ofm_read                  (address_ofm_read),
                    .bram_enable                    (rst_n),
                    .write_enable                   (enable_write_bram),
                    .read_enable                    (write_back_data_flag),
                    .bram_data_in                   (ofm_bram_in),
                    .bram_data_out                  (ofm_bram_out)
                    );


    always @(posedge clk)
    begin
        threshold_3rd     <= (type_of_dimension) ? 1 : (dimension_3rd_ifm < NUM_OF_MAX_IFM_3D) ? dimension_3rd_ifm : NUM_OF_MAX_IFM_3D;
        threshold_pooling <= (dimension_1st_out_pooling < POOLING_OUTPUT_SIZE) ? dimension_1st_out_pooling : POOLING_OUTPUT_SIZE;
        if (mode_layer == PAIR_LAYER)
            threshold_counter <= threshold_3rd * NUM_OF_MAX_WGT_3D * threshold_pooling;
        else if (mode_layer == CONVOLUTIONAL)
            threshold_counter <= threshold_3rd * NUM_OF_MAX_WGT_3D;
        else
            threshold_counter <= threshold_3rd;
    end

    // Load data
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n || reset_wback_buffer)
        begin
            write_back_load_data_flag <= 0;
        end
        else
        begin
            if (ready_write_back_load_data_signal)
            begin
                write_back_load_data_flag <= 1;
            end 
            else 
            begin
                write_back_load_data_flag <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n || reset_wback_buffer)
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE; i++)
            begin
                output_buffer[i] <= 0;
            end
        end
        else
        begin
            if (ready_write_back_load_data_signal)
            begin
                if (mode_layer == PAIR_LAYER) 
                begin
                    for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE; i++)
                    begin
                        output_buffer[i] <= max_pooling_input[i];
                    end
                end
                else if (mode_layer == CONVOLUTIONAL)
                begin
                    for (int i = 0; i < MAX_DATA_PN_OUTPUT; i++)
                    begin
                        output_buffer[i] <= activation_input[i];
                    end
                end
                else
                begin
                    output_buffer[0] <= activation_input[0];
                end
            end 
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            ofm_bram_in <= 'x;
            next_counter_write_data <= 0;
            loading_data_into_bram <= 0;
        end
        else
        begin
            ofm_bram_in <= 'x;
            if (ready_write_back_load_data_signal || loading_data_into_bram)
            begin
                #0.25;
                if (next_counter_write_data < threshold_counter) 
                begin
                    ofm_bram_in[7:0] <= output_buffer[next_counter_write_data];
                end
                if (next_counter_write_data + 1 < threshold_counter) 
                begin
                    ofm_bram_in[15:8] <= output_buffer[next_counter_write_data + 1];
                end
                if (next_counter_write_data + 2 < threshold_counter) 
                begin
                    ofm_bram_in[23:16] <= output_buffer[next_counter_write_data + 2];
                end
                if (next_counter_write_data + 3 < threshold_counter) 
                begin
                    ofm_bram_in[31:24] <= output_buffer[next_counter_write_data + 3];
                end
                if (next_counter_write_data + NUM_DATA_PER_REG >= threshold_counter) 
                begin
                    next_counter_write_data <= 0;
                    loading_data_into_bram <= 0;
                end 
                else 
                begin
                    next_counter_write_data <= next_counter_write_data + NUM_DATA_PER_REG;
                    loading_data_into_bram <= 1;
                end
            end 
            else
            begin
                loading_data_into_bram <= 0;
            end
        end

    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            enable_write_bram <= 0;
        end
        else if (ready_write_back_load_data_signal || loading_data_into_bram)
        begin
            enable_write_bram <= 1;
        end
        else
        begin
            enable_write_bram <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n) 
        begin
            address_ofm_write <= 0;
        end 
        else if (enable_write_bram) 
        begin
            address_ofm_write <= address_ofm_write + 1;
        end 
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n) 
        begin
            address_ofm_read <= 0;
        end 
        else if (write_back_data_flag) 
        begin
            address_ofm_read <= address_ofm_read + 1;
        end 
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            write_back_data_flag <= 0;
        end
        else if (ready_write_back_write_signal && address_ofm_read != address_ofm_write)
        begin
            write_back_data_flag <= ~write_back_data_flag;
        end
        else
        begin
            write_back_data_flag <= 0;
        end
    end

    // Write data
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
        begin
            ofm_output <= 0;
            strobe_data_reg_output <= 0;
        end
        else
        begin
            if (write_back_data_flag) 
            begin
                #0.25;
                ofm_output <= ofm_bram_out;
                if (ofm_bram_out[7:0] === 8'bxxxxxxxx)
                    strobe_data_reg_output[0] <= 0;
                else
                    strobe_data_reg_output[0] <= 1;
                if (ofm_bram_out[15:8] === 8'bxxxxxxxx)
                    strobe_data_reg_output[1] <= 0;
                else
                    strobe_data_reg_output[1] <= 1;
                if (ofm_bram_out[23:16] === 8'bxxxxxxxx)
                    strobe_data_reg_output[2] <= 0;
                else
                    strobe_data_reg_output[2] <= 1;
                if (ofm_bram_out[31:24] === 8'bxxxxxxxx)
                    strobe_data_reg_output[3] <= 0;
                else
                    strobe_data_reg_output[3] <= 1;
            end 
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            write_back_done_write_flag <= 0;
        end
        else if (ready_write_back_write_signal && address_ofm_read == address_ofm_write)
        begin
            write_back_done_write_flag <= 1;
        end
        else    
        begin
            write_back_done_write_flag <= 0;
        end
    end
endmodule
// ***********************************************************************