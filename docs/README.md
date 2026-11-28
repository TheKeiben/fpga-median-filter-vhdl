# FPGA Median Filter for Image Denoising (VHDL)

![VHDL](https://img.shields.io/badge/language-VHDL-blue)
![Quartus Prime](https://img.shields.io/badge/Quartus_Prime-20.1.1_Lite-0071C5)
![Device](https://img.shields.io/badge/FPGA-Cyclone_IV_E_EP4CE115-lightgrey)

A hardware implementation of a **median-of-medians filter** that removes salt-and-pepper noise from 256×256 RGB images, written in VHDL and deployed on an Intel (Altera) Cyclone IV FPGA. Images are loaded into on-chip ROM through MIF files, processed by a pipelined datapath controlled by an FSM, and written to on-chip RAM.

> Academic team project, Afeka College of Engineering (Electrical Engineering). Completed January 2026.

<table>
  <tr>
    <td rowspan="2" align="center"><b>Original</b><br><img src="docs/images/original.png" width="320" alt="Original image"></td>
    <td align="center"><b>3% noise</b><br><img src="docs/images/noisy_3p.png" width="160" alt="Image with 3% noise"></td>
    <td align="center"><b>After filter</b><br><img src="docs/images/filtered_3p.png" width="160" alt="Filtered image, 3% noise"></td>
  </tr>
  <tr>
    <td align="center"><b>5% noise</b><br><img src="docs/images/noisy_5p.png" width="160" alt="Image with 5% noise"></td>
    <td align="center"><b>After filter</b><br><img src="docs/images/filtered_5p.png" width="160" alt="Filtered image, 5% noise"></td>
  </tr>
</table>

---

## Contents
- [The problem](#the-problem)
- [Why a median filter](#why-a-median-filter)
- [Design decision: median of medians](#design-decision-median-of-medians)
- [Architecture](#architecture)
- [Parameterized design](#parameterized-design)
- [Development and verification flow](#development-and-verification-flow)
- [Results](#results)
- [Repository structure](#repository-structure)
- [How to run](#how-to-run)
- [Limitations](#limitations)
- [Team](#team)

---

## The problem

Salt-and-pepper noise corrupts random pixels with extreme values. Cleaning it on an FPGA means working within tight limits:

| Resource (Cyclone IV E, EP4CE115) | Available |
|---|---|
| Logic elements | ~115K |
| On-chip memory | ~4 Mbit |

The filter therefore has to be cheap in logic and memory, not only correct.

## Why a median filter

Linear filters such as a low-pass or Gaussian filter average the noise into the surrounding pixels and blur the image. A median filter replaces each pixel with the median of its 3×3 neighborhood, so isolated extreme values are discarded and edges stay sharp.


## Design decision: median of medians

Two ways of computing the median of a 3×3 window (9 pixels) were compared:

| | Odd-even sort | Median of medians (chosen) |
|---|---|---|
| Method | Sort all 9 pixels with odd/even phases, take the 5th | Take the median of each row, then the median of those three results |
| Accuracy | Exact (true median) | Approximate |
| Hardware cost | High (more logic area) | Low (less logic area) |
| Development | Simple, uniform structure | Needs staged design |

The median-of-medians approach was chosen because logic area was the limiting resource on the target device.

## Architecture

The design is split into a **Control Unit (CU)**, an FSM that sequences the process, and an **Operating Unit (OU)**, the datapath that moves and filters the image. The three color channels (R, G, B) are processed by **three parallel pipelines**.

![Architecture block diagram](docs/images/architecture.svg)

- **ROM:** holds the noisy image, loaded from a MIF file. One row per address (256 pixels × 5 bits = 1280 bits).
- **Padding:** adds one border pixel on each side of every row (1280 → 1290 bits) so the filter can process edge pixels.
- **3-row buffer:** keeps three consecutive padded rows, so a 3×3 window is available for every pixel position of the row.
- **3×3 window on a whole row:** 256 median-of-medians filters (one per pixel of the row) work simultaneously on the whole row, producing a filtered row every clock cycle.
- **RAM:** stores the filtered image row by row.
- **Address and enable logic:** generates the ROM/RAM addresses and enable signals, and raises an end flag when the image is done.

## Parameterized design

Image size and pixel depth are defined once in a VHDL package (`image_filter_package`), together with the shared types and helper functions. Changing the image properties does not require touching the rest of the code.

| Constant | Value | Meaning |
|---|---|---|
| `PIXEL_DEPTH` | 5 | Bits per pixel (per channel) |
| `NUM_OF_ROWS` | 256 | Rows in the image |
| `ROW_PIXELS` | 256 | Pixels per row |
| `ROW_BITS` | 1280 | Bits per row (`PIXEL_DEPTH × ROW_PIXELS`) |
| `PADDED_ROW_PIXELS` | 258 | Pixels per row after padding |
| `BUFFER_ROWS` | 3 | Rows held in the line buffer |

Helper functions in the package include `median_of_3` and `median_of_median`, plus conversions between `std_logic_vector` and the row type.

## Development and verification flow

The system was built and checked in stages:

1. Each component was built on its own and verified with a **testbench**.
2. All components were integrated **without the filter** to check timing. A MIF with numbered rows made it possible to check the memory address counters, and the FSM timing was tuned.
3. A **single pipeline** was synthesized and programmed onto the board with the numbered MIF.
4. The **full system** (three pipelines, filter included) was assembled and a full image was programmed onto the board.

## Results

Synthesized with Quartus Prime 20.1.1 (Lite Edition) for `EP4CE115F29C7`. The compile finished successfully on 15 January 2026.

| Resource | Used | Available | Utilization |
|---|---|---|---|
| Logic elements | 110,530 | 114,480 | 97% |
| Registers | 15,622 | – | – |
| Memory bits | 1,966,080 | 3,981,312 | 49% |
| Embedded multipliers (9-bit) | 0 | 532 | 0% |
| PLLs | 0 | 4 | 0% |
| Pins | 4 | 529 | < 1% |

**Quartus Flow Summary**

![Quartus Flow Summary](docs/images/flow_summary.png)

**Simulation: time from start until the done flag**

![Testbench waveform from start to done](docs/images/waveform.png)

## Repository structure

```
.
├── README.md
├── src/                 # VHDL source files (.vhd)
├── matlab_conversions/  # MATLAB scripts: noise generator, raw2mif, mem2raw
├── images/              # Test images (raw, MIF)
└── docs/images/         # Images and screenshots used in this README
```

## How to run

1. **Create the noisy input.** In `matlab_conversions/`, run the noise generator on the original 256×256 raw image to add salt-and-pepper noise.
2. **Convert to MIF.** Run `raw2mif` on the noisy raw image to produce the MIF file that initializes the ROM.
3. **Open the project** in Quartus Prime 20.1.1 and select the device `EP4CE115F29C7`.
4. **Compile** the design and program the board.
5. **Read the result.** Export the RAM contents and run `mem2raw` to convert the output back to a raw image you can view.

## Limitations

- Median of medians **approximates** the true median, so it can leave more residual noise than a full sort.
- The design uses about 97% of the device's logic elements, so there is little room for additional features on this FPGA.
- The image size is fixed at synthesis time through the constants in the package.

## Team

[Ben Keinan](https://github.com/TheKeiben) · [Yovel Ben Hamo](https://github.com/Sofo222) · [Guy Shitrit](https://github.com/guyshitrit) · [Tony Tannas](https://github.com/)

## Image credit

The test image is Kodak image 4 (`kodim04`, photograph by Bob Clemens) from the Kodak Lossless True Color Image Suite, obtained from [r0k.us](https://r0k.us/graphics/kodak/kodim04.html). It was cropped to a square, downscaled to 256×256, and converted to raw data for this project.
