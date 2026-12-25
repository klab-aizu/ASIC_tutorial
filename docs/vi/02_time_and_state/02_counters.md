<!-- en: 998f108 -->
# Bài 7: bộ đếm và thanh ghi dịch

Học xong bài này, bạn làm được mạch biết chờ, biết đếm, biết nhấp nháy và gom bit. Bạn cũng hiểu vì sao những việc chậm trong chip không dùng clock chậm.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/07_counters/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Một thanh ghi tự cấp dữ liệu cho chính mình qua một phần logic: đó là khuôn mẫu của phần lớn thiết kế số. Phần logic đơn giản nhất có thể đặt vào đó là `+ 1`.

## Bộ đếm quay vòng

`labs/07_counters/counter.sv` đếm từ 0 đến N - 1 rồi bắt đầu lại:

```systemverilog
module counter #(parameter N = 10) (
  input  logic                 clk, rst_n,
  input  logic                 en,
  output logic [$clog2(N)-1:0] count,
  output logic                 last      // 1 during the last count, together with en
);
  assign last = en && (count == N - 1);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)    count <= 0;
    else if (last) count <= 0;
    else if (en)   count <= count + 1;
endmodule
```

![Bộ đếm: thanh ghi, bộ cộng, bộ so sánh, multiplexer](../../02_time_and_state/images/counter_loop.svg)

*Hình 1. Bộ đếm, chưa vẽ tín hiệu cho phép. Ở mỗi chu kỳ, thanh ghi nhận giá trị của chính nó cộng 1, hoặc nhận 0.*

`$clog2(N)` là số bit cần để có N giá trị khác nhau: 4 với N = 10, 6 với N = 60. Công cụ tự tính con số này, nên bạn đổi `N` thì mọi thứ vẫn khớp.

Chỗ cuối dãy đếm thì lúc nào cũng nên kiểm tra hai lần. Bộ đếm từ 0 đến N - 1 có N trạng thái. Nếu lỡ so sánh với `N`, bạn sẽ có N + 1 trạng thái, và mọi thứ phía sau đều chậm hơn một chút.

Nếu N là lũy thừa của hai, bạn có thể bỏ luôn phép so sánh. Thanh ghi 3 bit đang chứa 7 mà cộng thêm 1 thì tự về 0.

## Tạo một giây từ 50 MHz

Giả sử clock có tần số 50 MHz và bạn muốn đếm giây. Bạn cần một thứ gì đó xảy ra đúng một lần trong 50 triệu chu kỳ. Người mới học hay tạo một clock chậm cho việc này:

```systemverilog
always_ff @(posedge slow_clk) ...      // please don't
```

Trên chương trình mô phỏng thì chạy được. Còn trên chip, clock chậm đi ra từ một flip-flop, qua vài cổng, rồi mới đến các thanh ghi của nó, muộn hơn clock chính đến những thanh ghi khác. Thế là bạn có hai clock không thống nhất với nhau cạnh nằm ở đâu, và tín hiệu nào đi giữa hai bên cũng có thể đến sai thời điểm.

Hãy dùng một clock cho tất cả, kèm một tín hiệu cho phép thỉnh thoảng mới bằng 1 trong đúng một chu kỳ. `last` có mặt chính là để làm việc này:

![Ba bộ đếm nối chuỗi, dùng chung một clock](../../02_time_and_state/images/tick_chain.svg)

*Hình 2. Đồng hồ có phút và giây. Mỗi bộ đếm báo cho bộ kế tiếp biết khi nào được nhích. Tất cả flip-flop đều nối vào cùng một clock.*

```systemverilog
counter #(FAST) prescale (.clk, .rst_n, .en(1'b1),   .count(unused),  .last(tick));
counter #(60)   sec      (.clk, .rst_n, .en(tick),   .count(seconds), .last(minute));
counter #(60)   min      (.clk, .rst_n, .en(minute), .count(minutes), .last(hour));
```

Đây cũng là cách đặt một module bên trong module khác. `counter` là loại, `sec` là tên của bản này, còn `#(60)` đặt giá trị cho parameter của nó. `.count(seconds)` nối chân `count` vào dây `seconds`. Còn khi viết trơn `.clk`, chân và dây có cùng tên.

![tick dài đúng một chu kỳ](../../02_time_and_state/images/tick_wave.svg)

*Hình 3. `tick` bằng 1 trong chu kỳ cuối cùng của mỗi giây. Đến cạnh clock kết thúc chu kỳ đó, `seconds` mới thay đổi.*

Bạn chạy đồng hồ:

```bash
scripts/sim.sh labs/07_counters/clock_display.sv
```

```
after    1 s:  0 min 1 s
after    2 s:  0 min 2 s
after   59 s:  0 min 59 s
after   60 s:  1 min 0 s
after   61 s:  1 min 1 s
after 3599 s:  59 min 59 s
after 3600 s:  0 min 0 s
...
RESULT: PASS
```

