<!-- en: 998f108 -->
# Bài 4: biểu diễn số

Học xong bài này, bạn biết chọn độ rộng cho từng tín hiệu, làm việc được với số âm và số lẻ, và nhận ra những lỗi sinh ra khi chọn sai.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/04_numbers/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Trong C, bạn viết `int` rồi khỏi phải nghĩ thêm. Trong phần cứng, mỗi bit là một sợi dây, một flip-flop và một mẩu của bộ cộng, nên ta luôn dùng càng ít bit càng tốt. Vì thế, bạn phải tự biết mỗi con số có thể lớn đến đâu.

## Kết quả lớn dần thế nào

| Phép tính | Số bit của kết quả | Ví dụ với đầu vào 8 bit |
|---|---|---|
| `a + b` | nhiều hơn đầu vào rộng nhất một bit | 255 + 255 = 510, 9 bit |
| tổng của N số | thêm log<sub>2</sub> N bit, làm tròn lên | bốn số: 10 bit |
| `a * b` | tổng hai độ rộng | 255 × 255 = 65025, 16 bit |
| `a - b` | thêm một bit, và có thể âm | từ -255 đến 255, 9 bit có dấu |

Khi chưa chắc, bạn cứ tính giá trị lớn nhất và nhỏ nhất có thể xảy ra. Mất một phút mà tránh được cả ngày đi tìm lỗi.

## Bit nhớ biến mất

Trung bình của 200 và 100 là bao nhiêu? `labs/04_numbers/average.sv` tính theo bốn cách:

```systemverilog
assign y1  = (a + b) >> 1;           // a, b and y1 have 8 bits
assign y2  = (a + b) / 2;
assign sum = a + b;                  // sum has 9 bits
assign y3  = sum >> 1;
assign y4  = (9'(a) + b) >> 1;
```

Ở dòng cuối, `9'(a)` mở rộng `a` thành 9 bit trước khi cộng.

Bạn chạy thử rồi so từng `y` với cột cuối cùng:

```bash
scripts/sim.sh labs/04_numbers/average.sv
```

```
 10 and  20: y1 =  15   y2 =  15   y3 =  15   y4 =  15   expected  15
100 and 150: y1 = 125   y2 = 125   y3 = 125   y4 = 125   expected 125
200 and 100: y1 =  22   y2 = 150   y3 = 150   y4 = 150   expected 150
255 and 255: y1 = 127   y2 = 255   y3 = 255   y4 = 255   expected 255
```

`y1` vẫn đúng cho đến khi tổng vượt quá 255. Sau đó nó sai bét, mà không công cụ nào lên tiếng.

![Bit thứ chín bị mất](../../01_hardware_thinking/images/lost_carry.svg)

*Hình 1. 200 + 100 cần chín bit. Khi chỉ có tám bit thì còn lại 44, chia đôi thành 22.*

SystemVerilog tính một biểu thức theo độ rộng của tín hiệu rộng nhất trong đó, kể cả tín hiệu bên trái dấu `=`. Ở dòng đầu, mọi thứ đều là tám bit nên phép cộng cũng chỉ có tám bit, và bit nhớ đã mất trước khi dịch. Dòng thứ hai đúng là nhờ may: số `2` viết trơn được tính là số 32 bit, kéo cả biểu thức lên thành 32 bit. (Số `1` ở dòng đầu cũng có 32 bit nhưng không giúp được gì. Số đứng sau phép dịch chỉ cho biết dịch bao xa, không được tính vào độ rộng.)

Đừng trông chờ vào may mắn. Bạn hãy đặt một tín hiệu riêng cho tổng với độ rộng đúng như ở `y3`, hoặc nới rộng một đầu vào bằng phép ép kiểu như ở `y4`.

## Số âm

