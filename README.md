*Ho Chi Minh City University of Technology - Vietnam National University, Ho Chi Minh City*

*Semester 241-242-243, 2024-2025*
# Capstone Project

## _RISC-V Based CNN Acceleration for IoT Edge Applications_

<ul>
<li>Supervising lecturer 1: Assoc. Prof., PhD. Tran Ngoc Thinh</li>
<li>Supervising lecturer 2: M.Eng. Huynh Phuc Nghi</li>
</ul>

## List of participating students
| Name | ID |
| :---- | :----: |
| Nguyen Ngoc Tri | 2012286 |
| Do Thanh Minh | 2011610 |

## About
This research aims to optimize Convolutional Neural Networks (CNNs) on RISC-V-based edge devices to enhance the performance of machine learning applications within IoT networks. Given the significant challenge of balancing processing speed acceleration with the inherent flexibility of edge devices, this study introduces the theoretical foundations of RISC-V and Deep Learning, specifically the CNN model.

Based on an extensive literature review—including surveys of RISC-V cores, SoC platforms, and available FPGA boards for RISC-V implementation—we have selected the Microblaze V IP soft core to be implemented on the Arty A7 FPGA board. This hardware configuration features robust technical specifications, including a 5-stage in-order pipeline architecture, support for RV32IMAFC extensions, an operating frequency of 300MHz, and a performance of approximately 1.5 DMIPS/MHz. We propose a system integrated with a custom accelerator module designed to support CNN computations, named the **MITO AI MicroblazeV**.

Our implementation involved integrating the self-designed accelerator module onto the Arty A7-100T board, verifying the Microblaze V operations, and training a simplified CNN model using the TensorFlow framework. We employed quantization techniques to reduce data size to **8-bit**. Subsequently, a Processing System was designed to evaluate the trained model in two scenarios: a standard SoC versus the SoC integrated with our accelerator. The system deployed on the **Arty A7-100T** board demonstrated minimal error rates and low hardware resource consumption. Notably, the computation speed increased by **676–787** times for the sequential Convolutional + Max Pooling layers and **413–415** times for the Fully Connected layers.

The current system has not yet been tested with diverse and more complex datasets, particularly those involving 3D image dimensions. Consequently, it has not addressed complex image processing scenarios that require advanced techniques such as image cropping or sophisticated layer computation scheduling.
