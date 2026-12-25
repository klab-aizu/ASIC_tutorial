<!-- en: 998f108 -->
# Bài 2: mạch tổ hợp

Học xong bài này, bạn viết được mọi loại mạch không cần nhớ bằng SystemVerilog, và biết cách kiểm tra mạch với tất cả đầu vào có thể có.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/02_combinational/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Mạch tổ hợp là mạch có đầu ra chỉ phụ thuộc vào đầu vào ngay lúc này. Đầu vào thay đổi, chờ một chút là đầu ra lại đúng. Mạch loại này không có clock và không nhớ gì cả. Trong mọi con chip, phần nằm giữa các thanh ghi đều là mạch tổ hợp.

## Các cổng cơ bản

Ở tầng thấp nhất là các cổng. Chỉ cần biết bốn loại sau là đủ hiểu phần còn lại:

![AND, OR, XOR, NOT và bảng chân trị](../../01_hardware_thinking/images/gates.svg)

*Hình 1. Các cổng cơ bản, cách viết trong code và bảng chân trị của chúng.*

Bạn sẽ không ngồi vẽ mạch từ từng cổng. Bạn mô tả điều mình muốn, còn việc tìm cổng để công cụ tổng hợp lo. Nhưng phép toán nào bạn viết ra cuối cùng cũng thành cả đống cổng như thế này, và đó là điều nên nhớ mỗi khi gõ dấu `*`.

## Module là chiếc hộp có chân

```systemverilog
module mux4 (
  input  logic [7:0] a, b, c, d,
  input  logic [1:0] sel,
  output logic [7:0] y
);
  always_comb
    case (sel)
      2'd0:    y = a;
      2'd1:    y = b;
      2'd2:    y = c;
      default: y = d;
    endcase
endmodule
```

![Các chân của mux4](../../01_hardware_thinking/images/module_box.svg)

*Hình 2. Chiếc hộp do bốn dòng đầu mô tả. Dấu gạch chéo kèm một con số nghĩa là ở đó có từng ấy sợi dây.*

`logic [7:0] a` là tám sợi dây, `a[7]` ở bên trái là bit cao nhất, `a[0]` là bit thấp nhất. Một số viết trong code có thể kèm luôn số bit: `2'd1` là hai bit có giá trị thập phân 1, `8'hFF` là tám bit viết ở hệ thập lục phân, `4'b0101` viết ở hệ nhị phân.

Chiếc hộp này là một multiplexer, có nhiệm vụ nối một trong các đầu vào ra đầu ra. Trong cả khóa học, đây là mạch bạn tạo ra nhiều nhất, mà thường không để ý.

Bạn chạy thử. Testbench đặt các số 11, 22, 33, 44 vào các đầu vào từ `a` đến `d`, rồi thử mọi giá trị của `sel`:

```bash
scripts/sim.sh labs/02_combinational/mux4.sv
```

```
sel = 0   y = 11
sel = 1   y = 22
sel = 2   y = 33
sel = 3   y = 44
```

## Hai cách viết

Những thứ ngắn gọn thì viết bằng `assign`:

```systemverilog
assign y = sel ? b : a;        // a multiplexer with two inputs
```

Bạn đọc dòng này như sau: nếu `sel` bằng 1 thì `y` là `b`, tức cái đứng trước dấu hai chấm. Nếu `sel` bằng 0 thì `y` là `a`.

Nếu phải phân biệt nhiều trường hợp, bạn dùng `always_comb`. Bên trong khối này, bạn viết được `if` và `case`. Các dòng được đọc từ trên xuống, nên dòng sau có thể ghi đè dòng trước. Dù vậy, cả khối vẫn mô tả một mạch cố định, luôn hoạt động. Thứ tự các dòng chỉ là cách để nói đầu vào nào được ưu tiên.

| Bạn viết | Bạn nhận được |
|---|---|
| `a & b`, `a \| b`, `a ^ b`, `~a` | mỗi bit một cổng |
| `&a`, `\|a`, `^a` | một bit kết quả tính từ mọi bit của `a` |
| `a + b`, `a - b` | một bộ cộng |
| `a < b`, `a == b` | một bộ so sánh, kết quả một bit |
| `s ? a : b`, `if`, `case` | các multiplexer |
| `a << 3`, `{a, b}`, `a[5:2]` | chỉ là dây, không tốn cổng nào |
| `a << n` | một bộ dịch ghép từ các multiplexer |

