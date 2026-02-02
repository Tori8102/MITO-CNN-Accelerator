`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/12/2024 06:49:14 PM
// Design Name: 
// Module Name: mito_pn_matrix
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
// SERIES PN_MATRIX
// *******************************************************************************************

// *******************************************************************************************
// ** 1. MODULE PROCESSING NODE MATRIX (3-DIMENSION INPUT FEATURE MAP, 3-DIMENSION WEIGHT BUFFER) **
//    Purpose: Handle calculations with input feature map dimensions at the 3D level 
//    Create NUM_OF_MAX_IFM_3D processing node array blocks
module mito_pn_matrix 
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---   
   (input                                               clk, 
    input                                               rst_n, 
    input                                               reset_compute_buffer,  
    input                                               ready_compute_signal,
    input                                               load_data_ifm_signal,
    input                                               load_data_wgt_signal,
    input                                               load_data_bias_signal,
    input                                               calculate_fully_first,
    input               [QUARTER_REGISTER_WIDTH-1:0]    mode_layer,                                 
    input               [HALF_REGISTER_WIDTH-1:0]       dimension_3rd_ifm,  
    input               [3:0]                           mode_direction,   
    input                                               type_of_dimension,  
    input               [BIAS_DATA_WIDTH-1:0]           input_accumulate_bias,
    input               [REGISTER_WIDTH-1:0]            input_bias,
    input               [REGISTER_WIDTH-1:0]            input_ifm,
    input               [REGISTER_WIDTH-1:0]            input_wgt,
    output signed       [PE_OUTPUT_WIDTH-1:0]           output_ofm                  [MAX_DATA_PN_OUTPUT-1:0],
    output logic                                        load_data_ifm_flag,
    output logic                                        load_data_wgt_flag,
    output logic                                        load_data_bias_flag,
    output wire                                         compute_done_flag
   );

    localparam          BASE_IFM_1                      = NUM_OF_MAX_WGT_3D * PE_ARR_SIZE;
    localparam          BASE_IFM_2                      = 2 * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE;

    // Buffer
    logic               [IFM_DATA_WIDTH-1:0]            ifm_buffer                  [MAX_DATA_PN_IFM-1:0];
    logic signed        [WGT_DATA_WIDTH-1:0]            wgt_buffer                  [MAX_DATA_PN_WGT-1:0]; 
    logic signed        [BIAS_DATA_WIDTH-1:0]           bias_buffer                 [MAX_BUFFER_PN_BIAS-1:0];
    logic signed        [PE_OUTPUT_WIDTH-1:0]           output_buffer               [MAX_DATA_PN_OUTPUT-1:0];

    
    logic               [NUM_OF_MAX_IFM_3D-1:0]         ready_accumulate_3d_flag;
    logic               [QUARTER_REGISTER_WIDTH-1:0]    threshold_ifm_count;
    logic               [QUARTER_REGISTER_WIDTH-1:0]    threshold_wgt_count;
    logic               [QUARTER_REGISTER_WIDTH-1:0]    threshold_bias_count;
    logic                                               wgt_is_dimension_3rd;

    bit                 [6:0]                           ifm_count;
    bit                 [6:0]                           wgt_count;
    bit                 [1:0]                           bias_count;

    genvar                                              k;
    generate    
        for (k = 0; k < NUM_OF_MAX_IFM_3D; k++)
        begin
            mito_pn_arr                
                pn_arr 
                    (   .clk                            (clk), 
                        .rst_n                          (rst_n),
                        .ready_compute_signal           (ready_compute_signal),
                        .input_bias                     (bias_buffer        [(k+1) * NUM_OF_MAX_WGT_3D - 1               : k * NUM_OF_MAX_WGT_3D]),
                        .input_ifm                      (ifm_buffer         [(k+1) * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE - 1 : k * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE]), 
                        .input_wgt                      (wgt_buffer         [(k+1) * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE - 1 : k * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE]), 
                        .output_ofm                     (output_buffer      [(k+1) * NUM_OF_MAX_WGT_3D - 1               : k * NUM_OF_MAX_WGT_3D]), 
                        .ready_accumulate_3d_flag       (ready_accumulate_3d_flag[k])
                    );                  
        end

            mito_accumulate_3d                  
                accumulate
                    (   .clk                            (clk), 
                        .rst_n                          (rst_n),
                        .ready_accumulate_signal        (ready_accumulate_3d_flag),
                        .dimension_3rd_ifm              (dimension_3rd_ifm),
                        .type_of_dimension              (type_of_dimension),
                        .mode_layer                     (mode_layer),
                        .input_ofm_3d                   (output_buffer),
                        .output_ofm                     (output_ofm), 
                        .compute_done_flag              (compute_done_flag)
                    ); 
    endgenerate 

    always @(posedge clk)
    begin
        threshold_bias_count <= (mode_layer == FULLY_CONNECTED) ? 1 : MAX_DATA_PN_BIAS;
        threshold_wgt_count <= (dimension_3rd_ifm == 3) ? ((type_of_dimension || mode_layer == FULLY_CONNECTED) ? MAX_DATA_PN_WGT : NUM_OF_MAX_WGT_3D * PE_ARR_SIZE) : NUM_OF_MAX_WGT_3D * PE_ARR_SIZE;
        threshold_ifm_count <= (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL) ? ((mode_direction == ALL) ? dimension_3rd_ifm * PE_ARR_SIZE : dimension_3rd_ifm * PE_ARR_SIZE_1ST) : dimension_3rd_ifm * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE;
        wgt_is_dimension_3rd <= wgt_is_dimension_3rd;
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n || reset_compute_buffer) 
        begin
            bias_count <= 0;
            for (int i = 0; i < MAX_BUFFER_PN_BIAS; i++) 
                bias_buffer[i] <= 0;
            load_data_bias_flag <= 0;
        end 
        else 
        begin 
            if (load_data_bias_signal)
            begin
                if (mode_layer == FULLY_CONNECTED)
                begin
                    bias_buffer[0] <= (calculate_fully_first) ? input_bias : input_accumulate_bias;
                    bias_buffer[1] <= 0;
                    bias_buffer[2] <= 0;
                    bias_buffer[3] <= 0;
                    bias_buffer[4] <= 0;
                    bias_buffer[5] <= 0;
                    bias_buffer[6] <= 0;
                    bias_buffer[7] <= 0;
                    bias_buffer[8] <= 0;
                end
                else
                begin
                    bias_buffer[bias_count] <= input_bias;
                    bias_buffer[bias_count + 3] <= input_bias;
                    bias_buffer[bias_count + 6] <= input_bias;
                end
                if (bias_count == threshold_bias_count - 1)
                begin
                    bias_count <= 0;
                    load_data_bias_flag <= 1;
                end
                else
                begin
                    bias_count <= bias_count + 1;
                    load_data_bias_flag <= 0;
                end
            end
            else
            begin
                bias_count <= 0;
                load_data_bias_flag <= 0;
                bias_buffer[1] <= (bias_count >= 1) ? 0 : bias_buffer[1];
                bias_buffer[2] <= (bias_count >= 2) ? 0 : bias_buffer[2];
                bias_buffer[3] <= (bias_count >= 3) ? 0 : bias_buffer[3];
                bias_buffer[4] <= (bias_count >= 4) ? 0 : bias_buffer[4];
                bias_buffer[5] <= (bias_count >= 5) ? 0 : bias_buffer[5];
                bias_buffer[6] <= (bias_count >= 6) ? 0 : bias_buffer[6];
                bias_buffer[7] <= (bias_count >= 7) ? 0 : bias_buffer[7];
                bias_buffer[8] <= (bias_count >= 8) ? 0 : bias_buffer[8];
            end
        end     
    end

    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || reset_compute_buffer) 
        begin
            wgt_count <= 0;
            load_data_wgt_flag <= 0;
            for (int i = 0; i < MAX_DATA_PN_WGT; i++) 
            begin
                wgt_buffer[i] <= 0;
            end
        end 
        else begin
            if (load_data_wgt_signal) 
            begin
                wgt_buffer[wgt_count]       <= input_wgt[23:16];
                wgt_buffer[wgt_count + 1]   <= input_wgt[15:8];
                wgt_buffer[wgt_count + 2]   <= input_wgt[7:0];

                if (wgt_is_dimension_3rd) 
                begin
                    wgt_buffer[BASE_IFM_1 + wgt_count]     <= input_wgt[23:16];
                    wgt_buffer[BASE_IFM_1 + wgt_count + 1] <= input_wgt[15:8];
                    wgt_buffer[BASE_IFM_1 + wgt_count + 2] <= input_wgt[7:0];
                    wgt_buffer[BASE_IFM_2 + wgt_count]     <= input_wgt[23:16];
                    wgt_buffer[BASE_IFM_2 + wgt_count + 1] <= input_wgt[15:8];
                    wgt_buffer[BASE_IFM_2 + wgt_count + 2] <= input_wgt[7:0];
                end

                if (wgt_count + 3 >= threshold_wgt_count) 
                begin
                    wgt_count <= 0;
                    load_data_wgt_flag <= 1;
                end
                else 
                begin
                    wgt_count <= wgt_count + 3;
                    load_data_wgt_flag <= 0;
                end
            end 
            else 
            begin
                wgt_buffer[1] <= (wgt_count >= 1) ? 0 : wgt_buffer[1];
                wgt_buffer[2] <= (wgt_count >= 2) ? 0 : wgt_buffer[2];
                wgt_buffer[3] <= (wgt_count >= 3) ? 0 : wgt_buffer[3];
                wgt_buffer[4] <= (wgt_count >= 4) ? 0 : wgt_buffer[4];
                wgt_buffer[5] <= (wgt_count >= 5) ? 0 : wgt_buffer[5];
                wgt_buffer[6] <= (wgt_count >= 6) ? 0 : wgt_buffer[6];
                wgt_buffer[7] <= (wgt_count >= 7) ? 0 : wgt_buffer[7];
                wgt_buffer[8] <= (wgt_count >= 8) ? 0 : wgt_buffer[8];
                wgt_buffer[9] <= (wgt_count >= 9) ? 0 : wgt_buffer[9];
                wgt_buffer[10] <= (wgt_count >= 10) ? 0 : wgt_buffer[10];
                wgt_buffer[11] <= (wgt_count >= 11) ? 0 : wgt_buffer[11];
                wgt_buffer[12] <= (wgt_count >= 12) ? 0 : wgt_buffer[12];
                wgt_buffer[13] <= (wgt_count >= 13) ? 0 : wgt_buffer[13];
                wgt_buffer[14] <= (wgt_count >= 14) ? 0 : wgt_buffer[14];
                wgt_buffer[15] <= (wgt_count >= 15) ? 0 : wgt_buffer[15];
                wgt_buffer[16] <= (wgt_count >= 16) ? 0 : wgt_buffer[16];
                wgt_buffer[17] <= (wgt_count >= 17) ? 0 : wgt_buffer[17];
                wgt_buffer[18] <= (wgt_count >= 18) ? 0 : wgt_buffer[18];
                wgt_buffer[19] <= (wgt_count >= 19) ? 0 : wgt_buffer[19];
                wgt_buffer[20] <= (wgt_count >= 20) ? 0 : wgt_buffer[20];
                wgt_buffer[21] <= (wgt_count >= 21) ? 0 : wgt_buffer[21];
                wgt_buffer[22] <= (wgt_count >= 22) ? 0 : wgt_buffer[22];
                wgt_buffer[23] <= (wgt_count >= 23) ? 0 : wgt_buffer[23];
                wgt_buffer[24] <= (wgt_count >= 24) ? 0 : wgt_buffer[24];
                wgt_buffer[25] <= (wgt_count >= 25) ? 0 : wgt_buffer[25];
                wgt_buffer[26] <= (wgt_count >= 26) ? 0 : wgt_buffer[26];
                wgt_buffer[27] <= (wgt_count >= 27) ? 0 : wgt_buffer[27];
                wgt_buffer[28] <= (wgt_count >= 28) ? 0 : wgt_buffer[28];
                wgt_buffer[29] <= (wgt_count >= 29) ? 0 : wgt_buffer[29];
                wgt_buffer[30] <= (wgt_count >= 30) ? 0 : wgt_buffer[30];
                wgt_buffer[31] <= (wgt_count >= 31) ? 0 : wgt_buffer[31];
                wgt_buffer[32] <= (wgt_count >= 32) ? 0 : wgt_buffer[32];
                wgt_buffer[33] <= (wgt_count >= 33) ? 0 : wgt_buffer[33];
                wgt_buffer[34] <= (wgt_count >= 34) ? 0 : wgt_buffer[34];
                wgt_buffer[35] <= (wgt_count >= 35) ? 0 : wgt_buffer[35];
                wgt_buffer[36] <= (wgt_count >= 36) ? 0 : wgt_buffer[36];
                wgt_buffer[37] <= (wgt_count >= 37) ? 0 : wgt_buffer[37];
                wgt_buffer[38] <= (wgt_count >= 38) ? 0 : wgt_buffer[38];
                wgt_buffer[39] <= (wgt_count >= 39) ? 0 : wgt_buffer[39];
                wgt_buffer[40] <= (wgt_count >= 40) ? 0 : wgt_buffer[40];
                wgt_buffer[41] <= (wgt_count >= 41) ? 0 : wgt_buffer[41];
                wgt_buffer[42] <= (wgt_count >= 42) ? 0 : wgt_buffer[42];
                wgt_buffer[43] <= (wgt_count >= 43) ? 0 : wgt_buffer[43];
                wgt_buffer[44] <= (wgt_count >= 44) ? 0 : wgt_buffer[44];
                wgt_buffer[45] <= (wgt_count >= 45) ? 0 : wgt_buffer[45];
                wgt_buffer[46] <= (wgt_count >= 46) ? 0 : wgt_buffer[46];
                wgt_buffer[47] <= (wgt_count >= 47) ? 0 : wgt_buffer[47];
                wgt_buffer[48] <= (wgt_count >= 48) ? 0 : wgt_buffer[48];
                wgt_buffer[49] <= (wgt_count >= 49) ? 0 : wgt_buffer[49];
                wgt_buffer[50] <= (wgt_count >= 50) ? 0 : wgt_buffer[50];
                wgt_buffer[51] <= (wgt_count >= 51) ? 0 : wgt_buffer[51];
                wgt_buffer[52] <= (wgt_count >= 52) ? 0 : wgt_buffer[52];
                wgt_buffer[53] <= (wgt_count >= 53) ? 0 : wgt_buffer[53];
                wgt_buffer[54] <= (wgt_count >= 54) ? 0 : wgt_buffer[54];
                wgt_buffer[55] <= (wgt_count >= 55) ? 0 : wgt_buffer[55];
                wgt_buffer[56] <= (wgt_count >= 56) ? 0 : wgt_buffer[56];
                wgt_buffer[57] <= (wgt_count >= 57) ? 0 : wgt_buffer[57];
                wgt_buffer[58] <= (wgt_count >= 58) ? 0 : wgt_buffer[58];
                wgt_buffer[59] <= (wgt_count >= 59) ? 0 : wgt_buffer[59];
                wgt_buffer[60] <= (wgt_count >= 60) ? 0 : wgt_buffer[60];
                wgt_buffer[61] <= (wgt_count >= 61) ? 0 : wgt_buffer[61];
                wgt_buffer[62] <= (wgt_count >= 62) ? 0 : wgt_buffer[62];
                wgt_buffer[63] <= (wgt_count >= 63) ? 0 : wgt_buffer[63];
                wgt_buffer[64] <= (wgt_count >= 64) ? 0 : wgt_buffer[64];
                wgt_buffer[65] <= (wgt_count >= 65) ? 0 : wgt_buffer[65];
                wgt_buffer[66] <= (wgt_count >= 66) ? 0 : wgt_buffer[66];
                wgt_buffer[67] <= (wgt_count >= 67) ? 0 : wgt_buffer[67];
                wgt_buffer[68] <= (wgt_count >= 68) ? 0 : wgt_buffer[68];
                wgt_buffer[69] <= (wgt_count >= 69) ? 0 : wgt_buffer[69];
                wgt_buffer[70] <= (wgt_count >= 70) ? 0 : wgt_buffer[70];
                wgt_buffer[71] <= (wgt_count >= 71) ? 0 : wgt_buffer[71];
                wgt_buffer[72] <= (wgt_count >= 72) ? 0 : wgt_buffer[72];
                wgt_buffer[73] <= (wgt_count >= 73) ? 0 : wgt_buffer[73];
                wgt_buffer[74] <= (wgt_count >= 74) ? 0 : wgt_buffer[74];
                wgt_buffer[75] <= (wgt_count >= 75) ? 0 : wgt_buffer[75];
                wgt_buffer[76] <= (wgt_count >= 76) ? 0 : wgt_buffer[76];
                wgt_buffer[77] <= (wgt_count >= 77) ? 0 : wgt_buffer[77];
                wgt_buffer[78] <= (wgt_count >= 78) ? 0 : wgt_buffer[78];
                wgt_buffer[79] <= (wgt_count >= 79) ? 0 : wgt_buffer[79];
                wgt_buffer[80] <= (wgt_count >= 80) ? 0 : wgt_buffer[80];
                wgt_count <= 0;
                load_data_wgt_flag <= 0;
            end
        end
    end

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n || reset_compute_buffer) 
        begin
            ifm_count <= 0;
            for (int i = 0; i < MAX_DATA_PN_IFM; i++) 
                ifm_buffer[i] <= 0;
            load_data_ifm_flag <= 0;
        end 
        else 
        begin
            if (load_data_ifm_signal)
            begin
                if (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)
                begin
                    case (mode_direction)
                    LEFT:
                    begin
                        if (ifm_count == 0)
                        begin
                            ifm_buffer[2] <= ifm_buffer[1];
                            ifm_buffer[5] <= ifm_buffer[4];
                            ifm_buffer[8] <= ifm_buffer[7];
                            ifm_buffer[1] <= ifm_buffer[0] ;
                            ifm_buffer[4] <= ifm_buffer[3];
                            ifm_buffer[7] <= ifm_buffer[6];
                            ifm_buffer[0] <= input_ifm [23:16];
                            ifm_buffer[3] <= input_ifm [15:8];
                            ifm_buffer[6] <= input_ifm [7:0];

                            ifm_buffer[11] <= ifm_buffer[10];
                            ifm_buffer[14] <= ifm_buffer[13];
                            ifm_buffer[17] <= ifm_buffer[16];
                            ifm_buffer[10] <= ifm_buffer[9];
                            ifm_buffer[13] <= ifm_buffer[12];
                            ifm_buffer[16] <= ifm_buffer[15];
                            ifm_buffer[9]  <= input_ifm [23:16];
                            ifm_buffer[12] <= input_ifm [15:8];
                            ifm_buffer[15] <= input_ifm [7:0];

                            ifm_buffer[20] <= ifm_buffer[19];
                            ifm_buffer[23] <= ifm_buffer[22];
                            ifm_buffer[26] <= ifm_buffer[25];
                            ifm_buffer[19] <= ifm_buffer[18];
                            ifm_buffer[22] <= ifm_buffer[21];
                            ifm_buffer[25] <= ifm_buffer[24];
                            ifm_buffer[18] <= input_ifm [23:16];
                            ifm_buffer[21] <= input_ifm [15:8];
                            ifm_buffer[24] <= input_ifm [7:0];                       
                        end
                        else if (ifm_count == 3)
                        begin
                            ifm_buffer[29] <= ifm_buffer[28];
                            ifm_buffer[32] <= ifm_buffer[31];
                            ifm_buffer[35] <= ifm_buffer[34];
                            ifm_buffer[28] <= ifm_buffer[27];
                            ifm_buffer[31] <= ifm_buffer[30];
                            ifm_buffer[34] <= ifm_buffer[33];
                            ifm_buffer[27] <= input_ifm[23:16];
                            ifm_buffer[30] <= input_ifm[15:8];
                            ifm_buffer[33] <= input_ifm[7:0];

                            ifm_buffer[38] <= ifm_buffer[37];
                            ifm_buffer[41] <= ifm_buffer[40];
                            ifm_buffer[44] <= ifm_buffer[43];
                            ifm_buffer[37] <= ifm_buffer[36];
                            ifm_buffer[40] <= ifm_buffer[39];
                            ifm_buffer[43] <= ifm_buffer[42];
                            ifm_buffer[36] <= input_ifm[23:16];
                            ifm_buffer[39] <= input_ifm[15:8];
                            ifm_buffer[42] <= input_ifm[7:0];

                            ifm_buffer[47] <= ifm_buffer[46];
                            ifm_buffer[50] <= ifm_buffer[49];
                            ifm_buffer[53] <= ifm_buffer[52];
                            ifm_buffer[46] <= ifm_buffer[45];
                            ifm_buffer[49] <= ifm_buffer[48];
                            ifm_buffer[52] <= ifm_buffer[51];
                            ifm_buffer[45] <= input_ifm[23:16];
                            ifm_buffer[48] <= input_ifm[15:8];
                            ifm_buffer[51] <= input_ifm[7:0];
                        end
                        else
                        begin
                            ifm_buffer[56] <= ifm_buffer[55];
                            ifm_buffer[59] <= ifm_buffer[58];
                            ifm_buffer[62] <= ifm_buffer[61];
                            ifm_buffer[55] <= ifm_buffer[54];
                            ifm_buffer[58] <= ifm_buffer[57];
                            ifm_buffer[61] <= ifm_buffer[60];
                            ifm_buffer[54] <= input_ifm[23:16];
                            ifm_buffer[57] <= input_ifm[15:8];
                            ifm_buffer[60] <= input_ifm[7:0];

                            ifm_buffer[65] <= ifm_buffer[64];
                            ifm_buffer[68] <= ifm_buffer[67];
                            ifm_buffer[71] <= ifm_buffer[70];
                            ifm_buffer[64] <= ifm_buffer[63];
                            ifm_buffer[67] <= ifm_buffer[66];
                            ifm_buffer[70] <= ifm_buffer[69];
                            ifm_buffer[63] <= input_ifm[23:16];
                            ifm_buffer[66] <= input_ifm[15:8];
                            ifm_buffer[69] <= input_ifm[7:0];

                            ifm_buffer[74] <= ifm_buffer[73];
                            ifm_buffer[77] <= ifm_buffer[76];
                            ifm_buffer[80] <= ifm_buffer[79];
                            ifm_buffer[73] <= ifm_buffer[72];
                            ifm_buffer[76] <= ifm_buffer[75];
                            ifm_buffer[79] <= ifm_buffer[78];
                            ifm_buffer[72] <= input_ifm[23:16];
                            ifm_buffer[75] <= input_ifm[15:8];
                            ifm_buffer[78] <= input_ifm[7:0];
                        end
                    end
                    RIGHT:
                    begin
                        if (ifm_count == 0)
                        begin
                            ifm_buffer[0] <= ifm_buffer[1];
                            ifm_buffer[3] <= ifm_buffer[4];
                            ifm_buffer[6] <= ifm_buffer[7];
                            ifm_buffer[1] <= ifm_buffer[2];
                            ifm_buffer[4] <= ifm_buffer[5];
                            ifm_buffer[7] <= ifm_buffer[8];
                            ifm_buffer[2] <= input_ifm [23:16];
                            ifm_buffer[5] <= input_ifm [15:8];
                            ifm_buffer[8] <= input_ifm [7:0];

                            ifm_buffer[9] <= ifm_buffer[10];
                            ifm_buffer[12] <= ifm_buffer[13];
                            ifm_buffer[15] <= ifm_buffer[16];
                            ifm_buffer[10] <= ifm_buffer[11];
                            ifm_buffer[13] <= ifm_buffer[14];
                            ifm_buffer[16] <= ifm_buffer[17];
                            ifm_buffer[11] <= input_ifm[23:16];
                            ifm_buffer[14] <= input_ifm[15:8];
                            ifm_buffer[17] <= input_ifm[7:0];

                            ifm_buffer[18] <= ifm_buffer[19];
                            ifm_buffer[21] <= ifm_buffer[22];
                            ifm_buffer[24] <= ifm_buffer[25];
                            ifm_buffer[19] <= ifm_buffer[20];
                            ifm_buffer[22] <= ifm_buffer[23];
                            ifm_buffer[25] <= ifm_buffer[26];
                            ifm_buffer[20] <= input_ifm[23:16];
                            ifm_buffer[23] <= input_ifm[15:8];
                            ifm_buffer[26] <= input_ifm[7:0];
                        end
                        else if (ifm_count == 3)
                        begin
                            ifm_buffer[27] <= ifm_buffer[28];
                            ifm_buffer[30] <= ifm_buffer[31];
                            ifm_buffer[33] <= ifm_buffer[34];
                            ifm_buffer[28] <= ifm_buffer[29];
                            ifm_buffer[31] <= ifm_buffer[32];
                            ifm_buffer[34] <= ifm_buffer[35];
                            ifm_buffer[29] <= input_ifm[23:16];
                            ifm_buffer[32] <= input_ifm[15:8];
                            ifm_buffer[35] <= input_ifm[7:0];

                            ifm_buffer[36] <= ifm_buffer[37];
                            ifm_buffer[39] <= ifm_buffer[40];
                            ifm_buffer[42] <= ifm_buffer[43];
                            ifm_buffer[37] <= ifm_buffer[38];
                            ifm_buffer[40] <= ifm_buffer[41];
                            ifm_buffer[43] <= ifm_buffer[44];
                            ifm_buffer[38] <= input_ifm[23:16];
                            ifm_buffer[41] <= input_ifm[15:8];
                            ifm_buffer[44] <= input_ifm[7:0];

                            ifm_buffer[45] <= ifm_buffer[46];
                            ifm_buffer[48] <= ifm_buffer[49];
                            ifm_buffer[51] <= ifm_buffer[52];
                            ifm_buffer[46] <= ifm_buffer[47];
                            ifm_buffer[49] <= ifm_buffer[50];
                            ifm_buffer[52] <= ifm_buffer[53];
                            ifm_buffer[47] <= input_ifm[23:16];
                            ifm_buffer[50] <= input_ifm[15:8];
                            ifm_buffer[53] <= input_ifm[7:0];
                        end
                        else
                        begin
                            ifm_buffer[54] <= ifm_buffer[55];
                            ifm_buffer[57] <= ifm_buffer[58];
                            ifm_buffer[60] <= ifm_buffer[61];
                            ifm_buffer[55] <= ifm_buffer[56];
                            ifm_buffer[58] <= ifm_buffer[59];
                            ifm_buffer[61] <= ifm_buffer[62];
                            ifm_buffer[56] <= input_ifm[23:16];
                            ifm_buffer[59] <= input_ifm[15:8];
                            ifm_buffer[62] <= input_ifm[7:0];

                            ifm_buffer[63] <= ifm_buffer[64];
                            ifm_buffer[66] <= ifm_buffer[67];
                            ifm_buffer[69] <= ifm_buffer[70];
                            ifm_buffer[64] <= ifm_buffer[65];
                            ifm_buffer[67] <= ifm_buffer[68];
                            ifm_buffer[70] <= ifm_buffer[71];
                            ifm_buffer[65] <= input_ifm[23:16];
                            ifm_buffer[68] <= input_ifm[15:8];
                            ifm_buffer[71] <= input_ifm[7:0];

                            ifm_buffer[72] <= ifm_buffer[73];
                            ifm_buffer[75] <= ifm_buffer[76];
                            ifm_buffer[78] <= ifm_buffer[79];
                            ifm_buffer[73] <= ifm_buffer[74];
                            ifm_buffer[76] <= ifm_buffer[77];
                            ifm_buffer[79] <= ifm_buffer[80];
                            ifm_buffer[74] <= input_ifm[23:16];
                            ifm_buffer[77] <= input_ifm[15:8];
                            ifm_buffer[80] <= input_ifm[7:0];
                        end
                    end
                    DOWN:
                    begin
                        if (ifm_count == 0)
                        begin
                            ifm_buffer[0] <= ifm_buffer[3];
                            ifm_buffer[1] <= ifm_buffer[4];
                            ifm_buffer[2] <= ifm_buffer[5];
                            ifm_buffer[3] <= ifm_buffer[6];
                            ifm_buffer[4] <= ifm_buffer[7];
                            ifm_buffer[5] <= ifm_buffer[8];
                            ifm_buffer[6] <= input_ifm [23:16];
                            ifm_buffer[7] <= input_ifm [15:8];
                            ifm_buffer[8] <= input_ifm [7:0];

                            ifm_buffer[9] <= ifm_buffer[12];
                            ifm_buffer[10] <= ifm_buffer[13];
                            ifm_buffer[11] <= ifm_buffer[14];
                            ifm_buffer[12] <= ifm_buffer[15];
                            ifm_buffer[13] <= ifm_buffer[16];
                            ifm_buffer[14] <= ifm_buffer[17];
                            ifm_buffer[15] <= input_ifm[23:16];
                            ifm_buffer[16] <= input_ifm[15:8];
                            ifm_buffer[17] <= input_ifm[7:0];

                            ifm_buffer[18] <= ifm_buffer[21];
                            ifm_buffer[19] <= ifm_buffer[22];
                            ifm_buffer[20] <= ifm_buffer[23];
                            ifm_buffer[21] <= ifm_buffer[24];
                            ifm_buffer[22] <= ifm_buffer[25];
                            ifm_buffer[23] <= ifm_buffer[26];
                            ifm_buffer[24] <= input_ifm[23:16];
                            ifm_buffer[25] <= input_ifm[15:8];
                            ifm_buffer[26] <= input_ifm[7:0];
                        end
                        else if (ifm_count == 3)
                        begin
                            ifm_buffer[27] <= ifm_buffer[30];
                            ifm_buffer[28] <= ifm_buffer[31];
                            ifm_buffer[29] <= ifm_buffer[32];
                            ifm_buffer[30] <= ifm_buffer[33];
                            ifm_buffer[31] <= ifm_buffer[34];
                            ifm_buffer[32] <= ifm_buffer[35];
                            ifm_buffer[33] <= input_ifm[23:16];
                            ifm_buffer[34] <= input_ifm[15:8];
                            ifm_buffer[35] <= input_ifm[7:0];

                            ifm_buffer[36] <= ifm_buffer[39];
                            ifm_buffer[37] <= ifm_buffer[40];
                            ifm_buffer[38] <= ifm_buffer[41];
                            ifm_buffer[39] <= ifm_buffer[42];
                            ifm_buffer[40] <= ifm_buffer[43];
                            ifm_buffer[41] <= ifm_buffer[44];
                            ifm_buffer[42] <= input_ifm[23:16];
                            ifm_buffer[43] <= input_ifm[15:8];
                            ifm_buffer[44] <= input_ifm[7:0];

                            ifm_buffer[45] <= ifm_buffer[48];
                            ifm_buffer[46] <= ifm_buffer[49];
                            ifm_buffer[47] <= ifm_buffer[50];
                            ifm_buffer[48] <= ifm_buffer[51];
                            ifm_buffer[49] <= ifm_buffer[52];
                            ifm_buffer[50] <= ifm_buffer[53];
                            ifm_buffer[51] <= input_ifm[23:16];
                            ifm_buffer[52] <= input_ifm[15:8];
                            ifm_buffer[53] <= input_ifm[7:0];
                        end
                        else
                        begin
                            ifm_buffer[54] <= ifm_buffer[57];
                            ifm_buffer[55] <= ifm_buffer[58];
                            ifm_buffer[56] <= ifm_buffer[59];
                            ifm_buffer[57] <= ifm_buffer[60];
                            ifm_buffer[58] <= ifm_buffer[61];
                            ifm_buffer[59] <= ifm_buffer[62];
                            ifm_buffer[60] <= input_ifm[23:16];
                            ifm_buffer[61] <= input_ifm[15:8];
                            ifm_buffer[62] <= input_ifm[7:0];

                            ifm_buffer[63] <= ifm_buffer[66];
                            ifm_buffer[64] <= ifm_buffer[67];
                            ifm_buffer[65] <= ifm_buffer[68];
                            ifm_buffer[66] <= ifm_buffer[69];
                            ifm_buffer[67] <= ifm_buffer[70];
                            ifm_buffer[68] <= ifm_buffer[71];
                            ifm_buffer[69] <= input_ifm[23:16];
                            ifm_buffer[70] <= input_ifm[15:8];
                            ifm_buffer[71] <= input_ifm[7:0];

                            ifm_buffer[72] <= ifm_buffer[75];
                            ifm_buffer[73] <= ifm_buffer[76];
                            ifm_buffer[74] <= ifm_buffer[77];
                            ifm_buffer[75] <= ifm_buffer[78];
                            ifm_buffer[76] <= ifm_buffer[79];
                            ifm_buffer[77] <= ifm_buffer[80];
                            ifm_buffer[78] <= input_ifm[23:16];
                            ifm_buffer[79] <= input_ifm[15:8];
                            ifm_buffer[80] <= input_ifm[7:0];
                        end
                    end
                    default:
                    begin
                        case (ifm_count)
                            0:
                            begin
                                ifm_buffer[0] <= input_ifm[23:16];
                                ifm_buffer[1] <= input_ifm[15:8];
                                ifm_buffer[2] <= input_ifm[7:0];
                                ifm_buffer[9] <= input_ifm[23:16];
                                ifm_buffer[10] <= input_ifm[15:8];
                                ifm_buffer[11] <= input_ifm[7:0];
                                ifm_buffer[18] <= input_ifm[23:16];
                                ifm_buffer[19] <= input_ifm[15:8];
                                ifm_buffer[20] <= input_ifm[7:0];
                            end
                            3:
                            begin
                                ifm_buffer[3] <= input_ifm[23:16];
                                ifm_buffer[4] <= input_ifm[15:8];
                                ifm_buffer[5] <= input_ifm[7:0];
                                ifm_buffer[12] <= input_ifm[23:16];
                                ifm_buffer[13] <= input_ifm[15:8];
                                ifm_buffer[14] <= input_ifm[7:0];
                                ifm_buffer[21] <= input_ifm[23:16];
                                ifm_buffer[22] <= input_ifm[15:8];
                                ifm_buffer[23] <= input_ifm[7:0];
                            end
                            6:
                            begin
                                ifm_buffer[6] <= input_ifm[23:16];
                                ifm_buffer[7] <= input_ifm[15:8];
                                ifm_buffer[8] <= input_ifm[7:0];
                                ifm_buffer[15] <= input_ifm[23:16];
                                ifm_buffer[16] <= input_ifm[15:8];
                                ifm_buffer[17] <= input_ifm[7:0];
                                ifm_buffer[24] <= input_ifm[23:16];
                                ifm_buffer[25] <= input_ifm[15:8];
                                ifm_buffer[26] <= input_ifm[7:0];
                            end
                            9:
                            begin
                                ifm_buffer[27] <= input_ifm[23:16];
                                ifm_buffer[28] <= input_ifm[15:8];
                                ifm_buffer[29] <= input_ifm[7:0];
                                ifm_buffer[36] <= input_ifm[23:16];
                                ifm_buffer[37] <= input_ifm[15:8];
                                ifm_buffer[38] <= input_ifm[7:0];
                                ifm_buffer[45] <= input_ifm[23:16];
                                ifm_buffer[46] <= input_ifm[15:8];
                                ifm_buffer[47] <= input_ifm[7:0];
                            end
                            12:
                            begin
                                ifm_buffer[30] <= input_ifm[23:16];
                                ifm_buffer[31] <= input_ifm[15:8];
                                ifm_buffer[32] <= input_ifm[7:0];
                                ifm_buffer[39] <= input_ifm[23:16];
                                ifm_buffer[40] <= input_ifm[15:8];
                                ifm_buffer[41] <= input_ifm[7:0];
                                ifm_buffer[48] <= input_ifm[23:16];
                                ifm_buffer[49] <= input_ifm[15:8];
                                ifm_buffer[50] <= input_ifm[7:0];
                            end
                            15:
                            begin
                                ifm_buffer[33] <= input_ifm[23:16];
                                ifm_buffer[34] <= input_ifm[15:8];
                                ifm_buffer[35] <= input_ifm[7:0];
                                ifm_buffer[42] <= input_ifm[23:16];
                                ifm_buffer[43] <= input_ifm[15:8];
                                ifm_buffer[44] <= input_ifm[7:0];
                                ifm_buffer[51] <= input_ifm[23:16];
                                ifm_buffer[52] <= input_ifm[15:8];
                                ifm_buffer[53] <= input_ifm[7:0];
                            end
                            18:
                            begin
                                ifm_buffer[54] <= input_ifm[23:16];
                                ifm_buffer[55] <= input_ifm[15:8];
                                ifm_buffer[56] <= input_ifm[7:0];
                                ifm_buffer[63] <= input_ifm[23:16];
                                ifm_buffer[64] <= input_ifm[15:8];
                                ifm_buffer[65] <= input_ifm[7:0];
                                ifm_buffer[72] <= input_ifm[23:16];
                                ifm_buffer[73] <= input_ifm[15:8];
                                ifm_buffer[74] <= input_ifm[7:0];
                            end
                            21:
                            begin
                                ifm_buffer[57] <= input_ifm[23:16];
                                ifm_buffer[58] <= input_ifm[15:8];
                                ifm_buffer[59] <= input_ifm[7:0];
                                ifm_buffer[66] <= input_ifm[23:16];
                                ifm_buffer[67] <= input_ifm[15:8];
                                ifm_buffer[68] <= input_ifm[7:0];
                                ifm_buffer[75] <= input_ifm[23:16];
                                ifm_buffer[76] <= input_ifm[15:8];
                                ifm_buffer[77] <= input_ifm[7:0];
                            end
                            default:
                            begin
                                ifm_buffer[60] <= input_ifm[23:16];
                                ifm_buffer[61] <= input_ifm[15:8];
                                ifm_buffer[62] <= input_ifm[7:0];
                                ifm_buffer[69] <= input_ifm[23:16];
                                ifm_buffer[70] <= input_ifm[15:8];
                                ifm_buffer[71] <= input_ifm[7:0];
                                ifm_buffer[78] <= input_ifm[23:16];
                                ifm_buffer[79] <= input_ifm[15:8];
                                ifm_buffer[80] <= input_ifm[7:0];
                            end
                        endcase
                    end
                    endcase
                end
                else 
                begin
                    ifm_buffer[ifm_count] <= input_ifm[23:16];
                    ifm_buffer[ifm_count + 1] <= input_ifm[15:8];
                    ifm_buffer[ifm_count + 2] <= input_ifm[7:0];
                end
                
                if (ifm_count + 3 == threshold_ifm_count)
                begin
                    ifm_count <= 0;
                    load_data_ifm_flag <= 1;
                end
                else
                begin
                    ifm_count <= ifm_count + 3;
                    load_data_ifm_flag <= 0;
                end
            end
            else
            begin
                ifm_count <= 0;
                load_data_ifm_flag <= 0;
                if (ifm_count != 0)
                begin
                    for (int i = 0; i < MAX_DATA_PN_IFM; i++)
                    begin
                        if (i >= ifm_count) ifm_buffer[i] <= 0;
                    end                
                end
            end
        end     
    end
endmodule
// *******************************************************************************************

// *******************************************************************************************
// ----------------------------------------------------------------------------------------
// ** 2.1. MODULE PROCESSING ARRAY (2-DIMENSION INPUT FEATURE MAP, 3-DIMENSION WEIGHT BUFFER) **
//    Purpose: Handle calculations with input feature map dimensions at the 2D level and 3D level of weight buffer 
//    Create NUM_OF_MAX_WGT_3D processing node unit blocks
module mito_pn_arr 
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---   
   (input                                               clk, 
    input                                               rst_n, 
    input bit                                           ready_compute_signal,
    input signed        [BIAS_DATA_WIDTH-1:0]           input_bias                  [NUM_OF_MAX_WGT_3D-1:0],
    input               [IFM_DATA_WIDTH-1:0]            input_ifm                   [NUM_OF_MAX_WGT_3D * PE_ARR_SIZE-1:0],
    input signed        [WGT_DATA_WIDTH-1:0]            input_wgt                   [NUM_OF_MAX_WGT_3D * PE_ARR_SIZE - 1:0],
    output signed       [PE_OUTPUT_WIDTH-1:0]           output_ofm                  [NUM_OF_MAX_WGT_3D-1:0],
    output wire                                         ready_accumulate_3d_flag   
   );

    bit                 [NUM_OF_MAX_WGT_3D-1:0]         ready_accumulate_3d;
    // --- Connection ---
    genvar                                              i;
    
    generate    
        for (i = 0; i < NUM_OF_MAX_WGT_3D; i++)
        begin
            mito_pn_unit                  
                pn_unit(.clk                            (clk), 
                        .rst_n                          (rst_n),
                        .ready_compute_signal           (ready_compute_signal), 
                        .input_bias                     (input_bias[i]),
                        .input_ifm                      (input_ifm[(i+1) * PE_ARR_SIZE - 1 : i * PE_ARR_SIZE]), 
                        .input_wgt                      (input_wgt[(i+1) * PE_ARR_SIZE - 1 : i * PE_ARR_SIZE]), 
                        .output_ofm                     (output_ofm[i]), 
                        .ready_accumulate_3d_flag   (ready_accumulate_3d[i])
                       );              
        end
    endgenerate
    
    assign ready_accumulate_3d_flag = ((!ready_accumulate_3d) == 0) ? 1'b1 : 1'b0;
endmodule

// ----------------------------------------------------------------------------------------
// ** 2.2. MODULE ACCUMULATE 3D
//    Purpose: Calculate the sum of partial results for the 3rd dimension of input feature map 
module mito_accumulate_3d 
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---   
   (input                                               clk, 
    input                                               rst_n, 
    input               [HALF_REGISTER_WIDTH-1:0]       dimension_3rd_ifm,    
    input               [QUARTER_REGISTER_WIDTH-1:0]    mode_layer,  
    input                                               type_of_dimension,  
    input               [NUM_OF_MAX_IFM_3D-1:0]         ready_accumulate_signal,
    input signed        [PE_OUTPUT_WIDTH-1:0]           input_ofm_3d                [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0],
    output logic signed [PE_OUTPUT_WIDTH-1:0]           output_ofm                  [NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D-1:0],
    output bit                                          compute_done_flag   
   );
    // Additional temporary reg 
    logic signed        [PE_OUTPUT_WIDTH+1:0]           p_sum                       [2*NUM_OF_MAX_WGT_3D+1:0];
    bit                 [1:0]                           counter;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) 
        begin
            counter <= 0;
            for (int i = 0; i < 2*NUM_OF_MAX_WGT_3D+2; i++)
            begin
                p_sum[i] <= 0;
            end
            compute_done_flag <= 0;
        end 
        else
        begin
            if ((ready_accumulate_signal == 0 && counter == 0) ||
                (dimension_3rd_ifm == 3 && ready_accumulate_signal[2:0] != 3'b111) ||
                (dimension_3rd_ifm == 2 && ready_accumulate_signal      != 2'b11)  ||
                (dimension_3rd_ifm == 1 && ready_accumulate_signal[0]   != 1'b1))
            begin
                counter <= 0;
                compute_done_flag <= 0;
            end
            else if (dimension_3rd_ifm < 3 || dimension_3rd_ifm == 3 && !type_of_dimension)
            begin
                counter <= 0;
                compute_done_flag <= 1;
            end
            else
            begin
                if (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)
                begin
                    counter <= (counter == 1) ? 0 : counter + 1;
                    if (counter == 1)
                    begin
                        compute_done_flag <= 1;
                    end
                    for (int i = 0; i < NUM_OF_MAX_WGT_3D; i++)
                    begin
                        p_sum[i] <= input_ofm_3d[i] + input_ofm_3d[NUM_OF_MAX_WGT_3D + i];
                        p_sum[NUM_OF_MAX_WGT_3D + i] <= p_sum[i] + input_ofm_3d[2 * NUM_OF_MAX_WGT_3D + i];
                    end
                    p_sum[6] <= 0;
                    p_sum[7] <= 0;
                end
                else
                begin
                    counter <= counter + 1;
                    if (counter == 3)
                    begin
                        compute_done_flag <= 1;
                    end            
                    p_sum[0] <= input_ofm_3d[0] + input_ofm_3d[1];
                    p_sum[1] <= input_ofm_3d[2] + input_ofm_3d[3];
                    p_sum[2] <= input_ofm_3d[4] + input_ofm_3d[5];
                    p_sum[3] <= input_ofm_3d[6] + input_ofm_3d[7];
                    p_sum[4] <= p_sum[0] + p_sum[1];
                    p_sum[5] <= p_sum[2] + p_sum[3];
                    p_sum[6] <= p_sum[4] + p_sum[5];
                    p_sum[7] <= p_sum[6] + input_ofm_3d[8];                 
                end
            end
        end     
    end

    // Handle overflow
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++)
            begin
                output_ofm[i] <= 0;
            end
        end 
        else
        begin
            if (mode_layer == PAIR_LAYER || mode_layer == CONVOLUTIONAL)
            begin 
                if (!type_of_dimension)
                begin
                    case (dimension_3rd_ifm)
                        1: 
                        begin
                            for (int i = 0; i < NUM_OF_MAX_WGT_3D; i++) 
                            begin
                                output_ofm[i] <= input_ofm_3d[i];
                            end
                        end

                        3: 
                        begin
                            for (int i = 0; i < NUM_OF_MAX_WGT_3D; i++) 
                            begin
                                output_ofm[i] <= input_ofm_3d[i];
                                output_ofm[NUM_OF_MAX_WGT_3D + i] <= input_ofm_3d[NUM_OF_MAX_WGT_3D + i]; 
                                output_ofm[2 * NUM_OF_MAX_WGT_3D + i] <= input_ofm_3d[2 * NUM_OF_MAX_WGT_3D + i]; 
                            end
                        end

                        default:
                        begin
                            for (int i = 0; i < NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D; i++) 
                            begin
                                output_ofm[i] <= 0;
                            end
                        end
                    endcase
                end
                else
                begin
                    for (int i = 0; i < NUM_OF_MAX_WGT_3D; i++) 
                    begin
                        output_ofm[i] <= saturate(p_sum[NUM_OF_MAX_WGT_3D + i]); 
                        output_ofm[NUM_OF_MAX_WGT_3D + i] <= 0;
                        output_ofm[2 * NUM_OF_MAX_WGT_3D + i] <= 0; 
                    end                    
                end
            end
            else
            begin
                output_ofm[0] <= saturate(p_sum[7]);
            end
        end
    end


    function signed [PE_OUTPUT_WIDTH-1:0] saturate(input signed [PE_OUTPUT_WIDTH+1:0] value);
        begin
            if (value[PE_OUTPUT_WIDTH+1] == 1'b0 && value[PE_OUTPUT_WIDTH] == 1'b1) 
            begin
                saturate = 32'h7FFFFFFF; // Overflow
            end 
            else if (value[PE_OUTPUT_WIDTH+1] == 1'b1 && value[PE_OUTPUT_WIDTH] == 1'b0) 
            begin
                saturate = 32'h80000000; // Underflow
            end 
            else 
            begin
                saturate = value[PE_OUTPUT_WIDTH-1:0]; 
            end
        end
    endfunction

endmodule
// *******************************************************************************************

// *******************************************************************************************
// ** 3. MODULE PROCESSING NODE ARRAY (2-DIMENSION INPUT FEATURE MAP AND WEIGHT BUFFER) **
//    Purpose: Handle calculations with input feature map and weight buffer with dimensions at the 2D level
//    Create PE_ARR_SIZE processing node blocks and adder tree block
module mito_pn_unit 
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---   
   (input                                               clk, 
    input                                               rst_n, 
    input bit                                           ready_compute_signal,
    input signed        [BIAS_DATA_WIDTH-1:0]           input_bias, 
    input               [IFM_DATA_WIDTH-1:0]            input_ifm                   [PE_ARR_SIZE-1:0],
    input signed        [WGT_DATA_WIDTH-1:0]            input_wgt                   [PE_ARR_SIZE-1:0],
    output signed       [PE_OUTPUT_WIDTH-1:0]           output_ofm,
    output bit                                          ready_accumulate_3d_flag
   );

    // Additional partial output of PE blocks
    logic signed        [PARTIAL_WIDTH-1:0]             partial_output              [PE_ARR_SIZE-1:0];
    wire                                                ready_adder_flag;  
    logic               [PE_ARR_SIZE-1:0]               ready_adder_sub_flag;  
      
    // Connection
    genvar                                              i;
    
    generate    
        for (i = 0; i < PE_ARR_SIZE; i++) 
        begin
            mito_pn_radix_4                
                pn     (.clk                            (clk), 
                        .rst_n                          (rst_n),
                        .ready_compute_signal           (ready_compute_signal),
                        .input_ifm                      (input_ifm[i]), 
                        .input_wgt                      (input_wgt[i]), 
                        .ready_adder_flag               (ready_adder_sub_flag[i]), 
                        .partial_output                 (partial_output[i])
                       );
        end
    endgenerate
    
            mito_adder_tree   
            adderTree  (.clk                            (clk), 
                        .rst_n                          (rst_n),
                        .ready_compute_signal           (ready_compute_signal),
                        .ready_adder_signal             (ready_adder_flag), 
                        .input_bias                     (input_bias), 
                        .partial_input                  (partial_output),
                        .output_ofm                     (output_ofm),
                        .ready_accumulate_3d_flag       (ready_accumulate_3d_flag)
                       );   
    assign              ready_adder_flag = ((!ready_adder_sub_flag) == 0) ? 1'b1 : 1'b0;
endmodule


// ** SUBMODULES OF PROCESSING NODE ARRAY **
// -------------------------------------------------------------------------------------------
// ** 3.1. MODULE PROCESSING NODE USING RADIX-4 ALGORITHM **

module mito_pn_radix_4 
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---
   (input                                               clk,                            
    input                                               rst_n,                             
    input bit                                           ready_compute_signal,          
    input logic         [IFM_DATA_WIDTH-1:0]            input_ifm,      
    input logic signed  [WGT_DATA_WIDTH-1:0]            input_wgt,  
    output bit                                          ready_adder_flag,    
    output logic signed  [PARTIAL_WIDTH-1:0]            partial_output      
   ); 

    // --- Local buffers --- 
    logic signed        [IFM_DATA_WIDTH+1:0]            partial_decode;
    logic               [2:0]                           encoder;

    // --- Counters ---
    bit                 [1:0]                           counter_decode;
    // --- Generate decoders --- 
    generate
    mito_radix_4_decoder_8            
        dec8            (.clk                           (clk),
                         .rst_n                         (rst_n),
                         .input_multiplicand            (input_ifm), 
                         .input_multiplier              (encoder), 
                         .output_decode                 (partial_decode)
                        );
    endgenerate

    // --- Accumulate sum of partial products --- 
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || (!ready_compute_signal && counter_decode == 0))
        begin
            counter_decode <= 0;
            encoder <= 0;
        end
        else 
        begin
            counter_decode <= (counter_decode == 3 || ready_adder_flag) ? 0 : counter_decode + 1;
            case (counter_decode)
                0: encoder <= {input_wgt[1:0], 1'b0};
                1: encoder <= input_wgt[3:1];
                2: encoder <= input_wgt[5:3];
                3: encoder <= input_wgt[7:5];
                default: encoder <= 0;
            endcase
        end
    end

    always @(posedge clk or negedge rst_n) 
    begin
        #0.5;
        if (!rst_n)
        begin
            partial_output <= 0;
        end
        else
        begin
            if (counter_decode == 1)
            begin
                partial_output <= $signed(partial_decode) << (2 * (counter_decode - 1));; 
            end
            else
            begin
                if (counter_decode == 0)
                begin
                    partial_output <= partial_output + ($signed(partial_decode) << 6); 
                end
                else  
                begin
                    partial_output <= partial_output + ($signed(partial_decode) << (2 * (counter_decode - 1))); 
                end
            end
        end
    end

    // Control flag signals
    always @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n || (!ready_compute_signal && counter_decode == 0))
        begin
            ready_adder_flag <= 0;
        end
        else
        begin
            if (counter_decode == 3)
            begin
                ready_adder_flag <= 1;
            end
            else 
            begin
                ready_adder_flag <= 0;
            end
        end
    end

endmodule
// -------------------------------------------------------------------------------------------

// -------------------------------------------------------------------------------------------
// ** 3.1.1. SUBMODULES RADIX-4: RADIX-4 DECODER **

module mito_radix_4_decoder_8
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---
   (input                                               clk,                            
    input                                               rst_n, 
    input                   [IFM_DATA_WIDTH-1:0]        input_multiplicand,
    input                   [2:0]                       input_multiplier,
    output logic signed     [IFM_DATA_WIDTH+1:0]        output_decode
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

// -------------------------------------------------------------------------------------------
// ** 3.2. MODULE ADDER TREE **
module mito_adder_tree
  #(
    parameter           REGISTER_WIDTH                  = 32,                                   // Register width from memory
    parameter           HALF_REGISTER_WIDTH             = REGISTER_WIDTH/2,                     // Register width from memory
    parameter           QUARTER_REGISTER_WIDTH          = REGISTER_WIDTH/4,                     // Register width from memory
    parameter           IFM_DATA_WIDTH                  = 8,                                    // Each input feature map width 
    parameter           WGT_DATA_WIDTH                  = 8,                                    // Each weight input width
    parameter           BIAS_DATA_WIDTH                 = 32,                                   // Bias input width 
    parameter           PARTIAL_WIDTH                   = 16,                                   // PE partial product width
    parameter           PE_OUTPUT_WIDTH                 = 32,                                   // PE output width
    parameter           PE_ARR_SIZE                     = 3*3,                                  // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_2ND                 = 3,                                    // PE array size (2-dimension)
    parameter           PE_ARR_SIZE_1ST                 = 3,                                    // PE array size (2-dimension)
    parameter           NUM_OF_MAX_WGT_3D               = 3,
    parameter           NUM_OF_MAX_IFM_3D               = 3,
    parameter           MAX_DATA_PN_BIAS                = 3,
    parameter           MAX_BUFFER_PN_BIAS              = MAX_DATA_PN_BIAS * MAX_DATA_PN_BIAS,
    parameter           MAX_DATA_PN_WGT                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_IFM                 = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D * PE_ARR_SIZE,
    parameter           MAX_DATA_PN_OUTPUT              = NUM_OF_MAX_IFM_3D * NUM_OF_MAX_WGT_3D,
    // Mode layer
    parameter           PAIR_LAYER                      = 8'b00000000, 
    parameter           CONVOLUTIONAL                   = 8'b00001111,
    parameter           FULLY_CONNECTED                 = 8'b11111111,
    // Shift mode (in fully-convol mode) 
    parameter           ALL                             = 4'b0001,
    parameter           RIGHT                           = 4'b0010,
    parameter           LEFT                            = 4'b0100,
    parameter           DOWN                            = 4'b1000
   )
    // --- I/O ---             
   (input                                               clk,                         
    input                                               rst_n,     
    input bit                                           ready_compute_signal,               
    input                                               ready_adder_signal,                   
    input signed        [BIAS_DATA_WIDTH-1:0]           input_bias,                
    input signed        [PARTIAL_WIDTH-1:0]             partial_input           [PE_ARR_SIZE-1:0],  
    output logic signed [PE_OUTPUT_WIDTH-1:0]           output_ofm,
    output bit                                          ready_accumulate_3d_flag                          
   );
    
    // Additional temporary reg 

    logic signed        [PARTIAL_WIDTH+1:0]             p_sum_stage_1           [3:0];
    logic signed        [PE_OUTPUT_WIDTH:0]             p_sum_stage_1_bias;
    logic signed        [PARTIAL_WIDTH+2:0]             p_sum_stage_2           [1:0];
    logic signed        [PARTIAL_WIDTH+3:0]             p_sum_stage_3;
    logic signed        [PE_OUTPUT_WIDTH:0]             total_sum;
    bit [1:0]                                           counter;
    bit                                                 adder_done;
    // Flip flop calculate sum of all partial products (look like binary tree)    
    //  0    1    2    3    4    5    6    7    8   bias
    //   \  /      \  /      \  /      \  /      \  /
    //    p10      p11       p12       p13       p1b
    //     \        /          \        /         |
    //      \      /            \      /          |
    //       \    /              \    /           |
    //        \  /                \  /            |
    //         p20                  p21           |
    //         |                    |             |
    //         |---------  ---------|             |
    //                  |  |                      |
    //                   p3                       |
    //                   |----------    ----------|
    //                              | |
    //                             total
    //                              | |    
    //                            output_ofm
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) 
        begin
            p_sum_stage_1[0] <= 'b0;
            p_sum_stage_1[1] <= 'b0;
            p_sum_stage_1[2] <= 'b0;
            p_sum_stage_1[3] <= 'b0;
            p_sum_stage_2[0] <= 'b0;
            p_sum_stage_2[1] <= 'b0;
            p_sum_stage_3 <= 'b0;
            p_sum_stage_1_bias <= 'b0;
            total_sum <= 'b0;
            counter    <= 0;
            ready_accumulate_3d_flag <= 0;
            adder_done <= 0;
        end 
        else 
        begin
            if (ready_compute_signal == 1 && ready_accumulate_3d_flag == 1)
            begin
                ready_accumulate_3d_flag <= 0;
            end
            else if (!ready_adder_signal && counter == 0)
            begin
                ready_accumulate_3d_flag <= ready_accumulate_3d_flag;
            end
            else
            begin
                if (counter == 3)
                begin
                    ready_accumulate_3d_flag <= 1;
                end
                else 
                begin    
                    if (adder_done)
                    begin
                        ready_accumulate_3d_flag <= 1;
                    end
                    else 
                    begin
                        ready_accumulate_3d_flag <= 0;
                    end
                end
            end

            if (!ready_adder_signal && counter == 0)
            begin
                counter <= 0;
                adder_done <= 0;
            end
            else begin
                if (counter == 3)
                begin
                    counter <= 0;
                    adder_done <= 1;
                end
                else 
                begin    
                    if (adder_done)
                    begin
                        counter <= 0;
                    end
                    else 
                    begin
                        counter <= counter + 1;
                    end
                end
                p_sum_stage_1[0] <= partial_input[0] + partial_input[1];
                p_sum_stage_1[1] <= partial_input[2] + partial_input[3];
                p_sum_stage_1[2] <= partial_input[4] + partial_input[5];
                p_sum_stage_1[3] <= partial_input[6] + partial_input[7];
                p_sum_stage_1_bias  <= partial_input[8] + input_bias;
                p_sum_stage_2[0] <= p_sum_stage_1[0] + p_sum_stage_1[1];
                p_sum_stage_2[1] <= p_sum_stage_1[2] + p_sum_stage_1[3];
                p_sum_stage_3 <= p_sum_stage_2[0] + p_sum_stage_2[1];
                total_sum  <= p_sum_stage_3 + p_sum_stage_1_bias;
            end
        end      
    end
    
    // Handle overflow
    assign output_ofm = (total_sum[32] == 1'b0 && total_sum[31] == 1'b1) ? 32'h7FFFFFFF :
                        (total_sum[32] == 1'b1 && total_sum[31] == 1'b0) ? 32'h80000000 : total_sum[31:0]; 

endmodule
// -------------------------------------------------------------------------------------------
// *******************************************************************************************
