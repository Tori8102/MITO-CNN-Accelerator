`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/24/2024 01:39:16 PM
// Design Name: 
// Module Name: mito_activation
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
// ** MODULE QUANTIZATION AND ACTIVATION **
// *******************************************************************************************

// *******************************************************************************************
// ** 1. MODULE ACTIVATION ARRAY **
module mito_quantization_activation_arr
    // --- I/O ---
  #(
    parameter               REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter               HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter               QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter               OUTPUT_OFM_WIDTH                = 8,                                    // Output OFM width
    parameter               PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter               PARTIAL_QUANTIZE_WIDTH          = 48,
    parameter               NUM_OF_MAX_WGT_3D               = 3,
    parameter               NUM_OF_MAX_IFM_3D               = 3,
    parameter               MAX_DATA_PN_BIAS                = 3,
    parameter               PAIR_LAYER                      = 8'b00000000, 
    parameter               CONVOLUTIONAL                   = 8'b00001111, 
    parameter               FULLY_CONNECTED                 = 8'b11111111
   )

   (input                                                   clk, 
    input                                                   rst_n, 
    input                                                   reset_qa_buffer,
    input                                                   ready_quantization_signal,
    input                                                   ready_activation_signal,
    input                                                   load_data_qa_signal,
    input                   [QUARTER_REGISTER_WIDTH-1:0]    mode_layer,
    input                   [HALF_REGISTER_WIDTH-1:0]       input_m_quantization,    
    input                   [QUARTER_REGISTER_WIDTH-1:0]    input_n_quantization,  
    input                   [QUARTER_REGISTER_WIDTH-1:0]    input_quantization_zero_point,
    input                   [QUARTER_REGISTER_WIDTH-1:0]    output_quantization_zero_point,
    input signed            [PE_OUTPUT_WIDTH-1:0]           act_input                       [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0], 
    output logic signed     [OUTPUT_OFM_WIDTH-1:0]          act_output                      [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0],
    output logic                                            load_data_qa_flag,
    output wire                                             quantization_done_flag,
    output wire                                             activation_done_flag         
   );

    logic                   [HALF_REGISTER_WIDTH-1:0]       m_quantization_buffer           [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0];    
    logic                   [QUARTER_REGISTER_WIDTH-1:0]    n_quantization_buffer           [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0];    

    wire                    [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0]         
                                                            quantization_done;
    wire                    [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0]         
                                                            activation_done;               
    logic                   [OUTPUT_OFM_WIDTH-1:0]          quantization_result             [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0];
    wire                    [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0]         
                                                            quantization_output_pos_neg_num;

    bit                     [1:0]                           qa_count;
    wire                    [QUARTER_REGISTER_WIDTH-1:0]    threshold_qa_count;

    genvar                                                  i;
    generate
        for (i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++) 
        begin
            mito_quantization_unit
                q_unit     (.clk                            (clk),
                            .rst_n                          (rst_n),
                            .ready_quantization_signal      (ready_quantization_signal),
                            .input_m_quantization           (m_quantization_buffer[i]),
                            .input_n_quantization           (n_quantization_buffer[i]),
                            .quantization_input             (act_input[i]),
                            .quantization_output            (quantization_result[i]),
                            .quantization_output_pos_neg_num(quantization_output_pos_neg_num[i]),
                            .quantization_done_flag         (quantization_done[i])
                           );
            mito_activation_unit
                act_unit   (.clk                            (clk),
                            .rst_n                          (rst_n),
                            .ready_activation_signal        (ready_activation_signal),
                            .mode_layer                     (mode_layer),
                            .input_quantization_zero_point  (input_quantization_zero_point),
                            .output_quantization_zero_point (output_quantization_zero_point),
                            .activation_input_pos_neg_num   (quantization_output_pos_neg_num[i]),
                            .activation_input               (quantization_result[i]),
                            .activation_output              (act_output[i]),
                            .activation_done_flag           (activation_done[i])
                           );
        end
    endgenerate

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n || reset_qa_buffer) 
        begin
            qa_count <= 0;
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++) 
            begin
                m_quantization_buffer[i] <= 0;
                n_quantization_buffer[i] <= 0;
            end
            load_data_qa_flag <= 0;
        end 
        else 
        begin 
            if (load_data_qa_signal)
            begin
                m_quantization_buffer[qa_count] <= input_m_quantization;
                m_quantization_buffer[3 + qa_count] <= input_m_quantization;
                m_quantization_buffer[6 + qa_count] <= input_m_quantization;
                n_quantization_buffer[qa_count] <= input_n_quantization;
                n_quantization_buffer[3 + qa_count] <= input_n_quantization;
                n_quantization_buffer[6 + qa_count] <= input_n_quantization;
                if (qa_count == threshold_qa_count - 1)
                begin
                    qa_count <= 0;
                    load_data_qa_flag <= 1;
                end
                else
                begin
                    qa_count <= qa_count + 1;
                    load_data_qa_flag <= 0;
                end
            end
            else
            begin
                qa_count <= 0;
                load_data_qa_flag <= 0;
                if (qa_count != 0)
                for (int i = 0; i < MAX_DATA_PN_BIAS; i++)
                begin
                    if (i >= qa_count) 
                    begin
                        m_quantization_buffer[qa_count] <= 0;
                        m_quantization_buffer[3 + qa_count] <= 0;
                        m_quantization_buffer[6 + qa_count] <= 0;
                        n_quantization_buffer[qa_count] <= 0;
                        n_quantization_buffer[3 + qa_count] <= 0;
                        n_quantization_buffer[6 + qa_count] <= 0;                        
                    end
                end
            end
        end     
    end

    assign  threshold_qa_count      = (mode_layer == FULLY_CONNECTED) ? 1 : MAX_DATA_PN_BIAS;
    assign  quantization_done_flag  = (quantization_done > 0) ? 1'b1 : 1'b0;
    assign  activation_done_flag    = (activation_done > 0)   ? 1'b1 : 1'b0;
endmodule
// *******************************************************************************************

// *******************************************************************************************
// ** 2. MODULE ACTIVATION UNIT **
module mito_quantization_unit 
  #(
    parameter               REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter               HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter               QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter               OUTPUT_OFM_WIDTH                = 8,                                    // Output OFM width
    parameter               PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter               PARTIAL_QUANTIZE_WIDTH          = 48,
    parameter               NUM_OF_MAX_WGT_3D               = 3,
    parameter               NUM_OF_MAX_IFM_3D               = 3,
    parameter               MAX_DATA_PN_BIAS                = 3,
    parameter               PAIR_LAYER                      = 8'b00000000, 
    parameter               CONVOLUTIONAL                   = 8'b00001111, 
    parameter               FULLY_CONNECTED                 = 8'b11111111
   )
    // --- I/O ---
   (input logic                                             clk, 
    input logic                                             rst_n, 
    input logic                                             ready_quantization_signal,
    input logic             [HALF_REGISTER_WIDTH-1:0]       input_m_quantization,   
    input logic             [QUARTER_REGISTER_WIDTH-1:0]    input_n_quantization,                                                      
    input logic signed      [PE_OUTPUT_WIDTH-1:0]           quantization_input, 
    output logic signed     [OUTPUT_OFM_WIDTH-1:0]          quantization_output,
    output logic                                            quantization_output_pos_neg_num,
    output bit                                              quantization_done_flag
   );

    logic                                                   local_pos_neg_input;
    logic                                                   local_pos_neg_output;
    logic signed            [PE_OUTPUT_WIDTH+1:0]           partial_decode;
    logic signed            [2:0]                           encoder;
    // logic signed            [PARTIAL_QUANTIZE_WIDTH-1:0]    partial_multiplier;
    logic signed            [PARTIAL_QUANTIZE_WIDTH-1:0]    accumulate_buffer;
    bit                                                     quantization_mul_32_to_16_flag;
    logic                   [REGISTER_WIDTH-1:0]            output_mul_32_to_16;
    logic                   [REGISTER_WIDTH-1:0]            nudge;
    logic                                                   overflow;
    // logic                                                   local_quantization_output_pos_neg_num;
    logic                   [REGISTER_WIDTH-1:0]            mask;
    logic                   [REGISTER_WIDTH-1:0]            remainder;
    logic                   [REGISTER_WIDTH-1:0]            threshold;
    logic                                                   up_or_down;
    logic                   [REGISTER_WIDTH-1:0]            output_temp;


    bit                                                     quantization_done;
    // --- Counters ---
    bit                     [2:0]                           counter_decode;
    // --- Generate decoders --- 
    generate
        mito_radix_4_decoder_32            
            dec32           (.clk                           (clk),
                             .rst_n                         (rst_n),
                             .input_multiplicand            (quantization_input), 
                             .input_multiplier              (encoder), 
                             .output_decode                 (partial_decode)
                            );
    endgenerate

    always @(posedge clk)
    begin
        #0.5;
        overflow                        <= (~quantization_input == 0 || ~input_m_quantization == 0) ? 1'b1 : 1'b0;
        #0.125;
        nudge                           <= (accumulate_buffer >= 0) ? (1'b1 << 14) : ~(1'b1 << 14) + 1'b1;
        #0.125;
        output_mul_32_to_16             <= (overflow) ? 'b1 : $signed($signed($signed(accumulate_buffer) + $signed(nudge)) >>> 15);
        #0.125;
        mask                            <= (1'b1 << input_n_quantization) - 1;
        #0.25;
        local_pos_neg_output            <= ($signed(output_mul_32_to_16) < 0) ? 1'b1 : 1'b0;
        #0.125;
        remainder                       <= (local_pos_neg_output) ? ~(~output_mul_32_to_16 & mask) : output_mul_32_to_16 & mask;
        threshold                       <= (local_pos_neg_output) ? ~(mask >> 1) + 1 : mask >> 1;
        #0.125;
        up_or_down                      <= (remainder > threshold) ? 1'b1 : 1'b0;
        #0.125;
        output_temp                     <= $signed($signed($signed(output_mul_32_to_16) >>> input_n_quantization) + up_or_down);
        quantization_output_pos_neg_num <= local_pos_neg_input;
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n) 
        begin
            local_pos_neg_input <= 0;
        end
        else if (ready_quantization_signal)
        begin
            local_pos_neg_input <= quantization_input[31];
        end
    end
    // --- Accumulate sum of partial products --- 
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            counter_decode <= 0;
            encoder <= 0;
        end
        else 
        begin
            if (!ready_quantization_signal && quantization_done_flag)
            begin
                counter_decode <= 0;
                encoder <= 0;
            end
            else
            begin
                if (counter_decode >= 3'b111 || quantization_mul_32_to_16_flag)
                begin
                    counter_decode <= 0;
                end
                else 
                begin
                    counter_decode <= counter_decode + 1;
                end
                case (counter_decode)
                    3'b000:
                    begin
                        encoder <= {input_m_quantization[1:0],1'b0};
                    end
                    3'b001:
                    begin
                        encoder <= {input_m_quantization[3:1]};
                    end
                    3'b010:
                    begin
                        encoder <= {input_m_quantization[5:3]};
                    end
                    3'b011:
                    begin
                        encoder <= {input_m_quantization[7:5]};
                    end
                    3'b100:
                    begin
                        encoder <= {input_m_quantization[9:7]};
                    end
                    3'b101:
                    begin
                        encoder <= {input_m_quantization[11:9]};
                    end
                    3'b110:
                    begin
                        encoder <= {input_m_quantization[13:11]};
                    end
                    3'b111:
                    begin
                        encoder <= {input_m_quantization[15:13]};
                    end
                    default:
                    begin
                        encoder <= 3'b000;
                    end
                endcase
            end
        end
    end

    // Control flag signals
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            quantization_mul_32_to_16_flag <= 0;
        end
        else 
        begin
            if (!ready_quantization_signal && quantization_done_flag)
            begin
               quantization_mul_32_to_16_flag <= quantization_mul_32_to_16_flag; 
            end
            else 
            begin
                if (counter_decode >= 3'b111)
                begin
                    quantization_mul_32_to_16_flag <= 1;
                end
                else 
                begin
                    quantization_mul_32_to_16_flag <= 0;
                end
            end
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            quantization_output <= 0;
            quantization_done_flag <= 1'b1;
        end
        else if (!ready_quantization_signal)
        begin
            #1.5;
            quantization_output <= quantization_output;
            quantization_done_flag <= quantization_done_flag;
        end
        else if (!quantization_mul_32_to_16_flag)
        begin
            quantization_output <= 0;
            quantization_done_flag <= 1'b0;
        end
        else 
        begin
            quantization_output <= output_temp[7:0];
            quantization_done_flag <= 1'b1;
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        #0.5;
        if (!rst_n)
        begin
            accumulate_buffer <= 0;
        end
        else
        begin
            if (counter_decode == 1)
            begin
                accumulate_buffer <= $signed(partial_decode) << (2 * (counter_decode - 1));; 
            end
            else
            begin
                if (counter_decode == 0)
                begin
                    accumulate_buffer <= accumulate_buffer + ($signed(partial_decode) << 14); 
                end
                else  
                begin
                    accumulate_buffer <= accumulate_buffer + ($signed(partial_decode) << (2 * (counter_decode - 1))); 
                end
            end
        end
    end
       
endmodule
// *******************************************************************************************

// *******************************************************************************************
// ** 3. MODULE ACTIVATION UNIT **
module mito_activation_unit 
  #(
    parameter               REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter               HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter               QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter               OUTPUT_OFM_WIDTH                = 8,                                    // Output OFM width
    parameter               PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter               PARTIAL_QUANTIZE_WIDTH          = 48,
    parameter               NUM_OF_MAX_WGT_3D               = 3,
    parameter               NUM_OF_MAX_IFM_3D               = 3,
    parameter               MAX_DATA_PN_BIAS                = 3,
    parameter               PAIR_LAYER                      = 8'b00000000,
    parameter               CONVOLUTIONAL                   = 8'b00001111,
    parameter               FULLY_CONNECTED                 = 8'b11111111
   )
    // --- I/O ---
   (input logic                                             clk, 
    input logic                                             rst_n, 
    input logic                                             ready_activation_signal,
    input bit               [QUARTER_REGISTER_WIDTH-1:0]    mode_layer, 
    input logic                                             activation_input_pos_neg_num,
    input                   [QUARTER_REGISTER_WIDTH-1:0]    input_quantization_zero_point,
    input                   [QUARTER_REGISTER_WIDTH-1:0]    output_quantization_zero_point,                                              
    input logic signed      [OUTPUT_OFM_WIDTH-1:0]          activation_input, 
    output logic signed     [OUTPUT_OFM_WIDTH-1:0]          activation_output,
    output bit                                              activation_done_flag
   );

    // --- Accumulate sum of partial products --- 
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            activation_output <= 0;
            activation_done_flag <= 0;           
        end
        else 
        begin
            if (!ready_activation_signal)
            begin
                activation_output <= activation_output;
                activation_done_flag <= 0;
            end
            else
            begin
                if (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)
                begin
                    if (activation_input_pos_neg_num)
                    begin
                        activation_output <= 0;
                    end
                    else 
                    begin
                        activation_output <= activation_input;
                    end
                end
                else
                begin
                    activation_output <= activation_input + input_quantization_zero_point + output_quantization_zero_point;
                end
                activation_done_flag <= 1;
            end
        end
    end

endmodule
// *******************************************************************************************

// -------------------------------------------------------------------------------------------
// ** 4. SUBMODULES RADIX-4: RADIX-4 DECODER **

module mito_radix_4_decoder_32
  #(
    parameter               REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter               HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter               QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter               OUTPUT_OFM_WIDTH                = 8,                                    // Output OFM width
    parameter               PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter               PARTIAL_QUANTIZE_WIDTH          = 48,
    parameter               NUM_OF_MAX_WGT_3D               = 3,
    parameter               NUM_OF_MAX_IFM_3D               = 3,
    parameter               MAX_DATA_PN_BIAS                = 3
   )
    // --- I/O ---
   (input                                                   clk,                            
    input                                                   rst_n,
    input signed            [PE_OUTPUT_WIDTH-1:0]           input_multiplicand,
    input signed            [2:0]                           input_multiplier,
    output logic signed     [PE_OUTPUT_WIDTH+1:0]           output_decode
   );
    // Decode 3 bits: y2i+1, y2i and y2i-1
    always @(posedge clk or negedge rst_n) 
    begin
        #0.1;
        if (!rst_n)
        begin
            output_decode <= 0;
        end
        else
        begin
            case (input_multiplier)
                3'b000, 3'b111:
                begin
                    output_decode <= 0;
                end
                3'b001, 3'b010:
                begin
                    output_decode <= input_multiplicand;
                end
                3'b101, 3'b110:
                begin
                    output_decode <= (~input_multiplicand) + 1;
                end
                3'b011:
                begin
                    output_decode <= input_multiplicand << 1;
                end
                3'b100:
                begin
                    output_decode <= (~input_multiplicand + 1) << 1;
                end
                default:
                begin
                    output_decode <= 0;
                end
            endcase
        end
    end       
endmodule
// -------------------------------------------------------------------------------------------