Testbench đặt `FAST` bằng 5, nên một giây chỉ dài năm chu kỳ. Nếu dùng đúng 50 triệu, mô phỏng một giờ sẽ bắt máy bạn chạy nhiều ngày. Vì vậy, những con số như thế luôn nên để thành parameter.

## Gom bit

Nhiều chip nói chuyện với nhau qua một sợi dây duy nhất, lần lượt từng bit một. Để ghép lại thành byte, bạn đẩy từng bit mới vào một thanh ghi dịch:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)  data <= 0;
  else if (en) data <= {data[6:0], bit_in};
```

![Thanh ghi dịch](../../02_time_and_state/images/shift_in.svg)

*Hình 4. Ở mỗi cạnh clock được cho phép, mọi bit dời đi một vị trí và bit mới vào ở cuối.*

Dấu ngoặc nhọn ghép các bit cạnh nhau: bảy bit thấp của `data`, rồi đến bit mới. Bit `data[7]` cũ rơi ra ngoài. Sau tám bit, bit đầu tiên đã lên đến vị trí cao nhất. Một bộ đếm đến tám sẽ cho biết khi nào byte đã đủ. Toàn bộ mạch nằm trong `ser2par.sv`. Bạn chạy thử, testbench sẽ gửi vài byte theo từng bit rồi so sánh kết quả nhận được:

```bash
scripts/sim.sh labs/07_counters/ser2par.sv
```

```
sent 11111001, got 11111001, valid 1
sent 01011100, got 01011100, valid 1
RESULT: PASS
```

(Các byte của bạn có thể khác, vì chúng được lấy ngẫu nhiên.) Muốn xem các bit dịch chuyển, bạn thêm `gui` vào lệnh, bấm tab `Wave` và nhìn vào `data`.

Đi theo chiều ngược lại, từ byte ra từng bit, cũng dùng đúng loại thanh ghi này: nạp cả tám bit một lúc rồi dịch dần ra. Bạn sẽ làm mạch đó ở bài sau.

## Hai cách để thay phiên

Đôi khi bạn cần N tín hiệu thay phiên nhau bằng 1, ví dụ để lần lượt chọn từng khối trong N khối. Có thể dùng bộ đếm kèm bộ giải mã. Cũng có thể dùng một vòng N flip-flop, trong đó một số 1 duy nhất chạy vòng quanh:

```systemverilog
step <= {step[N-2:0], step[N-1]};      // steps_ring.sv
```

Vòng này có nhiều flip-flop hơn nhưng gần như không cần logic. Bạn đoán xem: với N = 4 thì mạch nào nhỏ hơn, với N = 64 thì sao? Mạch nào nhanh hơn? Ghi dự đoán ra, rồi tổng hợp cả hai file với ba giá trị của `N`:

```bash
scripts/synth.sh labs/07_counters/steps_binary.sv labs/07_counters/steps_ring.sv N=4 N=16 N=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
steps_binary       N=4            10         95       1.56       9      2
steps_binary       N=16           10        274       2.01      37      4
steps_binary       N=64           10        578       2.25     105      6
steps_ring         N=4            10        140       1.61       9      4
steps_ring         N=16           10        546       1.61      33     16
steps_ring         N=64           10       2167       2.89     129     64
```

Về diện tích, bộ đếm thắng ở mọi trường hợp, và với N = 64 thì nhỏ hơn gần bốn lần. Độ trễ thì xấp xỉ nhau, vì giới hạn 10 ns không buộc Genus phải vội. (Với N = 64, vòng còn chậm hơn, vì tín hiệu cho phép phải đi đến 64 flip-flop.) Vòng có một ưu điểm mà bảng này không thể hiện: đầu ra lấy thẳng từ flip-flop nên sạch và có sớm trong chu kỳ. Đầu ra của bộ giải mã thì có thể nhấp nháy trong lúc bộ đếm đang đổi giá trị.

Có những con số như vậy trong tay, bạn trả lời được câu hỏi "sao không dùng mỗi bước một flip-flop?" trong buổi duyệt thiết kế. Ta sẽ gặp lại lựa chọn này khi học máy trạng thái.

## Bài tập

### Bài tập 1: bộ đếm rộng bao nhiêu (trên giấy)

Clock có tần số 100 MHz, vậy một chu kỳ dài 10 ns. Bạn chỉ cần máy tính bỏ túi.

1. Một bộ đếm phải đếm số chu kỳ trong một mili giây. Có bao nhiêu chu kỳ, và cần bao nhiêu bit?
2. Cũng câu hỏi đó cho một giờ.
3. Một con chip có bộ đếm 32 bit dùng để đếm chu kỳ clock. Sau bao lâu thì nó quay lại 0?

<details>
<summary>Lời giải</summary>

1. 100000 chu kỳ. 2<sup>16</sup> = 65536 thì thiếu, 2<sup>17</sup> = 131072 thì đủ, vậy cần 17 bit.
2. 3.6 × 10<sup>11</sup> chu kỳ, cần 39 bit.
3. Sau 2<sup>32</sup> × 10 ns = 43 giây. Đây là lỗi có thật trong nhiều sản phẩm: bài kiểm tra ngắn nào cũng qua, đến khi nằm trên bàn khách hàng mới hỏng.

</details>

### Bài tập 2: chỉnh độ sáng đèn

**Yêu cầu.** Đầu ra số không thể cấp cho đèn một nửa điện áp, nhưng bạn có thể bật tắt đèn nhanh đến mức mắt chỉ thấy độ sáng trung bình. Thời gian được chia thành các chu trình dài 256 chu kỳ clock. Trong mỗi chu trình, đầu ra `out` bằng 1 trong `duty` chu kỳ và bằng 0 trong phần còn lại.

![Đầu ra bằng 1 khi bộ đếm còn nhỏ hơn duty](../../02_time_and_state/images/pwm_wave.svg)

*Hình 5. Hai mức sáng. Với `duty` = 64, đèn sáng trong một phần tư thời gian.*

- Chu trình đầu tiên bắt đầu ngay sau reset.
- `duty = 0` nghĩa là luôn tắt.
- `duty = 255` nghĩa là sáng trong 255 trên 256 chu kỳ.

**File:** `labs/07_counters/ex/pwm.sv`

**Chạy:**

```bash
scripts/sim.sh labs/07_counters/ex/pwm.sv
```

Testbench thử 12 giá trị của `duty` và đếm xem `out` bằng 1 trong bao nhiêu chu kỳ.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn cần một bộ đếm 8 bit chạy liên tục và một phép so sánh. Hình 5 có đủ cả hai.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/07_counters/ex/pwm.sv
module pwm (
  input  logic       clk, rst_n,
  input  logic [7:0] duty,
  output logic       out
);
  logic [7:0] count;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) count <= 0;
    else        count <= count + 1;      // 255 + 1 is 0 again

  assign out = count < duty;
endmodule
```

