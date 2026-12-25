<!-- en: 998f108 -->
# Bài 5: giá của phép tính

Học xong bài này, bạn biết giá của từng phép toán, và ước lượng được diện tích cùng tốc độ của một công thức trước khi làm ra nó.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/05_arithmetic/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Người thiết kế giỏi nhìn vào `a * b + c` là nghĩ ngay "một khối to và một khối nhỏ". Muốn vậy, bạn phải có cảm giác về giá cả. Ta sẽ rèn cảm giác đó bằng cách tự tay làm một bộ cộng, rồi đo tất cả những phép toán còn lại.

## Full adder

Bạn thử cộng hai số nhị phân trên giấy và nhìn vào một cột. Có ba bit cần cộng: một bit của `a`, một bit của `b`, và bit nhớ từ bên phải sang. Kết quả từ 0 đến 3, cần hai bit để viết: bit tổng `s` nằm lại ở cột đó, bit nhớ `cout` chuyển sang bên trái.

```systemverilog
assign s    = a ^ b ^ cin;
assign cout = (a & b) | (a & cin) | (b & cin);
```

![Full adder ghép từ các cổng](../../01_hardware_thinking/images/full_adder_gates.svg)

*Hình 1. Full adder (bộ cộng đầy đủ). `s` bằng 1 khi có một hoặc ba đầu vào bằng 1, `cout` bằng 1 khi có ít nhất hai. Phần phía dưới chính là mạch hai trên ba ở bài 2.*

SKY130 có sẵn mạch này trong một cell duy nhất là `fa_1`, chiếm 20 micromet vuông.

## Bộ cộng ripple-carry

Muốn cộng nhiều bit, ta xếp các full adder thành hàng:

```systemverilog
module ripple #(parameter W = 16) (
  input  logic [W-1:0] a, b,
  output logic [W:0]   s
);
  logic [W:0] c;
  assign c[0] = 0;
  for (genvar i = 0; i < W; i++) begin : bits
    full_adder fa (.a(a[i]), .b(b[i]), .cin(c[i]), .s(s[i]), .cout(c[i+1]));
  end
  assign s[W] = c[W];
endmodule
```

Ở đây có hai thứ mới. `W` là parameter (thông số): một con số bạn chọn được cho mỗi lần dùng module. Nếu không chọn thì nó là 16, còn `ripple #(8) small (...)` đặt vào một bản 8 bit. Còn vòng `for` với `genvar` không lặp theo thời gian, mà đặt `W` bản của full adder cạnh nhau.

![Số nhớ chạy qua mọi bit](../../01_hardware_thinking/images/ripple.svg)

*Hình 2. Số nhớ phải đi qua từng full adder một thì bit cao nhất mới đúng. Vì số nhớ lan dần như gợn sóng nên mạch có tên ripple-carry.*

Bạn tổng hợp mạch này ở bốn độ rộng, cùng với một module chỉ viết `a + b`. Giới hạn 200 ns là rất thoải mái, nên Genus chỉ lo tiết kiệm diện tích. Cách viết `W=8` đặt giá trị cho thông số `W`, và mỗi giá trị cho ra một dòng. Chạy:

```bash
scripts/synth.sh labs/05_arithmetic/ripple.sv labs/05_arithmetic/add.sv W=8 W=16 W=32 W=64 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
ripple             W=8           200        153       6.78       8      0
ripple             W=16          200        313      13.77      16      0
ripple             W=32          200        633      27.73      32      0
ripple             W=64          200       1274      55.65      64      0
add                W=8           200        153       6.78       8      0
add                W=16          200        313      13.77      16      0
add                W=32          200        633      27.73      32      0
add                W=64          200       1274      55.65      64      0
```

Khi không bị ép về thời gian, `+` chính là bộ cộng ripple-carry. Số bit gấp đôi thì diện tích gấp đôi và độ trễ cũng gấp đôi.

## Bộ cộng nhanh hơn

27.7 ns cho 32 bit là chậm. Nhưng số nhớ không nhất thiết phải đi từng bước. Với mỗi nhóm bit, ta có thể tính trước xem nhóm đó sẽ tự sinh ra số nhớ hay chỉ chuyển tiếp số nhớ, không cần đợi số nhớ đến, và làm việc này song song cho mọi nhóm. Có nhiều cách sắp xếp như vậy, bạn không cần nhớ tên. Bạn chỉ viết `+`, còn giới hạn thời gian sẽ quyết định. Lệnh dưới đây tổng hợp cùng một bộ cộng với tám giới hạn thời gian, mất một hai phút. Bạn chạy thử:

