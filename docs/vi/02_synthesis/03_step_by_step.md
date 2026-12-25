<!-- en: 717ed58 -->
# Chạy tổng hợp từng bước một

Trong bài này, bạn tự gõ các lệnh và xem mạch sau mỗi giai đoạn. Cuối cùng bạn biết Genus làm gì ở từng giai đoạn.

Cũng có một script, `scripts/genus/run.sh`, làm hết mọi việc trong nửa phút. Hãy dùng nó về sau, khi bạn đã biết bên trong có gì.

## Mở Genus

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
[ -f "$RAM_LIB" ] || scripts/setup/make_ram_lib.sh
mkdir -p work/syn_manual && cd work/syn_manual
genus -gui
```

Một cửa sổ mở ra, và terminal hiện dấu nhắc `genus:root: 1>`. Hãy gõ các lệnh bên dưới vào dấu nhắc và theo dõi cửa sổ.

## 1. Nạp thư viện

```tcl
set SC $env(SC)
set ROOT $env(TUT_ROOT)
set_db init_lib_search_path $SC/lib
set_db library [list sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
set_db lef_library [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$env(RAM_NAME).lef]
```

Genus in rất nhiều cảnh báo ở đây, ví dụ `Library cell has no output pins defined`. Đó là filler và những cell tương tự, vốn không có đầu ra thật.

## 2. Đọc thiết kế

```tcl
set_db init_hdl_search_path $ROOT/design/rtl
read_hdl {uart_tx.v uart_rx.v mem_ctrl.v uart_sram.v}
elaborate uart_sram
check_design -unresolved
```

`read_hdl` kiểm tra cú pháp. `elaborate` dựng mạch: nó điền các tham số, nối các module với nhau và biến mỗi khối `always` thành flip-flop và logic. `check_design` phải báo `No unresolved references`. Nếu nó nêu tên RAM thì đang thiếu file `.lib` của RAM.

Hãy xem module trên cùng trong cửa sổ sơ đồ mạch:

```tcl
gui_sv_load [get_db designs uart_sram]
```

![Module trên cùng: RAM và ba module của ta](../../02_synthesis/images/genus_schematic.png)

Hộp lớn màu cam là RAM, ba hộp màu xanh lá là các module của ta. Chúng phải được nối với nhau đúng như `uart_sram.v` mô tả. Các tam giác bên trái là những đầu vào của RAM được nối với hằng số.

Giờ mở bộ nhận:

```tcl
gui_sv_load [get_db hinsts u_rx]
```

![Bộ nhận sau elaborate](../../02_synthesis/images/rx_elaborated.png)

Bạn vẫn nhận ra code Verilog. Các hộp màu cam là flip-flop, các hình màu xanh lá là những phép toán như so sánh và multiplexer. Chưa có cái nào là cell thật, nên chúng chưa có diện tích và độ trễ. Bấm vào một flip-flop để xem tên, rồi tìm `s1` và `s2`, hai cái bắt lấy `rxd`.

Hãy đếm xem bạn có gì:

```tcl
puts "[llength [get_db insts]] instances, [llength [get_db insts -if {.is_flop}]] flip-flops"
```

Nó phải in ra 568 instance và 140 flip-flop. Số flip-flop chỉ phụ thuộc vào code Verilog của bạn, nên bạn kiểm tra được bằng tay (bài tập 1).

## 3. Đọc constraint

```tcl
read_sdc $ROOT/design/constraints/uart_sram.sdc
check_timing_intent
```

Lúc nào cũng hãy chạy phép kiểm tra này. Nó tìm những flip-flop không có clock và những chân không có delay. Với ta, nó báo một mục, `u_ram/clk1`, clock của cổng RAM mà ta không dùng.

## 4. Tổng hợp tổng quát

```tcl
set_db use_scan_seqs_for_non_dft false
syn_generic
```

Dòng đầu giữ cho scan flip-flop không lọt vào thiết kế. Chúng dành cho việc kiểm tra khi sản xuất, thứ mà ta không có ở đây, nhưng Genus lại hay mượn multiplexer có sẵn bên trong chúng.

`syn_generic` đơn giản hóa phần logic mà chưa nhìn đến thư viện. Nó dùng chung những phần giống nhau và bỏ đi những gì không có tác dụng. Số lượng giảm còn 526 instance, flip-flop vẫn là 140.

## 5. Mapping

```tcl
syn_map
```

Giờ Genus chọn các cell thật. Với mỗi phần logic, nó thử nhiều cell và so độ trễ cùng diện tích của chúng, dựa vào các bảng trong file `.lib`. Bây giờ có 450 instance, và chúng đã có diện tích:

```tcl
report_gates
```

Nạp lại bộ nhận rồi so với bức ảnh đầu tiên:

```tcl
gui_sv_load [get_db hinsts u_rx]
```

![Bộ nhận sau mapping](../../02_synthesis/images/rx_mapped.png)

Chức năng vẫn như cũ, nhưng bạn không còn thấy code Verilog trong đó nữa. Hãy phóng to rồi bấm vào vài cổng. Giờ cái nào cũng có tên lấy từ thư viện.

## 6. Tối ưu

```tcl
syn_opt
```

Bước này sửa những gì còn lại: những đường quá chậm, những đầu ra có tải quá lớn, và những cell lớn hơn mức cần thiết. Clock của ta chậm, nên chẳng còn mấy việc, và số lượng chỉ đi từ 450 xuống 448.

| Sau lệnh | Instance | Flip-flop | Đã dùng cell thật |
|---|---|---|---|
| `elaborate` | 568 | 140 | chưa |
| `syn_generic` | 526 | 140 | chưa |
| `syn_map` | 450 | 140 | rồi |
| `syn_opt` | 448 | 140 | rồi |

![Mạch sau mỗi giai đoạn](../../02_synthesis/images/stages.svg)

*Hình 1. Mạch sau mỗi lệnh của Genus, kèm số instance.*

## 7. Lưu kết quả

```tcl
report_timing > timing.rpt
write_hdl > uart_sram.v
write_sdc > uart_sram.sdc
```

Hãy ở lại trong Genus cho bài sau. Khi nào xong, gõ `exit`, vì Genus còn mở thì còn giữ một licence.

## Bài tập

1. Đếm bằng tay số flip-flop của `uart_rx.v`: cộng số bit của mọi `reg` được gán trong một khối có clock. Rồi kiểm tra bằng `llength [get_db insts *u_rx/* -if {.is_flop}]`.
2. Gõ `get_db [get_db insts *u_rx/s1_reg*] .base_cell.base_name`. Genus đã chọn cell nào cho `s1`? Vì sao nó khác với cell của thanh ghi dữ liệu `rx_data`? (Hãy xem giá trị khi reset.)
3. Đổi `CLKS_PER_BIT` thành 868 trong một bản sao của thiết kế rồi đếm lại flip-flop. Con số có thay đổi không, và nếu là 2000 thì chuyện gì xảy ra?

<details>
<summary>Lời giải</summary>

1. `state` 2, `cnt` 10, `idx` 3, `sh` 8, `s1` và `s2` 2, `rx_data` 8, `rx_valid` và `rx_err` 2. Cộng lại là 35.
2. Reset đặt `s1` lên 1, còn `rx_data` thì bị xóa về 0. SKY130 có flip-flop khác nhau cho hai việc này: tên có `dfs` là loại có đầu vào set, tên có `dfr` là loại có đầu vào reset.
3. Không. `cnt` được khai báo 10 bit, đếm được đến 1023. Với 2000, bộ đếm sẽ không bao giờ đến được giá trị cuối và bộ nhận sẽ treo. Genus không cảnh báo bạn về chuyện đó được. Mô phỏng thì tìm ra.

</details>

Tiếp theo: [đọc báo cáo timing](04_read_timing.md)
