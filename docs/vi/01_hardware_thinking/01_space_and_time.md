<!-- en: 998f108 -->
# Bài 1: không gian và thời gian

Học xong bài này, bạn sẽ hình dung được đoạn code mình sắp viết sẽ thành mạch như thế nào. Bạn cũng sẽ làm quen với lựa chọn đầu tiên mà người thiết kế nào cũng phải cân nhắc: tính tất cả cùng một lúc, hay tính dần từng bước.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/01_space_and_time/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Trước bài này, bạn cần học xong [phần Cơ bản](../00_basics/01_first_circuit.md), tức là đã biết `module`, `assign`, `always_ff` dùng để làm gì và đã chạy thử ModelSim, Genus. Từ đây trở đi, ta không bàn nhiều về cú pháp nữa mà tập trung vào hình dạng của mạch.

## Bài toán: cộng bốn số

Trong C, muốn cộng bốn số bạn chỉ cần viết:

```c
sum = a + b + c + d;
```

Bộ xử lý chỉ có một bộ cộng và phải dùng đến nó ba lần. Xen giữa các phép cộng là việc nạp lệnh và chuyển dữ liệu. Vì bộ cộng đã có sẵn trong máy nên người viết phần mềm chẳng bao giờ phải nghĩ xem nó tốn bao nhiêu.

Người thiết kế chip thì khác, vì ban đầu chưa có gì trong tay cả. Bạn phải tự quyết định đặt bao nhiêu bộ cộng, và mỗi bộ đều chiếm một phần diện tích chip. Đã đặt vào rồi thì bộ nào cũng chạy liên tục, kể cả khi bạn không cần đến kết quả.

![Bộ xử lý cộng lần lượt, mạch cộng song song](../../01_hardware_thinking/images/software_hardware.svg)

*Hình 1. Hai cách cộng bốn số. (a) Bộ xử lý dùng một bộ cộng ba lần. (b) Mạch có thể có ba bộ cộng, trong đó hai bộ đầu làm việc cùng lúc.*

## Cách 1: đổi diện tích lấy thời gian

File `labs/01_space_and_time/sum4_space.sv` mô tả đúng mạch ở Hình 1 (b):

```systemverilog
module sum4_space (
  input  logic [7:0] a, b, c, d,
  output logic [9:0] sum
);
  logic [8:0] left, right;

  assign left  = a + b;
  assign right = c + d;
  assign sum   = left + right;
endmodule
```

Đoạn này trông như một chương trình ngắn, nhưng bạn nên đọc nó như một danh sách linh kiện. Mỗi dấu `+` là một bộ cộng thật sự nằm trên chip. `left` và `right` là hai bó dây, mỗi bó gồm chín sợi. Còn `assign` là mối nối cố định giữa đầu ra của bộ cộng và bó dây.

Đã là danh sách linh kiện thì kê món nào trước cũng được. Bạn có thể đưa dòng tính `sum` lên đầu mà mạch không hề thay đổi. Nếu làm vậy trong C, chương trình sẽ sai ngay vì `left` lúc đó chưa có giá trị. Lát nữa ta sẽ thử.

## Cách 2: đổi thời gian lấy diện tích

Nếu bốn số không đến cùng lúc mà đến lần lượt từng số, ta chỉ cần một bộ cộng:

```systemverilog
module sum4_time (
  input  logic       clk,
  input  logic       start,   // 1 together with the first number
  input  logic [7:0] x,
  output logic [9:0] sum
);
  always_ff @(posedge clk)
    if (start) sum <= x;
    else       sum <= sum + x;
endmodule
```

Lúc này, mạch phải có chỗ để nhớ tổng đã cộng được đến đâu. Nhiệm vụ đó thuộc về thanh ghi (register), gồm một dãy flip-flop, mỗi flip-flop nhớ một bit. Cứ đến cạnh lên của clock `clk`, thanh ghi lại lấy giá trị ở đầu vào đưa sang đầu ra, rồi giữ nguyên cho đến cạnh lên tiếp theo.

![Ba bộ cộng, hoặc một bộ cộng kèm một thanh ghi](../../01_hardware_thinking/images/space_time.svg)

*Hình 2. (a) Cách 1 dùng ba bộ cộng và không cần nhớ gì. (b) Cách 2 dùng một bộ cộng, một thanh ghi để giữ tổng, và một multiplexer (bộ chọn) để bắt đầu tổng mới.*

