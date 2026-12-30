# Pointwise Convolution trên FPGA

Lõi phần cứng tính Pointwise Convolution (tích chập 1 × 1), viết bằng VHDL cho chip Zynq-7000 `xc7z020clg484-1` và đã chạy trên ZedBoard.

Phép tính: `Y[p][o] = Σ X[p][c] × W[o][c]`, với `c` từ 0 đến 31.

| Dữ liệu | Kích thước | Kiểu |
|---|---|---|
| Ngõ vào X | 8 × 8 × 32 | có dấu 8 bit |
| Trọng số W | 64 bộ lọc 1 × 1 × 32 | có dấu 8 bit |
| Ngõ ra Y | 8 × 8 × 64 (4096 kết quả) | có dấu 32 bit |

## Kết quả

| Chỉ tiêu | Giá trị |
|---|---|
| Tần số thiết kế | 250 MHz, WNS = 0,503 ns, WHS = 0,066 ns |
| Latency | 16395 CLK, tương ứng 65,58 µs ở 250 MHz |
| Tài nguyên toàn thiết kế | 860 LUT, 1328 FF, 9,5 BRAM, 0 DSP |
| Tài nguyên riêng lõi | 839 LUT, 1237 FF, 5,5 BRAM, 0 DSP |
| Behavioral Simulation và Timing Simulation | 4/4 case đúng, 16384 kết quả |
| Tần số cao nhất đạt timing trên ZedBoard | 300 MHz |

## Cấu trúc thư mục

```text
Pointwise_Convolution_Source/
├── PW_fpga/src/            Lõi, wrapper và testbench, dùng để mô phỏng và implementation ở 250 MHz
│   ├── blocks/             Khối con: bộ nhân, MAC, bộ đếm, RAM, thanh ghi
│   ├── rtl/                Package, controller, datapath, lõi, wrapper
│   ├── testbench/          3 testbench và script cho Timing Simulation
│   ├── constraints/        timing_constraint.xdc (clock 4 ns)
│   └── pipeline_delay.tcl  Script đo delay từng tầng pipeline
├── PW_zedboard/src/        Bản chạy trên ZedBoard, có Clocking Wizard, VIO và ILA
│   ├── blocks/
│   ├── rtl/                Thêm pointwise_zedboard_top.vhd
│   ├── testbench/
│   └── constraints/        zedboard.xdc, ila.xdc
├── design/                 Sơ đồ thiết kế (ảnh PNG)
│   └── datapath/           Datapath và các khối bên trong
└── Báo cáo/                Báo cáo và slide
```

`PW_fpga` và `PW_zedboard` dùng chung một lõi. Bản ZedBoard chỉ khác ở bốn chỗ:

| File | Khác biệt |
|---|---|
| `rtl/pointwise_zedboard_top.vhd` | File mới, nối Clocking Wizard, VIO với `pointwise_fpga_top` |
| `rtl/pointwise_datapath.vhd` | Thêm `mark_debug` cho bốn tín hiệu cần xem bằng ILA |
| `blocks/sync_n.vhd` | Bỏ thuộc tính `IOB`, vì tín hiệu đến từ VIO chứ không từ chân FPGA |
| `constraints/` | `zedboard.xdc` và `ila.xdc` thay cho `timing_constraint.xdc` |

Khi sửa lõi, cần sửa ở cả hai thư mục.

## Kiến trúc

![Sơ đồ khối tổng quan của lõi](design/core_block_diagram.png)

Lõi có hai khối MAC, mỗi khối bốn bộ nhân 8 × 8, nên thực hiện 8 phép nhân mỗi CLK. Mỗi 8 CLK, lõi ghi được một cặp kết quả (kênh chẵn và kênh lẻ).

Địa chỉ được tạo từ hai bộ đếm `out_idx` và `g` bằng cách ghép bit:

```text
out_idx = 0, 2, …, 4094       cặp kết quả đang tính
g       = 0 … 7               nhóm 4 kênh vào
AX = {out_idx[11:6], g}       địa chỉ RAM X
AW = {out_idx[5:0],  g}       địa chỉ RAM W
```

Pipeline dài 11 CLK, tính từ lúc chốt địa chỉ:

| CLK | Công việc |
|---|---|
| 0 | Chốt địa chỉ vào `R_AX`, `R_AW` |
| 1 – 2 | Đọc RAM X, RAM W |
| 3 | Chốt dữ liệu vào MAC |
| 4 – 7 | Nhân 8 × 8, chia thành các tích 4 × 2 |
| 8 – 9 | Cộng 4 tích |
| 10 | Tích lũy vào `R_ACC` (21 bit) |
| 11 | Ghi RAM Y |

