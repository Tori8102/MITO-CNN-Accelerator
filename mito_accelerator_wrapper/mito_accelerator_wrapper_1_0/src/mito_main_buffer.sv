`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/17/2024 04:37:00 PM
// Design Name: 
// Module Name: mito_main_buffer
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
// ** MODULE MAIN BUFFER **
   module  mito_main_buffer
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    // Input buffer
    parameter           INPUT_IFM_REG               = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG               = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG              = 3,                                    // Number of BIAS registers
    parameter           IFM_DATA_WIDTH              = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH              = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH             = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH      = 4,
    parameter           COUNTER_BUF_WGT_LENGTH      = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH     = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13
   )
    // --- I/O ---
   (input                                           clk, 
    input                                           rst_n, 
    input                                           reset_write_buffer, 
    input                                           reset_address_read_ifm,                   
    input wire                                      write_buffer_ifm_signal,
    input wire                                      write_buffer_wgt_signal,
    input wire          [1:0]                       write_buffer_bias_signal,
    input wire                                      write_memory_ifm_signal,
    input wire                                      write_memory_wgt_signal,
    input wire          [1:0]                       write_memory_bias_signal,
    input wire                                      write_pn_ifm_signal,
    input wire                                      write_pn_wgt_signal,
    input wire                                      write_pn_bias_signal,
    input wire                                      write_qa_quantization_signal,
    input signed        [REGISTER_WIDTH-1:0]        input_ifm_data, 
    input signed        [REGISTER_WIDTH-1:0]        input_wgt_data, 
    input signed        [REGISTER_WIDTH-1:0]        input_bias_data, 
    input signed        [REGISTER_WIDTH-1:0]        input_quantization_data, 
    output bit          [ADDRESS_IFM_LENGTH-1:0]    address_ifm_write,
    output bit          [ADDRESS_IFM_LENGTH-1:0]    address_ifm_read,
    output bit          [ADDRESS_WGT_LENGTH-1:0]    address_wgt_write,
    output bit          [ADDRESS_WGT_LENGTH-1:0]    address_wgt_read,
    output bit          [ADDRESS_BIAS_LENGTH-1:0]   address_quantization_write,
    output bit          [ADDRESS_BIAS_LENGTH-1:0]   address_quantization_read,  
    output logic                                    write_buffer_ready_ifm_flag,
    output logic                                    write_buffer_ready_wgt_flag,
    output logic                                    write_buffer_ready_bias_flag,
    output logic                                    write_buffer_ready_quantization_flag,
    output logic                                    write_memory_ready_ifm_flag,
    output logic                                    write_memory_ready_wgt_flag,
    output logic                                    write_memory_ready_bias_flag,
    output logic                                    write_memory_ready_quantization_flag,
    output logic                                    received_register_data_ifm,
    output logic                                    received_register_data_wgt,
    output logic        [1:0]                       received_register_data_bias,
    output logic signed [REGISTER_WIDTH-1:0]        main_output_ifm,
    output logic signed [REGISTER_WIDTH-1:0]        main_output_wgt, 
    output logic signed [REGISTER_WIDTH-1:0]        main_output_bias,
    output logic signed [QUARTER_REGISTER_WIDTH-1:0]main_output_quantization_n,
    output logic signed [HALF_REGISTER_WIDTH-1:0]   main_output_quantization_m0
   );
  
    generate
    // --- Connections ---        
    mito_ifm_buffer     ifmbuf                     (.clk(clk),
                                                    .rst_n(rst_n),
                                                    .reset_write_buffer(reset_write_buffer),
                                                    .reset_address_read(reset_address_read_ifm),
                                                    .valid_write_to_buffer(write_buffer_ifm_signal),
                                                    .valid_write_to_memory(write_memory_ifm_signal),
                                                    .valid_write_to_pn(write_pn_ifm_signal),
                                                    .ifm_input(input_ifm_data),
                                                    .write_buffer_ready_flag(write_buffer_ready_ifm_flag),
                                                    .write_memory_ready_flag(write_memory_ready_ifm_flag),
                                                    .received_register_data_ifm(received_register_data_ifm),
                                                    .address_ifm_write(address_ifm_write),
                                                    .address_ifm_read(address_ifm_read),
                                                    .ifm_output(main_output_ifm)
                                                   );

    mito_wgt_buffer     wgtbuf                     (.clk(clk),
                                                    .rst_n(rst_n),
                                                    .reset_write_buffer(reset_write_buffer),
                                                    .valid_write_to_buffer(write_buffer_wgt_signal),
                                                    .valid_write_to_memory(write_memory_wgt_signal),
                                                    .valid_write_to_pn(write_pn_wgt_signal),
                                                    .wgt_input(input_wgt_data),
                                                    .write_buffer_ready_flag(write_buffer_ready_wgt_flag),
                                                    .write_memory_ready_flag(write_memory_ready_wgt_flag),
                                                    .received_register_data_wgt(received_register_data_wgt),
                                                    .address_wgt_write(address_wgt_write),
                                                    .address_wgt_read(address_wgt_read),
                                                    .wgt_output(main_output_wgt)
                                                   );

    mito_bias_buffer    biasbuf                    (.clk(clk),
                                                    .rst_n(rst_n),
                                                    .reset_write_buffer(reset_write_buffer),
                                                    .valid_write_to_buffer(write_buffer_bias_signal),
                                                    .valid_write_to_memory(write_memory_bias_signal),
                                                    .valid_write_to_pn(write_pn_bias_signal),
                                                    .bias_input(input_bias_data),
                                                    .write_buffer_ready_flag(write_buffer_ready_bias_flag),
                                                    .write_memory_ready_flag(write_memory_ready_bias_flag),
                                                    .received_register_data_bias(received_register_data_bias[0]),                        
                                                    .bias_output(main_output_bias)
                                                   );        

    mito_quantization_buffer    
                        quanbuf                    (.clk(clk),
                                                    .rst_n(rst_n),
                                                    .reset_write_buffer(reset_write_buffer),
                                                    .valid_write_to_buffer(write_buffer_bias_signal),
                                                    .valid_write_to_memory(write_memory_bias_signal),
                                                    .valid_write_to_pn(write_qa_quantization_signal),
                                                    .quantization_input(input_quantization_data),
                                                    .write_buffer_ready_flag(write_buffer_ready_quantization_flag),
                                                    .write_memory_ready_flag(write_memory_ready_quantization_flag),
                                                    .received_register_data_bias(received_register_data_bias[1]), 
                                                    .address_quantization_write(address_quantization_write),
                                                    .address_quantization_read(address_quantization_read),      
                                                    .quantization_n_output(main_output_quantization_n),
                                                    .quantization_m0_output(main_output_quantization_m0)
                                                   );        
    endgenerate     
endmodule
// *******************************************************************************************


// *******************************************************************************************
// -------------------------------------------------------------------------------------------
// INPUT FEATURE MAP BUFFER
module mito_ifm_buffer
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    // Input buffer
    parameter           INPUT_IFM_REG               = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG               = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG              = 3,                                    // Number of BIAS registers
    parameter           IFM_DATA_WIDTH              = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH              = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH             = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH      = 4,
    parameter           COUNTER_BUF_WGT_LENGTH      = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH     = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13
   )
    // I/O  
   (input                                           clk, 
    input                                           rst_n, 
    input                                           reset_write_buffer, 
    input                                           reset_address_read,
    input wire                                      valid_write_to_buffer,
    input wire                                      valid_write_to_memory,
    input wire                                      valid_write_to_pn,
    input signed        [REGISTER_WIDTH-1:0]        ifm_input, 
    output logic                                    write_buffer_ready_flag,
    output logic                                    write_memory_ready_flag,
    output logic                                    received_register_data_ifm,
    output bit          [ADDRESS_IFM_LENGTH-1:0]    address_ifm_write,
    output bit          [ADDRESS_IFM_LENGTH-1:0]    address_ifm_read,
    output logic signed [REGISTER_WIDTH-1:0]        ifm_output    
   );

    // Memory buffer
    logic               [REGISTER_WIDTH-1:0]        ifm_buffer                              [INPUT_IFM_REG-1:0];
    wire                [REGISTER_WIDTH-1:0]        ifm_buffer_to_memory;

    // Counters
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0]current_counter_unit_read_to_buffer;
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0]num_of_data_read_to_buffer;
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0]next_counter_unit_read_to_buffer;

    // Counters
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0]current_counter_unit_read_to_memory;
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0]next_counter_unit_read_to_memory;

    generate
        bram_memory_ifm
            bram_ifm    (.clk                       (clk),
                         .bram_enable               (rst_n),
                         .addr_ifm_write            (address_ifm_write),
                         .addr_ifm_read             (address_ifm_read),
                         .write_enable              (valid_write_to_memory),
                         .read_enable               (valid_write_to_pn),
                         .bram_data_in              (ifm_buffer_to_memory),
                         .bram_data_out             (ifm_output)
                        );
    endgenerate

    assign ifm_buffer_to_memory = (next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory <= INPUT_IFM_REG - 1) ? ifm_buffer[next_counter_unit_read_to_memory] : 0;

    always @(posedge clk)
    begin    
        write_buffer_ready_flag <= (rst_n && (next_counter_unit_read_to_buffer >= 0 && next_counter_unit_read_to_buffer < INPUT_IFM_REG - 1)) ? 1'b0 : 1'b1; 
        write_memory_ready_flag <= (rst_n && (next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory < num_of_data_read_to_buffer - 1)) ? 1'b0: 1'b1;
    end
    
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            current_counter_unit_read_to_buffer <= -1;
            current_counter_unit_read_to_memory <= -1;
            num_of_data_read_to_buffer <= 0;
            received_register_data_ifm <= 0;
        end 
        else 
        begin
            current_counter_unit_read_to_buffer <= next_counter_unit_read_to_buffer;
            current_counter_unit_read_to_memory <= next_counter_unit_read_to_memory;
            if (valid_write_to_buffer)
            begin
                num_of_data_read_to_buffer <= next_counter_unit_read_to_buffer + 1;
                received_register_data_ifm <= 1;
            end
            else
            begin
                received_register_data_ifm <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_ifm_write <= 0;
        end 
        else if (valid_write_to_memory) 
        begin
            address_ifm_write <= address_ifm_write + 1;
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_address_read) 
        begin
            address_ifm_read <= 0;
        end 
        else 
        begin
            if (valid_write_to_pn) 
            begin
                address_ifm_read <= address_ifm_read + 1;
            end
        end
    end

    // Ifm buffer write process
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer)
        begin
            for (int i = 0; i < INPUT_IFM_REG; i++) begin
                ifm_buffer[i] <= 0;
            end
        end
        else if (valid_write_to_buffer && next_counter_unit_read_to_buffer < INPUT_IFM_REG) 
        begin
            ifm_buffer[next_counter_unit_read_to_buffer] <= ifm_input;
        end
    end

    // Counter update for buffer and memory
    always_comb 
    begin
        if (valid_write_to_buffer) 
        begin
            next_counter_unit_read_to_buffer = (current_counter_unit_read_to_buffer >= INPUT_IFM_REG - 1) ? 0 : current_counter_unit_read_to_buffer + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_buffer = -1;
        end

        if (valid_write_to_memory) 
        begin
            next_counter_unit_read_to_memory = (current_counter_unit_read_to_memory >= INPUT_IFM_REG - 1) ? 0 : current_counter_unit_read_to_memory + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_memory = -1;
        end
    end    
endmodule 
// -------------------------------------------------------------------------------------------

// -------------------------------------------------------------------------------------------
// WEIGHT BUFFER
module mito_wgt_buffer
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    // Input buffer
    parameter           INPUT_IFM_REG               = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG               = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG              = 3,                                    // Number of BIAS registers
    parameter           IFM_DATA_WIDTH              = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH              = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH             = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH      = 4,
    parameter           COUNTER_BUF_WGT_LENGTH      = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH     = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13
   )
    // I/O   
   (input                                           clk, 
    input                                           rst_n, 
    input                                           reset_write_buffer,
    input wire                                      valid_write_to_buffer,
    input wire                                      valid_write_to_memory,
    input wire                                      valid_write_to_pn,
    input signed        [REGISTER_WIDTH-1:0]        wgt_input, 
    // output logic                                    read_done_flag,
    output logic                                    write_buffer_ready_flag,
    output logic                                    write_memory_ready_flag,
    output logic                                    received_register_data_wgt,
    output bit          [ADDRESS_WGT_LENGTH-1:0]    address_wgt_write,
    output bit          [ADDRESS_WGT_LENGTH-1:0]    address_wgt_read,
    output logic signed [REGISTER_WIDTH-1:0]        wgt_output  
   );

    // Memory buffer
    logic               [REGISTER_WIDTH-1:0]        wgt_buffer                              [INPUT_WGT_REG-1:0];
    wire                [REGISTER_WIDTH-1:0]        wgt_buffer_to_memory;

    // Counters
    bit                 [COUNTER_BUF_WGT_LENGTH-1:0]current_counter_unit_read_to_buffer;
    bit                 [COUNTER_BUF_WGT_LENGTH-1:0]num_of_data_read_to_buffer;
    bit                 [COUNTER_BUF_WGT_LENGTH-1:0]next_counter_unit_read_to_buffer;

    // Counters
    bit                 [COUNTER_BUF_WGT_LENGTH-1:0]current_counter_unit_read_to_memory;
    bit                 [COUNTER_BUF_WGT_LENGTH-1:0]next_counter_unit_read_to_memory;

    generate
        bram_memory_wgt
            bram_wgt    (.clk                       (clk),
                         .bram_enable               (rst_n),
                         .addr_wgt_write            (address_wgt_write),
                         .addr_wgt_read             (address_wgt_read),
                         .write_enable              (valid_write_to_memory),
                         .read_enable               (valid_write_to_pn),
                         .bram_data_in              (wgt_buffer_to_memory),
                         .bram_data_out             (wgt_output)
                        );
    endgenerate


    assign  wgt_buffer_to_memory = (next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory <= INPUT_WGT_REG - 1) ? wgt_buffer[next_counter_unit_read_to_memory] : 0;

    always @(posedge clk)
    begin
        write_buffer_ready_flag <= (rst_n && (valid_write_to_buffer && next_counter_unit_read_to_buffer >= 0 && next_counter_unit_read_to_buffer < INPUT_WGT_REG - 1)) ? 1'b0: 1'b1;
        write_memory_ready_flag <= (rst_n && (valid_write_to_memory && next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory < num_of_data_read_to_buffer - 1)) ? 1'b0: 1'b1;
    end
    

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            current_counter_unit_read_to_buffer <= -1;
            current_counter_unit_read_to_memory <= -1;
            num_of_data_read_to_buffer <= 0;
            received_register_data_wgt <= 0;
        end 
        else 
        begin
            current_counter_unit_read_to_buffer <= next_counter_unit_read_to_buffer;
            current_counter_unit_read_to_memory <= next_counter_unit_read_to_memory;
            if (valid_write_to_buffer)
            begin
                num_of_data_read_to_buffer <= next_counter_unit_read_to_buffer + 1;
                received_register_data_wgt <= 1;
            end
            else
            begin
                received_register_data_wgt <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_wgt_write <= 0;
        end 
        else if (valid_write_to_memory) 
        begin
            address_wgt_write <= address_wgt_write + 1;
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_wgt_read <= 0;
        end 
        else 
        begin
            if (valid_write_to_pn) 
            begin
                address_wgt_read <= address_wgt_read + 1;
            end
        end
    end

    // wgt buffer write process
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer)
        begin
            for (int i = 0; i < INPUT_WGT_REG; i++) begin
                wgt_buffer[i] <= 0;
            end
        end
        else if (valid_write_to_buffer && next_counter_unit_read_to_buffer < INPUT_WGT_REG) 
        begin
            wgt_buffer[next_counter_unit_read_to_buffer] <= wgt_input;
        end
    end

    // Counter update for buffer and memory
    always_comb 
    begin
        if (valid_write_to_buffer) 
        begin
            next_counter_unit_read_to_buffer = (current_counter_unit_read_to_buffer >= INPUT_WGT_REG - 1) ? 0 : current_counter_unit_read_to_buffer + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_buffer = -1;
        end

        if (valid_write_to_memory) 
        begin
            next_counter_unit_read_to_memory = (current_counter_unit_read_to_memory >= INPUT_WGT_REG - 1) ? 0 : current_counter_unit_read_to_memory + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_memory = -1;
        end
    end    
endmodule 

// -------------------------------------------------------------------------------------------
// BIAS BUFFER
module mito_bias_buffer 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    // Input buffer
    parameter           INPUT_IFM_REG               = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG               = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG              = 3,                                    // Number of BIAS registers
    parameter           IFM_DATA_WIDTH              = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH              = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH             = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH      = 4,
    parameter           COUNTER_BUF_WGT_LENGTH      = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH     = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13
   )
    // I/O   
   (input                                           clk, 
    input                                           rst_n, 
    input                                           reset_write_buffer,
    input wire          [1:0]                       valid_write_to_buffer,
    input wire          [1:0]                       valid_write_to_memory,
    input wire                                      valid_write_to_pn,
    input signed        [REGISTER_WIDTH-1:0]        bias_input, 
    output logic                                    write_buffer_ready_flag,
    output logic                                    write_memory_ready_flag,
    output logic                                    received_register_data_bias,
    output logic signed [REGISTER_WIDTH-1:0]        bias_output 
   );

    // Memory buffer
    logic               [REGISTER_WIDTH-1:0]        bias_buffer                             [INPUT_BIAS_REG-1:0];
    wire                [REGISTER_WIDTH-1:0]        bias_buffer_to_memory;

    // Counters
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]current_counter_unit_read_to_buffer;
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0] num_of_data_read_to_buffer;
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]next_counter_unit_read_to_buffer;

    // Counters
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]current_counter_unit_read_to_memory;
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]next_counter_unit_read_to_memory;     

    bit                 [ADDRESS_BIAS_LENGTH-1:0]   address_bias_write;
    bit                 [ADDRESS_BIAS_LENGTH-1:0]   address_bias_read;  

    generate
        bram_memory_bias
            bram_bias   (.clk                       (clk),
                         .bram_enable               (rst_n),
                         .addr_bias_write           (address_bias_write),
                         .addr_bias_read            (address_bias_read),
                         .write_enable              (valid_write_to_memory[0]),
                         .read_enable               (valid_write_to_pn),
                         .bram_data_in              (bias_buffer_to_memory),
                         .bram_data_out             (bias_output)
                        );
    endgenerate

    assign  bias_buffer_to_memory = (next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory <= INPUT_BIAS_REG - 1) ? bias_buffer[next_counter_unit_read_to_memory] : 0;
   
    always @(posedge clk)
    begin
        write_buffer_ready_flag <= (rst_n && (valid_write_to_buffer == 2'b01 && next_counter_unit_read_to_buffer >= 0 && next_counter_unit_read_to_buffer < INPUT_BIAS_REG - 1)) ? 1'b0: 1'b1;
        write_memory_ready_flag <= (rst_n && (valid_write_to_memory == 2'b01 && next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory < num_of_data_read_to_buffer - 1)) ? 1'b0: 1'b1;
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            current_counter_unit_read_to_buffer <= -1;
            current_counter_unit_read_to_memory <= -1;
            num_of_data_read_to_buffer <= 0;
            received_register_data_bias <= 0;
        end 
        else 
        begin
            current_counter_unit_read_to_buffer <= next_counter_unit_read_to_buffer;
            current_counter_unit_read_to_memory <= next_counter_unit_read_to_memory;
            if (valid_write_to_buffer == 2'b01)
            begin
                num_of_data_read_to_buffer <= next_counter_unit_read_to_buffer + 1;
                received_register_data_bias <= 1;
            end
            else
            begin
                received_register_data_bias <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_bias_write <= 0;
        end 
        else if (valid_write_to_memory == 2'b01) 
        begin
            address_bias_write <= address_bias_write + 1;
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_bias_read <= 0;
        end 
        else 
        begin
            if (valid_write_to_pn) 
            begin
                address_bias_read <= address_bias_read + 1;
            end
        end
    end

    // Bias buffer write process
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer)
        begin
            for (int i = 0; i < INPUT_BIAS_REG; i++) begin
                bias_buffer[i] <= 0;
            end
        end
        else if (valid_write_to_buffer == 2'b01 && next_counter_unit_read_to_buffer < INPUT_BIAS_REG) 
        begin
            bias_buffer[next_counter_unit_read_to_buffer] <= bias_input;
        end
    end

    // Counter update for buffer and memory
    always_comb 
    begin
        if (valid_write_to_buffer == 2'b01) 
        begin
            next_counter_unit_read_to_buffer = (current_counter_unit_read_to_buffer >= INPUT_BIAS_REG - 1) ? 0 : current_counter_unit_read_to_buffer + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_buffer = -1;
        end

        if (valid_write_to_memory == 2'b01) 
        begin
            next_counter_unit_read_to_memory = (current_counter_unit_read_to_memory >= INPUT_BIAS_REG - 1) ? 0 : current_counter_unit_read_to_memory + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_memory = -1;
        end
    end
endmodule
// -------------------------------------------------------------------------------------------

// -------------------------------------------------------------------------------------------
// QUANTIZATION BUFFER
module mito_quantization_buffer 
  #(
    parameter           REGISTER_WIDTH              = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH         = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH      = REGISTER_WIDTH/4,                     // Register width from memory
    // Input buffer
    parameter           INPUT_IFM_REG               = 3,                                    // Number of IFM registers 
    parameter           INPUT_WGT_REG               = 3,                                    // Number of WGT registers
    parameter           INPUT_BIAS_REG              = 3,                                    // Number of BIAS registers
    parameter           IFM_DATA_WIDTH              = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH              = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH             = 32,                                   // Bias input width 
    parameter           COUNTER_BUF_IFM_LENGTH      = 4,
    parameter           COUNTER_BUF_WGT_LENGTH      = 4,
    parameter           COUNTER_BUF_BIAS_LENGTH     = 2,
    // Address to access BRAM memory
    parameter           ADDRESS_BIAS_LENGTH         = 8,
    parameter           ADDRESS_IFM_LENGTH          = 13,
    parameter           ADDRESS_WGT_LENGTH          = 13,
    parameter           ADDRESS_POOL_LENGTH         = 13
   )
    // I/O   
   (input                                           clk, 
    input                                           rst_n, 
    input                                           reset_write_buffer,
    input wire          [1:0]                       valid_write_to_buffer,
    input wire          [1:0]                       valid_write_to_memory,
    input wire                                      valid_write_to_pn,
    input               [REGISTER_WIDTH-1:0]        quantization_input, 
    output logic                                    write_buffer_ready_flag,
    output logic                                    write_memory_ready_flag,
    output logic                                    received_register_data_bias,
    output bit          [ADDRESS_BIAS_LENGTH-1:0]   address_quantization_write,
    output bit          [ADDRESS_BIAS_LENGTH-1:0]   address_quantization_read,   
    output logic        [QUARTER_REGISTER_WIDTH-1:0]quantization_n_output, 
    output logic        [HALF_REGISTER_WIDTH-1:0]   quantization_m0_output 
   );

    // Memory buffer
    logic               [BIAS_DATA_WIDTH-1:0]       quantization_buffer                     [INPUT_BIAS_REG-1:0];
    wire                [BIAS_DATA_WIDTH-1:0]       quantization_buffer_to_memory;
    logic               [REGISTER_WIDTH-1:0]        quantization_read_output;

    // Counters
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]current_counter_unit_read_to_buffer;
    bit                 [COUNTER_BUF_IFM_LENGTH-1:0] num_of_data_read_to_buffer;
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]next_counter_unit_read_to_buffer;

    // Counters
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]current_counter_unit_read_to_memory;
    bit                 [COUNTER_BUF_BIAS_LENGTH-1:0]next_counter_unit_read_to_memory;

    generate
        bram_memory_quantization
            bram_qa     (.clk                       (clk),
                         .bram_enable               (rst_n),
                         .addr_quantization_write   (address_quantization_write),
                         .addr_quantization_read    (address_quantization_read),
                         .write_enable              (valid_write_to_memory[1]),
                         .read_enable               (valid_write_to_pn),
                         .bram_data_in              (quantization_buffer_to_memory),
                         .bram_data_out             (quantization_read_output)
                        );
    endgenerate

    assign  quantization_n_output         = quantization_read_output[23:16];
    assign  quantization_m0_output        = quantization_read_output[15:0];
    assign  quantization_buffer_to_memory = (next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory <= INPUT_BIAS_REG - 1) ? quantization_buffer[next_counter_unit_read_to_memory] : 0;

    always @(posedge clk)
    begin
        write_buffer_ready_flag <= (rst_n && (valid_write_to_buffer == 2'b10 && next_counter_unit_read_to_buffer >= 0 && next_counter_unit_read_to_buffer < INPUT_BIAS_REG - 1)) ? 1'b0: 1'b1;
        write_memory_ready_flag <= (rst_n && (valid_write_to_memory == 2'b10 && next_counter_unit_read_to_memory >= 0 && next_counter_unit_read_to_memory < num_of_data_read_to_buffer - 1)) ? 1'b0: 1'b1;
    end
    

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            current_counter_unit_read_to_buffer <= -1;
            current_counter_unit_read_to_memory <= -1;
            num_of_data_read_to_buffer <= 0;
            received_register_data_bias <= 0;
        end 
        else 
        begin
            current_counter_unit_read_to_buffer <= next_counter_unit_read_to_buffer;
            current_counter_unit_read_to_memory <= next_counter_unit_read_to_memory;
            if (valid_write_to_buffer == 2'b10)
            begin
                num_of_data_read_to_buffer <= next_counter_unit_read_to_buffer + 1;
                received_register_data_bias <= 1;
            end
            else
            begin
                received_register_data_bias <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_quantization_write <= 0;
        end 
        else if (valid_write_to_memory == 2'b10) 
        begin
            address_quantization_write <= address_quantization_write + 1;
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer) 
        begin
            address_quantization_read <= 0;
        end 
        else 
        begin
            if (valid_write_to_pn) 
            begin
                address_quantization_read <= address_quantization_read + 1;
            end
        end
    end

    // Bias buffer write process
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_write_buffer)
        begin
            for (int i = 0; i < INPUT_BIAS_REG; i++) begin
                quantization_buffer[i] <= 0;
            end
        end
        else if (valid_write_to_buffer == 2'b10 && next_counter_unit_read_to_buffer < INPUT_BIAS_REG) 
        begin
            quantization_buffer[next_counter_unit_read_to_buffer] <= quantization_input;
        end
    end

    // Counter update for buffer and memory
    always_comb 
    begin
        if (valid_write_to_buffer == 2'b10) 
        begin
            next_counter_unit_read_to_buffer = (current_counter_unit_read_to_buffer >= INPUT_BIAS_REG - 1) ? 0 : current_counter_unit_read_to_buffer + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_buffer = -1;
        end

        if (valid_write_to_memory == 2'b10) 
        begin
            next_counter_unit_read_to_memory = (current_counter_unit_read_to_memory >= INPUT_BIAS_REG - 1) ? 0 : current_counter_unit_read_to_memory + 1;
        end 
        else 
        begin
            next_counter_unit_read_to_memory = -1;
        end
    end
endmodule
// -------------------------------------------------------------------------------------------

// *******************************************************************************************