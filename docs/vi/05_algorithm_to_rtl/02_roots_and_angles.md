<!-- en: 998f108 -->
# Bài 21: căn bậc hai và góc

Học xong bài này, bạn tính được những hàm không phải là phép cộng hay phép nhân, và biết chọn giữa phiên bản nhỏ và phiên bản nhanh của một vòng lặp.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/21_roots_and_angles/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Không có cổng nào tính căn bậc hai, cũng không có cổng nào tính sin. Trên máy tính, bạn gọi `sqrt(x)` rồi thôi. Ở đây bạn sẽ tự dựng cả hai, và rốt cuộc chúng chỉ cần phép dịch, phép cộng và phép so sánh.

Mẹo thì luôn như nhau: thay vì tính ra kết quả, ta đi **tìm** nó, từng bit một.

## Đoán rồi kiểm tra

Căn bậc hai của một số 16 bit có 8 bit. Ta bắt đầu từ bit cao nhất. Bit này có thể bằng 1 không? Nếu bằng 1 thì căn ít nhất là 128, tức x phải ít nhất là 128². Nếu đúng vậy, ta giữ số 1. Rồi đến bit kế tiếp, 64, và cứ thế tiếp tục. Sau 8 câu hỏi là có kết quả.

Với x = 20000, những câu hỏi đầu tiên là:

| bit | đoán | đoán² | đủ nhỏ không? | căn đến lúc này |
|---|---|---|---|---|
| 128 | 128 | 16384 | có | 128 |
| 64 | 192 | 36864 | không | 128 |
| 32 | 160 | 25600 | không | 128 |
| 16 | 144 | 20736 | không | 128 |
| 8 | 136 | 18496 | có | 136 |

Bạn tự làm ba dòng cuối. (Kết quả là 141.)

Đây chính là `sqrt_try.sv`: mỗi chu kỳ một câu hỏi. Bạn mở file ra và tìm chỗ đoán, phép nhân, và thanh ghi có một số 1 duy nhất dời dần sang phải.

## Bỏ bộ nhân đi

Dùng cả một bộ nhân chỉ để kiểm tra một lần đoán sao? Ta quay lại bước 1 của phương pháp và xem lại thuật toán.

Khi thử một bit mới b, căn đến lúc này là r, và ta muốn biết (r + b)² ≤ x có đúng không. Khai triển ra: r² + 2·r·b + b² ≤ x. Ta đã biết r² từ vòng trước. Vậy ta giữ phần dư x - r² trong một thanh ghi, và chỉ còn phải hỏi: 2·r·b + b² ≤ phần dư?

b là lũy thừa của hai, nên 2·r·b là một phép dịch, còn b² là một số 1 duy nhất. Không còn phép nhân nào.

Bạn có thể viết ra giống phép chia dài hồi tiểu học. Mỗi vòng ta hạ xuống hai bit của x, vì bình phương có số chữ số gấp đôi căn của nó:

![Căn của 105, từng chữ số một](../../05_algorithm_to_rtl/images/sqrt_digits.svg)

*Hình 1. Căn của 105 là 10 (nhị phân 1010), dư 5. Mỗi vòng, câu hỏi là: phần dư có ít nhất bằng "căn đến lúc này, viết thêm 01 phía sau" không?*

Trước khi đọc tiếp, bạn thử trên giấy với x = 150. Căn là 12, dư 6.

Trong phần cứng, mỗi vòng cần một phép trừ và một multiplexer:

![Một vòng của phép tính căn](../../05_algorithm_to_rtl/images/sqrt_datapath.svg)

*Hình 2. Nếu hiệu không âm, nó trở thành phần dư mới và bit mới của căn là 1. Nếu âm, phần dư giữ nguyên và bit đó là 0.*

Đây là `sqrt.sv`. Bạn chạy testbench cho cả hai phiên bản, nó so sánh chúng trên 6000 số:

```bash
scripts/sim.sh labs/21_roots_and_angles/tb_sqrt.sv
```

```
sqrt_try:    result after 9 cycles
sqrt, K = 1: result after 9 cycles
sqrt, K = 2: result after 5 cycles
sqrt, K = 4: result after 3 cycles
sqrt, K = 8: result after 2 cycles
RESULT: PASS
```