```bash
scripts/synth.sh labs/05_arithmetic/add.sv W=32 30 15 8 5 4 3 2.5 2
```

![Diện tích và độ trễ của bộ cộng 32 bit](../../01_hardware_thinking/images/adder_tradeoff.svg)

*Hình 3. Tám dòng trong bảng của bạn vẽ thành hình: cùng một dòng code, tám phiên bản. Đi từ phải sang trái, bộ cộng nhanh lên 14 lần và lớn lên 2.8 lần.*

Bạn để ý hình dáng đường cong. Từ 30 xuống 2.5 ns, nhanh hơn mười một lần mà chỉ tốn khoảng gấp đôi diện tích. Riêng nửa nano giây cuối cùng lại tốn thêm 35%. Gần như mạch nào cũng vậy: những cải tiến đầu tiên thì rẻ, càng gần giới hạn thì càng phải trả nhiều để được rất ít. (Các điểm không nằm trên một đường trơn, vì công cụ tổng hợp phải dò tìm và không phải lúc nào cũng tìm ra lời giải tốt nhất.)

## Bộ nhân

Khi nhân trên giấy, bạn nhân từng chữ số rồi cộng các hàng lại. Ở hệ nhị phân, mỗi hàng chỉ là `a` hoặc 0:

![Nhân 13 với 11](../../01_hardware_thinking/images/multiply_by_hand.svg)

*Hình 4. Bốn bit nhân bốn bit: 16 cổng AND tạo ra các chữ số màu xám, sau đó ba phép cộng cho ra kết quả.*

Với W bit, ta có W hàng, mỗi hàng W bit, nên diện tích tăng theo bình phương độ rộng. Bạn tổng hợp một bộ nhân với ba độ rộng:

```bash
scripts/synth.sh labs/05_arithmetic/mul.sv W=8 W=16 W=32 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
mul                W=8           200       1380      11.94     145      0
mul                W=16          200       4911      30.12     489      0
mul                W=32          200      17317      58.48    1659      0
```

Độ rộng gấp đôi thì diện tích tăng khoảng 3.5 lần. Đó là lý do việc chọn số bit ở bài 4 quan trọng đến thế. Giảm từ 16 xuống 8 bit thì bộ cộng còn một nửa, nhưng bộ nhân còn chưa đến một phần ba. Các accelerator cho mạng nơ-ron dùng số 8 bit chủ yếu vì lý do này.

## Nhân với hằng số

Nếu đã biết trước một thừa số, phần lớn các hàng sẽ bằng 0 hoặc gộp lại được. `10 * a` là `8a + 2a`, chỉ gồm hai phép dịch và một bộ cộng, mà phép dịch thì chỉ là nối dây. `times.sv` nhân với thông số `K`. Bạn thử bốn hằng số:

```bash
scripts/synth.sh labs/05_arithmetic/times.sv K=10 K=100 K=255 K=256 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
times              K=10          200        297      12.55      19      0
times              K=100         200        603      15.03      32      0
times              K=255         200        358      10.63      46      0
times              K=256         200          0       0.07       0      0
```

255 có tám bit 1, nên có thể bạn nghĩ phải cần bảy phép cộng. Nhưng 255 là 256 - 1, và chỉ một phép trừ là xong. Còn 256 thì miễn phí. Bạn cứ viết `a * 100` rồi để công cụ tự tìm các phép cộng. Phần việc của bạn là chọn hằng số dễ chịu khi được chọn: chia cho 256 thay vì 250, làm bộ đệm dài 1024 thay vì 1000.

## Bảng giá

Mọi phép toán ở độ rộng 16 bit, không bị ép thời gian:

![Biểu đồ diện tích của từng phép toán](../../01_hardware_thinking/images/prices.svg)

*Hình 5. Diện tích các phép toán 16 bit. Thanh ghi được thêm vào để so sánh.*

