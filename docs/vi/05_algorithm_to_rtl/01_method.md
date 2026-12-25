<!-- en: 998f108 -->
# Bài 20: từ thuật toán đến RTL

Học xong bài này, bạn có một phương pháp để biến công thức hoặc chương trình thành mạch, và biết ở mỗi bước phải quyết định những gì.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/20_method/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Cho đến giờ, người khác luôn chọn sẵn thuật toán cho bạn, và nó đã ở dạng hợp với phần cứng. Khi đi làm, thứ bạn nhận được sẽ khác: một bài báo, một công thức, hoặc một đoạn Python do đồng nghiệp viết. Đoạn code đó chạy trên máy tính với số thực và hàng gigabyte bộ nhớ. Còn bạn phải biến nó thành một con chip.

Phần này của khóa học nói về con đường nối hai đầu đó. Ta đi qua bảy bước.

![Bảy bước từ mô hình đến so sánh](../../05_algorithm_to_rtl/images/method.svg)

*Hình 1. Phương pháp. Không ai đi một lần là xong. Đến sau bước 7 bạn biết nhiều hơn lúc đầu, và bạn quay lại.*

Ta dùng một ví dụ xuyên suốt cả bảy bước: một chip micro muốn biết có ai đang nói không. Khi im lặng, các mẫu hầu như không đổi. Khi có tiếng nói, chúng thay đổi nhiều. Con số quen thuộc để đo "thay đổi nhiều đến đâu" là phương sai. Với 16 mẫu từ x[0] đến x[15], mỗi mẫu 8 bit, sách giáo khoa viết:

- trung bình = (x[0] + x[1] + ... + x[15]) / 16
- phương sai = ((x[0] - trung bình)² + (x[1] - trung bình)² + ... + (x[15] - trung bình)²) / 16

## Bước 1: viết mô hình

Bạn viết thuật toán bằng ngôn ngữ mình thấy dễ nhất và chưa nghĩ gì đến phần cứng. Mô hình có hai nhiệm vụ. Nó cho biết đáp án đúng là gì, và nó giúp bạn thử trong vài phút những ý tưởng mà làm bằng RTL phải mất vài ngày.

Bạn mở `labs/20_method/model.py`. Hàm `exact` là công thức trong sách, viết lại từng chữ một.

Trước khi vẽ gì, hãy tìm xem rắc rối nằm ở đâu. Công thức này cần có trung bình rồi mới tính được phương sai, mà trung bình thì phải đến mẫu cuối cùng mới biết. Vậy mạch phải giữ lại cả 16 mẫu rồi duyệt qua chúng lần thứ hai. Mạch còn cần cả số lẻ, vì trung bình của 16 số nguyên chưa chắc đã nguyên.

Đây chính là lúc thay đổi thuật toán. Khai triển các bình phương ra, bạn được cùng một giá trị ở dạng khác:

phương sai = (16 · s2 - s1²) / 256, với s1 = tổng của mọi x và s2 = tổng của mọi x²

Bây giờ mỗi mẫu chỉ cần đến một lần rồi có thể quên đi. Cả hai tổng đều là số nguyên, và chỉ phải chia cho 16 và 256, tức là phép dịch.

Một thay đổi như vậy tiết kiệm nhiều hơn mọi tối ưu về sau. Vì thế bạn hãy tìm nó trước tiên: có thể chỉ duyệt dữ liệu một lần không? Có tránh được phép chia không? Có gì bị tính hai lần không?

## Bước 2: quyết định số bit

Trong Python, số lớn bao nhiêu cũng được. Trong phần cứng, bit nào cũng tốn diện tích, nên với mỗi biến bạn phải trả lời hai câu hỏi.

**Nó có thể lớn đến đâu?** Bạn lấy trường hợp xấu nhất. s1 nhiều nhất là 16 · 255 = 4080, cần 12 bit. s2 nhiều nhất là 16 · 255² = 1040400, cần 20 bit. Nếu chỉ thử với số ngẫu nhiên, bạn sẽ không gặp trường hợp xấu nhất, vì vậy hãy tính ra.

**Nó phải chính xác đến đâu?** Câu này thì thử trên mô hình. Ngoài bản chính xác, mô hình có ba phiên bản:

| hàm | ý tưởng |
|---|---|
| `rounded_mean` | công thức trong sách, nhưng trung bình được làm tròn thành số nguyên |
| `two_sums` | s1 và s2, giữ đủ bit, đến cuối cùng mới làm tròn |
| `short_squares` | như trên, nhưng bỏ 4 bit thấp nhất của mỗi bình phương để bớt flip-flop |

