# Pointwise convolution: src viết theo bản vẽ pipeline final

Kiểm tra bằng Vivado 2025.2, chip `xc7z020clg484-1`. Project gốc và file draw.io của bạn không bị sửa.

## 1. Kết quả

| | Giá trị |
|---|---|
| Tần số | **250 MHz** (chu kỳ 4,000 ns) |
| WNS / WHS | +0,503 ns / +0,066 ns |
| Tài nguyên | 860 LUT, 1328 FF, 9,5 BRAM (4 BRAM là ROM dữ liệu kiểm tra), 0 DSP |
| Mô phỏng hành vi | 4/4 case đúng, 16384 kết quả |
| Mô phỏng timing sau route, góc chậm | 4/4 case đúng, 0 vi phạm |
| Mô phỏng timing sau route, góc nhanh | 4/4 case đúng, 0 vi phạm |

250 MHz là mức tôi chọn để có dư timing. Ở 300 MHz (3,333 ns) mạch vẫn đạt với thiết lập mặc định, nhưng WNS chỉ còn +0,011 ns và tôi chưa mô phỏng timing ở mức đó.

## 2. Cách chạy

Giải nén zip vào thư mục không dấu, không khoảng trắng. Mở Vivado, dán vào Tcl Console và sửa hai đường dẫn đầu:

```tcl
set src C:/pointwise/src
create_project pointwise C:/pointwise/prj -part xc7z020clg484-1
add_files [list $src/rtl $src/blocks]
add_files -fileset constrs_1 $src/constraints
add_files -fileset sim_1 $src/testbench
set_property top pointwise_fpga_top [get_filesets sources_1]
set_property top tb_pointwise_fpga_top [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value -all -objects [get_filesets sim_1]
set_property xsim.compile.tcl.pre $src/testbench/xsim_unique_names.tcl [get_filesets sim_1]
```

Synthesis và implementation để mặc định, không cần chọn strategy.

1. **Mô phỏng hành vi:** Run Simulation > Run Behavioral Simulation. Phải thấy `CORE PASS | 4 cases | 16384 outputs checked`.
2. **Implementation:** Run Implementation, xem WNS và WHS trong bảng Design Runs đều phải dương.
3. **Mô phỏng timing:** Run Simulation > Run Post-Implementation Timing Simulation. Cũng phải thấy dòng `CORE PASS` như trên. Bước này chạy lâu, có thể tới khoảng 50 phút cho cả 4 case. Muốn thử nhanh một case, sửa dòng `CASES` trong testbench thành `constant CASES : case_list_t(0 to 0) := (0 => 1);`.

Dòng `xsim.compile.tcl.pre` là bắt buộc khi mô phỏng timing. Thiếu nó, xsim 2025.2 gán nhầm độ trễ và mạch đúng vẫn có thể ra `X`.

Muốn chạy testbench của bộ nhân hoặc MAC, chuột phải `tb_multiplier_pipeline` hoặc `tb_mac_pipeline` rồi chọn *Set as Top*. Hai testbench này chỉ dùng cho mô phỏng hành vi.

Muốn đổi tần số thì sửa hai chỗ cùng lúc: chu kỳ trong `timing_constraint.xdc` và `CLK_PERIOD` trong `tb_pointwise_fpga_top.vhd`.

## 3. File nào ứng với hình nào

| Hình draw.io | File |
|---|---|
| FSM, FSMD | `rtl/pointwise_controller.vhd` |
| DATAPATH_TOP | `rtl/pointwise_datapath.vhd`, `blocks/address_generator.vhd`, `memory_512x32.vhd`, `weight_memory.vhd`, `output_feature_memory.vhd` |
| COUNTER | `blocks/inc_out_idx.vhd`, `inc_g.vhd` |
| MAC_PIPELINE_CTRL | `blocks/mac_pipeline_ctrl.vhd`, `shift_reg.vhd` |
| MULTIPLIER_PIPELINE | `blocks/multiplier_pipeline.vhd`, `multiplier_4x4_pipeline.vhd` |
| MAC | `blocks/mac_pipeline.vhd`, `adder_signed.vhd`, `mux2_n.vhd`, `reg_n.vhd` |