Bạn thử lần theo vòng khép kín trong Hình 2 (b). Thanh ghi đưa `sum` sang bộ cộng, bộ cộng cộng thêm `x`, rồi kết quả quay về chờ sẵn ở đầu vào thanh ghi. Đến cạnh clock tiếp theo, kết quả này được ghi vào và một vòng mới lại bắt đầu.

![Tổng tăng dần sau mỗi cạnh clock](../../01_hardware_thinking/images/clock_steps.svg)

*Hình 3. `x` đổi giá trị ở khoảng giữa hai cạnh clock. Đến mỗi cạnh, thanh ghi lấy kết quả của bộ cộng.*

## Chạy thử cả hai mạch

Bây giờ ta cho hai mạch cùng cộng bốn số 10, 20, 30 và 40. Bạn chạy lệnh sau để mô phỏng:

```bash
scripts/sim.sh labs/01_space_and_time/tb_sum4.sv
```

```
time     x  start | sum_time   sum_space
20 ns   10    1   |    10        100
30 ns   20    0   |    30        100
40 ns   30    0   |    60        100
50 ns   40    0   |   100        100
RESULT: PASS
```

Ở mạch thứ nhất, `sum_space` bằng 100 ngay từ đầu. Ở mạch thứ hai, `sum_time` tăng dần và phải sau bốn cạnh clock mới lên đến 100.

Để xem kết quả này dưới dạng sóng, bạn chạy lại lệnh trên và thêm chữ `gui` vào cuối:

```bash
scripts/sim.sh labs/01_space_and_time/tb_sum4.sv gui
```

Các tín hiệu cần xem đã được thêm sẵn. Bạn chọn tab `Wave`, nhấn phím `f` để thu toàn bộ dạng sóng vào màn hình, rồi tìm bốn cạnh lên của `clk`:

![Dạng sóng của hai mạch](../../01_hardware_thinking/images/two_sums.png)

*Hình 4. Dạng sóng của hai mạch trong ModelSim. Trước cạnh clock đầu tiên, `sum_time` chưa có giá trị, vì thanh ghi chưa được ghi lần nào thì không ai biết bên trong đang chứa gì.*

**Thử ngay.** Đóng ModelSim, mở file `labs/01_space_and_time/sum4_space.sv` và chuyển dòng `assign sum = left + right;` lên trên hai dòng `assign` còn lại. Lưu file rồi chạy lại lệnh mô phỏng đầu tiên. Bạn sẽ nhận được đúng bảng kết quả cũ, vì thứ tự các dòng `assign` không làm mạch thay đổi.

## Mạch nào nhỏ hơn

Mạch thứ hai chỉ có một bộ cộng so với ba bộ của mạch đầu, nên có lẽ bạn nghĩ nó phải nhỏ hơn hẳn. Hãy ghi con số bạn đoán ra giấy, rồi tổng hợp cả hai để kiểm tra:

```bash
scripts/synth.sh labs/01_space_and_time/sum4_space.sv labs/01_space_and_time/sum4_time.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
sum4_space         -              10        465       9.04      24      0
sum4_time          -              10        463       7.32      39     10
```

Kết quả khá bất ngờ: hai mạch to gần bằng nhau. Trong 463 micromet vuông của mạch thứ hai, riêng thanh ghi đã chiếm 200. Với thư viện cell này, một flip-flop và một bộ cộng 1 bit có diện tích như nhau, đều là 20 micromet vuông. (Flip-flop ở Cơ bản 4 chiếm 28.8 vì có thêm chân reset.) Multiplexer cũng chiếm thêm một ít. Ta bớt được hai bộ cộng, nhưng lại phải bỏ ra chừng ấy diện tích cho phần mạch giúp dùng lại bộ cộng.

Vậy cách 2 có vô ích không? Nếu chỉ cộng bốn số thì đúng là chẳng lợi gì. Nhưng nếu phải cộng một trăm số, cách 1 cần tới 99 bộ cộng, trong khi cách 2 gần như giữ nguyên, chỉ cần thêm vài bit cho tổng. Nói cách khác, dùng lại chỉ có lợi khi khối được dùng lại đủ lớn, hoặc được dùng lại đủ nhiều lần. Bộ nhân rất lớn nên sớm đáng dùng chung, còn bộ cộng nhỏ thì phải dùng lại nhiều lần mới bõ.