## Trải vòng lặp ra

K là gì? Vòng lặp có 8 vòng. Với K = 1, có phần cứng cho một vòng và nó được dùng 8 lần. Nhưng chẳng ai bắt bạn phải đặt thanh ghi sau mỗi vòng. Với K = 2, hai vòng nối liền nhau và làm việc trong cùng một chu kỳ. Với K = 8, mọi vòng đều có mặt trong phần cứng và vòng lặp biến mất. Cách làm này gọi là unrolling (trải vòng lặp). Trong code, đó là một vòng `for` nằm trong `always_comb`, và công cụ tạo cho mỗi vòng một bản sao phần cứng.

Bạn nghĩ diện tích và độ trễ sẽ ra sao? K = 8 có lớn gấp tám lần K = 1 không? Tổng hợp tất cả:

```bash
scripts/synth.sh labs/21_roots_and_angles/sqrt_try.sv 10
scripts/synth.sh labs/21_roots_and_angles/sqrt.sv K=1 K=2 K=4 K=8 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
sqrt_try           -              10       1926       6.79     210     34
sqrt               K=1            10       1619       7.17     183     38
sqrt               K=2            10       1877       9.27     232     37
sqrt               K=4            10       2419       9.99     338     36
sqrt               K=8            10       5796      10.00     999     35
```

Phiên bản không có bộ nhân nhỏ hơn 16%. Như vậy cũng tốt, nhưng khi chỉ có 8 bit thì chênh lệch chưa lớn.

Phần trải vòng lặp thú vị hơn. K = 4 có phần cứng cho bốn vòng mà chỉ lớn bằng 1.5 lần K = 1. Các thanh ghi và bộ điều khiển chỉ cần một bộ, và chúng chiếm phần lớn thiết kế nhỏ. Đổi lại, bạn có kết quả sau 3 chu kỳ thay vì 9.

K = 8 thì khác. Cả tám phép trừ nối tiếp nhau phải nằm vừa trong 10 ns, nên Genus buộc phải dùng những cổng lớn và nhanh. Diện tích vọt lên, mà chỉ bớt được một chu kỳ. Ta so các phiên bản bằng diện tích × số chu kỳ, tức giá của một kết quả:

| | số chu kỳ | diện tích | diện tích × chu kỳ |
|---|---|---|---|
| K = 1 | 9 | 1619 | 14600 |
| K = 2 | 5 | 1877 | 9400 |
| K = 4 | 3 | 2419 | 7300 |
| K = 8 | 2 | 5796 | 11600 |

Thường thì điểm tốt nhất nằm ở giữa như thế này, chỗ mà phần logic vừa vặn lấp đầy chu kỳ clock mà chưa phải gắng sức. Dĩ nhiên, nếu bạn chỉ thỉnh thoảng mới cần tính căn thì K = 1 vẫn là lựa chọn đúng.

## Xoay một mũi tên

Hàm thứ hai là sin. Cách hay nghĩ đến là dùng bảng tra, nhưng bảng lớn lên rất nhanh, hoặc dùng đa thức, nhưng đa thức cần bộ nhân. Vào những năm 1950, Jack Volder cần tính sin cho máy tính dẫn đường của một chiếc máy bay và tìm ra cách tốt hơn. Nó tên là CORDIC, và máy tính bỏ túi đã dùng nó suốt nhiều chục năm.

Bạn hình dung một mũi tên dài 1. Nếu nó hướng lên theo một góc, đầu mũi tên nằm ở x = cos và y = sin của góc đó. Vậy nếu xoay được mũi tên theo một góc cho trước, bạn có cả hai.

Bình thường, xoay mũi tên một góc cần bốn phép nhân. Nhưng với vài góc đặc biệt thì rất rẻ:

- x mới = x - y / 2^i
- y mới = y + x / 2^i

Phép này xoay mũi tên đi một góc có tang bằng 1 / 2^i: 45° với i = 0, 26.57° với i = 1, 14.04° với i = 2, và cứ thế tiếp tục. Chia cho 2^i là phép dịch.

