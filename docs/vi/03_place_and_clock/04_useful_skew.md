<!-- en: 8cae7b1 -->
# Bài 13: Skew có ích

Học xong bài này, bạn tính được skew làm setup và hold thay đổi ra sao, và biết khi nào công cụ cố tình tạo ra skew.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Ở bài trước, skew là thứ không ai muốn. Đó chưa phải là toàn bộ sự thật.

## 1. Một đường từ FF1 đến FF2

Giả sử clock đến FF2 muộn hơn đến FF1. Khi đó dữ liệu có thêm thời gian để đến nơi. Với phép kiểm tra setup, đây là một món quà:

    setup slack = period + skew - setup time - uncertainty - delay of the path

Nhưng phép kiểm tra hold thì nói về cùng một cạnh clock ở cả hai flip-flop. Nếu FF2 nhận cạnh muộn hơn, dữ liệu mới từ FF1 có thể đã đến và đè lên dữ liệu cũ:

    hold slack = delay of the path - skew - hold time - uncertainty

(Skew là thời điểm clock đến FF2 trừ đi thời điểm đến FF1.) Vậy cùng một skew mà giúp phép kiểm tra này lại hại phép kiểm tra kia.

> **Đoán trước:** hãy xem một chuỗi FF1, FF2, FF3. Clock của FF2 đến muộn hơn. Đường từ FF2 đến FF3 sẽ ra sao?

<details>
<summary>Trả lời</summary>

Nó xuất phát muộn hơn, nhưng đích vẫn ở chỗ cũ. Vậy đường này mất đúng khoảng thời gian mà đường đầu tiên được thêm. Skew không tạo ra thời gian. Nó chuyển thời gian từ một đường sang đường bên cạnh.

</details>

![Skew có ích](../../03_place_and_clock/images/useful_skew.svg)

*Hình 1. Chu kỳ clock là 10 ns. (a) Đường đầu chậm quá 1.2 ns, đường thứ hai còn dư 3.2 ns. (b) Clock của FF2 đến muộn hơn 1.4 ns, và cả hai đường đều ổn.*

Cách này gọi là *useful skew* (skew có ích). Nó dùng được khi trước hoặc sau một đường chậm có một đường nhanh.

## 2. Kiểm tra trong một báo cáo thật

Lấy đường chậm nhất ở cuối lần chạy `first`:

```bash
pnr.sh path first
```

```
  Other End Arrival Time          0.270
  - Setup                         0.390
  + Phase Shift                  10.000
  + CPPR Adjustment               0.000
  - Uncertainty                   0.250
  = Required Time                 9.630
  - Arrival Time                  9.560
  = Slack Time                    0.070
```

`Other End Arrival Time` là lúc clock đến flip-flop cuối, 0.270 ns. Những dòng đầu của đường cho biết clock ở flip-flop đầu: nó đến lúc 0.353 ns. (`CPPR Adjustment` hiệu chỉnh cho đoạn đường clock mà hai flip-flop dùng chung. Ở đây nó bằng 0, và bài 28 sẽ giải thích.) Vậy skew là 0.270 - 0.353 = -0.083 ns. Nó âm, và nó làm hại đường này. Nếu không có skew, slack sẽ là 0.153 ns.

## 3. Để công cụ làm

Quy trình của ta bình thường dựng cây trước, sửa timing sau (`clock_opt_design -cts`). Với thiết lập `USEFUL_SKEW=yes`, nó làm cả hai cùng lúc (`clock_opt_design`). Khi đó Innovus được quyền quyết định cho từng flip-flop xem clock nên đến lúc nào.

## Bài tập 1: tính thử

**Yêu cầu.** Ba flip-flop nối tiếp, chu kỳ 5 ns, thời gian setup 0.2 ns, thời gian hold 0.05 ns, và uncertainty 0.1 ns cho cả hai phép kiểm tra:

| Đường | Độ trễ dài nhất | Độ trễ ngắn nhất |
|---|---|---|
| FF1 đến FF2 | 5.1 ns | 0.6 ns |
| FF2 đến FF3 | 3.0 ns | 0.4 ns |