Bạn đoán xem phiên bản nào tệ nhất, rồi chạy mô hình (trên một số hệ thống, lệnh có tên là `python3`):

```bash
python labs/20_method/model.py
```

```
largest error in 20000 blocks
  rounded_mean     0.93
  two_sums         0.50
  short_squares    7.25
largest s1: 4080, largest s2: 1040400
```

(Các khối số là ngẫu nhiên, và phiên bản Python khác sẽ rút ra số khác. Với Python 2, chúng tôi được 7.56 ở dòng thứ ba.)

`two_sums` chỉ sai do làm tròn ở bước cuối, và với số nguyên thì 0.5 là tốt nhất có thể. `short_squares` trông vô hại, vì bỏ 4 bit trong 16 đâu có nhiều. Nhưng sai số của 16 bình phương cộng dồn lại, rồi một số lớn bị trừ đi một số lớn khác. Hiệu thì nhỏ, còn sai số vẫn y nguyên. Bạn nhớ quy tắc này: **làm tròn càng muộn càng tốt, và đừng bao giờ làm tròn trước khi trừ hai số gần bằng nhau.**

Ta chọn `two_sums`.

## Bước 3: đếm

Bạn vẽ xem cái gì phụ thuộc vào cái gì, tạm quên chu kỳ và thanh ghi đi.

![Các phép tính và thứ tự của chúng](../../05_algorithm_to_rtl/images/stats_graph.svg)

*Hình 2. Đồ thị luồng dữ liệu. Mũi tên nghĩa là: kết quả này được dùng ở đó.*

Sau đó liệt kê những phép tính đắt tiền và số lần chúng xảy ra:

| phép tính | số lần trong 16 mẫu | cỡ |
|---|---|---|
| x · x | 16 | 8 × 8 bit |
| s1 · s1 | 1 | 12 × 12 bit |
| cộng cho s1 và s2 | mỗi cái 16 | 12 và 20 bit |
| phép trừ cuối | 1 | 24 bit |

Tiếp theo, bạn có bao nhiêu chu kỳ? Micro cho 48000 mẫu mỗi giây. Với clock 100 MHz, mỗi mẫu có hơn 2000 chu kỳ, nên một bộ nhân là quá đủ. Để bài toán thú vị hơn, giả sử khối này cũng phải dùng được cho máy thu vô tuyến, nơi gần như chu kỳ nào cũng có một mẫu. Tức là 17 phép nhân trong 16 chu kỳ.

Số khối cần có bằng số phép tính chia cho số chu kỳ, làm tròn lên:

17 / 16 → 2 bộ nhân. Nếu cứ 17 chu kỳ bên gửi chờ được một chu kỳ thì một bộ là đủ.

## Bước 4: lập lịch

Lịch là một cái bảng. Mỗi dòng là một khối, mỗi cột là một chu kỳ, và trong mỗi ô bạn ghi khối đó đang làm gì. Đây là lịch cho một bộ nhân:

![Khối nào làm việc ở chu kỳ nào](../../05_algorithm_to_rtl/images/stats_schedule.svg)

*Hình 3. Lịch cho một bộ nhân. Ở chu kỳ 16, bộ nhân bận tính s1², nên mẫu tiếp theo phải chờ.*

Bạn kiểm tra từng cột: mọi con số cần dùng ở đó đã được tính xong chưa? Rồi kiểm tra từng con số: từ chu kỳ nó được tạo ra đến chu kỳ nó được dùng lần cuối, nó cần một thanh ghi. s1 và s2 sống từ chu kỳ này sang chu kỳ khác. Các bình phương được dùng ngay nên không cần thanh ghi.

Phần lớn lỗi trong RTL thật ra là lỗi trong bảng này. Sửa ở đây thì rẻ.

## Bước 5: vẽ datapath

Bây giờ vẽ rất dễ, vì trong bảng đã có đủ mọi thứ:

- mỗi dòng của bảng thành một khối
- mỗi con số sống lâu hơn chu kỳ của nó thành một thanh ghi
- khi một khối lấy đầu vào từ những nơi khác nhau ở những chu kỳ khác nhau thì cần một multiplexer

![Datapath với một bộ nhân](../../05_algorithm_to_rtl/images/stats_datapath.svg)

