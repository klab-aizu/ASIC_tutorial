<!-- en: 998f108 -->
# Bài 9: testbench

Học xong bài này, bạn viết được testbench tự tìm ra lỗi, và biết cách đánh giá một testbench có đủ tốt hay không.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/09_testbenches/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Phần mềm bán ra rồi vẫn sửa được. Chip thì không. Đổi một cổng nghĩa là phải làm mask mới, tốn rất nhiều tiền và chờ ba tháng. Vì vậy ở hầu hết các công ty, số người kiểm tra thiết kế còn đông hơn số người viết ra nó. Là người thiết kế, bạn phải tự kiểm tra khối của mình trước khi đưa cho bất kỳ ai xem.

## Các bộ phận

Testbench nào trong khóa học này cũng được dựng như sau:

![Tín hiệu vào, thiết kế, mô hình và so sánh](../../02_time_and_state/images/testbench.svg)

*Hình 1. Thiết kế và mô hình nhận cùng đầu vào, rồi đầu ra của chúng được so với nhau.*

Ví dụ của ta là `labs/09_testbenches/moving_avg.sv`, tính trung bình của bốn mẫu gần nhất. Bạn mở `labs/09_testbenches/tb_moving_avg.sv` bên cạnh bài đọc này. Các chú thích từ 1 đến 5 trong file ứng với năm bộ phận mà ta sẽ lần lượt đi qua. Testbench là một module không có chân. Vì nó không bao giờ thành phần cứng nên bạn được dùng mọi thứ có trong ngôn ngữ: vòng lặp chạy theo thời gian, lệnh chờ, file, in ra màn hình.

```systemverilog
always #5 clk = ~clk;
initial begin #1ms; $display("RESULT: FAIL, timeout"); $finish; end
```

`#5` nghĩa là chờ 5 ns, nên dòng đầu tạo ra clock có chu kỳ 10 ns. Dòng thứ hai dừng bài kiểm tra sau một mili giây. Nếu thiếu dòng này, gặp thiết kế không bao giờ trả lời thì mô phỏng sẽ treo, và sáng hôm sau bạn thấy nó vẫn đang chạy.

## Mô hình

```systemverilog
function int model(input int x);
  h3 = h2;  h2 = h1;  h1 = h0;  h0 = x;
  model = (h0 + h1 + h2 + h3) / 4;
endfunction
```

`function` hoạt động như hàm trong C: bạn đưa vào một giá trị và nhận về một giá trị, thời gian mô phỏng không trôi. Mô hình cho biết đáp án đúng là gì. Nó dùng `int` cho mọi thứ nên không thể tràn, và dùng phép chia ở chỗ mà thiết kế bỏ đi hai bit. Mô hình phải đơn giản đến mức nhìn vào là thấy đúng. Nếu mô hình và thiết kế cùng dùng một mẹo khéo léo, chúng cũng sẽ cùng mắc một lỗi.

## Nhìn vào lúc nào

Cả testbench lẫn thiết kế đều phản ứng theo clock. Nếu bạn đổi đầu vào đúng vào cạnh lên, flip-flop sẽ thấy giá trị cũ hay giá trị mới? Trong chương trình mô phỏng, câu trả lời phụ thuộc vào những chi tiết mà bạn chẳng muốn biết. Cách tốt nhất là tránh hẳn câu hỏi đó và đứng xa cạnh lên:

![Đưa tín hiệu và kiểm tra ở cạnh xuống](../../02_time_and_state/images/when_to_drive.svg)

*Hình 2. Thiết kế làm việc ở cạnh lên, testbench làm việc ở cạnh xuống (các chấm tròn). Ở khoảng giữa, mọi thứ có đủ thời gian để ổn định.*

```systemverilog
task send(input logic [7:0] x);
  in = x;  in_valid = 1;  want = model(x);
  @(negedge clk);
  tests++;
  if (out_valid !== 1 || out !== want) begin
    errors++;
    if (errors <= 5) $display(...);
  end
  in_valid = 0;  in = $urandom;            // rubbish that must be ignored
endtask
```