| Phép toán | Diện tích, um<sup>2</sup> | Độ trễ, ns | Diện tích tăng theo độ rộng W |
|---|---|---|---|
| dịch một số bit cố định | 0 | 0 | |
| multiplexer hai đầu vào | 144 | 1.0 | W |
| `a == b` | 171 | 1.4 | W |
| `a < b` | 259 | 2.7 | W |
| `a + b`, `a - b` | 313 | 13.8 | W |
| thanh ghi | 320 | | W |
| `a << n`, `a >> n` | 405 | 1.8 | W × log W |
| `a / b` | 3477 | 113 | W<sup>2</sup> |
| `a * b` | 4911 | 30 | W<sup>2</sup> |

Bạn không cần nhớ số micromet vuông. Hãy nhớ các tỷ lệ:

- Bộ cộng và thanh ghi có giá ngang nhau.
- Một bộ nhân 16 bit bằng 16 bộ cộng.
- Nhân với hằng số thì rất rẻ, dịch số bit cố định thì miễn phí.

Phép chia khá bất ngờ. Nó nhỏ hơn bộ nhân, nhưng bạn nhìn độ trễ mà xem. Bên trong là một chuỗi 16 phép trừ, phép sau phải chờ dấu của phép trước. Không giới hạn thời gian nào làm cho nó nhanh lên được. Vì vậy, trong thiết kế thật không ai viết `/` cho hai tín hiệu. Người ta tính dần qua nhiều chu kỳ như ta sẽ làm ở phần E, hoặc đổi thuật toán để chỉ phải chia cho hằng số.

## Ước lượng trước

Đây là một ví dụ nhỏ, đúng kiểu bạn sẽ tính nhẩm trước một buổi họp. Có người cần khoảng cách giữa hai điểm nhưng không lấy căn, `(x1 - x2)² + (y1 - y2)²`, với tọa độ 16 bit.

- Hai phép trừ: 2 × 313, khoảng 600.
- Hai phép nhân 17 bit: nhỉnh hơn 2 × 4911 một chút, khoảng 11000.
- Một phép cộng 34 bit: khoảng 670.

Vậy tổng cộng cỡ 12000 micromet vuông, trong đó 90% là hai bộ nhân. Nếu thấy quá lớn thì ngồi nghĩ về các bộ cộng là vô ích. Bạn có thể dùng chung một bộ nhân trong hai chu kỳ, dùng ít bit hơn, hoặc hỏi xem `|x1 - x2| + |y1 - y2|` có dùng thay được không, vì công thức này không cần bộ nhân nào. Cả ba đều là những câu hỏi bình thường, và câu cuối thường được trả lời là có.

## Bài tập

### Bài tập 1: ước lượng rồi đo

**Yêu cầu.** Có người cần tính `y = 3 * a + b * c`, với ba đầu vào 8 bit. Đầu tiên bạn ước lượng diện tích trên giấy, sau đó kiểm tra lại.

1. Công thức cần những khối nào? Mỗi khối bao nhiêu bit? Lưu ý `3 * a` cũng là `2 * a + a`.
2. Tra diện tích trong các bảng của bài này rồi cộng lại. Trong đó có bộ nhân 8 bit (1380) và bộ cộng 16 bit (313). Với bộ cộng có độ rộng khác, bạn tính theo tỷ lệ: nửa số bit thì nửa diện tích.
3. Ghi con số của bạn ra.
4. Mở `labs/05_arithmetic/ex/estimate.sv`, thay `TODO` bằng công thức, rồi chạy:

```bash
scripts/sim.sh labs/05_arithmetic/ex/estimate.sv
scripts/synth.sh labs/05_arithmetic/ex/estimate.sv 200
```

Số 200 là giới hạn thời gian tính bằng ns. Giới hạn này dài đến mức Genus chỉ lo tiết kiệm diện tích, giống như trong các bảng.

**Hoàn thành khi** lệnh đầu báo `RESULT: PASS`, và ước lượng của bạn lệch không quá 30% so với cột `area um2`.

<details>
<summary>Lời giải</summary>

`b * c` là 1380. `3 * a` là một bộ cộng 8 hoặc 9 bit, khoảng 170. Tổng cuối có 17 bit, khoảng 330. Cộng lại khoảng 1900.

```systemverilog
// labs/05_arithmetic/ex/estimate.sv
module estimate (
  input  logic [7:0]  a, b, c,
  output logic [16:0] y
);
  assign y = 3 * a + b * c;
endmodule
```

Genus chỉ cần 1767, vì nó cộng gộp mọi hàng của phép nhân với hai số còn lại trong một lần, không cộng nối tiếp nhau. Ước lượng sát đến mức này là đủ để đưa ra quyết định.

