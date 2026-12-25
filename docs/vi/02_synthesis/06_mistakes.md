<!-- en: 717ed58 -->
# Những lỗi hay gặp

Học xong bài này, bạn tìm được những lỗi Verilog và constraint thường gặp nhất trong kết quả của Genus.

`design/labs/mistakes.v` là một module nhỏ, biên dịch không báo lỗi nào mà vẫn sai. Hãy đọc nó trước và thử tìm ba lỗi. Rồi nạp nó vào:

```bash
scripts/genus/mistakes.sh
```

```
LATCHES y_reg
Reports are in work/syn_mistakes
```

![Ba lỗi và những mạch do chúng tạo ra](../../02_synthesis/images/mistakes.svg)

*Hình 1. Mạch đằng sau ba lỗi: (a) một latch giữ `y` khi `sel` bằng 3, (b) hai nguồn cùng kéo một net, (c) một đầu vào không ai kéo.*

Mỗi lỗi có một mục bên dưới.

## 1. Một latch mà bạn không hề yêu cầu

```verilog
always @*
  case (sel)
    2'd0: y = a;
    2'd1: y = b;
    2'd2: y = c;
  endcase
```

Không chỗ nào nói `y` là gì khi `sel` bằng 3. Khi đó Verilog giữ giá trị cũ, mà muốn giữ một giá trị thì cần phần tử nhớ, nên Genus dựng một latch. Hãy nhìn nó:

```bash
scripts/genus/mistakes.sh gui
```

```tcl
gui_sv_load [get_db designs mistakes]
```

![Latch y_reg trong sơ đồ mạch](../../02_synthesis/images/latch.png)

Hộp `y_reg` ở trên là latch. Phần logic bên trái mở nó khi `sel` bằng 0, 1 hoặc 2. Khối này đáng lẽ không được nhớ gì cả. Hộp `q_reg` bên dưới là một flip-flop, và cái này thì đúng ý đồ.

Latch mở suốt thời gian enable của nó còn tích cực, nên một xung nhiễu trên `sel` có thể bị lưu lại. Để sửa, hãy thêm một dòng `default`, hoặc gán cho `y` một giá trị trước `case`.

## 2. Hai nguồn cùng kéo một net

```verilog
assign z = a;
assign z = b;
```

Nếu `a` là 1 và `b` là 0, một cổng kéo `z` lên trong khi cổng kia kéo nó xuống. Hãy tìm `ultidriven` trong `check_design.rpt`:

```
The following ports in design 'mistakes' are multidriven
port:mistakes/z
```

Lỗi này hay xảy ra khi hai khối `always` cùng gán một thanh ghi.

## 3. Một sợi dây không ai kéo

```verilog
wire unused;
assign w = unused & a;
```

Báo cáo nêu một chân không có nguồn kéo, `mistakes/g3/in_0`. Đó là đầu vào của cổng AND, vì cái tên `unused` đã biến mất. Trong mô phỏng, `w` sẽ là `x`. Genus thì phải chọn một giá trị nào đó, nên con chip có thể hoạt động khác với mô phỏng. Nguyên nhân thường là gõ sai tên một net. Hãy đặt `` `default_nettype none `` ở đầu các file của bạn, khi đó chính Verilog sẽ báo lỗi gõ sai.

## 4. Không có constraint

File `check_timing.rpt` bắt đầu bằng dòng này:

```
Sequential clock pins without clock waveform
```

Ta chưa hề định nghĩa clock cho module này, nên Genus không kiểm tra timing chút nào. Nếu giờ bạn chạy `report_timing`, bạn sẽ không thấy lỗi nào. Một báo cáo timing sạch chỉ có giá trị sau khi `check_timing_intent` đã sạch.

## Danh sách kiểm tra cho mọi thiết kế

Hãy đi qua danh sách này sau mỗi lần tổng hợp:

1. `check_design -unresolved`: không thiếu gì
2. `check_design -all`: không có chân nào có nhiều nguồn kéo hoặc không có nguồn kéo
3. Không có latch: `get_db insts -if {.is_latch}` không trả về gì
4. `check_timing_intent`: flip-flop nào cũng có clock, và bạn giải thích được mọi mục còn lại
5. Số flip-flop đúng bằng số bạn đã đếm
6. Slack dương, và còn dư một ít cho dây
7. `report_design_rules`: không có lỗi

## Bài tập

1. Sửa một bản sao của `mistakes.v` cho đến khi latch, cổng có nhiều nguồn kéo và chân không có nguồn kéo đều biến mất. Script nhận file của bạn làm tham số:

   ```bash
   cp design/labs/mistakes.v work/fixed.v
   gedit work/fixed.v
   scripts/genus/mistakes.sh work/fixed.v
   ```

   Bạn đã xong khi sau `LATCHES` không còn tên nào, và `work/syn_mistakes/check_design.rpt` không còn cổng nào có nhiều nguồn kéo hay chân nào không có nguồn kéo.
2. Viết những constraint mà module này cần vào `work/fixed.sdc`, và làm cho `check_timing_intent` sạch. Đưa cả hai file cho script, `scripts/genus/mistakes.sh work/fixed.v work/fixed.sdc`, rồi đọc phần tóm tắt ở cuối `work/syn_mistakes/check_timing.rpt`. Dòng nào cũng phải ghi 0.
3. Đi qua danh sách kiểm tra với `uart_sram`. `check_timing_intent` còn lại mục nào, và vì sao chấp nhận được?

<details>
<summary>Lời giải</summary>

1. Thêm `default: y = 1'b0;`, bỏ một trong hai dòng `assign z`, và nối `unused` với một tín hiệu thật hoặc bỏ nó đi.
2. Bạn cần `create_clock` trên `clk`, một input delay và một driving cell cho các đầu vào, một output delay và một tải cho các đầu ra. Hãy lấy `uart_sram.sdc` làm mẫu:

   ```tcl
   create_clock -name clk -period 20.0 [get_ports clk]
   set inputs [remove_from_collection [all_inputs] [get_ports clk]]
   set_input_delay  4.0 -clock clk $inputs
   set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X $inputs
   set_output_delay 4.0 -clock clk [all_outputs]
   set_load 0.05 [all_outputs]
   ```
3. `u_ram/clk1`. Nó thuộc về cổng thứ hai của RAM, mà cổng này đã bị tắt.

</details>

Tiếp theo: [đọc thiết kế vào để place and route](../03_place_and_route/01_import.md)