Quan hệ giữa các khối, tên trong ngoặc là tên instance:

```text
pointwise_zedboard_top                chỉ có trong PW_zedboard
└─ pointwise_fpga_top (U_FPGA_TOP)    đồng bộ ngõ vào, ROM dữ liệu, bộ nạp
   └─ pointwise_top (U_CORE)          lõi
      ├─ pointwise_controller (U_CTRL)
      └─ pointwise_datapath (U_DP)
         ├─ inc_out_idx, inc_g, address_generator
         ├─ memory_512x32 (RAM X), weight_memory (RAM W), output_feature_memory (RAM Y)
         ├─ mac_pipeline (MAC_E, MAC_O)
         │  └─ multiplier_pipeline → multiplier_4x4_pipeline
         └─ mac_pipeline_ctrl
```

Sơ đồ trong thư mục `design`:

| Ảnh | Nội dung | Code tương ứng |
|---|---|---|
| [core_block_diagram.png](design/core_block_diagram.png) | Sơ đồ khối tổng quan của lõi | `rtl/pointwise_top.vhd` |
| [io_interface.png](design/io_interface.png) | Giao diện vào/ra của lõi | `rtl/pointwise_top.vhd` |
| [controller_io_interface.png](design/controller_io_interface.png) | Giao diện vào/ra của controller | `rtl/pointwise_controller.vhd` |
| [datapath_io_interface.png](design/datapath_io_interface.png) | Giao diện vào/ra của datapath | `rtl/pointwise_datapath.vhd` |
| [fsmd.png](design/fsmd.png) | FSMD của lõi | `rtl/pointwise_controller.vhd`, `rtl/pointwise_datapath.vhd` |
| [fsm.png](design/fsm.png) | FSM của controller | `rtl/pointwise_controller.vhd` |
| [datapath/datapath_top.png](design/datapath/datapath_top.png) | Toàn bộ datapath | `rtl/pointwise_datapath.vhd` |
| [datapath/counter.png](design/datapath/counter.png) | Hai bộ đếm `out_idx` và `g` | `blocks/inc_out_idx.vhd`, `blocks/inc_g.vhd` |
| [datapath/mac.png](design/datapath/mac.png) | Khối MAC | `blocks/mac_pipeline.vhd` |
| [datapath/multiplier_pipeline.png](design/datapath/multiplier_pipeline.png) | Bộ nhân 8 × 8 và 4 × 4 | `blocks/multiplier_pipeline.vhd`, `blocks/multiplier_4x4_pipeline.vhd` |
| [datapath/mac_pipeline_ctrl.png](design/datapath/mac_pipeline_ctrl.png) | Điều khiển đi cùng pipeline | `blocks/mac_pipeline_ctrl.vhd` |
| [system_block_diagram.png](design/system_block_diagram.png) | Wrapper chứa ROM dữ liệu và bộ nạp | `rtl/pointwise_fpga_top.vhd` |
| [zedboard_test_system.png](design/zedboard_test_system.png) | Hệ thống kiểm thử trên ZedBoard | `rtl/pointwise_zedboard_top.vhd` |

## Mô phỏng và implementation (PW_fpga)

Yêu cầu Vivado 2025.2. Nên đặt repo ở đường dẫn ngắn, không dấu và không có khoảng trắng.

Mở Vivado, sửa đường dẫn ở dòng đầu rồi dán các lệnh sau vào Tcl Console:

```tcl
set root C:/workspace/Pointwise_Convolution_Source
cd $root/PW_fpga
create_project PW_fpga . -part xc7z020clg484-1
add_files [list src/rtl src/blocks]
add_files -fileset constrs_1 src/constraints
add_files -fileset sim_1 src/testbench
set_property top pointwise_fpga_top [get_filesets sources_1]
set_property top tb_pointwise_fpga_top [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value -all -objects [get_filesets sim_1]
set_property xsim.compile.tcl.pre $root/PW_fpga/src/testbench/xsim_unique_names.tcl [get_filesets sim_1]
```

