`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2024 10:27:32 PM
// Design Name: 
// Module Name: mito_max_pooling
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
// ** MODULE MAX POOLING CONTROLLER AND BUFFER 
module mito_max_pooling  
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           ADDRESS_POOL_LENGTH             = 13,
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,    
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    parameter           POOLING_OUTPUT_SIZE             = 13,
    parameter           POOLING_MAX_BUFFER_BLOCK        = 13,
    parameter           OUTPUT_OFM_WIDTH                = 8                                     // Output OFM width
   )
(   input                                               clk, 
    input                                               rst_n, 
    input                                               reset_pooling_buffer,
    input                                               reset_result,
    input wire                                          ready_max_pooling_load_signal, 
    input wire                                          ready_max_pooling_operate_signal, 
    input               [HALF_REGISTER_WIDTH-1:0]       dimension_1st_pooling,    
    input               [QUARTER_REGISTER_WIDTH-1:0]    patch_pooling_x,   
    input               [QUARTER_REGISTER_WIDTH-1:0]    stride_pooling_x,
    input logic signed  [OUTPUT_OFM_WIDTH-1:0]          max_pooling_input                   [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0],
    output logic signed [OUTPUT_OFM_WIDTH-1:0]          max_pooling_output                  [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE-1:0],
    output bit                                          load_data_into_buffer_done,
    output bit                                          load_data_into_memory_done,
    output bit                                          ready_wback_flag
);

    localparam          THRESHOLD_DATA_PER_ROW          = POOLING_OUTPUT_SIZE * 3;

    // Buffers
    logic               [OUTPUT_OFM_WIDTH-1:0]          max_pooling_buffer                  [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D - 1:0];
    logic               [OUTPUT_OFM_WIDTH-1:0]          max_pooling_read_data               [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D - 1:0];

    // Counter 
    bit                 [HALF_REGISTER_WIDTH-1:0]       address_pooling_write;
    bit                 [HALF_REGISTER_WIDTH-1:0]       address_pooling_read;
    
    // Additional variables                   
    bit                 [3:0]                           current_block;
    bit                 [2:0]                           stride_counter;  
    bit                 [6:0]                           current_num_of_data; 
    bit                                                 direction;
    bit                                                 read_data;
    // Flag
    bit                                                 ready_max_pooling_calculation;

    logic               [QUARTER_REGISTER_WIDTH-1:0]    threshold_data_read;
    logic               [QUARTER_REGISTER_WIDTH-1:0]    threshold_dimension_pooling;

    genvar num_of_pooling_array;
    generate 
        for (num_of_pooling_array = 0; num_of_pooling_array < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; num_of_pooling_array++) 
        begin
            bram_memory_pooling 
                bram_pool 
                        (
                        .clk                            (clk),
                        .addr_pooling_write             (address_pooling_write[ADDRESS_POOL_LENGTH-1:0]),
                        .addr_pooling_read              (address_pooling_read[ADDRESS_POOL_LENGTH-1:0]),
                        .bram_enable                    (rst_n),
                        .write_enable                   (load_data_into_memory_done),
                        .read_enable                    (read_data),
                        .bram_data_in                   (max_pooling_buffer[num_of_pooling_array]),
                        .bram_data_out                  (max_pooling_read_data[num_of_pooling_array])
                        );
        end
    endgenerate

    always @(posedge clk)
    begin
        threshold_data_read <= (patch_pooling_x == 2) ? 4 * threshold_dimension_pooling : 9 * threshold_dimension_pooling;
        threshold_dimension_pooling <= (dimension_1st_pooling < POOLING_OUTPUT_SIZE) ? dimension_1st_pooling : POOLING_OUTPUT_SIZE;
    end

    // Write buffer
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_pooling_buffer) 
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++)
            begin
                max_pooling_buffer[i] <= 0;
            end
            load_data_into_buffer_done <= 0;
        end 
        else if (ready_max_pooling_load_signal)
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++)
            begin
                max_pooling_buffer[i] <= max_pooling_input[i];
            end
            load_data_into_buffer_done <= 1;
        end 
        else 
        begin
            load_data_into_buffer_done <= 0;
        end
    end

    // Write memory
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            load_data_into_memory_done <= 0;
        end 
        else if (load_data_into_buffer_done) 
        begin
            load_data_into_memory_done <= 1;
        end 
        else 
        begin
            load_data_into_memory_done <= 0;
        end
    end

    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            address_pooling_write <= 0;
        end 
        else if (load_data_into_memory_done) 
        begin
            address_pooling_write <= address_pooling_write + 1;
        end 
    end

    // Read memory
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            read_data <= 0;
        end 
        else if (address_pooling_read != address_pooling_write && !read_data && ready_max_pooling_operate_signal) 
        begin
            read_data <= 1;
        end 
        else 
        begin
            read_data <= 0;
        end
    end

    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            address_pooling_read <= 0;
        end 
        else if (read_data) 
        begin
            address_pooling_read <= address_pooling_read + 1;
        end 
    end

    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            ready_max_pooling_calculation <= 0;
        end 
        else if (read_data) 
        begin
            ready_max_pooling_calculation <= 1;
        end 
        else 
        begin
            ready_max_pooling_calculation <= 0;
        end
    end

    // Handle calculation of max_pooling
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            current_block <= 0;
            direction <= 0;
            stride_counter <= -1;
        end 
        else if (ready_max_pooling_calculation) 
        begin
            if (stride_counter + 1 == stride_pooling_x - 1) 
            begin
                stride_counter <= 1;
                if (direction == 0) 
                begin
                    if (current_block + 1 == threshold_dimension_pooling)
                    begin
                        current_block <= current_block;
                        direction <= 1;
                    end
                    else
                    begin
                        current_block <= current_block + 1;
                        direction <= 0;
                    end
                end 
                else 
                begin
                    if (current_block == 0)
                    begin
                        current_block <= 0;
                        direction <= 0;
                    end
                    else
                    begin
                        current_block <= current_block - 1;
                        direction <= 1;
                    end
                end
            end 
            else 
            begin
                stride_counter <= (stride_counter + 1 == stride_pooling_x) ? 0 : stride_counter + 1;
            end
        end
    end

    // Ready for write back
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_result) begin
            ready_wback_flag <= 0;
            current_num_of_data <= 0;
        end 
        else if (read_data) 
        begin
            if (current_num_of_data + 1 == threshold_data_read) 
            begin
                ready_wback_flag <= 1;
                current_num_of_data <= 0;
            end 
            else 
            begin
                ready_wback_flag <= 0;
                current_num_of_data <= current_num_of_data + 1;
            end
        end
    end

    // Output pooling data
    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_result) 
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE; i++)
            begin
                max_pooling_output[i] <= 0;
            end
        end 
        else if (ready_max_pooling_calculation) 
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++)
            begin
                max_pooling_output[i * POOLING_OUTPUT_SIZE + current_block] <= (max_pooling_output[i * POOLING_OUTPUT_SIZE + current_block] > max_pooling_read_data[i]) ?  max_pooling_output[i * POOLING_OUTPUT_SIZE + current_block] : max_pooling_read_data[i];
            end
        end
    end

endmodule