</details>

### Bài tập 2: nhân 100 mà không dùng bộ nhân

**Yêu cầu.** Đầu vào `a` có 16 bit, đầu ra `y` bằng `100 * a`. Bạn được dùng `+`, `-` và phép dịch cố định như `a << 2`, nhưng không được dùng `*`. Tối đa 850 micromet vuông và 10 ns.

**Trước khi viết**, bạn tìm cách ghép số 100 từ các lũy thừa của hai (1, 2, 4, 8, 16, 32, 64, 128). Chẳng hạn 10 là 8 + 2, tức `(a << 3) + (a << 1)`. Bạn làm được với ít nhất mấy phép cộng?

**File:** `labs/05_arithmetic/ex/times100.sv`

**Chạy:**

```bash
scripts/sim.sh labs/05_arithmetic/ex/times100.sv
scripts/synth.sh labs/05_arithmetic/ex/times100.sv
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

100 = 64 + 32 + 4 cần hai phép cộng. Một cách khác là tính `3 * a` trước, rồi dùng nó cho 96 = 3 × 32.

</details>

<details>
<summary>Lời giải</summary>

Hai phép cộng là đủ. 100 là 96 + 4, và 96 là 3 × 32:

```systemverilog
// labs/05_arithmetic/ex/times100.sv
module times100 (
  input  logic [15:0] a,
  output logic [22:0] y
);
  logic [17:0] a3;                       // 3a
  assign a3 = a + (a << 1);
  assign y  = (a3 << 5) + (a << 2);      // 96a + 4a
endmodule
```

Viết 100 = 64 + 32 + 4, tức `(a << 6) + (a << 5) + (a << 2)`, cũng cần hai phép cộng. Một cách nữa là 25 × 4 với 25 = 5 × 5.

</details>

### Bài tập 3: tự làm một bộ cộng nhanh hơn

**Yêu cầu.** Bạn làm một bộ cộng 32 bit nhanh hơn bộ cộng ripple-carry. Ý tưởng là cắt thành bốn khối, mỗi khối 8 bit. Các khối phía trên chưa biết có số nhớ đi vào hay không, nên mỗi khối tính luôn cả hai trường hợp cùng lúc, một tổng với số nhớ 0 và một tổng với số nhớ 1, rồi chọn khi số nhớ đến nơi.

![Bộ cộng carry-select](../../01_hardware_thinking/images/carry_select.svg)

*Hình 6. Ba trong bốn khối. Mọi bộ cộng ripple làm việc cùng lúc, sau đó số nhớ chỉ còn phải đi qua các multiplexer.*

**Quy định:**

- Không dùng `+`. Bạn dùng module `ripple_cin` đã có sẵn trong file. Module này cộng hai số `W` bit và số nhớ `cin`, cho ra tổng `s` và số nhớ `cout`.
- Nhanh hơn 18 ns, tối đa 1200 micromet vuông.

**File:** `labs/05_arithmetic/ex/select_adder.sv`. Bạn chỉ sửa module `select_adder` ở đầu file.

**Chạy:**

```bash
scripts/sim.sh labs/05_arithmetic/ex/select_adder.sv
scripts/synth.sh labs/05_arithmetic/ex/select_adder.sv 200
```

Đừng quên số 200 ở dòng thứ hai. Với giới hạn dài như vậy, Genus sẽ giữ nguyên cấu trúc của bạn và không tự dựng bộ cộng khác.

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn bắt đầu với một khối cho các bit từ 0 đến 7:

```systemverilog
logic [7:0] s0, s1;
logic       c0, c1;
ripple_cin #(8) if0 (.a(a[7:0]), .b(b[7:0]), .cin(1'b0), .s(s0), .cout(c0));
ripple_cin #(8) if1 (.a(a[7:0]), .b(b[7:0]), .cin(1'b1), .s(s1), .cout(c1));
```

Sau đó hai multiplexer chọn tổng và số nhớ cho khối kế tiếp. Bạn có thể viết bốn lần với tên khác nhau, hoặc dùng vòng `for (genvar ...)` như trong `ripple.sv`. Trong vòng lặp, `a[8*i +: 8]` nghĩa là tám bit bắt đầu từ bit `8*i`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/05_arithmetic/ex/select_adder.sv
module select_adder (
  input  logic [31:0] a, b,
  output logic [32:0] s
);
  logic [4:0] c;                         // c[i] is the carry into block i
  assign c[0] = 0;

  for (genvar i = 0; i < 4; i++) begin : block
    logic [7:0] s0, s1;
    logic       c0, c1;
    ripple_cin #(8) if0 (.a(a[8*i +: 8]), .b(b[8*i +: 8]), .cin(1'b0), .s(s0), .cout(c0));
    ripple_cin #(8) if1 (.a(a[8*i +: 8]), .b(b[8*i +: 8]), .cin(1'b1), .s(s1), .cout(c1));
    assign s[8*i +: 8] = c[i] ? s1 : s0;
    assign c[i+1]      = c[i] ? c1 : c0;
  end
  assign s[32] = c[4];
endmodule
// W full adders with a carry input. Ready to use.
module ripple_cin #(parameter W = 8) (
  input  logic [W-1:0] a, b,
  input  logic         cin,
  output logic [W-1:0] s,
  output logic         cout
);
  logic [W:0] c;
  assign c[0] = cin;
  for (genvar i = 0; i < W; i++) begin : bits
    assign s[i]   = a[i] ^ b[i] ^ c[i];
    assign c[i+1] = (a[i] & b[i]) | (a[i] & c[i]) | (b[i] & c[i]);
  end
  assign cout = c[W];
endmodule
```