Lấy bốn bit làm ví dụ. Bình thường, bit cao nhất có giá trị 8. Với số có dấu, ta cho bit đó giá trị -8, các bit khác giữ nguyên. Vậy `1011` là -8 + 2 + 1 = -5. Cách biểu diễn này gọi là số bù hai (two's complement).

![Các số bốn bit xếp trên vòng tròn](../../01_hardware_thinking/images/number_circle.svg)

*Hình 2. 16 tổ hợp của bốn bit. Số màu xám ở ngoài: đọc như số không dấu. Số sát vòng tròn: đọc như số có dấu. Trong cả hai cách đọc, cộng 1 là đi một bước theo chiều kim đồng hồ.*

Điều hay của vòng tròn này là bộ cộng không cần biết bạn dùng cách đọc nào. Bộ cộng chỉ đi vòng quanh, còn gọi một vị trí là 11 hay -5 là việc của bạn. Vì vậy, một bộ cộng dùng được cho cả số không dấu lẫn số có dấu. Phép trừ cũng thế: muốn có `-b`, bạn đảo mọi bit rồi cộng 1. Đó chính là mẹo ở bài tập cuối của bài trước.

Những việc phải phân biệt là so sánh, nhân, nới rộng một số và dịch phải. Khi đó, bạn phải khai báo cho công cụ biết tín hiệu là số có dấu:

```systemverilog
input logic signed [7:0] a       // -128 to 127
```

| | Không dấu | Có dấu |
|---|---|---|
| Nới rộng | thêm số 0 vào đầu | lặp lại bit cao nhất |
| Chia cho 4 bằng phép dịch | `>> 2` | `>>> 2`, lặp lại bit cao nhất |

## Quy tắc hay gây lỗi

Chỉ cần một số trong biểu thức là số không dấu thì SystemVerilog coi tất cả là không dấu. `signs.sv` cộng `a` có dấu với `u` không dấu:

```systemverilog
assign good  = a + b;                      // both signed
assign bad   = a + u;                      // u is unsigned
assign fixed = a + $signed({1'b0, u});     // a 0 in front, then call it signed
```

Bạn chạy thử và để ý dòng thứ hai, nơi `a` là số âm:

```bash
scripts/sim.sh labs/04_numbers/signs.sv
```

```
a =   20, b = u =   5:  good =   25  bad =   25  fixed =   25  sra =    5  srl =    5
a =  -20, b = u =   5:  good =  -15  bad =  241  fixed =  -15  sra =   -5  srl =   59
a = -128, b = u = 100:  good =  -28  bad =  228  fixed =  -28  sra =  -32  srl =   32
```

Với số dương thì mọi thứ đều đúng, nên nếu kiểm tra qua loa bạn sẽ chẳng phát hiện gì. Khi `a = -20`, tổng lại thành 241. Lý do là `a` bị nới rộng bằng các số 0 như số không dấu, và biến thành 236. Hai cột cuối cho thấy phép dịch: `>>>` cho ra -5, còn `>>` cho ra 59.

Vì vậy, đừng để số có dấu và không dấu lẫn vào nhau. Nếu buộc phải dùng chung, bạn thêm một số 0 vào đầu số không dấu để nó không thể bị hiểu nhầm là số âm, rồi chuyển bằng `$signed`.

## Khi quá lớn: quay vòng hay bão hòa

Có lúc bạn không có thêm bit nào để dùng. Một mẫu âm thanh rộng 16 bit, và tổng của hai mẫu cũng phải vừa trong 16 bit. Bạn có hai lựa chọn:

![Quay vòng và bão hòa](../../01_hardware_thinking/images/wrap_saturate.svg)

*Hình 3. Kết quả 8 bit có dấu khi tổng quá lớn. (a) Cứ bỏ các bit thừa: 128 biến thành -128. (b) Bão hòa: dừng lại ở số lớn nhất.*

Quay vòng (wrap) không tốn gì, và đúng là thứ ta cần cho bộ đếm và địa chỉ. Nhưng với âm thanh, hình ảnh hay trọng số của mạng nơ-ron, nó biến một lần tràn nhỏ thành sai số tệ nhất có thể. Bão hòa (saturate) tốn thêm vài cổng nhưng giữ cho thiệt hại ở mức nhỏ. Bạn sẽ tự làm mạch này ở bài tập 2.

## Số lẻ

Giả sử bạn cần tính 0.7071 × `x`. Một bộ tính dấu phẩy động sẽ lớn hơn tất cả những gì có trong khóa học này. Thay vào đó, ta nhân với một số nguyên rồi dịch:

0.7071 × x ≈ (181 × x) / 256

181 là 0.7071 × 256 sau khi làm tròn. Cách này gọi là dấu phẩy tĩnh (fixed point): ta tính bằng số nguyên và tự nhớ rằng dấu phẩy nằm đâu đó ở giữa. Phần cứng không hề biết đến dấu phẩy ấy.

![Một số dấu phẩy tĩnh](../../01_hardware_thinking/images/fixed_point.svg)

*Hình 4. Tám bit với dấu phẩy ở giữa. Các bit sau dấu phẩy có giá trị 1/2, 1/4, 1/8 và 1/16.*

`scale.sv` có một thông số `F` là số bit sau dấu phẩy:

```systemverilog
localparam logic signed [F:0] K = $rtoi(0.70710678 * (1 << F) + 0.5);
assign p = x * K + (1 << (F - 1));    // add one half, so that the shift rounds
assign y = p >>> F;
```

Dòng đầu trông đáng sợ hơn thực tế. `localparam` đặt tên cho một hằng số, ở đây là `K`. `1 << F` là 2 mũ `F`, còn `$rtoi` cắt bỏ phần lẻ để được số nguyên. Vậy với `F` = 8 thì `K` là 181. Phần mềm tính sẵn giá trị này trước khi tạo mạch, nên nó không tốn cổng nào.

Bỏ bớt bit bằng phép dịch thì luôn làm tròn xuống. Nếu cộng thêm một nửa đơn vị trước khi dịch, kết quả sẽ được làm tròn đến số gần nhất. Việc này chỉ tốn một phép cộng với hằng số mà giảm được một nửa sai số.

Vậy `F` phải lớn bao nhiêu? Ta hỏi chương trình mô phỏng. Testbench dưới đây thử `F` từ 4 đến 15 và in ra sai số lớn nhất trên mọi đầu vào 16 bit. Bạn chạy thử:

```bash
scripts/sim.sh labs/04_numbers/scale.sv
```

```
F =  4   K =    11   largest error   642.58
F =  5   K =    23   largest error   381.94
F =  6   K =    45   largest error   130.78
F =  7   K =    91   largest error   125.94
F =  8   K =   181   largest error     2.94
F =  9   K =   362   largest error     2.94
F = 10   K =   724   largest error     2.94
...
F = 14   K = 11585   largest error     0.97
```

![Sai số theo số bit sau dấu phẩy](../../01_hardware_thinking/images/fraction_error.svg)

*Hình 5. Sai số giảm theo từng bậc. Từ 8 đến 12 bit không cải thiện gì, vì hằng số chỉ được thêm các số 0 ở cuối.*

Chắc bạn nghĩ cứ thêm một bit là sai số giảm một nửa. Thực tế không phải vậy, vì tình cờ 181/256 rất gần 0.7071. Nếu đo, bạn sẽ chọn 8 bit. Nếu chọn 12 bit cho chắc, kết quả vẫn thế mà bạn phải mang theo bốn bit thừa trong cả phép tính. Nếu hằng số lại được lấy từ thanh ghi, bộ nhân còn lớn thêm một nửa.

Từ giờ, với thuật toán nào bạn cũng sẽ làm như vậy: ghi ra sai số chấp nhận được, rồi tìm số bit nhỏ nhất đáp ứng được.

## Bài tập

### Bài tập 1: cần bao nhiêu bit

**Yêu cầu.** File có năm đầu ra, mỗi đầu ra nhận kết quả của một công thức. Hiện tất cả đang được khai báo một bit, `[0:0]`, quá ít. Bạn hãy cho mỗi đầu ra độ rộng nhỏ nhất mà không bao giờ tràn. Ví dụ, một số từ 0 đến 1000 cần 10 bit, nên bạn viết `[9:0]`.

| Đầu ra | Công thức | Nhỏ nhất | Lớn nhất | Số bit |
|---|---|---|---|---|
| `sum4` | `a + b + c + d` | 0 | | |
| `prod` | `a * b` | 0 | | |
| `mac` | `a * b + c * d` | 0 | | |
| `diff` | `a - b` (có dấu) | | | |
| `sprod` | `s * t` (có dấu) | | | |

Các số từ `a` đến `d` nằm trong khoảng 0 đến 255, còn `s` và `t` trong khoảng -128 đến 127. Bạn điền bảng ra giấy trước.

**File:** `labs/04_numbers/ex/widths.sv`. Bạn chỉ sửa số đầu tiên trong ngoặc của năm đầu ra.

**Chạy:**

```bash
scripts/sim.sh labs/04_numbers/ex/widths.sv
```

Với từng đầu ra, testbench cho biết là còn thiếu bit hay đang thừa bit.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Với N bit, số không dấu lên được tới 2<sup>N</sup> - 1, còn số có dấu chạy từ -2<sup>N-1</sup> đến 2<sup>N-1</sup> - 1. Tích lớn nhất của hai số có dấu không phải là 127 × 127.

</details>

<details>
<summary>Lời giải</summary>

4 × 255 = 1020 cần 10 bit. 255 × 255 cần 16 bit, và tổng của hai tích như vậy là 130050, cần 17 bit. Hiệu nằm trong khoảng -255 đến 255, tức 9 bit có dấu. Với tích có dấu, giá trị lớn nhất là (-128) × (-128) = 16384, cần 16 bit. Nếu không có đúng một trường hợp này thì 15 bit là đủ.

```systemverilog
// labs/04_numbers/ex/widths.sv
module widths (
  input  logic        [7:0]  a, b, c, d,
  input  logic signed [7:0]  s, t,
  output logic        [9:0]  sum4,
  output logic        [15:0] prod,
  output logic        [16:0] mac,
  output logic signed [8:0]  diff,
  output logic signed [15:0] sprod
);
  assign sum4  = a + b + c + d;
  assign prod  = a * b;
  assign mac   = a * b + c * d;
  assign diff  = a - b;
  assign sprod = s * t;
endmodule
```

</details>

### Bài tập 2: cộng có bão hòa

**Yêu cầu.** Mạch có hai đầu vào có dấu 8 bit `a` và `b`, và một đầu ra có dấu 8 bit `y`. Nếu tổng nằm vừa trong 8 bit thì `y` là tổng. Nếu tổng quá lớn thì `y` bằng 127. Nếu quá nhỏ thì `y` bằng -128.

| `a` | `b` | tổng chính xác | `y` |
|---|---|---|---|
| 50 | 20 | 70 | 70 |
| 100 | 100 | 200 | 127 |
| -100 | -100 | -200 | -128 |

**File:** `labs/04_numbers/ex/sat_add.sv`

**Chạy:**

```bash
scripts/sim.sh labs/04_numbers/ex/sat_add.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench thử hết 65536 cặp số.

<details>
<summary>Gợi ý</summary>

Trước tiên, bạn tính tổng chính xác trong một tín hiệu riêng đủ rộng: `logic signed [8:0] sum;`. Sau đó dùng một khối `always_comb` với ba trường hợp: quá lớn, quá nhỏ, và còn lại.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/04_numbers/ex/sat_add.sv
module sat_add (
  input  logic signed [7:0] a, b,
  output logic signed [7:0] y
);
  logic signed [8:0] sum;
  assign sum = a + b;

  always_comb
    if      (sum > 127)  y = 127;
    else if (sum < -128) y = -128;
    else                 y = sum[7:0];
endmodule
```

`sum` phải được khai báo là `signed`. Nếu không, phép so sánh sẽ là không dấu, và -1 lại lớn hơn 127.

</details>

### Bài tập 3: từ ảnh màu sang ảnh xám

**Yêu cầu.** Mỗi điểm ảnh có ba số từ 0 đến 255 cho màu đỏ, xanh lá và xanh dương. Độ sáng của nó là

`y = 0.299 r + 0.587 g + 0.114 b`

Bạn làm mạch này mà không dùng số lẻ, theo cách ở phần "Số lẻ": nhân với số nguyên, cộng lại, rồi bỏ các bit thấp nhất.

**Quy định:**

- Kết quả được lệch so với giá trị chính xác nhiều nhất là 1.
- Màu trắng (255, 255, 255) phải cho ra 255, màu đen phải cho ra 0.
- Tối đa 2000 micromet vuông và 10 ns.

**Trước khi viết**, bạn làm thử trên giấy: lấy `F = 8` bit sau dấu phẩy, nhân ba hệ số với 2<sup>F</sup> = 256 rồi làm tròn thành số nguyên. Tổng của chúng có bằng 256 không? Nếu không, màu trắng sẽ không còn trắng, và bạn phải làm tròn một số theo hướng ngược lại.

**File:** `labs/04_numbers/ex/gray.sv`

**Chạy:**

```bash
scripts/sim.sh labs/04_numbers/ex/gray.sv
scripts/synth.sh labs/04_numbers/ex/gray.sv
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn cần một tín hiệu cho tổng. 256 × 255 cần 16 bit. Hãy cộng 128 trước khi bỏ tám bit thấp nhất để kết quả được làm tròn. `sum[15:8]` lấy tám bit cao.

</details>

<details>
<summary>Lời giải</summary>

Với 8 bit sau dấu phẩy, ba hằng số là 76.5, 150.3 và 29.2. Làm tròn thành 77, 150 và 29 thì tổng đúng bằng 256, nên màu trắng vẫn trắng:

```systemverilog
// labs/04_numbers/ex/gray.sv
module gray (
  input  logic [7:0] r, g, b,
  output logic [7:0] y
);
  logic [15:0] sum;
  assign sum = 77 * r + 150 * g + 29 * b + 128;   // 77 + 150 + 29 = 256
  assign y   = sum[15:8];
endmodule
```

Mạch chiếm 1662 micromet vuông. Cũng mạch này mà dùng ba bộ nhân thật, với hệ số đưa từ ngoài vào, thì chiếm 4571. Nhân với hằng số rẻ hơn hẳn nhân hai tín hiệu, và bài sau sẽ cho biết vì sao.

</details>

Tiếp theo: [Bài 5, giá của phép tính](05_arithmetic.md)