Bây giờ ta tìm góc theo đúng cách đã tìm căn. Xoay 45°. Quá tay? Vậy xoay ngược lại 26.57°. Chưa tới? Xoay tiếp 14.04°. Mỗi bước nhỏ bằng khoảng một nửa bước trước, nên ta tiến ngày càng gần:

![Mũi tên xoay đến 30 độ](../../05_algorithm_to_rtl/images/cordic_turn.svg)

*Hình 3. Đường đi đến 30°. Sau ba lần xoay, mũi tên ở 32.47°.*

Còn một chi tiết. Mỗi lần xoay rẻ tiền này cũng làm mũi tên dài thêm một chút, như bạn thấy ở Hình 3. Nhưng lúc nào ta cũng xoay đúng từng ấy góc, chỉ khác chiều, nên sau tất cả các bước nó luôn dài ra 1.64676 lần. Vậy ta bắt đầu với mũi tên dài 1 / 1.64676 = 0.60725, và cuối cùng nó dài đúng 1. Bù trước bằng một hằng số thì chẳng tốn gì.

![Một vòng của CORDIC](../../05_algorithm_to_rtl/images/cordic_datapath.svg)

*Hình 4. Ba thanh ghi, ba bộ cộng, hai bộ dịch và một bảng nhỏ. `z` là phần góc còn thiếu.*

Bạn mở `cordic.sv` và tìm các bộ phận này. Các số ở dạng dấu phẩy tĩnh: 16384 nghĩa là 1.0, và góc 32768 sẽ là 180°. Bên trong có thêm ba bit nữa, với lý do bạn đã biết từ bài tập cuối của bài 20.

Chạy testbench. Nó so 4682 góc với sin và cos của chương trình mô phỏng:

```bash
scripts/sim.sh labs/21_roots_and_angles/tb_cordic.sv
```

```
  0 degrees: cosine  16384, sine      1, after 16 cycles
 30 degrees: cosine  14190, sine   8191
-45 degrees: cosine  11585, sine -11585
 90 degrees: cosine      1, sine  16384
largest error: 1.91 of 16384
RESULT: PASS
```

Khác với những lần trước, ở đây ta không đòi kết quả bằng đúng giá trị chính xác. Giá trị của sin gần như không bao giờ nằm vừa khít trong 16 bit, nên đặc tả phải nêu rõ sai số cho phép. Testbench cho phép 3 trên 16384, chưa đến 0.02%.

Bạn đoán xem nó lớn thế nào so với mạch tính căn? Tổng hợp thử:

```bash
scripts/synth.sh labs/21_roots_and_angles/cordic.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
cordic             -              10       5962      10.00     803     63
```

Nó lớn gấp 3.7 lần mạch tính căn. Các số dài hơn (19 bit), có ba bộ cộng thay vì một, và `x >>> i` với `i` thay đổi là một mạch thật sự: mỗi bit cần một multiplexer 15 đầu vào. Trong mạch tính căn, mọi phép dịch đều đi một khoảng cố định, nên chỉ là dây.

Có hai tính chất khiến loại thuật toán này được ưa chuộng trong chip. Thứ nhất, mỗi vòng cho thêm khoảng một bit chính xác, nên bạn quyết định độ chính xác bằng cách chọn số vòng. Thứ hai, cùng một mạch làm được nhiều việc: nếu xoay mũi tên cho đến khi y bằng 0, bạn được độ dài và góc của nó. Đó là bài tập 3.

## Bài tập

### Bài tập 1: số vòng và số chu kỳ (trên giấy)

1. Tìm căn của 200 bằng phương pháp ở Hình 1. Phần dư là bao nhiêu?
2. Bạn cần căn của một số 32 bit. Kết quả có bao nhiêu bit, và cần bao nhiêu vòng?
3. Một thiết kế cần mỗi 4 chu kỳ một căn, nhưng `sqrt.sv` với K = 2 mất 5 chu kỳ vì còn phải lưu đầu vào. Nêu hai cách để đạt 4 chu kỳ.
4. CORDIC với 15 vòng có sai số dưới 2 trên 16384. Một trò chơi chỉ cần sin với 8 bit. Bạn thử bao nhiêu vòng trước tiên?