*Hình 4. Datapath của `stats.sv`. Bộ nhân lấy `x` trong 16 chu kỳ và lấy `s1` trong một chu kỳ.*

## Bước 6: viết bộ điều khiển

Bộ điều khiển cho biết bây giờ đang ở cột nào của bảng. Khi bảng luôn chạy theo đúng một thứ tự, một bộ đếm là đủ. Ở đây, `n` đếm các mẫu, và thêm một flip-flop `sums_ready` bằng 1 ở chu kỳ 16.

Bạn mở `stats.sv` và so với Hình 3 và Hình 4. Bạn sẽ thấy lại hai nửa đã học ở bài 11.

## Bước 7: so với mô hình

Mô hình đã biết sẵn đáp án, vậy cứ để nó ghi ra file. `gen_stats.py` in ra 200 khối, mỗi khối gồm 16 mẫu cùng trung bình và phương sai đúng. Nó bắt đầu bằng những khối dễ làm hỏng việc nhất: toàn 0, toàn 255, và 0 với 255 xen kẽ. Trước mỗi lần mô phỏng, `sim.sh` tự chạy script này, và testbench đọc file kết quả.

Trong thư mục có ba thiết kế. `stats_two.sv` có hai bộ nhân, `stats.sv` có một, còn `stats_slow.sv` thì lát nữa ta sẽ nói đến. Bạn chạy phép so sánh:

```bash
scripts/sim.sh labs/20_method/tb_stats.sv
```

```
stats_two:  100 blocks in 1603 cycles
stats:      100 blocks in 1702 cycles
stats_slow: 100 blocks in 1615 cycles
RESULT: PASS
```

(Số chu kỳ ở đây tính cho 100 khối đầu tiên, được gửi hết tốc độ. Sau đó testbench chèn những quãng nghỉ ngẫu nhiên.)

Kết quả phải giống nhau từng bit một. "Gần giống" là chưa đủ, vì khi đó với mỗi chỗ lệch bạn lại phải phân xử xem là do làm tròn hay do lỗi. Đó là lý do mô hình nên làm tròn đúng y như phần cứng.

Nếu muốn xem file, bạn in ba dòng đầu:

```bash
head -3 work/sim/stats/vectors.txt
```

## Rồi quay lại

Bạn ghi ra dự đoán: thiết kế có một bộ nhân nhỏ hơn bao nhiêu? Sau đó tổng hợp cả hai:

```bash
scripts/synth.sh labs/20_method/stats_two.sv labs/20_method/stats.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
stats_two          -              10       5320       9.98     594     58
stats              -              10       5289       9.99     632     58
```

Chúng tôi đã chờ đợi nhiều hơn nửa phần trăm! Danh sách ở bước 3 giải thích điều này. Phép nhân lớn là 12 × 12, và nó vẫn còn đó. Ta chỉ bớt được phép nhân nhỏ, mà bình phương một số 8 bit thì rẻ. Multiplexer cần thêm để dùng chung cũng tốn ngang như vậy. Vậy trong hai thiết kế, `stats_two` tốt hơn: kích thước như nhau mà không bao giờ bắt bên gửi chờ.

Bạn nhìn lại danh sách một lần nữa. Phép nhân 12 × 12 chỉ xảy ra **một lần** trong 16 chu kỳ. Dành riêng cả một bộ nhân cho nó thì 15 chu kỳ còn lại bộ nhân ngồi chơi. Ta có thể tính chậm rãi như khi nhân tay: mỗi chu kỳ một bit của s1, chỉ dùng một bộ trừ. Cách này mất 12 chu kỳ, và ta có 16. Đó là `stats_slow.sv`. Trước khi đo, bạn hãy nghĩ xem mình mong đợi gì. Sau đó chạy cả ba, lần này kèm thêm một giới hạn thoải mái:

```bash
scripts/synth.sh labs/20_method/stats_two.sv labs/20_method/stats.sv labs/20_method/stats_slow.sv 10 20
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
stats_two          -              10       5320       9.98     594     58
stats_two          -              20       5005      16.60     441     58
stats              -              10       5289       9.99     632     58
stats              -              20       4731      18.43     468     58
stats_slow         -              10       5784       9.92     638    104
stats_slow         -              20       5477      16.46     514    104
```

