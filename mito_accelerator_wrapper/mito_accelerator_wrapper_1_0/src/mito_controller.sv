`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/28/2024 04:17:13 PM
// Design Name: 
// Module Name: mito_controller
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

// ** MODULE CONTROLLER CNN LAYERS **

module mito_controller  
  #(
    parameter       REGISTER_WIDTH                              = 32,                                   // Register width from memory
    parameter       HALF_REGISTER_WIDTH                         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter       QUARTER_REGISTER_WIDTH                      = REGISTER_WIDTH/4,                     // Register width from memory
    parameter       STATE_RDATA_WIDTH                           = 9,
    parameter       STATE_COMPUTE_WIDTH                         = 4,
    parameter       STATE_POOLING_WIDTH                         = 4,
    parameter       STATE_WBACK_WIDTH                           = 5,
    parameter       SHIFT_MODE_WIDTH                            = 4,
    parameter       IFM_DATA_WIDTH                              = 8,                                    // Each input feature map width 
    parameter       WGT_DATA_WIDTH                              = 8,                                    // Each weight input width
    parameter       BIAS_DATA_WIDTH                             = 32,                                   // Bias input width 
    // Address to access BRAM memory
    parameter       ADDRESS_BIAS_LENGTH                         = 8,
    parameter       ADDRESS_IFM_LENGTH                          = 13,
    parameter       ADDRESS_WGT_LENGTH                          = 13,
    parameter       ADDRESS_POOL_LENGTH                         = 13,
    parameter       PE_ARR_SIZE                                 = 3*3,                                  // PE array size (2-dimension)
    parameter       PE_ARR_SIZE_2ND                             = 3,                                    // PE array size (2-dimension)
    parameter       PE_ARR_SIZE_1ST                             = 3,                                    // PE array size (2-dimension)
    parameter       NUM_OF_MAX_WGT_3D                           = 3,
    parameter       NUM_OF_MAX_IFM_3D                           = 3,
    parameter       MAX_DATA_PN_BIAS                            = 3,
    parameter       MAX_DATA_PN_WGT                             = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter       MAX_DATA_PN_IFM                             = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter       MAX_DATA_PN_OUTPUT                          = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Max pooling
    parameter       POOL_SIZE                                   = 3*3,                                  // Max pooling size
    // Mode layer
    parameter       PAIR_LAYER                                  = 8'b00000000, 
    parameter       CONVOLUTIONAL                               = 8'b00001111,
    parameter       FULLY_CONNECTED                             = 8'b11111111,
    // Decode the order in which registers are loaded in fully-convol mode
    parameter       RDATA_START                                 = 9'b000000001,
    parameter       RDATA_BIAS_READ                             = 9'b000000010,
    parameter       RDATA_BIAS_LOAD                             = 9'b000000100,
    parameter       RDATA_WGT_READ                              = 9'b000001000,
    parameter       RDATA_WGT_LOAD                              = 9'b000010000,
    parameter       RDATA_IFM_READ                              = 9'b000100000,
    parameter       RDATA_IFM_LOAD                              = 9'b001000000,
    parameter       RDATA_WAIT                                  = 9'b010000000,
    parameter       RDATA_FINISH                                = 9'b100000000,
    // Decode the order in which registers are loaded in fully-convol mode
    parameter       COMPUTE_START                               = 4'b0001,
    parameter       COMPUTE_WAIT                                = 4'b0010,
    parameter       COMPUTE_OPERATE                             = 4'b0100,
    parameter       COMPUTE_FINISH                              = 4'b1000,
    // Decode the order in which registers are loaded in fully-convol mode
    parameter       POOLING_START                               = 4'b0001,
    parameter       POOLING_WAIT                                = 4'b0010,
    parameter       POOLING_LOAD_OPERATE                        = 4'b0100,
    parameter       POOLING_FINISH                              = 4'b1000,
    // Decode the order in which registers are loaded in fully-convol mode
    parameter       WBACK_START                                 = 5'b00001,
    parameter       WBACK_WAIT                                  = 5'b00010,
    parameter       WBACK_LOAD                                  = 5'b00100,
    parameter       WBACK_WRITE                                 = 5'b01000,
    parameter       WBACK_FINISH                                = 5'b10000,
    // Shift mode (in fully-convol mode) 
    parameter       ALL                                         = 4'b0001,
    parameter       RIGHT                                       = 4'b0010,
    parameter       LEFT                                        = 4'b0100,
    parameter       DOWN                                        = 4'b1000
   )

    // --- I/O -------------------------------------------------------------------------------
    // Clock and reset signals (from EXTERNAL CONTROLLER - Trig and status reg)
   (input                                                       clk,                               
    input                                                       rst_n,
    // Input status (from EXTERNAL CONTROLLER - Trig and status reg)
    input                                                       type_of_dimension,                                    
    input                                                       ready_read_data_ifm,
    input                                                       ready_read_data_wgt,
    input           [1:0]                                       ready_read_data_bias,
    input                                                       read_done_signal,  
    input                                                       ready_operation,  
    // Read data state input (from Main Buffer)
    input                                                       read_data_bias_done_signal,
    input                                                       load_data_bias_done_signal,
    input                                                       read_data_quantization_done_signal,
    input                                                       load_data_quantization_done_signal,
    input                                                       read_data_wgt_done_signal,
    input                                                       load_data_wgt_done_signal,
    input                                                       read_data_ifm_done_signal,
    input                                                       load_data_ifm_done_signal,
    // Compute data input (from PN Matrix and Main Buffer)
    input                                                       load_data_pn_ifm_done_signal,
    input                                                       load_data_pn_wgt_done_signal,
    input                                                       load_data_pn_bias_done_signal,
    input                                                       load_data_qa_done_signal,
    input                                                       compute_mac_done_signal,
    input                                                       compute_quantization_done_signal,
    input                                                       compute_activation_done_signal,
    // Input current address from memory
    input           [ADDRESS_IFM_LENGTH-1:0]                    current_address_ifm_write,
    input           [ADDRESS_IFM_LENGTH-1:0]                    current_address_ifm_read,
    input           [ADDRESS_WGT_LENGTH-1:0]                    current_address_wgt_write,
    input           [ADDRESS_WGT_LENGTH-1:0]                    current_address_wgt_read,
    input           [ADDRESS_BIAS_LENGTH-1:0]                   current_address_bias_write,
    input           [ADDRESS_BIAS_LENGTH-1:0]                   current_address_bias_read,  
    // Pooling input (from Max Pooling)
    input                                                       pooling_load_into_buffer_done_signal,
    input                                                       pooling_load_into_memory_done_signal,
    input                                                       pooling_done_operate_signal,
    // Write back data input (from OFM Buffer)
    input                                                       write_back_load_bram_signal,
    input                                                       write_back_load_data_signal,
    input                                                       write_back_done_write_signal,
    // Information decoded by instruction registers
    input           [QUARTER_REGISTER_WIDTH-1:0]                mode_layer,
    input           [QUARTER_REGISTER_WIDTH-1:0]                stride_convolution_x,
    input           [QUARTER_REGISTER_WIDTH-1:0]                stride_convolution_y,
    input           [HALF_REGISTER_WIDTH-1:0]                   dimension_3rd_ifm,
    input           [HALF_REGISTER_WIDTH-1:0]                   num_of_kernels,
    input           [HALF_REGISTER_WIDTH-1:0]                   dimension_2nd_ifm,
    input           [HALF_REGISTER_WIDTH-1:0]                   dimension_1st_ifm,
    input           [HALF_REGISTER_WIDTH-1:0]                   dimension_2nd_wgt,
    input           [HALF_REGISTER_WIDTH-1:0]                   dimension_1st_wgt,
    output reg      [HALF_REGISTER_WIDTH-1:0]                   dimension_2nd_in_pooling,
    output reg      [HALF_REGISTER_WIDTH-1:0]                   dimension_1st_in_pooling,
    // Status register output
    output reg                                                  finish_operation,
    output reg                                                  read_data_flag, 
    output reg                                                  load_data_flag, 
    output reg                                                  compute_data_flag,
    output reg                                                  pooling_data_flag,
    // Time cycle information
    output reg      [REGISTER_WIDTH-1:0]                        current_timecycle,
    // Read data output 
    output reg                                                  reset_read_buffer,
    output reg      [1:0]                                       ready_read_data_bias_flag,
    output reg      [1:0]                                       ready_load_data_bias_flag,
    output reg                                                  ready_read_data_wgt_flag,
    output reg                                                  ready_load_data_wgt_flag,
    output reg                                                  ready_read_data_ifm_flag,
    output reg                                                  ready_load_data_ifm_flag,
    // Load data into compute blocks
    output reg                                                  load_data_pn_ifm_flag,
    output reg                                                  load_data_pn_wgt_flag,
    output reg                                                  load_data_pn_bias_flag,
    output reg                                                  load_data_qa_flag,
    output reg                                                  ready_sample_data_pn_ifm_flag,
    output reg                                                  ready_sample_data_pn_wgt_flag,
    output reg                                                  ready_sample_data_pn_bias_flag,
    output reg                                                  ready_sample_data_qa_flag,
    output reg                                                  reset_address_ifm,
    // Compute data output 
    output reg                                                  calculate_fully_first,
    output reg                                                  reset_compute_buffer,
    output reg                                                  compute_mac_flag,    
    output reg                                                  compute_quantization_flag,   
    output reg                                                  compute_activate_flag,   
    // Pooling output
    output reg                                                  reset_pooling_buffer,
    output reg                                                  reset_pooling_result,
    output reg                                                  pooling_load_flag,
    output reg                                                  pooling_operate_flag,    
    // Write back data output
    output reg                                                  reset_wback_buffer,
    output reg                                                  write_back_load_data_flag,
    output reg                                                  write_back_write_data_flag,
    // Determine next shift mode
    output reg      [SHIFT_MODE_WIDTH-1:0]                      shift_mode
   );


    // --- Additional declarations ---

    // State machine                               
    reg             [STATE_RDATA_WIDTH-1:0]                     current_rdata_state;
    reg             [STATE_COMPUTE_WIDTH-1:0]                   current_compute_state;
    reg             [STATE_POOLING_WIDTH-1:0]                   current_pooling_state;
    reg             [STATE_WBACK_WIDTH-1:0]                     current_wback_state;
    reg             [STATE_RDATA_WIDTH-1:0]                     next_rdata_state;
    reg             [STATE_COMPUTE_WIDTH-1:0]                   next_compute_state;
    reg             [STATE_POOLING_WIDTH-1:0]                   next_pooling_state;
    reg             [STATE_WBACK_WIDTH-1:0]                     next_wback_state;

    reg             [15:0]                                      stride_convolution_y_lut                [0:255];
    reg             [15:0]                                      stride_convolution_x_lut                [0:255];

    reg            [QUARTER_REGISTER_WIDTH-1:0]                 threshold_ifm_count;
    reg            [QUARTER_REGISTER_WIDTH-1:0]                 threshold_wgt_count;
    reg            [2:0]                                        threshold_bias_count;

    reg            [HALF_REGISTER_WIDTH-1:0]                    threshold_wgt_done;
    reg            [4:0]                                        threshold_bias_done;

    reg                                                         enough_data_to_sample_ifm;
    reg                                                         enough_data_to_sample_wgt;
    reg                                                         enough_data_to_sample_bias;

    reg                                                         ready_to_sample_wgt;
    reg                                                         ready_to_sample_bias;

    reg                                                         reset_result_pooling_output;
    // Determine shift mode variables
    reg                                                         read_per_type_done;
    reg             [4:0]                                       convolutional_counter_x;
    reg             [4:0]                                       convolutional_counter_y;
    reg                                                         scan_ifm_done;

    reg             [6:0]                                       ifm_count;
    reg             [6:0]                                       wgt_count;
    reg             [1:0]                                       bias_count;

    reg             [HALF_REGISTER_WIDTH-1:0]                   total_data_ifm_done;
    reg             [HALF_REGISTER_WIDTH-1:0]                   total_data_wgt_done;
    reg             [4:0]                                       total_data_bias_done;

    reg                                                         read_bias_done_flag;
    reg                                                         read_wgt_done_flag;
    reg                                                         read_ifm_done_flag;

    reg             [1:0]                                       reading_type;

    reg             [1:0]                                       compute_count;

    reg                                                         first_compute;

    reg                                                         loading_pooling;

    always @(posedge clk)
    begin
        threshold_bias_count            <= (mode_layer == FULLY_CONNECTED) ? 1 : MAX_DATA_PN_BIAS;
        threshold_wgt_count             <= (dimension_3rd_ifm == 3) ? ((type_of_dimension || mode_layer == FULLY_CONNECTED) ? MAX_DATA_PN_WGT / 3 : NUM_OF_MAX_WGT_3D * PE_ARR_SIZE_1ST) : NUM_OF_MAX_WGT_3D * PE_ARR_SIZE_1ST;
        threshold_ifm_count             <= (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL) ? ((shift_mode == ALL) ? dimension_3rd_ifm * PE_ARR_SIZE_1ST : dimension_3rd_ifm) : dimension_3rd_ifm * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE_1ST;
    
        threshold_bias_done             <= num_of_kernels[4:0];
        threshold_wgt_done              <= num_of_kernels * dimension_2nd_wgt * dimension_1st_wgt;

        ready_to_sample_wgt             <= ((scan_ifm_done || first_compute || mode_layer == FULLY_CONNECTED) && shift_mode == ALL) ? 1'b1 : 1'b0;
        ready_to_sample_bias            <= (scan_ifm_done || first_compute) ? 1'b1 : 1'b0;

        calculate_fully_first           <= (ready_to_sample_bias && mode_layer == FULLY_CONNECTED) ? 1'b1 : 1'b0;

        dimension_2nd_in_pooling        <= (stride_convolution_y > 0) ? ((dimension_2nd_ifm - dimension_2nd_wgt) * stride_convolution_y_lut[stride_convolution_y]) + 1 : 0;
        dimension_1st_in_pooling        <= (stride_convolution_x > 0) ? ((dimension_1st_ifm - dimension_1st_wgt) * stride_convolution_x_lut[stride_convolution_x]) + 1 : 0;
    end

    always @(posedge clk)
    begin
        #0.25;
        enough_data_to_sample_ifm       <= (current_address_ifm_read + threshold_ifm_count <= current_address_ifm_write) ? 1'b1 : 1'b0;
        enough_data_to_sample_wgt       <= (current_address_wgt_read + threshold_wgt_count <= current_address_wgt_write) ? 1'b1 : 1'b0;
        enough_data_to_sample_bias      <= (current_address_bias_read + threshold_bias_count <= current_address_bias_write) ? 1'b1 : 1'b0;
    end

    always @(posedge clk)
    begin
        // Control status of accelerator
        read_data_flag                  <= (next_rdata_state == RDATA_BIAS_READ || next_rdata_state == RDATA_WGT_READ || next_rdata_state == RDATA_IFM_READ) ? 1'b1 : 1'b0;
        load_data_flag                  <= (next_rdata_state == RDATA_BIAS_LOAD || next_rdata_state == RDATA_WGT_LOAD || next_rdata_state == RDATA_IFM_LOAD) ? 1'b1 : 1'b0;
        compute_data_flag               <= (next_compute_state == COMPUTE_WAIT || next_compute_state == COMPUTE_OPERATE) ? 1'b1 : 1'b0;
        pooling_data_flag               <= (next_pooling_state == POOLING_WAIT || next_pooling_state == POOLING_LOAD_OPERATE) ? 1'b1 : 1'b0;
        finish_operation                <= (next_wback_state == WBACK_FINISH) ? 1'b1 : 1'b0;
    end

    always @(posedge clk)
    begin
        #0.5;
        // Control reset buffer
        reset_read_buffer               <= (next_rdata_state == RDATA_START) ? 1'b1 : 1'b0;
        reset_address_ifm               <= ((next_rdata_state == RDATA_START || (scan_ifm_done && current_compute_state == COMPUTE_OPERATE && ((mode_layer == FULLY_CONNECTED && total_data_ifm_done == dimension_1st_ifm) || mode_layer != FULLY_CONNECTED))) && threshold_bias_done != total_data_bias_done && threshold_wgt_done != total_data_wgt_done) ? 1'b1 : 1'b0;
        reset_compute_buffer            <= (current_compute_state == COMPUTE_START) ? 1'b1 : 1'b0;
        reset_pooling_buffer            <= (current_pooling_state == POOLING_START) ? 1'b1 : 1'b0;
        reset_wback_buffer              <= (current_wback_state == WBACK_START) ? 1'b1 : 1'b0;
        reset_result_pooling_output     <= (!rst_n || write_back_load_data_signal) ? 1'b0 : 1'b1;  
    end

    initial begin
        for (integer i = 0; i < 256; i = i + 1) 
        begin
            stride_convolution_y_lut[i] = (i > 0) ? (1 << (i - 1)) : 1;
            stride_convolution_x_lut[i] = (i > 0) ? (1 << (i - 1)) : 1;
        end
    end

    // Determine shift mode with next cycle read ifm_data 
    task determine_shift_mode();
        if (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)
        begin
            // ALL
            if (convolutional_counter_x == 0 && convolutional_counter_y == 0)
            begin
                convolutional_counter_x     = dimension_1st_wgt;
                convolutional_counter_y     = dimension_2nd_wgt;
                scan_ifm_done               = 0;
                shift_mode                  = ALL;
            end
            // RIGHT
            else if (convolutional_counter_x + stride_convolution_x <= dimension_1st_ifm && shift_mode != LEFT)
            begin
                convolutional_counter_x     = convolutional_counter_x + stride_convolution_x;
                shift_mode                  = RIGHT;
                scan_ifm_done           = 0;
            end
            // LEFT
            else if (convolutional_counter_x >= dimension_1st_wgt + stride_convolution_x && convolutional_counter_x <= dimension_1st_ifm && (shift_mode == DOWN || shift_mode == LEFT))
            begin
                convolutional_counter_x     = convolutional_counter_x - stride_convolution_x;
                shift_mode                  = LEFT;
                scan_ifm_done           = 0;
            end
            // DOWN
            else if (convolutional_counter_y + stride_convolution_y <= dimension_2nd_ifm && 
                     ((convolutional_counter_x == dimension_1st_wgt && shift_mode == LEFT) || 
                      (convolutional_counter_x >= dimension_1st_ifm && shift_mode == RIGHT)))
            begin
                convolutional_counter_y     = convolutional_counter_y + stride_convolution_y;
                shift_mode                  = DOWN;
                scan_ifm_done               = 0;
            end 
            else
            begin
                convolutional_counter_x     = dimension_1st_wgt;
                convolutional_counter_y     = dimension_2nd_wgt;
                shift_mode                  = ALL;
                scan_ifm_done               = 1;
            end
        end
        else 
        begin
            shift_mode                      = ALL;
            if (total_data_ifm_done >= dimension_1st_ifm && total_data_ifm_done)
                scan_ifm_done               = 1;
            else
                scan_ifm_done               = 0;
        end        
    endtask

    // Handle state transitions (non-blocking)
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            current_rdata_state                     <= RDATA_START;
        end
        else
        begin
            current_rdata_state                     <= next_rdata_state;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            current_compute_state                   <= COMPUTE_START;
        end
        else
        begin
            current_compute_state                   <= next_compute_state;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            current_pooling_state                   <= POOLING_START;
        end
        else
        begin
            current_pooling_state                   <= next_pooling_state;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin 
        if (!rst_n)
        begin
            current_wback_state                     <= WBACK_START;
        end
        else
        begin
            current_wback_state                     <= next_wback_state;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            current_timecycle                       <= 0;
        end
        else if (finish_operation)
        begin
            current_timecycle                       <= current_timecycle;
        end
        else
        begin
            current_timecycle                       <= current_timecycle + 1;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            bias_count                              <= 0;
        end
        else if (load_data_pn_bias_flag)
        begin
            bias_count                              <= bias_count + 1;
        end
        else
        begin
            bias_count                              <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            wgt_count                               <= 0;
        end
        else if (load_data_pn_wgt_flag)
        begin
            wgt_count                               <= wgt_count + 1;
        end
        else
        begin
            wgt_count                               <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            ifm_count                               <= 0;
        end
        else if (load_data_pn_ifm_flag)
        begin
            ifm_count                               <= ifm_count + 1;
        end
        else
        begin
            ifm_count                               <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            total_data_bias_done                     <= 0;
        end
        else if (load_data_pn_bias_flag)
        begin
            total_data_bias_done                     <= total_data_bias_done + 1;
        end
        else
        begin
            total_data_bias_done                     <= total_data_bias_done;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            total_data_wgt_done                     <= 0;
        end
        else if (load_data_pn_wgt_flag)
        begin
            total_data_wgt_done                     <= total_data_wgt_done + 3;
        end
        else
        begin
            total_data_wgt_done                     <= total_data_wgt_done;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            total_data_ifm_done                     <= 0;
        end
        else if (load_data_pn_ifm_flag)
        begin
            total_data_ifm_done                     <= (total_data_ifm_done == dimension_1st_ifm) ? 3 : total_data_ifm_done + 3;
        end
        else
        begin
            total_data_ifm_done                     <= total_data_ifm_done;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            compute_count                           <= 0;
        end
        else if (compute_mac_flag)
        begin
            compute_count                           <= compute_count + 1;
        end
        else
        begin
            compute_count                           <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        #1;
        if (!rst_n)
        begin
            first_compute                           <= 1;
        end
        else if (next_compute_state == COMPUTE_WAIT && current_compute_state == COMPUTE_OPERATE)
        begin
            first_compute                           <= 0;
        end
    end

    always @(posedge clk or negedge reset_result_pooling_output)
    begin
        if (!reset_result_pooling_output)
        begin
            reset_pooling_result                    <= 1;
        end
        else
        begin
            reset_pooling_result                    <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            loading_pooling                         <= 0;
        end
        else if (compute_activation_done_signal)
        begin
            loading_pooling                         <= 1;
        end
        else
        begin
            loading_pooling                         <= 0;
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            ready_sample_data_pn_ifm_flag           <= 0;
            ready_sample_data_pn_wgt_flag           <= 0;
            ready_sample_data_pn_bias_flag          <= 0;
            ready_sample_data_qa_flag               <= 0;
        end
        else
        begin
            ready_sample_data_pn_ifm_flag           <= load_data_pn_ifm_flag;
            ready_sample_data_pn_wgt_flag           <= load_data_pn_wgt_flag;
            if (mode_layer == FULLY_CONNECTED && !scan_ifm_done && !first_compute && current_compute_state == COMPUTE_WAIT)
            begin
                ready_sample_data_pn_bias_flag      <= 1;
            end
            else
            begin
                ready_sample_data_pn_bias_flag      <= load_data_pn_bias_flag;
            end
            ready_sample_data_qa_flag               <= load_data_qa_flag;
        end
    end


// ---------------------------------------------------------------------------------------------------

// 1. PIPELINE READ DATA -----------------------------------------------------------------------------
// ---------------------------------------------------------------------------------------
// - Process tasks and determine the next state -
    always @(*)       
    begin
        case(current_rdata_state)
            // ---------------------------------------------------------------------------
            // 1.1. State: Start
            RDATA_START: 
            begin
                read_per_type_done                  = 0;
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;
                ready_load_data_bias_flag           = 0;              
                // Next state: RDATA_BIAS_READ
                if (ready_operation && ready_read_data_bias == 2'b01) 
                begin
                    ready_read_data_bias_flag       = 2'b01; 
                    reading_type                    = 2'b01;
                    next_rdata_state                = RDATA_BIAS_READ;
                end
                // Otherwise: Keep stable state 
                else
                begin
                    ready_read_data_bias_flag       = 0;   
                    reading_type                    = 2'b00;                
                    next_rdata_state                = RDATA_START;
                end
            end
            // ---------------------------------------------------------------------------
            // 1.2. State: Read bias data
            RDATA_BIAS_READ:
            begin
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;
                // Next state: RDATA_BIAS_LOAD
                if (((read_data_bias_done_signal && reading_type == 2'b01) || (read_data_quantization_done_signal && reading_type == 2'b10) || ready_read_data_bias == 0) && !read_per_type_done)
                begin
                    ready_load_data_bias_flag       = reading_type;
                    ready_read_data_bias_flag       = 0;
                    next_rdata_state                = RDATA_BIAS_LOAD; 
                    read_per_type_done              = 1;
                end
                // Otherwise: Keep stable state 
                else
                begin
                    ready_read_data_bias_flag       = (read_per_type_done) ? 0 : reading_type;
                    ready_load_data_bias_flag       = (read_per_type_done) ? reading_type : 0;
                    next_rdata_state                = RDATA_BIAS_READ;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.3. State: Load bias data
            RDATA_BIAS_LOAD:
            begin
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;
                ready_load_data_wgt_flag            = 0;
                read_per_type_done                  = 0;
                if (load_data_bias_done_signal && load_data_quantization_done_signal && (ready_read_data_bias == 2'b01 || ready_read_data_bias == 2'b10 || ready_read_data_wgt)) 
                begin
                    ready_load_data_bias_flag       = 0;
                    // Next state: RDATA_BIAS_READ
                    if (ready_read_data_bias > 0)
                    begin
                        reading_type                = ready_read_data_bias;
                        ready_read_data_bias_flag   = ready_read_data_bias;
                        ready_read_data_wgt_flag    = 0;  
                        next_rdata_state            = RDATA_BIAS_READ;   
                    end
                    // Next state: RDATA_WGT_READ
                    else
                    begin
                        reading_type                = 0;
                        ready_read_data_bias_flag   = 0;
                        ready_read_data_wgt_flag    = 1;   
                        next_rdata_state            = RDATA_WGT_READ;
                    end
                end
                // Otherwise: Keep stable state
                else
                begin
                    if ((ready_load_data_bias_flag == 2'b01 && load_data_bias_done_signal || ready_load_data_bias_flag == 2'b10 && load_data_quantization_done_signal))
                    begin
                        ready_load_data_bias_flag   = 0;
                    end
                    else
                    begin
                        ready_load_data_bias_flag   = ready_load_data_bias_flag;
                    end                
                    reading_type                    = 0;
                    ready_read_data_bias_flag       = 0;
                    ready_read_data_wgt_flag        = 0;   
                    next_rdata_state                = RDATA_BIAS_LOAD;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.4. State: Read weight data
            RDATA_WGT_READ:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;              
                // Next state: RDATA_WGT_LOAD
                if ((read_data_wgt_done_signal || !ready_read_data_wgt) && !read_per_type_done)
                begin
                    ready_read_data_wgt_flag        = 0;
                    ready_load_data_wgt_flag        = 1;
                    read_per_type_done              = 1;
                    next_rdata_state                = RDATA_WGT_LOAD;
                end
                // Otherwise: Keep stable state
                else
                begin
                    ready_read_data_wgt_flag        = (read_per_type_done) ? 0 : 1;
                    ready_load_data_wgt_flag        = (read_per_type_done) ? 1 : 0; 
                    next_rdata_state                = RDATA_WGT_READ;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.5. State: Load weight data
            RDATA_WGT_LOAD:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_ifm_flag            = 0;
                read_per_type_done                  = 0;
                if (load_data_wgt_done_signal)
                begin
                    ready_load_data_wgt_flag        = 0;
                    // Next state: RDATA_WGT_READ
                    if (ready_read_data_wgt)
                    begin
                        ready_read_data_wgt_flag    = 1;
                        ready_read_data_ifm_flag    = 0; 
                        next_rdata_state            = RDATA_WGT_READ;  
                    end
                    // Next state: RDATA_IFM_READ
                    else if (ready_read_data_ifm)
                    begin
                        ready_read_data_wgt_flag    = 0;
                        ready_read_data_ifm_flag    = 1;
                        next_rdata_state            = RDATA_IFM_READ;
                    end
                    // Otherwise: Keep stable state
                    else
                    begin
                        ready_read_data_wgt_flag    = 0;
                        ready_read_data_ifm_flag    = 0;                       
                        next_rdata_state            = RDATA_WGT_LOAD;
                    end
                end
                // Otherwise: Keep stable state
                else
                begin
                    ready_load_data_wgt_flag        = 1;
                    ready_read_data_wgt_flag        = 0;
                    ready_read_data_ifm_flag        = 0;
                    next_rdata_state                = RDATA_WGT_LOAD;
                end
            end

            // ---------------------------------------------------------------------------            
            // 1.6. State: Read input feature map data
            RDATA_IFM_READ:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                // Next state: RDATA_IFM_LOAD
                if ((read_data_ifm_done_signal || !ready_read_data_ifm) && !read_per_type_done)
                begin
                    ready_read_data_ifm_flag        = 0;
                    ready_load_data_ifm_flag        = 1; 
                    read_per_type_done              = 1;
                    next_rdata_state                = RDATA_IFM_LOAD;
                end
                // Otherwise: Keep stable state
                else
                begin
                    ready_read_data_ifm_flag        = (read_per_type_done) ? 0 : 1;
                    ready_load_data_ifm_flag        = (read_per_type_done) ? 1 : 0; 
                    next_rdata_state                = RDATA_IFM_READ;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.7. State: Load input feature map data
            RDATA_IFM_LOAD:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                read_per_type_done                  = 0;
                if (load_data_ifm_done_signal) 
                begin
                    ready_load_data_ifm_flag        = 0;
                    // Next state: RDATA_IFM_READ
                    if (ready_read_data_ifm)
                    begin
                        ready_read_data_ifm_flag    = 1;
                        next_rdata_state            = RDATA_IFM_READ;
                    end
                    // Next state: RDATA_WAIT
                    else
                    begin
                        ready_read_data_ifm_flag    = 0;
                        next_rdata_state            = RDATA_WAIT;
                    end
                end
                // Otherwise: Keep stable state
                else
                begin
                    ready_load_data_ifm_flag        = 1;
                    ready_read_data_ifm_flag        = 0;
                    next_rdata_state                = RDATA_IFM_LOAD;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.8. State: Wait read data
            RDATA_WAIT:
            begin
                ready_load_data_ifm_flag            = 0;
                ready_load_data_wgt_flag            = 0;
                ready_load_data_bias_flag           = 0;
                read_per_type_done                  = 0;
                // Determine next state
                if (ready_operation)
                begin
                    // Next state: RDATA_WGT_READ
                    if (ready_read_data_wgt)
                    begin
                        ready_read_data_wgt_flag    = 1;
                        ready_read_data_bias_flag   = 0;
                        ready_read_data_ifm_flag    = 0;
                        next_rdata_state            = RDATA_WGT_READ;
                    end
                    // Next state: RDATA_BIAS_READ
                    else if (ready_read_data_bias > 0)
                    begin
                        ready_read_data_wgt_flag    = 0;
                        ready_read_data_bias_flag   = ready_read_data_bias;
                        ready_read_data_ifm_flag    = 0;
                        next_rdata_state            = RDATA_BIAS_READ;
                    end
                    // Next state: RDATA_IFM_READ
                    else if (ready_read_data_ifm)
                    begin 
                        ready_read_data_wgt_flag    = 0;
                        ready_read_data_bias_flag   = 0;
                        ready_read_data_ifm_flag    = 1;
                        next_rdata_state            = RDATA_IFM_READ;
                    end
                    // Otherwise: Keep stable state
                    else
                    begin
                        ready_read_data_wgt_flag    = 0;
                        ready_read_data_bias_flag   = 0;
                        ready_read_data_ifm_flag    = 0;
                        next_rdata_state            = RDATA_WAIT;
                    end
                end
                // Next state: RDATA_FINISH
                else if (read_done_signal == 1)
                begin
                    ready_read_data_wgt_flag        = 0;
                    ready_read_data_bias_flag       = 0;
                    ready_read_data_ifm_flag        = 0;
                    next_rdata_state                = RDATA_FINISH;
                end
                // Otherwise: Keep stable state
                else
                begin
                    ready_read_data_wgt_flag        = 0;
                    ready_read_data_bias_flag       = 0;
                    ready_read_data_ifm_flag        = 0;
                    next_rdata_state                = RDATA_WAIT;
                end
            end

            // ---------------------------------------------------------------------------
            // 1.9. State: Finish read data
            RDATA_FINISH:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;
                read_per_type_done                  = 0;
                next_rdata_state                    = RDATA_FINISH;
            end

            // ---------------------------------------------------------------------------
            // Default
            default:
            begin
                ready_load_data_bias_flag           = 0;
                ready_read_data_bias_flag           = 0;
                ready_load_data_wgt_flag            = 0;
                ready_read_data_wgt_flag            = 0;
                ready_load_data_ifm_flag            = 0;
                ready_read_data_ifm_flag            = 0;
                read_per_type_done                  = 0;
                next_rdata_state                    = RDATA_START;
            end
        endcase
    end
// ---------------------------------------------------------------------------------------------------


// PIPELINE COMPUTE ----------------------------------------------------------------------------------
// 2. COMPUTE PIPELINE: Process tasks and determine next state
    always @(*)
    begin
        case(current_compute_state)
            COMPUTE_START:
            begin
                convolutional_counter_x             = 0; 
                convolutional_counter_y             = 0; 
                scan_ifm_done                       = 0;
                determine_shift_mode();
            end

            COMPUTE_WAIT:
            begin
                if (next_compute_state == COMPUTE_OPERATE && (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL))
                begin
                    scan_ifm_done                   = 0;
                end
            end

            COMPUTE_OPERATE:
            begin
                if (next_compute_state == COMPUTE_WAIT)
                begin
                    determine_shift_mode();
                end
            end
        endcase
    end

    always @(*) 
    begin 
        case(current_compute_state)
            // 2.1. State: Start compute data
            COMPUTE_START:
            begin
                // Auto reset all compute buffer and update next state: COMPUTE_WAIT
                load_data_pn_ifm_flag               = 0; 
                load_data_pn_wgt_flag               = 0;
                load_data_pn_bias_flag              = 0;
                load_data_qa_flag                   = 0;
                compute_mac_flag                    = 0;
                compute_quantization_flag           = 0;
                compute_activate_flag               = 0;
                read_bias_done_flag                 = 0;
                read_wgt_done_flag                  = 0;
                read_ifm_done_flag                  = 0;
                next_compute_state                  = COMPUTE_WAIT;
            end

            // 2.2. State: Wait compute data
            COMPUTE_WAIT:
            begin
                //#0.1;
                // $display("%t, %b, %b, %b, %b", $realtime, load_data_pn_ifm_flag, ifm_count, threshold_ifm_count, load_data_pn_ifm_done_signal);
                if (load_data_pn_bias_flag == 1 && bias_count == threshold_bias_count && !load_data_pn_bias_done_signal && !load_data_qa_done_signal)
                begin
                    read_bias_done_flag             = 1;   
                    load_data_pn_bias_flag          = 0;
                    load_data_qa_flag               = 0;                  
                end
                else if (enough_data_to_sample_bias && ready_to_sample_bias && !read_bias_done_flag && !load_data_pn_bias_done_signal && !load_data_qa_done_signal && ((mode_layer == FULLY_CONNECTED && compute_quantization_done_signal || mode_layer != FULLY_CONNECTED)))
                begin
                    load_data_pn_bias_flag          = 1;
                    load_data_qa_flag               = 1;  
                    read_bias_done_flag             = 0;
                end
                else if ((shift_mode != ALL && (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)) || (mode_layer == FULLY_CONNECTED && !scan_ifm_done && !first_compute))
                begin
                    read_bias_done_flag             = 1;
                end


                if (load_data_pn_wgt_flag == 1 && (wgt_count == threshold_wgt_count || (ready_sample_data_pn_ifm_flag && total_data_ifm_done == dimension_1st_ifm && mode_layer == FULLY_CONNECTED)) && !load_data_pn_wgt_done_signal)
                begin
                    read_wgt_done_flag              = 1;   
                    load_data_pn_wgt_flag           = 0;                  
                end
                else if ((enough_data_to_sample_wgt || (total_data_ifm_done + threshold_ifm_count > dimension_1st_ifm && total_data_ifm_done < dimension_1st_ifm && mode_layer == FULLY_CONNECTED)) && ready_to_sample_wgt && !read_wgt_done_flag && !load_data_pn_wgt_done_signal)
                begin
                    load_data_pn_wgt_flag           = 1;
                    read_wgt_done_flag              = 0;
                end
                else if (shift_mode != ALL && (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL))
                begin
                    read_wgt_done_flag             = 1;
                end


                if (load_data_pn_ifm_flag == 1 && (ifm_count == threshold_ifm_count || (total_data_ifm_done == dimension_1st_ifm && mode_layer == FULLY_CONNECTED)) && !load_data_pn_ifm_done_signal)
                begin
                    read_ifm_done_flag              = 1;   
                    load_data_pn_ifm_flag           = 0;               
                end
                else if ((enough_data_to_sample_ifm || (total_data_ifm_done + threshold_ifm_count > dimension_1st_ifm && total_data_ifm_done < dimension_1st_ifm && mode_layer == FULLY_CONNECTED)) && !read_ifm_done_flag && !load_data_pn_ifm_done_signal)
                begin
                    load_data_pn_ifm_flag           = 1;
                    read_ifm_done_flag              = 0;
                end

                if (((!read_ifm_done_flag && !read_wgt_done_flag && !read_bias_done_flag && threshold_bias_done == total_data_bias_done) || (threshold_bias_done <total_data_bias_done)) && 
                          scan_ifm_done && compute_mac_done_signal && compute_quantization_done_signal && compute_activation_done_signal)
                begin
                    compute_mac_flag                = 0;  
                    next_compute_state              = COMPUTE_FINISH; 
                end
                else if (read_ifm_done_flag && read_wgt_done_flag & read_bias_done_flag && !ready_sample_data_pn_wgt_flag)
                begin
                    compute_mac_flag                = 1;  
                    next_compute_state              = COMPUTE_OPERATE; 
                end
                else
                begin
                    compute_mac_flag                = 0;  
                    next_compute_state              = COMPUTE_WAIT;                     
                end
                
                if (compute_quantization_done_signal)
                begin
                    compute_quantization_flag       = 0;
                    compute_activate_flag           = 1;       
                end
                else if (compute_activation_done_signal)
                begin
                    compute_activate_flag           = 0;
                end
            end

            // 2.3. State: Computing MAC
            COMPUTE_OPERATE:
            begin
                load_data_pn_ifm_flag               = 0; 
                load_data_pn_wgt_flag               = 0;
                load_data_pn_bias_flag              = 0;
                load_data_qa_flag                   = 0;
                read_bias_done_flag                 = 0;
                read_wgt_done_flag                  = 0;
                read_ifm_done_flag                  = 0;
                // Update next state: COMPUTE_ACTIVATE
                // Disable compute mac flag and enable compute activate flag
                if (compute_count == 3)
                begin
                    compute_mac_flag                = 0;
                end
                if (compute_mac_done_signal == 1 && compute_mac_flag == 0)
                begin
                    compute_quantization_flag       = (mode_layer == FULLY_CONNECTED && !scan_ifm_done) ? 1'b0 : 1'b1;
                    next_compute_state              = COMPUTE_WAIT;
                end
                else 
                begin
                    if (compute_quantization_done_signal)
                    begin
                        compute_quantization_flag   = 0;
                        compute_activate_flag       = 1;       
                    end
                    else if (compute_activation_done_signal)
                    begin
                        compute_activate_flag       = 0;
                    end
                    next_compute_state              = COMPUTE_OPERATE;
                end
            end

            // 2.6. State: Finish computing
            COMPUTE_FINISH:
            begin
                load_data_pn_ifm_flag               = 0; 
                load_data_pn_wgt_flag               = 0;
                load_data_pn_bias_flag              = 0;
                load_data_qa_flag                   = 0;
                compute_mac_flag                    = 0;
                compute_quantization_flag           = 0;
                compute_activate_flag               = 0;
                read_bias_done_flag                 = 0;
                read_wgt_done_flag                  = 0;
                read_ifm_done_flag                  = 0;
                next_compute_state                  = COMPUTE_FINISH;
            end
            // Default
            default:
            begin
                load_data_pn_ifm_flag               = 0; 
                load_data_pn_wgt_flag               = 0;
                load_data_pn_bias_flag              = 0;
                load_data_qa_flag                   = 0;
                compute_mac_flag                    = 0;
                compute_quantization_flag           = 0;
                compute_activate_flag               = 0;
                read_bias_done_flag                 = 0;
                read_wgt_done_flag                  = 0;
                read_ifm_done_flag                  = 0;
                next_compute_state                  = COMPUTE_START;
            end
        endcase
    end
// ---------------------------------------------------------------------------------------------------


// PIPELINE POOLING ----------------------------------------------------------------------------------
    // 3. POOLING PIPELINE: Process tasks and determine next state
    always @(*) 
    begin
        case(current_pooling_state)
            // 3.1. State: Start pooling
            POOLING_START:
            begin
                // Auto reset all pooling buffer and update next state: POOLING_WAIT
                pooling_operate_flag                = 0;
                pooling_load_flag                   = 0; 
                if (mode_layer == PAIR_LAYER && compute_quantization_flag && !compute_activate_flag)
                begin
                    // Update next state: POOLING_LOAD_OPERATE
                    next_pooling_state              = POOLING_WAIT;
                end
                else
                begin
                    // Update next state: COMPUTE_FINISH                  
                    if (mode_layer == FULLY_CONNECTED && current_compute_state == COMPUTE_FINISH)
                    begin
                        next_pooling_state          = POOLING_FINISH;
                    end
                    // Otherwise: Keep stable state
                    else
                    begin
                        next_pooling_state          = POOLING_START;
                    end
                end
            end

            // 3.2. State: Wait
            POOLING_WAIT:
            begin
                // Disable reset pooling buffer 
                // Disable pooling data flag and pooling load flag
                pooling_operate_flag                = 0;
                pooling_load_flag                   = 0;  
                if (mode_layer == PAIR_LAYER && !compute_activate_flag && !compute_activation_done_signal)
                begin
                    // Update next state: POOLING_LOAD_OPERATE
                    next_pooling_state              = POOLING_LOAD_OPERATE;
                end
                else 
                begin
                    next_pooling_state              = POOLING_WAIT;
                end
            end

            // 3.3 - 3.4. State: Load data and operate data
            POOLING_LOAD_OPERATE:
            begin
                #0.2;
                // POOLING_LOAD
                if (compute_activation_done_signal)
                begin
                    if (loading_pooling || pooling_load_into_buffer_done_signal || pooling_load_into_memory_done_signal)
                    begin
                        pooling_load_flag           = 0;
                    end
                    else 
                    begin
                        pooling_load_flag           = 1;
                    end
                end
                else
                begin
                    pooling_load_flag               = 0;
                end

                // POOLING_OPERATE
                pooling_operate_flag                = 1;

                // Update next state: POOLING_FINISH
                if (pooling_done_operate_signal && current_compute_state == COMPUTE_FINISH)
                begin
                    next_pooling_state              = POOLING_FINISH;                     
                end
                // Otherwise: Keep stable state
                else
                begin
                    next_pooling_state              = POOLING_LOAD_OPERATE;
                end
            end

            // 3.5. State: Write data output
            POOLING_FINISH:
            begin 
                pooling_operate_flag                = 0;
                pooling_load_flag                   = 0;
                next_pooling_state                  = POOLING_FINISH;
            end

            // Default
            default:
            begin 
                pooling_operate_flag                = 0;
                pooling_load_flag                   = 0;
                next_pooling_state                  = POOLING_START;
            end
        endcase
    end
// ---------------------------------------------------------------------------------------------------


// PIPELINE WRITE BACK -------------------------------------------------------------------------------
    // 4. WRITE_BACK PIPELINE: Process tasks and determine next state
    always @(*) 
    begin
        case(current_wback_state)
            // 4.1. State: Start write back data
            WBACK_START:
            begin
                write_back_load_data_flag           = 0;
                write_back_write_data_flag          = 0;
                next_wback_state                    = WBACK_WAIT;
            end

            // 4.2. State: Wait
            WBACK_WAIT:
            begin
                write_back_write_data_flag          = 0;
                // Update next state: WBACK_FINISH
                if ((current_compute_state == COMPUTE_FINISH && (mode_layer == FULLY_CONNECTED || mode_layer == CONVOLUTIONAL)) ||
                    (current_pooling_state == POOLING_FINISH && mode_layer == PAIR_LAYER)) 
                begin
                    write_back_load_data_flag       = 0;
                    next_wback_state                = WBACK_FINISH;
                end
                // Update next state: WBACK_LOAD
                else if (!write_back_load_data_signal && 
                     ((pooling_done_operate_signal && mode_layer == PAIR_LAYER) ||
                      (compute_activation_done_signal && !compute_quantization_flag && mode_layer == CONVOLUTIONAL) ||
                      (scan_ifm_done && compute_activation_done_signal && !compute_quantization_flag && mode_layer == FULLY_CONNECTED)))
                begin
                    write_back_load_data_flag       = 1;
                    next_wback_state                = WBACK_LOAD;
                end
                // Otherwise: Keep stable state
                else
                begin
                    write_back_load_data_flag       = 0;                    
                    next_wback_state                = WBACK_WAIT;
                end
            end

            // 4.3. State: Load data into buffer
            WBACK_LOAD:
            begin
                // Update next state: WBACK_WRITE
                if (write_back_load_data_signal == 1) 
                begin
                    write_back_write_data_flag      = 0;
                    write_back_load_data_flag       = 0;
                    if (current_rdata_state != RDATA_FINISH)
                    begin
                        next_wback_state            = WBACK_WAIT;
                    end
                    else
                    begin
                        next_wback_state            = WBACK_LOAD;
                    end
                end
                // Otherwise: Keep stable state
                else
                begin
                    if (write_back_load_bram_signal == 0)
                    begin
                        write_back_write_data_flag  = 1;
                        next_wback_state            = WBACK_WRITE;                        
                    end
                    else
                    begin
                        write_back_write_data_flag  = 0;
                        next_wback_state            = WBACK_LOAD;
                    end                    
                end
            end

            // 4.4. State: Write data output
            WBACK_WRITE:
            begin
                write_back_load_data_flag           = 0;
                // Update next state: WBACK_WAIT
                if (write_back_done_write_signal == 1 && ((!scan_ifm_done && mode_layer == FULLY_CONNECTED) || mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL))
                begin
                    write_back_write_data_flag      = 0;
                    next_wback_state                = WBACK_WAIT;
                end
                else if (write_back_done_write_signal == 1 && current_compute_state == COMPUTE_FINISH && mode_layer == FULLY_CONNECTED)
                begin
                    write_back_load_data_flag       = 0;
                    next_wback_state                = WBACK_FINISH;
                end
                // Otherwise: Keep stable state
                else
                begin
                    write_back_write_data_flag      = 1;
                    next_wback_state                = WBACK_WRITE;
                end
            end

            // 4.5. State: Finish write back
            WBACK_FINISH:
            begin 
                write_back_load_data_flag           = 0;
                write_back_write_data_flag          = 0;
                next_wback_state                    = WBACK_FINISH;
            end
            // Default
            default:
            begin  
                write_back_load_data_flag           = 0;
                write_back_write_data_flag          = 0;
                next_wback_state                    = WBACK_START;
            end
        endcase
    end
// ---------------------------------------------------------------------------------------------------
endmodule
// *******************************************************************************************