1. **Behavioral Simulation:** Run Simulation > Run Behavioral Simulation. Kết quả đúng khi Tcl Console in ra `CORE PASS | 4 cases | 16384 outputs checked`.
2. **Implementation:** Run Implementation với cấu hình mặc định, sau đó kiểm tra WNS và WHS đều dương.
3. **Timing Simulation:** Run Simulation > Run Post-Implementation Timing Simulation, cũng phải in ra `CORE PASS`. Bước này có thể mất khoảng 50 phút cho cả bốn case.
4. **Delay từng tầng pipeline:** sau implementation, gõ `source $root/PW_fpga/src/pipeline_delay.tcl`. Bảng kết quả được in ra Tcl Console và lưu vào `pipeline_delay.txt`.

Lưu ý:

- Dòng `xsim.compile.tcl.pre` là bắt buộc với Timing Simulation. Thiếu script này, xsim 2025.2 gán sai delay và kết quả có thể ra `X`.
- Muốn đổi tần số, sửa đồng thời chu kỳ trong `timing_constraint.xdc` và `CLK_PERIOD` trong `tb_pointwise_fpga_top.vhd`.
- `PW_fpga` chưa gán chân nên không tạo được bitstream. Muốn chạy trên board thì dùng `PW_zedboard`.

### Testbench

| File | Nội dung kiểm tra |
|---|---|
| `tb_multiplier_pipeline.vhd` | Bộ nhân 8 × 8, đủ 65536 cặp giá trị |
| `tb_mac_pipeline.vhd` | Khối MAC, 2000 tổng, có CLK trống ngẫu nhiên |
| `tb_pointwise_fpga_top.vhd` | Toàn hệ thống, 4 case, mỗi case so đủ 4096 kết quả |

| Case | Dữ liệu | Tình huống |
|---|---|---|
| 0 | Giá trị thay đổi đều | Reset khi đang nạp và đang tính, tạm dừng đọc bằng `ReadAllow` |
| 1 | Giá trị biên, tổng lớn nhất 524288 và nhỏ nhất −520192 | Bật `Start` trước khi nạp xong, reset khi `Done` = 1 |
| 2 | Xen kẽ −128 và 127 | `Start` sớm bị bỏ qua, tạm dừng đọc ngẫu nhiên |
| 3 | Mỗi pixel chỉ có một kênh khác 0 | `Start` dài 1 CLK, chạy lại không cần reset |

## Chạy trên ZedBoard (PW_zedboard)

Dữ liệu của bốn case nằm sẵn trong ROM. Lệnh điều khiển và kết quả đi qua VIO, waveform xem bằng ILA, nên không cần nối thêm dây hay viết phần mềm cho ARM.

![Hệ thống kiểm thử trên ZedBoard](design/zedboard_test_system.png)

`clk_out1` cấp cho lõi và ILA, đổi tần số ở đây. `clk_out2` cấp cho VIO, giữ ở khoảng 100 MHz.

### 1. Tạo project

```tcl
set root C:/workspace/Pointwise_Convolution_Source
cd $root/PW_zedboard
create_project PW_zedboard . -part xc7z020clg484-1
add_files [list src/rtl src/blocks]
add_files -fileset constrs_1 src/constraints
add_files -fileset sim_1 src/testbench

create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name clk_wiz_0
set_property -dict [list CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 100 CONFIG.CLKOUT2_USED true \
  CONFIG.CLKOUT2_REQUESTED_OUT_FREQ 100 CONFIG.USE_RESET false] [get_ips clk_wiz_0]

create_ip -name vio -vendor xilinx.com -library ip -module_name vio_0
set_property -dict [list CONFIG.C_NUM_PROBE_IN 3 CONFIG.C_NUM_PROBE_OUT 6 \
  CONFIG.C_PROBE_IN2_WIDTH 32 CONFIG.C_PROBE_OUT4_WIDTH 2 CONFIG.C_PROBE_OUT5_WIDTH 12 \
  CONFIG.C_PROBE_OUT0_INIT_VAL 0x1 CONFIG.C_PROBE_OUT2_INIT_VAL 0x1 \
  CONFIG.C_PROBE_OUT3_INIT_VAL 0x1] [get_ips vio_0]

generate_target all [get_ips]
set_property top pointwise_zedboard_top [get_filesets sources_1]
```

Nếu tạo IP bằng giao diện, phải đặt đúng tên `clk_wiz_0`, `vio_0` và cấu hình theo các giá trị trên.

### 2. Tín hiệu trên VIO