Phiên bản khéo léo lại lớn nhất! Nó không còn bộ nhân lớn, nhưng có thêm 46 flip-flop, vì phải giữ s1 và hiệu đang tính dở trong lúc các mẫu tiếp theo đi vào. Mỗi flip-flop còn cần một hai multiplexer ở phía trước. Tất cả những thứ đó tốn hơn cả bộ nhân.

Vậy bạn chọn cái nào? Với 10 ns thì `stats_two`: gần như nhỏ nhất, và bên gửi không bao giờ phải chờ. Với 20 ns, `stats` nhỏ hơn 5%, nếu bên gửi chờ được một chu kỳ trong 17. `stats_slow` thua ở cả hai trường hợp. Với số 32 bit thì nó có thể thắng, vì bộ nhân lớn theo bình phương của độ rộng còn thanh ghi thì không.

Trước khi đo, chúng tôi không biết những điều này. Đó không phải là thất bại của phương pháp. Lịch cho bạn biết những thiết kế nào làm được, còn tổng hợp cho bạn biết thiết kế nào tốt. Chừng nào chưa có cái khác hơn hẳn, bạn cứ giữ thiết kế đơn giản.

## Bài tập

### Bài tập 1: lịch cho số phức (trên giấy)

Máy thu vô tuyến tính toán bằng số phức. Tích của a + bi và c + di có hai phần:

- re = a·c - b·d
- im = a·d + b·c

1. Đếm số phép nhân và số phép cộng (phép trừ tính là phép cộng).
2. Cứ 4 chu kỳ có một cặp mới. Bạn cần bao nhiêu bộ nhân và bao nhiêu bộ cộng?
3. Lập lịch: một dòng cho bộ nhân, một dòng cho bộ cộng, bốn cột. Bộ cộng dùng được một tích ngay trong cùng chu kỳ.
4. Những con số nào cần thanh ghi?
5. Có một mẹo: với k1 = c·(a + b), k2 = a·(d - c) và k3 = b·(c + d), ta được re = k1 - k3 và im = k1 + k2. Khi nào cách này tốt hơn, khi nào thì không?

<details>
<summary>Lời giải</summary>

1. 4 phép nhân, 2 phép cộng.
2. 4 / 4 = 1 bộ nhân, và 2 / 4 làm tròn lên = 1 bộ cộng.
3. Một lịch có thể dùng:

| | chu kỳ 0 | chu kỳ 1 | chu kỳ 2 | chu kỳ 3 |
|---|---|---|---|---|
| bộ nhân | a·c | b·d | a·d | b·c |
| bộ cộng | | a·c - b·d | | a·d + b·c |

4. a·c sống từ chu kỳ 0 đến chu kỳ 1, a·d từ 2 đến 3. Mỗi kết quả cần một thanh ghi, và tích đầu có thể chờ ngay trong thanh ghi của kết quả. Vậy hai thanh ghi 17 bit là đủ.
5. Cách này có 3 phép nhân và 5 phép cộng. Nếu dựng tất cả cùng lúc, nó bớt được một bộ nhân để đổi lấy ba bộ cộng, có lợi khi số rộng. Khi có 4 chu kỳ cho mỗi cặp thì đằng nào bạn cũng cần một bộ nhân, nên mẹo này chẳng được gì mà còn làm đầu vào rộng thêm.

</details>

### Bài tập 2: dựng mạch

**Yêu cầu.** Bộ nhân số phức ở bài tập 1, dùng cho số có dấu 8 bit.

| a, b | c, d | re | im |
|---|---|---|---|
| 1, 2 | 3, 4 | 3 - 8 = -5 | 4 + 6 = 10 |
| -128, -128 | -128, 127 | 16384 + 16256 = 32640 | -16256 + 16384 = 128 |

**Quy định.**

- Trong code chỉ có một dấu `*`.
- Bên gửi giữ `in_valid` và bốn con số cho đến khi `in_ready` bằng 1. Bạn không cần lưu chúng.
- Với mỗi kết quả, `out_valid` bằng 1 trong một chu kỳ, cùng lúc với `re` và `im`.
- Khi bên gửi luôn có dữ liệu, mỗi kết quả mất tối đa 4 chu kỳ.
- Tối đa 4700 micromet vuông và 10 ns.

**Trước khi viết**, bạn vẽ datapath từ lịch của mình. Chỗ nào cần multiplexer? `in_ready` bằng 1 ở cột nào?