| | Cách 1: không gian | Cách 2: thời gian |
|---|---|---|
| Số bộ cộng để cộng N số | N - 1 | 1 |
| Số chu kỳ clock cho một tổng | 1 | N |
| Có thể bắt đầu một tổng mới | ở mọi chu kỳ | cứ sau N chu kỳ |
| Các số được đưa vào | tất cả cùng lúc | mỗi chu kỳ một số |

Dòng cuối của bảng nhiều khi mới là yếu tố quyết định. Giả sử các số nằm trong một bộ nhớ mà mỗi chu kỳ chỉ đọc ra được một số, thì có đặt 99 bộ cộng cũng chỉ để ngồi chờ.

## Mọi thanh ghi cập nhật cùng một lúc

Ta làm thêm một thí nghiệm nữa. Trong C, muốn đổi chỗ hai biến, bạn phải mượn thêm một biến tạm:

```c
t = a;  a = b;  b = t;
```

Còn trong phần cứng, hai thanh ghi có thể đổi giá trị trực tiếp cho nhau:

```systemverilog
a <= b;
b <= a;
```

![Hai thanh ghi nối vòng với nhau](../../01_hardware_thinking/images/swap_registers.svg)

*Hình 5. Đầu ra của mỗi thanh ghi nối vào đầu vào của thanh ghi kia. Đến cạnh clock, cả hai cùng lấy giá trị đang có ở đầu vào.*

Làm được như vậy là vì cả hai thanh ghi đọc đầu vào ở cùng một thời điểm, khi đầu ra của chúng vẫn còn giữ giá trị cũ. Bạn chạy thử lệnh dưới đây và so sánh hai giá trị trước và sau cạnh clock:

```bash
scripts/sim.sh labs/01_space_and_time/swap.sv
```

Mũi tên `<=` có thể đọc là "đến cạnh clock thì nhận giá trị này". Bài 6 sẽ nói kỹ hơn về ký hiệu này.

## Ba câu hỏi trước khi viết code

Từ bây giờ, trước khi bắt tay vào bất kỳ thiết kế nào, bạn hãy tự hỏi ba câu:

1. **Mạch phải tính những gì?** Hãy đếm xem có bao nhiêu phép tính.
2. **Khi nào có đầu vào, và khi nào cần kết quả?** Trả lời được câu này, bạn sẽ biết mình có bao nhiêu chu kỳ để tính.
3. **Có thể dùng lại những gì?** Lấy số phép tính chia cho số chu kỳ, bạn sẽ ra số khối tính toán tối thiểu.

Áp dụng cho `sum4`: có tất cả ba phép cộng. Nếu phải xong trong một chu kỳ thì cần ba bộ cộng, còn nếu được phép dùng bốn chu kỳ thì một bộ là đủ.

## Bài tập

Nếu đây là lần đầu bạn làm bài tập của khóa học, hãy xem qua [Cơ bản 5](../00_basics/05_an_exercise.md) để biết cách làm. Các lệnh đều chạy từ thư mục `rtl_design`.

### Bài tập 1: đếm số khối tính toán (làm trên giấy)

Một mạch tính `y = (a + b) * (c + d)`, với bốn đầu vào đến cùng một lúc. Bạn chỉ cần giấy bút để trả lời ba câu sau:

1. Nếu chu kỳ clock nào cũng phải có một `y` mới, mạch cần bao nhiêu bộ cộng và bao nhiêu bộ nhân?
2. Nếu mỗi `y` được phép tính trong hai chu kỳ và ta dùng lại tối đa, mạch cần bao nhiêu bộ mỗi loại?
3. Trong trường hợp ở câu 2, giá trị nào phải được nhớ từ chu kỳ đầu sang chu kỳ sau?

<details>
<summary>Lời giải</summary>

1. Hai bộ cộng và một bộ nhân.
2. Một bộ cộng và một bộ nhân. Bộ cộng tính `a + b` ở chu kỳ đầu, rồi tính `c + d` ở chu kỳ sau. Riêng bộ nhân thì trường hợp nào cũng chỉ dùng một lần, nên không có gì để dùng chung.
3. Tổng `a + b`, được giữ trong một thanh ghi.

Khi chỉ dùng một bộ cộng, bạn còn phải thêm hai multiplexer để chọn đầu vào cho nó. Tính ra, thanh ghi và các multiplexer chiếm diện tích ngang với bộ cộng đã bớt được. Vì vậy, với các số 8 bit, làm như thế không có lợi.