`task` giống như hàm, nhưng được phép chờ. `@(negedge clk)` chờ tới cạnh xuống kế tiếp. Vì vậy mỗi lần gọi `send` mất đúng một chu kỳ clock.

Có ba chi tiết ở đây bạn nên bắt chước:

- `!==` so sánh được cả với `x`. Nếu dùng `!=` với một đầu ra không xác định, kết quả không đúng cũng không sai, lệnh `if` chẳng làm gì, và một thiết kế hỏng vẫn được cho qua.
- Sau mỗi mẫu, đầu vào nhận một giá trị ngẫu nhiên. Nếu thiết kế đọc `in` cả khi `in_valid` bằng 0, lỗi sẽ lộ ra. Nếu bạn để nguyên giá trị cũ thì không thấy được.
- Chỉ in năm lỗi đầu tiên. Một lỗi trong thiết kế có thể gây ra hàng nghìn dòng báo sai, và dòng bạn cần chính là dòng đầu.

## Gửi những gì

```systemverilog
send(4);  send(8);  send(12);  send(16);         // easy numbers first
repeat (5) send(255);                            // the largest sum
repeat (5) send(0);
pause(3);
repeat (2000) begin                              // and now anything
  send($urandom);
  if ($urandom_range(3) == 0) pause($urandom_range(3));
end
```

`$urandom` cho một số ngẫu nhiên, còn `$urandom_range(3)` cho một số từ 0 đến 3, tính cả số 3.

Bạn bắt đầu với những con số có thể tính nhẩm, để khi sai thì dễ hiểu. Sau đó đến các trường hợp biên: giá trị lớn nhất, nhỏ nhất, rỗng, đầy, hai việc cùng lúc. Phần lớn lỗi nằm ở đó. Cuối cùng là các giá trị ngẫu nhiên, vì chúng thử những tổ hợp mà bạn không bao giờ nghĩ ra.

Chỉ dùng ngẫu nhiên thôi thì không đủ. Xác suất để năm byte ngẫu nhiên liên tiếp đều bằng 255 là một phần 2<sup>40</sup>. Nếu tổng của bạn bị tràn đúng ở đó, bạn phải chủ động đưa nó đến.

Chạy toàn bộ bài kiểm tra:

```bash
scripts/sim.sh labs/09_testbenches/moving_avg.sv
```

```
2014 tests, 0 errors
RESULT: PASS
```

## Mô hình viết bằng Python

Với một thuật toán, bạn thường đã có sẵn chương trình, và chẳng ai muốn viết lại lần nữa bằng SystemVerilog. Hãy để chương trình đó ghi ra một file gồm đầu vào và kết quả mong đợi:

```python
import random
random.seed(1)
history = [0, 0, 0, 0]
for i in range(1000):
    x = random.choice([0, 255, random.randint(0, 255)])
    history = [x] + history[:3]
    print('%02x %02x' % (x, sum(history) // 4))
```

Chương trình này là `gen_moving_avg_file.py`. Bạn không cần tự chạy nó. Testbench `tb_moving_avg_file.sv` đọc mỗi mẫu một dòng:

```systemverilog
while ($fscanf(file, "%h %h", in, want) == 2) begin
  @(negedge clk);  tests++;
  if (out !== want) ...
end
```

Bạn chạy phiên bản này. Script sẽ chạy chương trình Python trước rồi mới mô phỏng:

```bash
scripts/sim.sh labs/09_testbenches/tb_moving_avg_file.sv
```

Trước khi mô phỏng, `sim.sh` đã chạy `gen_moving_avg_file.py`. Nếu muốn xem, file được ghi ra là `work/sim/moving_avg_file/vectors.txt`. Nhờ có seed, các số ngẫu nhiên giống nhau ở mọi lần chạy, nên lỗi không biến mất đúng lúc bạn định xem xét nó. Ở phần E và trong dự án cuối khóa, mọi mô hình đều viết bằng Python.