Bạn xem lại hai dòng cuối. Dịch đi một số bit cố định chỉ là nối dây lệch sang vài vị trí, không tốn gì cả. Còn dịch theo một biến thì mạch phải có khả năng nối mọi đầu vào với mọi đầu ra.

## Một ALU nhỏ

ALU là bộ phận làm tính của bộ xử lý. ALU của ta nằm trong `labs/02_combinational/alu.sv`:

```systemverilog
always_comb
  case (op)
    3'd0:    y = a + b;
    3'd1:    y = a - b;
    3'd2:    y = a & b;
    3'd3:    y = a | b;
    3'd4:    y = a ^ b;
    3'd5:    y = {7'b0, a < b};
    3'd6:    y = a << b[2:0];
    default: y = a >> b[2:0];
  endcase

assign zero = (y == 0);
```

Người quen lập trình C sẽ đọc đoạn này là "nếu `op` bằng 0 thì cộng". Phần cứng thì hoạt động khác:

![Mọi khối đều tính, một multiplexer chọn kết quả](../../01_hardware_thinking/images/alu_inside.svg)

*Hình 3. Mạch mà lệnh `case` mô tả. Cả tám kết quả luôn được tính cùng lúc, và `op` chọn ra một.*

Không có phép tính nào được bỏ qua. Nếu bạn thêm vào một phép tính tốn kém, bạn vẫn phải trả diện tích cho nó dù chẳng ai chọn đến. Công cụ tổng hợp được phép gộp những khối giống nhau, ví dụ bộ cộng và bộ trừ, nhưng khi suy nghĩ, bạn hãy bắt đầu từ hình này.

## Thử hết mọi trường hợp

Một ALU 8 bit với tám phép tính có 256 × 256 × 8 = 524288 trường hợp đầu vào. Chương trình mô phỏng chỉ mất vài giây cho từng ấy, vậy ta thử hết luôn. Bạn chạy:

```bash
scripts/sim.sh labs/02_combinational/alu.sv
```

```
524288 tests, 0 errors
RESULT: PASS
```

Bây giờ mở testbench `labs/02_combinational/tb_alu.sv` và tìm những dòng dưới đây. Bao quanh chúng là ba vòng lặp, mỗi vòng cho một đầu vào:

```systemverilog
op = i;  a = j;  b = k;      // give the inputs
...
#1 tests++;                  // wait a moment
if (y !== want ...)          // compare with the expected value
```

`want` được tính bằng `int`, tức số 32 bit, và bằng những phép toán khác với thiết kế: chẳng hạn phép dịch được tính bằng nhân và chia. Nếu testbench dùng đúng biểu thức của thiết kế thì nó sẽ sai y hệt chỗ thiết kế sai. Bạn hãy tập thói quen tính giá trị đúng bằng một cách khác.

Với đầu vào 32 bit thì không thể thử hết được nữa. Chạy đủ 2<sup>64</sup> cặp số sẽ mất nhiều thời gian hơn cả sự nghiệp của bạn. Bài 9 sẽ bàn về cách xử lý những trường hợp như vậy.

## Dùng if hay case

Cả hai đều dùng để chọn đầu vào, nhưng chúng mô tả hai mạch khác nhau:

```systemverilog
if      (r0) y = a;          case (sel)
else if (r1) y = b;            2'd0:    y = a;
else if (r2) y = c;            2'd1:    y = b;
else if (r3) y = d;            2'd2:    y = c;
else         y = e;            default: y = d;
                             endcase
```

![if tạo thành chuỗi, case tạo một multiplexer](../../01_hardware_thinking/images/if_chain.svg)

*Hình 4. (a) `if` và `else if` tạo thành một chuỗi. `r0` thắng mọi điều kiện khác, còn `e` phải đi qua bốn multiplexer. (b) `case` với một tín hiệu chọn tạo ra một multiplexer duy nhất.*

Bạn dùng `if` khi điều kiện này thật sự quan trọng hơn điều kiện kia, ví dụ xử lý lỗi trước dữ liệu bình thường. Bạn dùng `case` khi mỗi lúc chỉ có đúng một lựa chọn. Viết một chuỗi `else if` dài mà không cần đến thứ tự ưu tiên nghĩa là đòi thêm phần logic không để làm gì, và đầu vào cuối cùng phải đi một đường rất dài.

## Lỗi ai cũng mắc một lần

Trong mạch dưới đây, `y` bằng bao nhiêu khi `en` bằng 0?