1. Tính slack setup của cả hai đường khi không có skew.
2. Tìm mọi giá trị cho clock của FF2 để tất cả các phép kiểm tra đều đạt, cả setup lẫn hold.
3. Bạn sẽ chọn giá trị nào?

**Hoàn thành khi** bạn có một khoảng với giới hạn dưới và giới hạn trên, và biết phép kiểm tra nào đặt ra mỗi giới hạn.

<details>
<summary>Gợi ý</summary>

Gọi phần trễ thêm của clock ở FF2 là s. Viết ra bốn bất đẳng thức: setup và hold cho mỗi đường. Với đường từ FF2 đến FF3, skew là -s.

</details>

<details>
<summary>Lời giải</summary>

1. FF1 đến FF2: 5 - 0.2 - 0.1 - 5.1 = -0.4 ns. FF2 đến FF3: 5 - 0.2 - 0.1 - 3.0 = 1.7 ns.
2. Setup 1: -0.4 + s ≥ 0, vậy s ≥ 0.4. Setup 2: 1.7 - s ≥ 0, vậy s ≤ 1.7. Hold 1: 0.6 - s - 0.05 - 0.1 ≥ 0, vậy s ≤ 0.45. Hold 2: 0.4 + s - 0.15 ≥ 0 luôn đúng. Gộp lại: 0.4 ≤ s ≤ 0.45.
3. Gần như không có gì để chọn, ví dụ lấy 0.42 ns. Giới hạn là phép kiểm tra hold của đường đầu tiên. Trong thực tế, bạn sẽ thêm một buffer vào lối đi ngắn nhất từ FF1 đến FF2, và khi đó sẽ rộng rãi hơn.

</details>

## Bài tập 2: nó có giúp gì cho mạch của ta không?

**Yêu cầu.** Tìm xem useful skew có làm mạch của ta nhanh hơn không. Hãy so hai cặp lần chạy, ở 8 ns và ở 6.5 ns.

**Trước khi chạy, hãy đoán:** các đường chậm trong mạch của ta đi từ các bộ nhân đến tổng, và từ tổng đến kết quả. Trước hoặc sau chúng có đường nào nhanh không?

**Chạy.** (Có thể bạn đã có `fast8` từ bài 11.)

```bash
pnr.sh run fast65 PERIOD=6.5
pnr.sh run useful65 PERIOD=6.5 USEFUL_SKEW=yes
pnr.sh run useful8 PERIOD=8 USEFUL_SKEW=yes
pnr.sh table fast8 useful8 fast65 useful65
for n in fast65 useful65; do grep "setup.late" work/pnr/$n/rpt/skew.rpt | head -1; done
```

**Hoàn thành khi** bạn nói được useful skew đã cho ta cái gì, và tốn cái gì.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
fast8                0.022     0.127    77.209  54212.8600    1883      0
useful8              0.040     0.127    77.204  54063.0100    1878      0
fast65               0.013     0.143    77.831  61203.5550    3021      0
useful65             0.005     0.143    77.820  61054.7150    3011      0
```

Nó chẳng cho ta gì cả. Các chênh lệch còn nhỏ hơn mức nhiễu, và skew ở hai lần chạy bằng nhau, 0.078 ns ở 6.5 ns. Innovus không thấy lý do gì để dời một cạnh clock: sau bước đặt cell, mọi đường đều đã đủ nhanh, và các đường chậm lại nối đuôi nhau. Đường từ các tích đến tổng thì chậm, đường từ tổng đến kết quả cũng chậm. Nếu cả hai hàng xóm đều đang cần thời gian thì chẳng mượn được của ai.

Nhưng đừng bỏ thiết lập này đi. Ở bài 27, bạn sẽ gặp một khối mà nó tạo ra khác biệt đến 0.3 ns.

</details>

## Cần nhớ

- Clock đến muộn hơn ở cuối đường thì giúp setup và hại hold.
- Skew chuyển thời gian giữa những đường cạnh nhau.
- `Other End Arrival Time` trừ đi lúc clock đến điểm đầu chính là skew của một đường.

Tiếp theo: [Bài 14, hold](05_hold.md)