Mạch cần 1091 micromet vuông và 16.3 ns, so với 633 và 27.7 ns của bộ cộng ripple-carry: thêm 70% diện tích để nhanh gấp 1.7 lần. Khối thấp nhất đã biết sẵn số nhớ, nên bộ cộng thứ hai của nó không bao giờ được dùng và bị Genus bỏ đi.

Bây giờ bạn so với Hình 3. Bộ cộng Genus tự dựng cho giới hạn 15 ns chỉ có 901 micromet vuông, nhỏ hơn của bạn. Với phép cộng thì khó mà thắng được dấu `+`. Dù vậy, ý tưởng này vẫn đáng biết, vì bạn dùng được nó ở những chỗ công cụ không tự làm nổi: tính sớm cả hai đáp án có thể có, rồi chọn sau.

</details>

## Ôn tập thiết kế: phần A

Trước khi học tiếp, bạn hãy trả lời các câu sau như thể đồng nghiệp đang hỏi mình. Chỗ nào còn ngập ngừng, hãy xem lại bài ghi trong ngoặc.

1. Một mạch phải cộng 16 số. Khi nào bạn dùng 15 bộ cộng, khi nào dùng một? (1)
2. Bảng tổng hợp cho thấy 8 flip-flop trong một mạch đáng ra không có cái nào. Bạn tìm gì trong code? (2)
3. Độ trễ là 6 ns mà giới hạn là 5 ns. Bạn thay đổi được những gì, và công cụ đã thử những gì rồi? (3)
4. Một bộ lọc chạy đúng với mọi tín hiệu thử, trừ những tín hiệu to nhất. Bạn nghi ngờ điều gì đầu tiên? (4)
5. Bạn có thể giảm một nửa số bộ cộng hoặc một nửa số bộ nhân trong thiết kế. Cần biết điều gì để quyết định? (5)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Dùng 15 bộ cộng nếu mọi số có sẵn cùng lúc và chu kỳ nào cũng cần một tổng mới. Dùng một bộ nếu mỗi chu kỳ chỉ có một số đến, hoặc nếu có 16 chu kỳ cho mỗi tổng. Ở giữa hai trường hợp đó thì chọn hai hoặc bốn bộ.
2. Tìm một `if` thiếu `else` hoặc một `case` thiếu `default` trong `always_comb`, khiến đầu ra không được gán giá trị ở một nhánh nào đó. Tám phần tử kia là latch.
3. Công cụ đã thử cell lớn hơn và bộ cộng nhanh hơn. Bạn có thể giảm số bit, đổi công thức, hoặc chia việc ra hai chu kỳ.
4. Tràn số. Có một tổng nào đó thiếu bit, hoặc quay vòng ở chỗ đáng ra phải bão hòa.
5. Mỗi loại chiếm bao nhiêu phần tổng diện tích, và rộng bao nhiêu bit. Một bộ nhân 16 bit lớn bằng 16 bộ cộng, nên thường câu trả lời là bộ nhân.

</details>

Tiếp theo: phần B, bắt đầu với [Bài 6, flip-flop và clock](../02_time_and_state/01_flip_flops.md)