```systemverilog
always_comb
  if (en) y = a;
```

Code không nói gì cả. Ngôn ngữ có quy định cho trường hợp này: `y` giữ nguyên giá trị cũ. Nhưng muốn giữ giá trị thì phải có chỗ nhớ, nên công cụ thêm cho mỗi bit một latch (chốt nhớ), dù bạn không hề muốn. File `labs/02_combinational/forgot.sv` chứa đúng đoạn code này. Bạn tổng hợp thử và nhìn cột cuối:

```bash
scripts/synth.sh labs/02_combinational/forgot.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
forgot             -              10        120          -       8      8
```

Với mạch tổ hợp, cột này phải bằng 0. (Yosys khắt khe hơn, nó dừng luôn và báo `Latch inferred`.) Nếu bạn thấy một số khác 0 thì có nghĩa là trong `if` hoặc `case` của bạn có một nhánh quên gán giá trị cho đầu ra. Có hai thói quen giúp tránh lỗi này: luôn viết `default` hoặc `else` ở cuối, hoặc gán sẵn giá trị cho đầu ra ngay dòng đầu của khối.

```systemverilog
always_comb begin
  y = 0;                     // used if nothing below says otherwise
  if (en) y = a;
end
```

## Bài tập

### Bài tập 1: hai trên ba

**Yêu cầu.** Mạch có ba đầu vào `a`, `b`, `c`, mỗi đầu vào một bit. Đầu ra `y` bằng 1 khi có ít nhất hai đầu vào bằng 1. Máy bay dùng cách này với ba cảm biến: nếu một cái hỏng thì hai cái còn lại quyết định.

Trước hết, bạn điền nốt bảng chân trị này ra giấy:

| `a` | `b` | `c` | `y` |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 |
| 0 | 1 | 0 | |
| 0 | 1 | 1 | |
| 1 | 0 | 0 | |
| 1 | 0 | 1 | |
| 1 | 1 | 0 | |
| 1 | 1 | 1 | |

**Quy định:** chỉ dùng `&`, `|`, `^`, `~` và dấu ngoặc, viết trong một dòng `assign`.

**File:** `labs/02_combinational/ex/majority.sv`

**Chạy:**

```bash
scripts/sim.sh labs/02_combinational/ex/majority.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench in ra đủ tám dòng để bạn so với bảng của mình.

<details>
<summary>Gợi ý</summary>

Những cặp đầu vào nào có thể cùng bằng 1? Có tất cả ba cặp. Chỉ cần một cặp như vậy là `y` bằng 1.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/02_combinational/ex/majority.sv
module majority (
  input  logic a, b, c,
  output logic y
);
  assign y = (a & b) | (a & c) | (b & c);
endmodule
```

Bạn sẽ gặp lại mạch này ở bài 5, nơi nó tính số nhớ của bộ cộng.

</details>

### Bài tập 2: đèn 7 đoạn

**Yêu cầu.** Màn hình hiện một chữ số bằng bảy thanh sáng, đặt tên từ `a` đến `g`. Mạch của bạn nhận một số từ 0 đến 15 ở `digit` và bật đúng các thanh cần thiết. Các số từ 10 đến 15 hiện thành A, b, C, d, E, F. Số 6 có thanh trên `a`, số 9 có thanh dưới `d`, còn số 7 chỉ có ba thanh: `a`, `b` và `c`.

![Tên của các thanh](../../01_hardware_thinking/images/segments.svg)

*Hình 5. Các thanh và bit tương ứng. Với chữ số 5, các thanh a, c, d, f và g sáng.*

Đầu ra `seg` có bảy bit, mỗi bit cho một thanh, bằng 1 nghĩa là sáng. `seg[0]` là thanh `a`, `seg[6]` là thanh `g`. Do đó, khi viết thành số, thứ tự là `gfedcba`. Với chữ số 5, ta có `7'b1101101`.

Mạch còn một đầu vào nữa là `blank`. Khi nó bằng 1, mọi thanh đều tắt, bất kể `digit` là gì.

**File:** `labs/02_combinational/ex/seg7.sv`. Hai dòng cho số 0 và số 1 đã có sẵn. Bạn viết thêm 14 dòng còn lại, sau đó đến `blank`.

**Chạy:**

```bash
scripts/sim.sh labs/02_combinational/ex/seg7.sv
```

