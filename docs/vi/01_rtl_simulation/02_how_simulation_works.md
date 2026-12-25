<!-- en: 717ed58 -->
# Chương trình mô phỏng hoạt động thế nào

Học xong bài này, bạn biết ModelSim làm gì giữa hai cạnh clock, và vì sao `=` và `<=` cho kết quả khác nhau.

## Biên dịch, nạp, chạy

ModelSim làm việc theo ba bước:

| Lệnh | Làm gì |
|---|---|
| `vlib work` | tạo một thư mục, gọi là library, để chứa các module đã biên dịch |
| `vlog file.v` | kiểm tra cú pháp và biên dịch các module vào library |
| `vsim tb` | nối các module với nhau, bắt đầu từ `tb`, rồi nạp chúng để mô phỏng |

![Biên dịch, nạp, chạy](../../01_rtl_simulation/images/sim_steps.svg)

*Hình 1. Ba bước của ModelSim, và những lỗi mà mỗi bước tìm ra.*

Lỗi gõ nhầm lộ ra ở `vlog`. Thiếu module hoặc sai tên cổng thì lộ ra ở `vsim`, vì đến lúc đó các module mới được nối với nhau. Ví dụ, nếu model của RAM chưa được biên dịch, `vlog` vẫn vui vẻ, còn `vsim` dừng lại với thông báo `Module 'sky130_sram_1kbyte_1rw1r_32x256_8' is not defined`.

Nạp thiết kế xong, `run 100 us` cho thời gian chạy tới.

## Sự kiện

Chương trình mô phỏng không tính mọi tín hiệu ở mọi thời điểm. Nó giữ một danh sách các sự kiện, kiểu như "`clk` thay đổi lúc 20 ns". Khi một tín hiệu thay đổi, nó chạy những khối phụ thuộc vào tín hiệu đó. Các khối này có thể làm những tín hiệu khác thay đổi, rồi những tín hiệu đó lại kéo theo các khối khác, tất cả ở cùng một thời điểm. Khi không còn gì để làm, nó nhảy đến sự kiện tiếp theo.

![Chương trình mô phỏng đi từ sự kiện này sang sự kiện khác](../../01_rtl_simulation/images/events.svg)

*Hình 2. Vòng lặp bên trong một chương trình mô phỏng. Vòng trong không tốn chút thời gian mô phỏng nào.*

Từ đây nảy ra một câu hỏi. Ở một cạnh clock, mọi flip-flop thay đổi cùng lúc, nhưng chương trình mô phỏng phải chạy chúng lần lượt. Vậy thứ tự có quan trọng không?

## Thí nghiệm với hai thanh ghi dịch

`design/labs/race.v` có hai thanh ghi dịch, mỗi cái ba tầng. Chúng giống hệt nhau, chỉ khác phép gán:

```verilog
always @(posedge clk) begin a1 = d;  a2 = a1;  a3 = a2;  end    // blocking
always @(posedge clk) begin b1 <= d; b2 <= b1; b3 <= b2; end    // nonblocking
```

`d` lên 1 lúc 12 ns, còn clock lên lúc 15, 25 và 35 ns. Hãy ghi ra bạn đoán `a3` và `b3` sẽ thế nào, rồi chạy:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
mkdir -p work/sim_race && cd work/sim_race
vlib work
vlog $TUT_ROOT/design/labs/race.v
vsim -c race -do "run -all; quit -f"
```

```
time  d | a1 a2 a3 | b1 b2 b3
   0  0 |  0  0  0 |  0  0  0
  12  1 |  0  0  0 |  0  0  0
  15  1 |  1  1  1 |  1  0  0
  25  1 |  1  1  1 |  1  1  0
  35  1 |  1  1  1 |  1  1  1
```

Bản `a` đưa `d` đi qua cả ba tầng chỉ trong một cạnh clock. Như vậy không phải là thanh ghi dịch.

`=` có tác dụng ngay lập tức, nên `a2 = a1` đã thấy `a1` mới. `<=` làm việc theo hai phần: đọc hết các vế phải trước, rồi mới cập nhật mọi vế trái. Flip-flop thật cũng hoạt động như vậy, vì cái nào cũng lấy giá trị từ trước cạnh clock.

![Phép gán blocking và nonblocking ở cùng một cạnh clock](../../01_rtl_simulation/images/race.svg)

*Hình 3. Các thanh ghi ngay sau cạnh clock đầu tiên, với `d` = 1. (a) Phép gán blocking: số 1 đi qua cả ba tầng một lúc. (b) Phép gán nonblocking: mỗi cạnh nó chỉ đi một tầng.*

Từ đó có hai quy tắc:

- Trong khối có clock, dùng `<=`.
- Trong khối tổ hợp (`always @*`), dùng `=`.

## X và Z

Một tín hiệu có bốn giá trị. `0` và `1` thì đã rõ. `z` nghĩa là không có ai kéo sợi dây. `x` nghĩa là chương trình mô phỏng không thể biết giá trị: một thanh ghi trước khi reset, một từ RAM chưa ai ghi, hay một dây có hai nguồn kéo cãi nhau.

`x` lan ra, vì `x + 1` cũng là `x`. Đừng tìm cách làm cho nó biến mất. Hãy tìm tín hiệu đầu tiên trở thành `x`, vì nguyên nhân nằm ở đó.

Trong testbench, hãy so sánh bằng `===`. Với `==`, so bất cứ thứ gì với `x` cũng ra `x`, mà `x` được tính là sai, nên `if (txd == 1'b0)` bỏ qua đúng cái lỗi bạn đang tìm. `===` coi `x` là một giá trị riêng.

## Mô phỏng này bỏ qua những gì

Mô phỏng RTL không có độ trễ của cổng. Flip-flop nào cũng chuyển đúng ở cạnh clock, và phần logic không tốn thời gian. Nó cho biết chức năng có đúng không, chứ không nói gì về việc mạch có đủ nhanh không. Phần timing nằm ở [chương tổng hợp](../02_synthesis/04_read_timing.md).

## Bài tập

1. Trong khối `a`, đảo thứ tự lại: `a3 = a2; a2 = a1; a1 = d;`. Giờ nó có chạy đúng không? Đó có phải là cách làm tốt không?
2. Đặt ba phép gán blocking vào ba khối `always` riêng. Bạn nói được gì về kết quả?
3. Ở đầu file có `timescale 1ns/1ps`. Hai con số đó nghĩa là gì?

<details>
<summary>Lời giải</summary>

1. Chạy đúng, vì tầng nào cũng được đọc trước khi bị ghi đè. Nhưng nó mong manh, vì giờ chức năng phụ thuộc vào thứ tự các dòng.
2. Không nói chắc được gì. Verilog không quy định khối nào chạy trước, nên một chương trình mô phỏng khác có thể cho kết quả khác. Hiện tượng này gọi là race.
3. `#1` nghĩa là 1 ns, và thời gian được làm tròn đến 1 ps.

</details>

Tiếp theo: [lần chạy đầu tiên trong ModelSim](03_first_run.md)