<details>
<summary>Lời giải</summary>

1. 200 là 11 00 10 00. Vòng 1: 3 ≥ 1, chữ số 1, dư 2. Vòng 2: 1000 = 8 ≥ 101 = 5, chữ số 1, dư 3. Vòng 3: 1110 = 14 ≥ 1101 = 13, chữ số 1, dư 1. Vòng 4: 100 = 4 ≥ 11101 = 29? Không, chữ số 0, dư 4. Căn là 1110 = 14, và 14² + 4 = 200.
2. 16 bit, 16 vòng.
3. K = 4 cần 3 chu kỳ, nếu clock cho phép. Hoặc giữ K = 2 và nhận đầu vào tiếp theo ngay trong vòng cuối của căn trước đó, như `fir_serial` ở bài 19 đã làm. Khi đó cứ 4 chu kỳ có một kết quả, dù mỗi kết quả mất 5. Dùng hai bản K = 1 thay phiên nhau thì vẫn chậm: 9 chu kỳ chia 2.
4. Mỗi vòng cho khoảng một bit, vậy thử 8 hoặc 9. Sau đó kiểm tra lại bằng mô hình.

</details>

### Bài tập 2: phép chia

**Yêu cầu.** Bạn làm một bộ chia cho ra thương và số dư, theo đúng cách đã học ở trường: hạ chữ số tiếp theo xuống, rồi xem b có vừa không.

| a | b | q | r |
|---|---|---|---|
| 100 | 7 | 14 | 2 |
| 65535 | 255 | 257 | 0 |
| 5 | 9 | 0 | 5 |

Ở hệ nhị phân còn dễ hơn ở trường, vì b chỉ vừa một lần hoặc không vừa. Đây là 13 / 3, tức 1101 / 11:

| vòng | số dư kèm chữ số tiếp theo của a | 3 có vừa không? | chữ số của q | số dư mới |
|---|---|---|---|---|
| 1 | 0, rồi 1: 1 | không | 0 | 1 |
| 2 | 1, rồi 1: 11 = 3 | có | 1 | 0 |
| 3 | 0, rồi 0: 0 | không | 0 | 0 |
| 4 | 0, rồi 1: 1 | không | 0 | 1 |

q là 0100 = 4, dư 1.

**Quy định.**

- `a` có 16 bit, `b` có 8 bit và không bao giờ bằng 0.
- `in_ready`, `in_valid` và `out_valid` hoạt động như trong `sqrt.sv`. Sau khi bắt đầu, `a` và `b` có thể thay đổi, nên bạn phải lưu lại những gì cần dùng.
- Kết quả có sau tối đa 18 chu kỳ.
- Code không có `/`, `%` hay `*`.
- Tối đa 2000 micromet vuông và 10 ns.

**Trước khi viết**, bạn vẽ một vòng như ở Hình 2. Số dư có bao nhiêu bit, và khi kèm chữ số tiếp theo thì có bao nhiêu bit?

**File:** `labs/21_roots_and_angles/ex/divide.sv`. Bạn có thể bắt đầu bằng cách chép bộ điều khiển của `sqrt.sv`.

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/21_roots_and_angles/ex/divide.sv
scripts/synth.sh labs/21_roots_and_angles/ex/divide.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Số dư luôn nhỏ hơn b, nên thanh ghi 8 bit là đủ. Thêm chữ số tiếp theo ở phía sau thì thành 9 bit.

</details>

<details>
<summary>Gợi ý 2</summary>

Mỗi vòng, `a` mất một chữ số ở bên trái và `q` được thêm một chữ số ở bên phải. Một thanh ghi dịch 16 bit lo được cả hai.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/21_roots_and_angles/ex/divide.sv
module divide (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] a,
  input  logic [7:0]  b,
  output logic        out_valid,
  output logic [15:0] q,
  output logic [7:0]  r
);
  logic [7:0] br;
  logic [8:0] part;                     // the remainder with the next digit behind it
  logic [3:0] n;
  logic       run, last, fits;

  assign last     = run && (n == 15);
  assign in_ready = !run;
  assign part     = {r, q[15]};         // q holds the unused digits of a on the left
  assign fits     = part >= br;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      q  <= a;
      br <= b;
      r  <= 0;
      n  <= 0;
    end else if (run) begin
      r <= fits ? part - br : part;
      q <= {q[14:0], fits};             // a digit of a goes out, a digit of the result comes in
      n <= n + 1;
    end
