<!-- en: 717ed58 -->
# Viết constraint

Học xong bài này, bạn tính được một đường có bao nhiêu thời gian, và biết mỗi dòng trong file constraint thay đổi điều gì.

Genus không biết rằng ta muốn 50 MHz, cũng không biết cái gì nối vào các chân. Ta nói cho nó biết trong `design/constraints/uart_sram.sdc`. Sau này Innovus và PrimeTime đọc cũng những constraint đó, nên một sai lầm ở đây sẽ theo bạn đến tận cuối.

## Setup và hold

Ở cạnh lên của clock, flip-flop chép `D` sang `Q`. Muốn vậy, `D` phải ổn định trong một khoảng ngắn trước cạnh clock (setup) và sau nó (hold).

![Hai flip-flop với các cổng ở giữa, và những cạnh clock được tính](../../02_synthesis/images/setup_hold.svg)

*Hình 1. Một đường giữa hai flip-flop và timing của nó. Dữ liệu ở `D` của flip-flop thứ hai không được thay đổi trong các khoảng setup và hold (gạch chéo). Uncertainty không được vẽ ra.*

Flip-flop đầu gửi dữ liệu mới đi ở cạnh launch. Dữ liệu phải đi qua các cổng và đến nơi trước cạnh capture, trừ đi thời gian setup. Phần còn dư là slack:

```
slack = period - uncertainty - setup time - path delay
```

Slack âm nghĩa là dữ liệu đến quá muộn. Bạn sửa được bằng clock chậm hơn hoặc đường ngắn hơn.

Hold thì nói về cùng một cạnh clock ở cả hai flip-flop: dữ liệu mới không được đến nhanh đến mức đè lên giá trị cũ. Chu kỳ không có trong phép tính này, nên clock chậm lại cũng chẳng giúp gì. Hold phụ thuộc vào cây clock thật, nên ta để phần này cho Innovus.

## Clock

```tcl
create_clock -name clk -period 20.0 [get_ports clk]          ;# 50 MHz
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]
```

Lúc này chưa có cây clock, nên trong bước này clock đến mọi flip-flop cùng một lúc. Clock thật thì không như vậy. Uncertainty bớt đi 0.25 ns ở mỗi chu kỳ để chừa chỗ cho điều đó. Transition cho biết cạnh clock kéo dài bao lâu, vì độ trễ của flip-flop phụ thuộc vào nó.

## Đầu vào và đầu ra

```tcl
set_input_delay  4.0 -clock clk [get_ports {rst_n rxd}]
set_output_delay 4.0 -clock clk [get_ports txd]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n rxd}]
set_load 0.05 [get_ports txd]
```

Một đường bắt đầu hoặc kết thúc ở một chân thì chỉ có một phần nằm trong chip của ta. `set_input_delay 4.0` nói rằng tín hiệu đến sau cạnh clock 4 ns, vì có gì đó ở bên ngoài cần khoảng thời gian này. `set_output_delay 4.0` nói rằng cái gì đứng sau `txd` cũng cần 4 ns. Vậy với đường đến `txd`, phía ta có 20 - 4 - 0.25 = 15.75 ns.

![Input delay và output delay thuộc về những con chip khác](../../02_synthesis/images/io_delay.svg)

*Hình 2. Input delay và output delay. Các phần gạch chéo nằm ngoài chip và đã được dùng hết trước khi logic của ta có phần của nó. (Với `rxd`, mục sau sẽ tắt phép kiểm tra này.)*

Hai dòng còn lại mô tả mặt điện: một `buf_2` kéo các đầu vào của ta, còn `txd` kéo tải 0.05 pF. Chúng tôi chọn những con số này cho khóa học. Trong dự án thật, chúng đến từ bo mạch hoặc từ khối nằm cạnh khối của bạn.

## Đầu vào không đồng bộ

```tcl
set_false_path -from [get_ports rxd]
```

`rxd` đến từ một PC có clock riêng, nên nó có thể thay đổi bất cứ lúc nào, kể cả đúng lúc flip-flop của ta lấy mẫu nó. Không constraint nào ngăn được điều này. `uart_rx.v` xử lý bằng hai flip-flop nối tiếp (`s1` và `s2`), nhờ đó cái đầu có trọn một chu kỳ để ổn định.

![Hai flip-flop nối tiếp bắt lấy rxd](../../02_synthesis/images/synchronizer.svg)

*Hình 3. Hai flip-flop nối tiếp. Nếu `rxd` thay đổi đúng ở cạnh clock, `s1` có thể cần một lúc mới ổn định. Một chu kỳ sau, `s2` lấy mẫu nó.*

Kiểm tra setup trên đường này chẳng có ý nghĩa gì, nên ta tắt nó đi. Hãy cẩn thận với `set_false_path`: các công cụ thôi nhìn vào đường đó, và không có gì cảnh báo nếu bạn loại nhầm.

## Giới hạn ở đầu vào của RAM

File `.lib` của RAM cho phép cạnh đầu vào tối đa 0.04 ns. Với file gốc, Genus chỉ đạt 0.044 ns ở tám chân địa chỉ và báo lỗi, mà dây dài hơn thì còn tệ hơn nữa.

`scripts/setup/make_ram_lib.sh` ghi một bản sao vào `work/lib`, với giới hạn được nâng lên 0.5 ns. Bảng độ trễ của RAM dừng ở 0.04 ns, nên với cạnh chậm hơn ta giả định độ trễ vẫn như cũ. Trong bảng, độ trễ không thay đổi theo cạnh đầu vào, nhưng chưa ai đo xa hơn điểm đó.

## Bài tập

1. Một đường có độ trễ 6.0 ns và kết thúc ở một flip-flop có thời gian setup 0.3 ns. Với constraint của ta thì slack là bao nhiêu? Chu kỳ ngắn nhất chạy được là bao nhiêu?
2. Output delay là 4 ns. Bạn sẽ sửa gì nếu con chip đứng sau cần 9 ns, và phía ta còn lại bao nhiêu?
3. Chuyện gì xảy ra nếu bạn quên `create_clock`?

<details>
<summary>Lời giải</summary>

1. 20 - 0.25 - 0.3 - 6.0 = 13.45 ns. Chu kỳ ngắn nhất là 6.0 + 0.3 + 0.25 = 6.55 ns, khoảng 153 MHz.
2. `set_output_delay 9.0`. Còn lại 20 - 9 - 0.25 = 10.75 ns.
3. Không có clock thì không có gì để so với các đường. Genus chẳng báo lỗi nào cả, rất dễ tưởng nhầm là thành công. `check_timing_intent` tìm ra chuyện này, bạn sẽ thấy ở [bài 6](06_mistakes.md).

</details>

Tiếp theo: [chạy tổng hợp từng bước một](03_step_by_step.md)