Testbench vẽ các chữ số của bạn ngay trong terminal, nên chữ nào méo là thấy liền.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn làm phần chữ số trước, để `blank` lại sau. Đến lúc xử lý `blank`, hãy cho `case` ghi vào một tín hiệu riêng, ví dụ `logic [6:0] on;`, rồi thêm một dòng cho đầu ra: `assign seg = blank ? ... : on;`

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/02_combinational/ex/seg7.sv
module seg7 (
  input  logic [3:0] digit,
  input  logic       blank,
  output logic [6:0] seg
);
  logic [6:0] on;

  always_comb
    case (digit)
      4'h0:    on = 7'b0111111;
      4'h1:    on = 7'b0000110;
      4'h2:    on = 7'b1011011;
      4'h3:    on = 7'b1001111;
      4'h4:    on = 7'b1100110;
      4'h5:    on = 7'b1101101;
      4'h6:    on = 7'b1111101;
      4'h7:    on = 7'b0000111;
      4'h8:    on = 7'b1111111;
      4'h9:    on = 7'b1101111;
      4'hA:    on = 7'b1110111;
      4'hB:    on = 7'b1111100;
      4'hC:    on = 7'b0111001;
      4'hD:    on = 7'b1011110;
      4'hE:    on = 7'b1111001;
      default: on = 7'b1110001;
    endcase

  assign seg = blank ? 7'b0 : on;
endmodule
```

Bảng trong `case` cho biết thanh nào sáng, còn một multiplexer đặt phía sau lo phần `blank`.

</details>

### Bài tập 3: đếm số 0 ở đầu

**Yêu cầu.** Đầu vào `x` có tám bit. Đầu ra `n` cho biết phía bên trái có bao nhiêu số 0 trước khi gặp số 1 đầu tiên.

| `x` | `n` |
|---|---|
| `10000000` | 0 |
| `00010110` | 3 |
| `00000001` | 7 |
| `00000000` | 8 |

Bộ xử lý nào cũng có lệnh làm việc này, và ở phần E bạn sẽ cần đến nó để tính căn bậc hai.

**Trước khi viết**, bạn hãy quyết định nên dùng `if ... else if` hay `case`. Nếu chưa chắc, hãy đọc lại phần "Dùng if hay case".

**File:** `labs/02_combinational/ex/clz8.sv`

**Chạy:**

```bash
scripts/sim.sh labs/02_combinational/ex/clz8.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench thử hết 256 giá trị đầu vào.

<details>
<summary>Gợi ý</summary>

Bạn xét các bit từ trái sang phải. Nếu `x[7]` bằng 1 thì đáp án là 0, không cần xem gì thêm. Nếu không thì xét tiếp `x[6]`. Đừng quên trường hợp không có bit nào bằng 1.

</details>

<details>
<summary>Lời giải</summary>

Bit 1 cao nhất thắng mọi bit thấp hơn. Đây đúng là một thứ tự ưu tiên thật sự, và `if` diễn tả chính xác điều đó:

```systemverilog
// labs/02_combinational/ex/clz8.sv
module clz8 (
  input  logic [7:0] x,
  output logic [3:0] n
);
  always_comb
    if      (x[7]) n = 0;
    else if (x[6]) n = 1;
    else if (x[5]) n = 2;
    else if (x[4]) n = 3;
    else if (x[3]) n = 4;
    else if (x[2]) n = 5;
    else if (x[1]) n = 6;
    else if (x[0]) n = 7;
    else           n = 8;
endmodule
```

Nếu đã biết vòng lặp `for`, bạn có thể viết gọn trong ba dòng. Vòng lặp trong `always_comb` không chạy dần theo thời gian, đó chỉ là cách viết ngắn cho cùng một chuỗi như trên:

```systemverilog
always_comb begin
  n = 8;
  for (int i = 0; i < 8; i++) if (x[i]) n = 7 - i;     // the last match wins
end
```

</details>

### Cuối cùng: kiểm tra xem có latch không

Bạn tổng hợp cả ba lời giải của mình cùng lúc:

```bash
scripts/synth.sh labs/02_combinational/ex/majority.sv labs/02_combinational/ex/seg7.sv labs/02_combinational/ex/clz8.sv
```

Cột cuối `FFs` phải bằng 0 ở cả ba dòng. Nếu không phải, code của bạn còn thiếu giá trị đầu ra cho một trường hợp nào đó. Khi ấy hãy đọc lại phần nói về lỗi này ở trên.

Tiếp theo: [Bài 3, từ code đến cổng](03_first_synthesis.md)