</details>

### Bài tập 2: cộng tám số cùng một lúc

**Yêu cầu.** Mạch có tám đầu vào từ `a` đến `h`, mỗi đầu vào rộng 8 bit, và một đầu ra `sum` rộng 11 bit. Giống như `sum4_space`, mạch không dùng clock và lúc nào cũng cho sẵn kết quả. Ví dụ, khi cả tám đầu vào đều bằng 10 thì `sum` bằng 80.

**Trước khi viết code**, bạn hãy vẽ sơ đồ các bộ cộng. Thử tìm cách sắp xếp để số nào cũng chỉ phải đi qua nhiều nhất ba bộ cộng.

**File:** `labs/01_space_and_time/ex/sum8_space.sv`. Bạn thay dòng có chữ `TODO` bằng code của mình.

**Chạy:**

```bash
scripts/sim.sh labs/01_space_and_time/ex/sum8_space.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench sẽ thử 1000 tổng khác nhau.

<details>
<summary>Gợi ý</summary>

Bạn làm tương tự `sum4_space`, chỉ thêm một tầng cộng nữa. Tầng đầu cộng từng cặp để được bốn tổng, tầng thứ hai cộng tiếp thành hai tổng, và tầng cuối cho ra kết quả. Cứ qua một tầng, tổng lại rộng thêm một bit, lần lượt là 9, 10 và 11 bit.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/01_space_and_time/ex/sum8_space.sv
module sum8_space (
  input  logic [7:0]  a, b, c, d, e, f, g, h,
  output logic [10:0] sum
);
  logic [8:0] s1, s2, s3, s4;
  logic [9:0] t1, t2;

  assign s1  = a + b;
  assign s2  = c + d;
  assign s3  = e + f;
  assign s4  = g + h;
  assign t1  = s1 + s2;
  assign t2  = s3 + s4;
  assign sum = t1 + t2;
endmodule
```

Với cách sắp xếp này, số nào cũng chỉ đi qua ba bộ cộng. Nếu cộng nối đuôi nhau (`a + b`, rồi `+ c`, và cứ thế tiếp tục) thì hai số đầu tiên phải đi qua tới bảy bộ.

</details>

### Bài tập 3: tìm số lớn nhất tính đến hiện tại

**Yêu cầu.** Mạch này có clock, và mỗi chu kỳ nhận một số `x` mới. Đầu ra `max` là số lớn nhất đã nhận được kể từ khi `start` bằng 1. Mỗi lần `start` bằng 1 là bắt đầu một dãy số mới, khi đó `max` nhận luôn giá trị của `x`, bất kể trước đó đang là bao nhiêu.

| cạnh clock | `start` | `x` | `max` sau cạnh clock |
|---|---|---|---|
| 1 | 1 | 5 | 5 |
| 2 | 0 | 9 | 9 |
| 3 | 0 | 7 | 9 |
| 4 | 1 | 3 | 3 |

**File:** `labs/01_space_and_time/ex/running_max.sv`. Bạn sửa khối code nằm dưới chữ `TODO`.

**Chạy:**

```bash
scripts/sim.sh labs/01_space_and_time/ex/running_max.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench sẽ chạy 1000 chu kỳ.

<details>
<summary>Gợi ý</summary>

Bạn có thể bắt đầu từ `sum4_time`. Trong mạch đó, thanh ghi nhận giá trị mới ở mọi chu kỳ. Còn ở bài này, thanh ghi chỉ nên nhận `x` trong một số chu kỳ thôi, vậy đó là những chu kỳ nào? Trong `always_ff`, thanh ghi nào không được gán thì tự giữ giá trị cũ, nên bạn không cần viết `else`. Biểu thức `x > max` dùng để so sánh hai số, còn `||` nghĩa là "hoặc".

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/01_space_and_time/ex/running_max.sv
module running_max (
  input  logic       clk,
  input  logic       start,
  input  logic [7:0] x,
  output logic [7:0] max
);
  always_ff @(posedge clk)
    if (start || x > max) max <= x;
endmodule
```

Mạch gồm ba phần: một bộ so sánh, một thanh ghi, và một multiplexer để chọn giữa giữ giá trị cũ và nhận giá trị mới.

</details>

Tiếp theo: [Bài 2, mạch tổ hợp](02_combinational.md)