Tên thanh ghi và tín hiệu trong code lấy đúng tên trong hình (`R_AX`, `R_AY_WR`, `R_ML`, `Q_first`, `ay_eq_4094`...). `R_BRAM_X`, `R_BRAM_W_E`, `R_BRAM_W_O` nằm ngay trong file RAM, có ghi chú tại chỗ, để Vivado dùng thanh ghi có sẵn trong BRAM.

Ba file không có trong hình: `pointwise_fpga_top.vhd` (nạp dữ liệu kiểm tra, cùng các chân như mẫu cũ), `pointwise_top.vhd` (nối bộ điều khiển với datapath) và `sync_n.vhd` (đồng bộ chân vào).

## 4. Khác gì src 2 đã gửi trước đó

- `R_AY`, `R_AY_WR`, `R_AY_EQ` không còn reset.
- `R_M1`, `R_M2`, `R_M3` còn 8 bit, thêm các bit 0 sau thanh ghi (`M1_shift`, `M2_shift`, `M3_shift`).
- `mul4x4_pipeline` đổi tên thành `multiplier_4x4_pipeline`.
- `shift_reg` bỏ chân `En` vì không chỗ nào dùng.
- Đường nạp dữ liệu và `sync_n` ngắn hơn, vì tần số thấp hơn không cần nhiều tầng thanh ghi như trước.
- `CaseSelect = 2` có bộ dữ liệu riêng (xen kẽ -128 và 127). Trước đây nó trùng với case 0.

## 5. Testbench kiểm tra những gì

Mỗi case đọc và so đủ 4096 kết quả.

| Case | Dữ liệu | Tình huống |
|---|---|---|
| 0 | Số thay đổi đều | Reset khi đang nạp; reset khi đang tính; ngắt đọc trước nhóm đầu, ngắt 1 đến 16 nhịp ở đủ 8 nhóm g, ngắt khi chỉ còn nhóm cuối |
| 1 | Toàn giá trị biên, tổng lớn nhất 524288 và nhỏ nhất -520192 | Bật Start trước khi nạp xong và giữ nguyên; Done giữ ở 1 và mạch không chạy lại; đọc địa chỉ giảm dần; reset khi Done = 1 |
| 2 | Xen kẽ -128 và 127 | Xung Start khi chưa nạp xong phải bị bỏ qua; ngắt đọc ngẫu nhiên suốt lần chạy |
| 3 | Mỗi pixel một kênh khác 0, nạp W theo địa chỉ ngược | Start chỉ 1 nhịp, Done lên 1 nhịp rồi tự hạ; chạy lại không cần reset; Start đổi giữa lúc đang chạy |

Case nào cũng kiểm tra thêm: `Data_out` giữ nguyên khi `ROEn = 0`, `Done` về 0 khi `Start = 0`. Case 0 kiểm tra `Done` không lên khi đang ngắt đọc, case 1 và 3 kiểm tra `Done` không lên sớm khi chạy liên tục.

`tb_multiplier_pipeline` thử đủ 65536 cặp số. `tb_mac_pipeline` thử 2000 tổng với nhịp trống ngẫu nhiên chứa dữ liệu rác.

Để chắc testbench bắt được lỗi, tôi gài thử 14 lỗi vào bản sao của mạch (sai dấu bộ nhân, ACC chỉ 20 bit, chốt `AY_wr` sai nhịp, bỏ `ReadAllow`...). Cả 14 lỗi đều bị báo.

## 6. Lưu ý

- Lỗi chính tả trong hình: ở FSM và FSMD, chữ "Chạy liên lục pipeline" nên là "Chạy liên **tục** pipeline". Tên khối, độ rộng, tín hiệu và công thức ghi trong ba file draw.io khớp với code (tôi so theo phần chữ, không so từng đường nối).
- Bản này chưa gán chân (giống mẫu cũ), nên dùng để mô phỏng và implementation, chưa tạo được bitstream. Vivado báo hai lỗi DRC `NSTD-1` và `UCIO-1` khi tạo bitstream là vì lý do này.
- ZedBoard cấp clock 100 MHz ở chân Y9. Khi làm project riêng cho board, bạn có thể nối thẳng clock này (sửa chu kỳ thành 10.000), hoặc dùng Clocking Wizard để tạo 250 MHz.