endmodule
```

Chúng tôi được 1624 micromet vuông. Con số này chỉ bằng khoảng một phần ba bộ nhân 16 bit, nhưng phải mất 17 chu kỳ. Đó là lý do bộ xử lý cộng trong một chu kỳ, còn phép chia thì bắt bạn chờ.

</details>

### Bài tập 3: độ dài của mũi tên

**Yêu cầu.** Một cần điều khiển cho ra x và y, đều từ -511 đến 511. Bạn cần độ dài sqrt(x² + y²). Hãy dùng CORDIC theo chiều ngược lại: xoay mũi tên cho đến khi y gần bằng 0. Khi đó x là độ dài nhân với hệ số đã biết.

| x | y | độ dài |
|---|---|---|
| 300 | 400 | 500 |
| -5 | 0 | 5 |
| 511 | 511 | 722.7, vậy 722 hoặc 723 |

**Quy định.**

- Kết quả được sai nhiều nhất là 1.
- Kết quả có sau tối đa 12 chu kỳ. Handshake giống trong `cordic.sv`.
- Bạn được dùng một dấu `*`, và chỉ nhân với hằng số.
- Tối đa 5000 micromet vuông và 10 ns.

**Trước khi viết**, bạn trả lời các câu hỏi sau. Vì sao không cần `z` và bảng góc? Điều gì cho biết chiều của lần xoay kế tiếp? Bạn làm gì với những mũi tên hướng sang trái? Trước khi bù hệ số, x có thể lớn đến đâu?

**File:** `labs/21_roots_and_angles/ex/length.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/21_roots_and_angles/ex/length.sv
scripts/synth.sh labs/21_roots_and_angles/ex/length.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Nếu y dương thì xoay xuống: x cộng thêm y / 2^i, y trừ đi x / 2^i. Nếu y âm thì ngược lại. Mũi tên (-x, y) dài bằng (x, y), nên ngay từ đầu bạn lấy giá trị tuyệt đối của x.

</details>

<details>
<summary>Gợi ý 2</summary>

Ở bước cuối, nhân với 0.60725. Viết thành hằng số có 9 bit sau dấu phẩy thì đó là 311 / 512. Nếu vài kết quả sai hơn 1 một chút, bạn cho x và y thêm bit sau dấu phẩy. Chúng tôi cần ba bit.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/21_roots_and_angles/ex/length.sv
module length (
  input  logic              clk, rst_n,
  input  logic              in_valid,
  output logic              in_ready,
  input  logic signed [9:0] x, y,        // -511 to 511
  output logic              out_valid,
  output logic [9:0]        len
);
  logic signed [14:0] a, b, as, bs;      // the arrow: 11 bits before the point, 3 after it, and the sign
  logic        [2:0]  i;
  logic               run, last;
  logic        [23:0] scaled;

  assign last     = run && (i == 7);
  assign in_ready = !run;
  assign as       = a >>> i;
  assign bs       = b >>> i;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      a <= (x < 0) ? -(x <<< 3) : x <<< 3;       // turned to the right half, the length stays
      b <= y <<< 3;
      i <= 0;
    end else if (run) begin
      if (b >= 0) begin a <= a + bs;  b <= b - as; end    // turn towards b = 0
      else        begin a <= a - bs;  b <= b + as; end
      i <= i + 1;
    end

  assign scaled = $unsigned(a) * 311 + 2048;     // 311/512 = 0.6074, and 1/8 for the three extra bits
  assign len    = scaled[21:12];
endmodule
```

Chúng tôi được 4188 micromet vuông, và sai số lớn nhất là 0.82. Khi chỉ có hai bit sau dấu phẩy thay vì ba, vài kết quả sai hơn 1. Những chuyện như vậy không đoán được, nên bạn hãy thử trong mô phỏng hoặc trên mô hình.

</details>

Tiếp theo: [Bài 22, nhân ma trận](03_matrix.md)
