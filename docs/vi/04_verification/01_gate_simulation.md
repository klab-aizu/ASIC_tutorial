<!-- en: 717ed58 -->
# Mô phỏng netlist đã hoàn chỉnh

Học xong bài này, bạn nhìn thấy độ trễ thật của các cổng trên dạng sóng, và biết một lỗi setup trông thế nào trong mô phỏng.

Mô phỏng RTL kiểm tra code Verilog bạn viết. Lần này ta kiểm tra các cổng do Innovus tạo ra, với độ trễ của dây thật. Testbench vẫn là cái cũ.

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/sim/run_gate.sh
```

```
# RESULT: PASS (173 reply bytes checked)
```

## Có gì khác

| | Mô phỏng RTL | Mô phỏng ở mức cổng |
|---|---|---|
| thiết kế | `design/rtl/*.v` | `work/pnr/out/uart_sram.v` |
| cell | không có | model Verilog của các cell chuẩn |
| độ trễ | không có | `uart_sram.sdf`, có cho từng cell và từng dây |
| setup và hold | không kiểm tra | kiểm tra ở mọi flip-flop |

Hãy xem một mục trong file SDF:

```bash
grep -m1 -A12 "dfrtp_1" work/pnr/out/uart_sram.sdf
```

Các dòng `IOPATH` cho độ trễ từ một chân đến một chân khác của cell. Đầu ra đi lên và đi xuống có giá trị riêng.

![Các độ trễ giữa chân clock và đầu ra của s1](../../04_verification/images/gate_delays.svg)

*Hình 1. Đường đi từ chân clock đến đầu ra của `s1`, và các độ trễ trên đó.*

## Nhìn các độ trễ

```bash
scripts/sim/run_gate.sh gui
```

Script thêm sẵn những tín hiệu đáng xem và chạy 1160 µs. Hãy phóng to đoạn đầu của byte đầu tiên bằng cách gõ vào Transcript:

```
wave zoom range 202ns 236ns
```

![Clock và hai flip-flop bắt lấy rxd](../../04_verification/images/clk_to_q.png)

`s1` và `s2` là hai flip-flop bắt lấy `rxd`. Hãy theo dõi cạnh clock lúc 210 ns:

| Sự kiện | Thời điểm (ns) | Độ trễ (ns) |
|---|---|---|
| `clk` lên ở chân chip | 210.000 | |
| `s1_CLK` lên | 210.275 | 0.275, cây clock |
| `s1_Q` xuống | 211.122 | 0.847, flip-flop |

Trong mô phỏng RTL, tất cả những điều này xảy ra lúc 210 ns. 0.275 ns nằm trong khoảng bạn đã đọc ở [báo cáo skew](../03_place_and_route/05_clock_tree.md), 0.254 đến 0.292 ns.

Giờ hãy xem lần đọc đầu tiên từ RAM:

```
wave zoom range 777145ns 777195ns
```

![Một lần đọc từ RAM](../../04_verification/images/ram_read.png)

RAM nhận địa chỉ ở một cạnh lên và bắt đầu đọc ở cạnh xuống ngay sau đó, lúc 777180.281 ns. Dữ liệu đến sau đó 3 ns. Các flip-flop trong bộ điều khiển phải lưu nó ở cạnh lên kế tiếp, trước khi model của RAM lấy nó đi.

## Cho clock chạy quá nhanh

Testbench nhận một chu kỳ clock khác. Độ dài bit của UART thay đổi theo, nên chỉ còn tốc độ của phần logic là đáng kể.

```bash
scripts/sim/run_gate.sh +tck=10
scripts/sim/run_gate.sh +tck=9
```

Với 10 ns thì đạt. Với 9 ns thì thất bại, và lần chạy đó mất vài phút vì testbench chờ rất lâu những câu trả lời không bao giờ đến. Khi đã xem đủ, hãy nhấn Ctrl+C rồi xem lỗi đầu tiên:

```bash
grep -m1 -A1 "setup" work/sim_gate/sim.log
```

```
** Error: $setup( negedge D &&& cond0:349735554 ps, posedge CLK &&& cond0:349735766 ps, 276 ps );
   Time: 349735766 ps  Iteration: 2  Process: /tb_uart_sram/dut/u_ctrl/\out_reg[4] ...
```

Đọc từ trái sang phải. `D` thay đổi lúc 349735.554 ns. Clock đến lúc 349735.766 ns, chỉ 212 ps sau đó. Flip-flop cần 276 ps.

![Khoảng setup của flip-flop, và lúc D thay đổi](../../04_verification/images/setup_window.svg)

*Hình 2. Lỗi setup. `D` thay đổi trước cạnh clock 212 ps, nằm trong thời gian setup 276 ps (gạch chéo). Model đặt `Q` thành X.*

![D thay đổi quá muộn, và Q trở nên không xác định](../../04_verification/images/setup_violation.png)

Trên dạng sóng, `D` ổn định ngay trước con trỏ màu vàng, và sau cạnh clock thì `Q` chuyển sang đỏ. Model đành chịu và đưa ra X, vì ở đây một flip-flop thật có thể lưu bất cứ giá trị nào trong hai giá trị. Ngay sau đó testbench báo:

```
ERROR: wrong reply
   got Xf, expected ef
```

Bạn có thể lần theo X từ flip-flop bị lỗi đến byte sai. Phần lớn lỗi trong mô phỏng ở mức cổng cũng được đọc như vậy: tìm lỗi đầu tiên, và bỏ qua mọi thứ sau nó.

## Những thông báo có thể bỏ qua

`sim.log` có 182 cảnh báo như thế này:

```
Failed to find matching specify timing constraint for SETUPHOLD.
```

Tất cả đều nói về RAM. File SDF có độ trễ cho nó, nhưng model Verilog của nó không có chỗ để đặt vào, nên RAM vẫn giữ độ trễ cố định 3 ns. Nếu một cảnh báo nêu dòng thuộc về cell khác thì hãy xem kỹ.

## Điều nó không cho bạn biết

Mô phỏng chỉ phủ những đường mà testbench của bạn dùng đến, và chỉ một corner. Báo cáo timing thì phủ mọi đường. Mô phỏng ở mức cổng giỏi tìm ra những sai lầm trong constraint, ví dụ một false path mà thật ra có dùng đến, và những flip-flop không có reset.

## Bài tập

1. Báo cáo timing nói đường này có slack 7.800 ns với chu kỳ 20 ns. Đường này chỉ có nửa chu kỳ, từ cạnh xuống đến cạnh lên kế tiếp. Vậy chu kỳ clock giảm được đến đâu mà đường này vẫn chạy đúng?
2. Mô phỏng đã thất bại ngay ở 9 ns. Vì sao sớm hơn nhiều vậy? Hãy so độ trễ của RAM trong [báo cáo timing](../02_synthesis/04_read_timing.md) với độ trễ trên dạng sóng.
3. Thử tìm giới hạn chính xác trong mô phỏng. Nó có nằm ở chỗ bạn nghĩ không?

<details>
<summary>Lời giải</summary>

1. Nửa chu kỳ có thể giảm từ 10 ns xuống 10 - 7.8 = 2.2 ns, nên với đường này, chu kỳ có thể xuống đến 4.4 ns. Các đường khác chịu thua sớm hơn, ở khoảng 6.5 ns. [Chương timing](../05_timing_power/04_fix_a_violation.md) sẽ tìm ra chúng.
2. Thư viện timing cho RAM khoảng 0.37 ns, còn model Verilog của nó có 3 ns cố định. Chênh nhau 2.63 ns. Model này đơn giản và không biết tốc độ thật.
3. Trong 2.2 ns có 0.25 ns là clock uncertainty, thứ mà mô phỏng không có. Vậy nửa chu kỳ cần 2.2 - 0.25 + 2.63 = 4.58 ns, và giới hạn phải ở khoảng 9.16 ns. Chúng tôi thấy có lỗi ở 9.1 ns và không có lỗi ở 9.2 ns.

</details>

Tiếp theo: [nhìn vào trong file GDS](02_inside_the_gds.md)