Cuối bài kiểm tra, testbench xác nhận rằng nó đã thật sự đọc đủ 1000 dòng. Một bài kiểm tra chạy với file rỗng cũng cho ra 0 lỗi.

## Bài kiểm tra đã đủ tốt chưa

Một bài kiểm tra báo đúng sẽ chẳng nói lên bao nhiêu, nếu bạn không biết nó có khả năng tìm ra những gì. Cách thật thà nhất để biết là cố ý làm hỏng thiết kế. Bạn đổi một dấu `+` thành `-`, bỏ quên một reset, cho bộ đếm chạy lố một bước, rồi xem testbench có phát hiện không. Mỗi phiên bản mang một lỗi như vậy gọi là một mutant (bản đột biến).

`updown.sv` đếm số chỗ trống trong bãi đỗ xe. Thư mục bài tập có tám mutant của nó, kèm một script để thử hết. Bạn chạy với testbench nhỏ có sẵn ở đó:

```bash
scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
```

```
correct design: passes
bug 1: not found
bug 2: found
bug 3: not found
...
GRADE: 1 of 8 bugs found
```

Testbench này in `RESULT: PASS` cho thiết kế đúng, và cũng in như thế cho bảy thiết kế hỏng. Bạn sẽ cải thiện nó.

Các dự án lớn còn đo coverage (độ bao phủ): dòng code nào đã chạy, trạng thái nào đã đi qua, tổ hợp đầu vào nào đã xuất hiện. [Tutorial SKY130](https://github.com/klab-aizu/ASIC_tutorial/blob/sky130-in-depth/docs/01_rtl_simulation/07_is_the_test_good_enough.md) có hướng dẫn cách làm trong ModelSim. Coverage cho biết bài kiểm tra đã chạm đến những gì, nhưng không cho biết có ai kiểm tra kết quả hay chưa.

Bạn cũng sẽ nghe nói đến UVM, một thư viện testbench rất lớn mà các nhóm kiểm chứng hay dùng. Nó được dựng từ chính những bộ phận trong Hình 1, bọc thêm nhiều lớp bên ngoài. Để kiểm tra các khối của riêng mình, bạn chưa cần đến nó.

## Bài tập

### Bài tập 1: bỏ một phép thử có sao không?

Trong `tb_moving_avg.sv` có một dòng gửi số lớn nhất năm lần liền. Đằng nào cũng đã có 2000 mẫu ngẫu nhiên, vậy dòng đó có cần không? Bạn tìm câu trả lời bằng cách làm hỏng thiết kế.

1. Mở `labs/09_testbenches/moving_avg.sv` và làm cho tổng thiếu một bit. Bạn sửa hai dòng sau rồi lưu:

```systemverilog
logic [8:0] sum;             // it was [9:0]
...
out <= sum[8:2];             // it was sum[9:2]
```

2. Mở `labs/09_testbenches/tb_moving_avg.sv`, xóa dòng `repeat (5) send(255);` rồi lưu.
3. Trước khi chạy, bạn nghĩ các mẫu ngẫu nhiên có tìm ra lỗi này không? Vì sao?
4. Chạy thử:

```bash
scripts/sim.sh labs/09_testbenches/moving_avg.sv
```

5. Trả cả hai file về như cũ. Lệnh này xóa bỏ những gì bạn vừa sửa trong đó:

```bash
git checkout labs/09_testbenches/moving_avg.sv labs/09_testbenches/tb_moving_avg.sv
```

**Hoàn thành khi** bạn nói được vì sao phép thử ngẫu nhiên tìm ra hoặc không tìm ra lỗi.

<details>
<summary>Lời giải</summary>

Có, lỗi lộ ra chỉ sau vài mẫu. Tổng chín bit sẽ tràn khi vượt quá 511, mà tổng của bốn byte ngẫu nhiên vượt mức đó khoảng một nửa số lần.

Bây giờ bạn thử nghĩ đến phép trung bình trên 64 mẫu có cả số âm, từ -128 đến 127, với tổng thiếu một bit. Các mẫu dương và âm triệt tiêu nhau, nên tổng ngẫu nhiên cứ quanh quẩn gần 0 và hầu như không bao giờ đến gần giới hạn. Cộng càng nhiều số, những trường hợp biên như vậy càng khó lộ. Khi đó, bạn cần phép thử với những số lớn nhất.

</details>

### Bài tập 2: viết testbench tìm ra tám lỗi

**Yêu cầu.** Lần này thiết kế đã xong và chạy đúng, còn bạn viết bài kiểm tra. `labs/09_testbenches/ex/updown.sv` đếm số chỗ trống trong bãi đỗ xe có 200 chỗ. Đặc tả của nó như sau:

1. Sau reset, `free` bằng 200.
2. `enter` = 1: bớt một chỗ. `leave` = 1: thêm một chỗ.
3. Cả hai trong cùng một chu kỳ: không có gì thay đổi.
4. `free` không bao giờ xuống dưới 0 hay lên quá 200.
5. `full` bằng 1 khi và chỉ khi `free` bằng 0.
6. `set` = 1 nạp `value` vào `free`, lúc đó `enter` và `leave` bị bỏ qua. Nếu `value` lớn hơn 200 thì nạp 200.

**File:** `labs/09_testbenches/ex/tb_updown.sv`. File đã có clock và một phép thử rất nhỏ. Bạn viết thêm vào.

**Chạy** lệnh này trước, trong lúc viết. Lệnh chạy testbench của bạn với thiết kế đúng:

```bash
scripts/sim.sh labs/09_testbenches/ex/tb_updown.sv
```

Kết quả phải là `RESULT: PASS`, vì thiết kế này không có lỗi. Nếu không, testbench của bạn đã sai. Sau đó, bạn để script thử testbench trên tám thiết kế hỏng:

```bash
scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
```

Lúc đầu, script báo `GRADE: 1 of 8 bugs found`.

**Quy định:** testbench phải in `RESULT: PASS` khi mọi thứ đúng, và in một dòng khác như `RESULT: FAIL` khi có sai. Đừng mở `bugs_updown.sv` trước khi làm xong, vì trong đó có đáp án.

**Hoàn thành khi** dòng cuối cùng là `GRADE: 8 of 8 bugs found`.

<details>
<summary>Gợi ý 1: bắt đầu thế nào</summary>

Bạn đi qua đặc tả từng dòng một, và với mỗi dòng hãy hỏi: nếu điều này sai thì mình nhận ra bằng cách nào? Viết cho mỗi dòng một phép thử ngắn.

</details>

<details>
<summary>Gợi ý 2: một cấu trúc tốt hơn</summary>

Bạn làm theo `tb_moving_avg.sv`. Giữ số chỗ trống mong đợi trong một biến `int` tên `want`. Viết một task thực hiện trọn một chu kỳ clock: đặt đầu vào, đổi `want` theo đúng đặc tả, chờ cạnh xuống, rồi so sánh `free` và `full`. Sau đó bạn gọi task này bao nhiêu lần tùy thích, kể cả với đầu vào ngẫu nhiên.

</details>

<details>
<summary>Gợi ý 3: tôi bị kẹt ở 6 hoặc 7</summary>

Bài kiểm tra của bạn có đi hết từ 200 xuống 0 rồi quay lên, từng xe một không? Ở cả hai đầu, bạn có thử đi tiếp nữa không? Bạn có kiểm tra `free` trong lúc reset không?

</details>

<details>
<summary>Lời giải</summary>

Mô hình chính là bản đặc tả viết lại từng dòng, và chu kỳ nào cũng được kiểm tra. (`updown dut (.*);` nối mỗi chân với tín hiệu cùng tên.)

```systemverilog
// labs/09_testbenches/ex/tb_updown.sv
module tb_updown;
  logic clk = 0, rst_n = 0, enter = 0, leave = 0, set = 0, full;
  logic [7:0] value = 0, free;
  int errors = 0, want = 200;
  updown dut (.*);
  always #5 clk = ~clk;

  // One clock cycle with these inputs. The model is the specification, line by line.
  task cycle(input logic e, input logic l, input logic s, input logic [7:0] v);
    enter = e;  leave = l;  set = s;  value = v;
    if (s)            want = (v > 200) ? 200 : v;
    else if (e && !l) begin if (want > 0)   want--; end
    else if (l && !e) begin if (want < 200) want++; end
    @(negedge clk);
    check();
  endtask

  task check();
    if (free !== want || full !== (want == 0)) begin
      errors++;
      if (errors <= 5) $display("%0.0f ns: free = %0d, full = %b, expected %0d", $realtime, free, full, want);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);  check();             // the reset value
    rst_n = 1;
    cycle(0, 1, 0, 0);                               // leave an empty car park
    repeat (205) cycle(1, 0, 0, 0);                  // fill it, and try to go on
    repeat (205) cycle(0, 1, 0, 0);                  // and back
    repeat (5) cycle(1, 1, 0, 0);                    // both at once
    cycle(0, 0, 1, 255);                             // too large
    cycle(1, 0, 1, 77);                              // set wins
    cycle(0, 1, 1, 77);
    repeat (5000) cycle($urandom, $urandom, $urandom_range(15) == 0, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
```

Lỗi 7, vượt lên trên 200, bị phát hiện ngay ở chu kỳ đầu tiên sau reset. Lỗi 6 cần bãi xe đầy, tức là phải có 200 xe vào. Xe ra vào ngẫu nhiên cứ lên rồi xuống, hiếm khi tự đến được đó, nên bài kiểm tra phải chủ động đi đến, hoặc nạp một số nhỏ bằng `set`. Lỗi 8 nằm ở 127, một con số chẳng có ý nghĩa gì đặc biệt. Chỉ có cách quét qua toàn bộ dãy số mới chắc chắn tìm ra nó.

</details>

### Bài tập 3: tự làm hỏng thiết kế của mình

**Yêu cầu.** Bạn lấy `uart_tx.sv` của mình ở bài 8 và xem testbench của nó tốt đến đâu.

1. Lưu bài làm trước đã, để còn quay lại được:

```bash
git add -A
git commit -m "before the experiments"
```

2. Đặt một lỗi vào `labs/08_state_machines/ex/uart_tx.sv`. Ví dụ, viết `CLKS` ở chỗ đáng ra là `CLKS - 1`.
3. Chạy bài kiểm tra và ghi lại xem nó có tìm ra lỗi không:

```bash
scripts/sim.sh labs/08_state_machines/ex/uart_tx.sv
```

4. Quay về phiên bản đúng:

```bash
git checkout labs/08_state_machines/ex/uart_tx.sv
```

5. Làm lại các bước từ 2 đến 4 với hai lỗi do bạn tự nghĩ ra.

**Hoàn thành khi** bạn đã thử ba lỗi. Nếu có lỗi nào bị bỏ sót, bạn phải thêm gì vào bài kiểm tra?

<details>
<summary>Gợi ý vài lỗi để thử</summary>

- Gửi bit cao nhất trước.
- Nhận `start` cả khi `busy` bằng 1.
- Làm stop bit ngắn đi một chu kỳ.
- Quên cho `tx` bằng 1 lúc reset.

Testbench so sánh `tx` và `busy` ở mọi chu kỳ, và cho `start` cùng `data` nhận giá trị ngẫu nhiên trong lúc đang gửi, nên nó sẽ tìm ra cả bốn. Với lời giải của chúng tôi thì đúng là như vậy.

</details>

Tiếp theo: [Bài 10, tìm lỗi](05_debugging.md)