| Probe | Tín hiệu | Độ rộng | Giá trị đầu | Ý nghĩa |
|---|---|---|---|---|
| `probe_out0` | `Reset` | 1 | 1 | 1: reset. Về 0 thì mạch tự nạp dữ liệu |
| `probe_out1` | `Start` | 1 | 0 | 1: bắt đầu tính. Giữ bằng 1 đến khi đọc xong |
| `probe_out2` | `ReadAllow` | 1 | 1 | 0: tạm dừng đọc dữ liệu vào |
| `probe_out3` | `ROEn` | 1 | 1 | 1: cho phép đọc kết quả khi `Done` = 1 |
| `probe_out4` | `CaseSelect` | 2 | 0 | Chọn case 0 – 3. Đổi xong phải reset lại |
| `probe_out5` | `ROAddr` | 12 | 0 | Địa chỉ kết quả, `000` – `FFF` (hex) |
| `probe_in0` | `LoadDone` | 1 | – | 1: nạp dữ liệu xong |
| `probe_in1` | `Done` | 1 | – | 1: tính xong 4096 kết quả |
| `probe_in2` | `Data_out` | 32 | – | Kết quả Y tại `ROAddr` |

### 3. Nạp board và chạy ở 100 MHz

1. Chọn Generate Bitstream. Nối cáp USB vào cổng J17 (PROG), cấp nguồn và bật công tắc SW8.
2. Chọn Open Hardware Manager > Open Target > Auto Connect, rồi Program Device với file `.bit` và `.ltx`.
3. Thêm các probe vào tab `hw_vios`, đặt radix của `Data_out` là Signed Decimal.
4. Đặt `Start` = 0, `ROEn` = 0, `ReadAllow` = 1 và chọn `CaseSelect`. Đặt `Reset` = 1 rồi `Reset` = 0, chờ `LoadDone` = 1.
5. Ở tab `hw_ila_1`, đặt trigger `write_pending_i` = 1, vị trí trigger 100, rồi bấm Run Trigger. Phải làm bước này trước khi bật `Start`.
6. Đặt `Start` = 1, chờ `Done` = 1.
7. Giữ `Start` = 1, đặt `ROEn` = 1, đổi `ROAddr` và so `Data_out` với bảng dưới.

| Case | ROAddr (hex) | Data_out |
|---|---|---|
| 0 | `000` | 33520 |
| 0 | `001` | 26656 |
| 0 | `064` | −18144 |
| 0 | `800` | 19952 |
| 0 | `FFF` | −36816 |
| 1 | địa chỉ chẵn | 524288 |
| 1 | địa chỉ lẻ | −520192 |

Waveform đúng trên ILA (case 0), hai lần ghi liên tiếp cách nhau 8 CLK:

| Mẫu | `AY_wr` | `Q_ACC_E` | `Q_ACC_O` |
|---|---|---|---|
| 100 | `000` | `000082F0` | `00006820` |
| 108 | `002` | `00003750` | `00001380` |

### 4. Thử tần số cao hơn

Chuột phải `ila.xdc` > Disable File để mạch ILA không ảnh hưởng đến timing. Đổi `clk_out1` trong `clk_wiz_0`, tạo lại bitstream, kiểm tra WNS rồi đọc lại kết quả bằng VIO.

| Tần số (MHz) | WNS (ns) | WHS (ns) | Đọc trên board |
|---|---|---|---|
| 100 (có ILA) | 3,998 | 0,020 | Đúng |
| 200 | 0,677 | 0,032 | Đúng |
| 250 | 0,503 | 0,031 | Đúng |
| 275 | 0,202 | 0,018 | Đúng |
| **300** | **0,030** | **0,026** | **Đúng** |
| 325 | −0,338 | 0,032 | Đúng, nhưng không đạt timing |

Trên board mới đọc một số địa chỉ của case 0 và case 1. Việc so đủ 4096 kết quả của cả bốn case được thực hiện bằng mô phỏng.

### 5. Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| `U_CLK` hoặc `U_VIO` hiện dấu `?` | Chưa tạo IP hoặc đặt sai tên |
| Báo cáo timing vẫn là tần số cũ | Đóng Implemented Design, Reset Runs rồi chạy lại |
| Không thấy `hw_ila_1` | `ila.xdc` đang bị tắt hoặc thiếu file `.ltx` |
| `LoadDone` = 0 | `Reset` vẫn bằng 1 |
| ILA không trigger | `Start` được bật trước khi bấm Run Trigger, làm lại từ bước 4 |
| `Data_out` không đổi | Kiểm tra `Done`, `ROEn` và `Start` đều bằng 1 |

## Tác giả

- Nguyễn Đình Hiếu – 23020808
- Phạm Tiến Đạt – 23020799

Giảng viên hướng dẫn: TS. Nguyễn Kiêm Hùng. Trường Đại học Công nghệ, Đại học Quốc gia Hà Nội.