**File:** `labs/20_method/ex/cmul.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/20_method/ex/cmul.sv
scripts/synth.sh labs/20_method/ex/cmul.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bộ điều khiển là một bộ đếm `step` hai bit. Bạn viết ra một bảng bốn dòng, mỗi bước một dòng: đầu vào thứ nhất của bộ nhân, đầu vào thứ hai, và chuyện gì xảy ra với `re` và `im`.

</details>

<details>
<summary>Gợi ý 2</summary>

Nếu chỉ vài kết quả bị sai, hãy xem lại độ rộng. (-128) · (-128) = 16384 nằm vừa trong 16 bit có dấu, nhưng tổng của hai số như vậy thì không. Ngoài ra, các multiplexer trước bộ nhân phải là `signed`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/20_method/ex/cmul.sv
module cmul (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  a, b, c, d,
  output logic               out_valid,
  output logic signed [16:0] re, im
);
  logic        [1:0]  step;               // 0: a*c   1: b*d   2: a*d   3: b*c
  logic signed [7:0]  m1, m2;
  logic signed [15:0] p;
  logic signed [16:0] old, sum;

  // controller
  assign in_ready = (step == 3);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      step      <= 0;
      out_valid <= 0;
    end else begin
      if (in_valid) step <= step + 1;
      out_valid <= in_valid && in_ready;
    end

  // datapath
  assign m1  = step[0] ? b : a;
  assign m2  = (step == 0 || step == 3) ? c : d;
  assign p   = m1 * m2;
  assign old = (step == 1) ? re : im;
  assign sum = (step == 1) ? old - p : old + p;
  always_ff @(posedge clk)
    if (in_valid)
      case (step)
        0: re <= p;
        1: re <= sum;
        2: im <= p;
        3: im <= sum;
      endcase
endmodule
```

Chúng tôi được 4083 micromet vuông.

</details>

### Bài tập 3: 7 đơn vị cuối cùng đi đâu?

**Yêu cầu.** Một màn hình hiện nhiệt độ, và con số không được nhảy lung tung. Vì vậy cứ mỗi mẫu mới x, giá trị hiển thị y chỉ dịch đi một phần tám khoảng chênh lệch:

y = y + (x - y) / 8

File chứa đúng công thức này, từng chữ một. (`$signed({1'b0, y})` chỉ là `y` viết thành số có dấu, vì hiệu có thể âm.) Bạn cứ chạy nguyên như vậy trước và nhìn những dòng đầu:

```bash
scripts/sim.sh labs/20_method/ex/leaky.sv
```

Testbench gửi x = 100 một trăm lần. Đáng ra giá trị phải lên đến 100, nhưng nó dừng ở 93. Đến lúc phải xuống 0, nó dừng ở 7.

Bạn tìm nguyên nhân rồi sửa lại.

**Quy định.**

- Giữ thêm ba bit cho phần lẻ ở bên trong. `y` là phần đứng trước dấu phẩy, không làm tròn.
- Gọi s là giá trị bên trong, tính theo đơn vị một phần tám. Mỗi mẫu mới thực hiện: s = s + x - y. Đây chính là công thức trên nhân với 8.
- Sau reset, mọi thứ bằng 0.
- `y` chỉ thay đổi khi `in_valid` bằng 1.

**Trước khi viết**, bạn tính tay hai mẫu. Bắt đầu từ y = 93 và x = 100, đầu tiên theo công thức cũ, sau đó theo công thức mới.

**File:** `labs/20_method/ex/leaky.sv`

**Chạy:** cùng lệnh như ở trên.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

s có thể lớn đến đâu? y nhiều nhất là 255, và có ba bit sau dấu phẩy: 8 + 3 bit. Khi đó `y` là `s[10:3]`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/20_method/ex/leaky.sv
module leaky (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic [7:0] y
);
  logic [10:0] s;                      // 8 bits before the point, 3 bits after it
  assign y = s[10:3];
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)        s <= 0;
    else if (in_valid) s <= s + x - y;
endmodule
```

Trong phiên bản cũ, (100 - 93) / 8 bằng 0, vì phép chia vứt bỏ phần lẻ. Mọi bước nhỏ hơn 1 đều bị mất, và y đứng yên tại chỗ. Có thêm ba bit, những bước nhỏ này được dồn lại cho đến khi đủ một đơn vị.

Bạn sẽ gặp điều này trong mọi bộ lọc và mọi mạng nơ-ron: các số bên trong cần nhiều bit hơn các số bên ngoài.

</details>

Tiếp theo: [Bài 21, căn bậc hai và góc](02_roots_and_angles.md)
