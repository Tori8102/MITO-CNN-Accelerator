`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2024 04:25:30 PM
// Design Name: 
// Module Name: mito_accelerator_top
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

// `include "common_define.svh"
// `include "mito_controller.sv"
// `include "mito_bram_memory.sv"
// `include "mito_main_buffer.sv"
// `include "mito_pn_matrix.sv"
// `include "mito_activation.sv"
// `include "mito_max_pooling.sv"
// `include "mito_ofm_buffer.sv"

//-------------------------------------------------------------------------------------
//-------------                MODULE TOP: MITO ACCELERATOR               -------------
//-------------------------------------------------------------------------------------
module  mito_accelerator_top 
  #(
    parameter           REGISTER_WIDTH                      = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH                 = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH              = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           STATE_RDATA_WIDTH                   = 9,
    parameter           STATE_COMPUTE_WIDTH                 = 4,
    parameter           STATE_POOLING_WIDTH                 = 4,
    parameter           STATE_WBACK_WIDTH                   = 5,
    parameter           SHIFT_MODE_WIDTH                    = 4,
    parameter           NUM_DATA_PER_REG                    = 4,

    // Input buffer
    parameter           INPUT_IFM_REG                       = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG                       = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG                      = 3,                                    // Number of BIAS registers

    parameter           IFM_DATA_WIDTH                      = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                      = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                     = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH              = 4,
    parameter           COUNTER_BUF_WGT_LENGTH              = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH             = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH                 = 8,
    parameter           ADDRESS_IFM_LENGTH                  = 13,
    parameter           ADDRESS_WGT_LENGTH                  = 13,
    parameter           ADDRESS_POOL_LENGTH                 = 13,
    // Output 
    parameter           OUTPUT_OFM_WIDTH                    = 8,                                    // Output OFM width

    // PE Array
    parameter           PARTIAL_WIDTH                       = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                     = 32,                                   // PE output width
    parameter           PARTIAL_QUANTIZE_WIDTH              = 48,
    parameter           DIMENSION_3RD                       = 14,

    parameter           PE_ARR_SIZE                         = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                     = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                     = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D                   = 3,
    parameter           NUM_OF_MAX_IFM_3D                   = 3,

    parameter           MAX_DATA_PN_BIAS                    = 3,
    parameter           MAX_DATA_PN_WGT                     = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                     = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT                  = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,

    // Tham so truyen vao
    parameter           NUM_OF_WGT_3D                       = 12,
    parameter           NUM_OF_IFM_3D                       = 1,
    parameter           IFM_SIZE                            = 26,
    parameter           POOLING_OUTPUT_SIZE                 = 13,
    parameter           POOLING_MAX_BUFFER_BLOCK            = 13,

    // Max pooling
    parameter           POOL_SIZE                           = 3*3,                                  // Max pooling size

    // Mode layer
    parameter           PAIR_LAYER                          = 8'b00000000, 
    parameter           CONVOLUTIONAL                       = 8'b00001111, 
    parameter           FULLY_CONNECTED                     = 8'b11111111,

    // Decode the order in which registers are loaded in fully-convol mode
    parameter           RDATA_START                         = 9'b000000001,
    parameter           RDATA_BIAS_READ                     = 9'b000000010,
    parameter           RDATA_BIAS_LOAD                     = 9'b000000100,
    parameter           RDATA_WGT_READ                      = 9'b000001000,
    parameter           RDATA_WGT_LOAD                      = 9'b000010000,
    parameter           RDATA_IFM_READ                      = 9'b000100000,
    parameter           RDATA_IFM_LOAD                      = 9'b001000000,
    parameter           RDATA_WAIT                          = 9'b010000000,
    parameter           RDATA_FINISH                        = 9'b100000000,

    // Decode the order in which registers are loaded in fully-convol mode
    parameter           COMPUTE_START                       = 4'b0001,
    parameter           COMPUTE_WAIT                        = 4'b0010,
    parameter           COMPUTE_OPERATE                     = 4'b0100,
    parameter           COMPUTE_FINISH                      = 4'b1000,

    // Decode the order in which registers are loaded in fully-convol mode
    parameter           POOLING_START                       = 4'b0001,
    parameter           POOLING_WAIT                        = 4'b0010,
    parameter           POOLING_LOAD_OPERATE                = 4'b0100,
    parameter           POOLING_FINISH                      = 4'b1000,

    // Decode the order in which registers are loaded in fully-convol mode
    parameter           WBACK_START                         = 5'b00001,
    parameter           WBACK_WAIT                          = 5'b00010,
    parameter           WBACK_LOAD                          = 5'b00100,
    parameter           WBACK_WRITE                         = 5'b01000,
    parameter           WBACK_FINISH                        = 5'b10000,

    // Shift mode (in fully-convol mode) 
    parameter           ALL                                 = 4'b0001,
    parameter           RIGHT                               = 4'b0010,
    parameter           LEFT                                = 4'b0100,
    parameter           DOWN                                = 4'b1000
   )
    // --- I/O ---     
    (
    // Input trig
    input logic                                             clk, 
    input logic                                             rst_n, 
    input logic                                             ready_operation, 
    input logic                                             type_of_dimension,
    input logic                                             ready_read_data_ifm,
    input logic                                             ready_read_data_wgt,
    input logic         [1:0]                               ready_read_data_bias,
    input logic                                             read_done_signal,
    // From reg 0 to 12
    input logic         [REGISTER_WIDTH-1:0]                instruction_layer,
    input logic         [REGISTER_WIDTH-1:0]                instruction_pooling,
    input logic         [REGISTER_WIDTH-1:0]                instruction_3rd_dimm,
    input logic         [REGISTER_WIDTH-1:0]                instruction_ifm,
    input logic         [REGISTER_WIDTH-1:0]                instruction_wgt,
    input logic         [REGISTER_WIDTH-1:0]                instruction_ofm,
    input logic         [REGISTER_WIDTH-1:0]                instruction_quantization_id_n_m0,
    input logic         [REGISTER_WIDTH-1:0]                instruction_quantization_zero_point,
    input logic         [REGISTER_WIDTH-1:0]                input_data_wgt,
    input logic         [REGISTER_WIDTH-1:0]                input_data_ifm,
    input logic         [REGISTER_WIDTH-1:0]                input_data_bias,
    output logic        [REGISTER_WIDTH-1:0]                output_ofm,
    output logic        [REGISTER_WIDTH-1:0]                current_timecycle,
    // Output status
    output logic                                            read_data_flag,
    output logic                                            load_data_flag,
    output logic                                            compute_data_flag,
    output logic                                            pooling_data_flag,
    output logic                                            write_back_data_flag,
    output logic                                            received_register_data_ifm,
    output logic                                            received_register_data_wgt,
    output logic        [1:0]                               received_register_data_bias,
    output logic                                            finish_operation,
    output logic        [3:0]                               strobe_data_reg_output
    );

    // --- Additional declarations ---   
        // Main Buffer - Controller: Read - Load status
    logic                                                   read_data_bias_done_signal;
    logic                                                   load_data_bias_done_signal;
    logic                                                   read_data_quantization_done_signal;
    logic                                                   load_data_quantization_done_signal;
    logic                                                   read_data_wgt_done_signal;
    logic                                                   load_data_wgt_done_signal;
    logic                                                   read_data_ifm_done_signal;
    logic                                                   load_data_ifm_done_signal;
        // PN Matrix and Main Buffer - Controller
    logic                                                   load_data_pn_ifm_done_signal;
    logic                                                   load_data_pn_wgt_done_signal;
    logic                                                   load_data_pn_bias_done_signal;
    logic                                                   load_data_qa_done_signal;
    logic                                                   compute_mac_done_signal;
    logic                                                   compute_quantization_done_signal;
    logic                                                   compute_activation_done_signal;    
        // Main Buffer - Controller: Address
    bit                 [ADDRESS_IFM_LENGTH-1:0]            address_ifm_write;
    bit                 [ADDRESS_IFM_LENGTH-1:0]            address_ifm_read;
    bit                 [ADDRESS_WGT_LENGTH-1:0]            address_wgt_write;
    bit                 [ADDRESS_WGT_LENGTH-1:0]            address_wgt_read;
    bit                 [ADDRESS_BIAS_LENGTH-1:0]           address_quantization_write;
    bit                 [ADDRESS_BIAS_LENGTH-1:0]           address_quantization_read; 
        // Pooling - Controller: Pooling status
    logic                                                   pooling_load_into_buffer_done_signal;
    logic                                                   pooling_load_into_memory_done_signal;
    logic                                                   pooling_done_operate_signal;
        // Write back - Controller: Write back status
    logic                                                   write_back_load_bram_signal;
    logic                                                   write_back_load_data_signal;
    logic                                                   write_back_done_write_signal;
        // Information decoded by instruction registers
    logic               [QUARTER_REGISTER_WIDTH-1:0]        mode_layer;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        type_of_activate_function;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        stride_convolution_x;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        stride_convolution_y;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        patch_pooling_x;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        patch_pooling_y;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        stride_pooling_x;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        stride_pooling_y;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_3rd_ifm;
    logic               [HALF_REGISTER_WIDTH-1:0]           num_of_kernels;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_2nd_ifm;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_1st_ifm;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_2nd_wgt;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_1st_wgt;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_2nd_ofm;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_1st_ofm;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_2nd_in_pooling;
    logic               [HALF_REGISTER_WIDTH-1:0]           dimension_1st_in_pooling;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        input_quantization_zero_point;
    logic               [QUARTER_REGISTER_WIDTH-1:0]        output_quantization_zero_point;
        // Controller - Main Buffer: Read - Load data output 
    logic                                                   reset_read_buffer;
    logic               [1:0]                               ready_read_data_bias_flag;
    logic               [1:0]                               ready_load_data_bias_flag;
    logic                                                   ready_read_data_wgt_flag;
    logic                                                   ready_load_data_wgt_flag;
    logic                                                   ready_read_data_ifm_flag;
    logic                                                   ready_load_data_ifm_flag;
        // Controller - PN Matrix and Main Buffer: Load data into compute blocks
    logic                                                   load_data_pn_ifm_flag;
    logic                                                   load_data_pn_wgt_flag;
    logic                                                   load_data_pn_bias_flag;
    logic                                                   load_data_qa_flag;
    logic                                                   ready_sample_data_pn_ifm_flag;
    logic                                                   ready_sample_data_pn_wgt_flag;
    logic                                                   ready_sample_data_pn_bias_flag;
    logic                                                   ready_sample_data_qa_flag;
    logic                                                   reset_address_ifm;
        // Controller - PN Matrix
    logic                                                   calculate_fully_first;
    logic                                                   reset_compute_buffer;
    logic                                                   compute_mac_flag;    
    logic                                                   compute_quantization_flag;   
    logic                                                   compute_activate_flag;   
        // Controller - Pooling
    logic                                                   reset_pooling_buffer;
    logic                                                   reset_pooling_result;
    logic                                                   pooling_load_flag;
    logic                                                   pooling_operate_flag;    
        // Controller - Write Back
    logic                                                   reset_wback_buffer;
    logic                                                   write_back_load_data_flag;
    logic                                                   write_back_write_data_flag;
        // Determine next shift mode
    logic               [SHIFT_MODE_WIDTH-1:0]              shift_mode;

        // Main buffer - PN matrix + QA: Data
    logic signed        [REGISTER_WIDTH-1:0]                data_ifm;
    logic signed        [REGISTER_WIDTH-1:0]                data_wgt; 
    logic signed        [REGISTER_WIDTH-1:0]                data_bias;
    logic signed        [QUARTER_REGISTER_WIDTH-1:0]        data_quantization_n;
    logic signed        [HALF_REGISTER_WIDTH-1:0]           data_quantization_m0;
    logic signed        [REGISTER_WIDTH-1:0]                data_bias_accumulate_fully_mode;
        // PN matrix - QA: Data
    logic signed        [PE_OUTPUT_WIDTH-1:0]               output_data_compute_mac                     [MAX_DATA_PN_OUTPUT-1:0];
        // QA: Data
    logic signed        [OUTPUT_OFM_WIDTH-1:0]              output_data_compute_qa                      [MAX_DATA_PN_OUTPUT-1:0];
        // Max Pooling: Data   
    logic signed        [OUTPUT_OFM_WIDTH-1:0]              max_pooling_output                          [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * POOLING_OUTPUT_SIZE-1:0]; 

    // Assign data_bias_accumulate_fully_mode with FULLY_CONNECTED mode
    assign              data_bias_accumulate_fully_mode         = output_data_compute_mac               [0];
    assign              mode_layer                      [7:0]   = instruction_layer                     [31:24];
    assign              type_of_activate_function       [7:0]   = instruction_layer                     [23:16]; 
    assign              stride_convolution_x            [7:0]   = instruction_layer                     [15:8];
    assign              stride_convolution_y            [7:0]   = instruction_layer                     [7:0];
    assign              patch_pooling_x                 [7:0]   = instruction_pooling                   [31:24];
    assign              patch_pooling_y                 [7:0]   = instruction_pooling                   [23:16];
    assign              stride_pooling_x                [7:0]   = instruction_pooling                   [15:8];
    assign              stride_pooling_y                [7:0]   = instruction_pooling                   [7:0];
    assign              dimension_3rd_ifm               [15:0]  = instruction_3rd_dimm                  [31:16];
    assign              num_of_kernels                  [15:0]  = instruction_3rd_dimm                  [15:0]; 
    assign              dimension_2nd_ifm               [15:0]  = instruction_ifm                       [31:16];
    assign              dimension_1st_ifm               [15:0]  = instruction_ifm                       [15:0];
    assign              dimension_2nd_wgt               [15:0]  = instruction_wgt                       [31:16];
    assign              dimension_1st_wgt               [15:0]  = instruction_wgt                       [15:0]; 
    assign              dimension_2nd_ofm               [15:0]  = instruction_ofm                       [31:16];  
    assign              dimension_1st_ofm               [15:0]  = instruction_ofm                       [15:0]; 
    // Quantization
    assign              input_quantization_zero_point   [7:0]   = instruction_quantization_zero_point   [23:16];
    assign              output_quantization_zero_point  [7:0]   = instruction_quantization_zero_point   [7:0];
    // --- Connections in MITO accelerator ---

    // Controller
    mito_controller     
            controller (.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .type_of_dimension                  (type_of_dimension),
                        .ready_read_data_ifm                (ready_read_data_ifm),
                        .ready_read_data_wgt                (ready_read_data_wgt),
                        .ready_read_data_bias               (ready_read_data_bias),
                        .read_done_signal                   (read_done_signal),
                        .ready_operation                    (ready_operation),
                        .read_data_bias_done_signal         (read_data_bias_done_signal),
                        .load_data_bias_done_signal         (load_data_bias_done_signal),
                        .read_data_quantization_done_signal (read_data_quantization_done_signal),
                        .load_data_quantization_done_signal (load_data_quantization_done_signal),
                        .read_data_wgt_done_signal          (read_data_wgt_done_signal),
                        .load_data_wgt_done_signal          (load_data_wgt_done_signal),
                        .read_data_ifm_done_signal          (read_data_ifm_done_signal),
                        .load_data_ifm_done_signal          (load_data_ifm_done_signal),
                        .load_data_pn_ifm_done_signal       (load_data_pn_ifm_done_signal),
                        .load_data_pn_wgt_done_signal       (load_data_pn_wgt_done_signal),
                        .load_data_pn_bias_done_signal      (load_data_pn_bias_done_signal),
                        .load_data_qa_done_signal           (load_data_qa_done_signal),
                        .compute_mac_done_signal            (compute_mac_done_signal),
                        .compute_quantization_done_signal   (compute_quantization_done_signal),
                        .compute_activation_done_signal     (compute_activation_done_signal),
                        .current_address_ifm_write          (address_ifm_write),
                        .current_address_ifm_read           (address_ifm_read),
                        .current_address_wgt_write          (address_wgt_write),
                        .current_address_wgt_read           (address_wgt_read),
                        .current_address_bias_write         (address_quantization_write),
                        .current_address_bias_read          (address_quantization_read),
                        .pooling_load_into_buffer_done_signal(pooling_load_into_buffer_done_signal),
                        .pooling_load_into_memory_done_signal(pooling_load_into_memory_done_signal),
                        .pooling_done_operate_signal        (pooling_done_operate_signal),
                        .write_back_load_bram_signal        (write_back_load_bram_signal),
                        .write_back_load_data_signal        (write_back_load_data_signal),
                        .write_back_done_write_signal       (write_back_done_write_signal),
                        .mode_layer                         (mode_layer),
                        .stride_convolution_x               (stride_convolution_x),
                        .stride_convolution_y               (stride_convolution_y),
                        .dimension_3rd_ifm                  (dimension_3rd_ifm),
                        .num_of_kernels                     (num_of_kernels),
                        .dimension_2nd_ifm                  (dimension_2nd_ifm),
                        .dimension_1st_ifm                  (dimension_1st_ifm),
                        .dimension_2nd_wgt                  (dimension_2nd_wgt),
                        .dimension_1st_wgt                  (dimension_1st_wgt),
                        .dimension_2nd_in_pooling           (dimension_2nd_in_pooling),
                        .dimension_1st_in_pooling           (dimension_1st_in_pooling),                        
                        .finish_operation                   (finish_operation),
                        .read_data_flag                     (read_data_flag),
                        .load_data_flag                     (load_data_flag),
                        .compute_data_flag                  (compute_data_flag),
                        .pooling_data_flag                  (pooling_data_flag),
                        .current_timecycle                  (current_timecycle),
                        .reset_read_buffer                  (reset_read_buffer),
                        .ready_read_data_bias_flag          (ready_read_data_bias_flag),
                        .ready_load_data_bias_flag          (ready_load_data_bias_flag),
                        .ready_read_data_wgt_flag           (ready_read_data_wgt_flag),
                        .ready_load_data_wgt_flag           (ready_load_data_wgt_flag),
                        .ready_read_data_ifm_flag           (ready_read_data_ifm_flag),
                        .ready_load_data_ifm_flag           (ready_load_data_ifm_flag),
                        .load_data_pn_ifm_flag              (load_data_pn_ifm_flag),
                        .load_data_pn_wgt_flag              (load_data_pn_wgt_flag),
                        .load_data_pn_bias_flag             (load_data_pn_bias_flag),
                        .load_data_qa_flag                  (load_data_qa_flag),
                        .ready_sample_data_pn_ifm_flag      (ready_sample_data_pn_ifm_flag),
                        .ready_sample_data_pn_wgt_flag      (ready_sample_data_pn_wgt_flag),
                        .ready_sample_data_pn_bias_flag     (ready_sample_data_pn_bias_flag),
                        .ready_sample_data_qa_flag          (ready_sample_data_qa_flag),
                        .reset_address_ifm                  (reset_address_ifm),
                        .calculate_fully_first              (calculate_fully_first),
                        .reset_compute_buffer               (reset_compute_buffer),
                        .compute_mac_flag                   (compute_mac_flag),
                        .compute_quantization_flag          (compute_quantization_flag),
                        .compute_activate_flag              (compute_activate_flag),
                        .reset_pooling_buffer               (reset_pooling_buffer),
                        .reset_pooling_result               (reset_pooling_result),
                        .pooling_load_flag                  (pooling_load_flag),
                        .pooling_operate_flag               (pooling_operate_flag),
                        .reset_wback_buffer                 (reset_wback_buffer),
                        .write_back_load_data_flag          (write_back_load_data_flag),
                        .write_back_write_data_flag         (write_back_write_data_flag),
                        .shift_mode                         (shift_mode)
                       );

    // Main buffer 
    mito_main_buffer  
            mainbuf    (.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .reset_write_buffer                 (reset_read_buffer), 
                        .reset_address_read_ifm             (reset_address_ifm),
                        .write_buffer_ifm_signal            (ready_read_data_ifm_flag),
                        .write_buffer_wgt_signal            (ready_read_data_wgt_flag),
                        .write_buffer_bias_signal           (ready_read_data_bias_flag),
                        .write_memory_ifm_signal            (ready_load_data_ifm_flag),
                        .write_memory_wgt_signal            (ready_load_data_wgt_flag),
                        .write_memory_bias_signal           (ready_load_data_bias_flag),
                        .write_pn_ifm_signal                (load_data_pn_ifm_flag),
                        .write_pn_wgt_signal                (load_data_pn_wgt_flag),
                        .write_pn_bias_signal               (load_data_pn_bias_flag),
                        .write_qa_quantization_signal       (load_data_qa_flag),
                        .input_ifm_data                     (input_data_ifm), 
                        .input_wgt_data                     (input_data_wgt),
                        .input_bias_data                    (input_data_bias),
                        .input_quantization_data            (instruction_quantization_id_n_m0),
                        .address_ifm_write                  (address_ifm_write),
                        .address_ifm_read                   (address_ifm_read),
                        .address_wgt_write                  (address_wgt_write),
                        .address_wgt_read                   (address_wgt_read),
                        .address_quantization_write         (address_quantization_write),
                        .address_quantization_read          (address_quantization_read),
                        .write_buffer_ready_ifm_flag        (read_data_ifm_done_signal),
                        .write_buffer_ready_wgt_flag        (read_data_wgt_done_signal),
                        .write_buffer_ready_bias_flag       (read_data_bias_done_signal),
                        .write_buffer_ready_quantization_flag(read_data_quantization_done_signal),
                        .write_memory_ready_ifm_flag        (load_data_ifm_done_signal),
                        .write_memory_ready_wgt_flag        (load_data_wgt_done_signal),
                        .write_memory_ready_bias_flag       (load_data_bias_done_signal),
                        .write_memory_ready_quantization_flag(load_data_quantization_done_signal),
                        .received_register_data_ifm         (received_register_data_ifm),
                        .received_register_data_wgt         (received_register_data_wgt),
                        .received_register_data_bias        (received_register_data_bias),
                        .main_output_ifm                    (data_ifm),
                        .main_output_wgt                    (data_wgt),
                        .main_output_bias                   (data_bias),
                        .main_output_quantization_n         (data_quantization_n),
                        .main_output_quantization_m0        (data_quantization_m0)
                       );

    // Processing node matrix
    mito_pn_matrix                     
            pn_matrix  (.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .reset_compute_buffer               (reset_compute_buffer),
                        .ready_compute_signal               (compute_mac_flag),
                        .load_data_ifm_signal               (ready_sample_data_pn_ifm_flag), 
                        .load_data_wgt_signal               (ready_sample_data_pn_wgt_flag), 
                        .load_data_bias_signal              (ready_sample_data_pn_bias_flag), 
                        .calculate_fully_first              (calculate_fully_first),
                        .mode_layer                         (mode_layer),
                        .dimension_3rd_ifm                  (dimension_3rd_ifm),
                        .mode_direction                     (shift_mode),
                        .type_of_dimension                  (type_of_dimension),
                        .input_accumulate_bias              (data_bias_accumulate_fully_mode),
                        .input_bias                         (data_bias),
                        .input_ifm                          (data_ifm),
                        .input_wgt                          (data_wgt),
                        .output_ofm                         (output_data_compute_mac),
                        .load_data_ifm_flag                 (load_data_pn_ifm_done_signal),
                        .load_data_wgt_flag                 (load_data_pn_wgt_done_signal),
                        .load_data_bias_flag                (load_data_pn_bias_done_signal),
                        .compute_done_flag                  (compute_mac_done_signal)
                       );   

    // Quantization and activation function
    mito_quantization_activation_arr      
            act_arr    (.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .reset_qa_buffer                    (reset_compute_buffer),
                        .ready_quantization_signal          (compute_quantization_flag),
                        .ready_activation_signal            (compute_activate_flag),
                        .load_data_qa_signal                (ready_sample_data_qa_flag),
                        .mode_layer                         (mode_layer), 
                        .input_m_quantization               (data_quantization_m0),
                        .input_n_quantization               (data_quantization_n),
                        .act_input                          (output_data_compute_mac),
                        .act_output                         (output_data_compute_qa),
                        .input_quantization_zero_point      (input_quantization_zero_point),
                        .output_quantization_zero_point     (output_quantization_zero_point),
                        .load_data_qa_flag                  (load_data_qa_done_signal),
                        .quantization_done_flag             (compute_quantization_done_signal),
                        .activation_done_flag               (compute_activation_done_signal)
                       );  

    // Max pooling layer
    mito_max_pooling       
            max_pooling(.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .reset_pooling_buffer               (reset_pooling_buffer),
                        .reset_result                       (reset_pooling_result),
                        .ready_max_pooling_load_signal      (pooling_load_flag),
                        .ready_max_pooling_operate_signal   (pooling_operate_flag), 
                        .dimension_1st_pooling              (dimension_1st_in_pooling), 
                        .patch_pooling_x                    (patch_pooling_x), 
                        .stride_pooling_x                   (stride_pooling_x), 
                        .max_pooling_input                  (output_data_compute_qa), 
                        .max_pooling_output                 (max_pooling_output),
                        .load_data_into_buffer_done         (pooling_load_into_buffer_done_signal),
                        .load_data_into_memory_done         (pooling_load_into_memory_done_signal),
                        .ready_wback_flag                   (pooling_done_operate_signal)
                       ); 

    // Output buffer
    mito_ofm_buffer     
            ofm_buffer (.clk                                (clk), 
                        .rst_n                              (rst_n), 
                        .reset_wback_buffer                 (reset_wback_buffer),
                        .mode_layer                         (mode_layer),
                        .dimension_3rd_ifm                  (dimension_3rd_ifm),
                        .type_of_dimension                  (type_of_dimension),     
                        .dimension_1st_out_pooling          (dimension_1st_ofm),
                        .ready_write_back_load_data_signal  (write_back_load_data_flag),
                        .ready_write_back_write_signal      (write_back_write_data_flag),
                        .activation_input                   (output_data_compute_qa),
                        .max_pooling_input                  (max_pooling_output),
                        .loading_data_into_bram             (write_back_load_bram_signal),
                        .write_back_load_data_flag          (write_back_load_data_signal),
                        .write_back_done_write_flag         (write_back_done_write_signal),
                        .write_back_data_flag               (write_back_data_flag),
                        .ofm_output                         (output_ofm),
                        .strobe_data_reg_output             (strobe_data_reg_output)
                       );
    
endmodule