Nếu bạn viết `<=` thay vì `<`, đèn vẫn sáng lờ mờ khi `duty = 0`.

</details>

### Bài tập 3: nút bấm bị nảy

**Yêu cầu.** Khi có người bấm nút, tiếp điểm kim loại bên trong bị nảy, làm tín hiệu lên xuống trong vài mili giây rồi mới đứng yên. Một cái máy đếm sẽ tưởng là được bấm mười lần. Mạch của bạn phải biết chờ: `clean` chỉ nhận giá trị mới của `button` khi `button` đã giữ giá trị đó ở `N` cạnh clock liên tiếp. Nếu `button` quay lại sớm hơn, bạn đếm lại từ 0. Sau reset, `clean` bằng 0.

Ví dụ với `N` = 4:

| cạnh clock | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `button` ở cạnh đó | 1 | 1 | 0 | 1 | 1 | 1 | 1 |
| `clean` sau cạnh đó | 0 | 0 | 0 | 0 | 0 | 0 | 1 |

Ở bài 6, bạn đã giải bài này cho N = 3 bằng cách nhớ hết các mẫu. Với nút bấm thật, N vào khoảng 100000. Vì sao cách cũ không còn hợp? Bạn có thể nhớ thứ gì khác?

**File:** `labs/07_counters/ex/debounce.sv`. `N` là một parameter, testbench dùng giá trị 20.

**Chạy:**

```bash
scripts/sim.sh labs/07_counters/ex/debounce.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn đếm xem `button` đã khác `clean` được bao nhiêu cạnh clock. Có ba trường hợp, xét theo thứ tự này:

1. `button` bằng `clean`: đưa bộ đếm về 0.
2. Khác nhau, và bộ đếm đã đến giá trị cuối: `clean` nhận giá trị mới, bộ đếm về 0.
3. Khác nhau nhưng chưa đủ lâu: đếm thêm một.

Nếu testbench báo thừa hoặc thiếu một chu kỳ, hãy xem lại giá trị cuối của bộ đếm. Đó là `N` hay `N - 1`?

</details>

<details>
<summary>Lời giải</summary>

Dùng thanh ghi dịch thì cần tới 100000 flip-flop. Thật ra bạn không cần nhớ các mẫu, chỉ cần nhớ nút đã khác được bao lâu. Một bộ đếm 17 bit là đủ cho việc đó.

```systemverilog
// labs/07_counters/ex/debounce.sv
module debounce #(parameter N = 20) (
  input  logic clk, rst_n,
  input  logic button,
  output logic clean
);
  logic [$clog2(N)-1:0] count;     // for how long button has been different

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      count <= 0;
      clean <= 0;
    end else if (button == clean) begin
      count <= 0;
    end else if (count == N - 1) begin
      count <= 0;
      clean <= button;
    end else begin
      count <= count + 1;
    end
endmodule
```

Phần lớn công việc nằm ở chỗ liệt kê các trường hợp trước khi viết code.

</details>

Tiếp theo: [Bài 8, máy trạng thái](03_state_machines.md)
