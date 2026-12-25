<!-- en: 998f108 -->
# Cơ bản 3: ngôn ngữ, từng phần nhỏ

SystemVerilog có rất nhiều thứ, nhưng vài bài đầu chỉ dùng đến khoảng mười. Bài này giới thiệu từng thứ một, mỗi thứ kèm một file nhỏ để bạn chạy thử.

| | |
|---|---|
| Cần chuẩn bị | đã học [Cơ bản 2](02_modelsim.md) |
| Sẽ chạy | các file trong `labs/00_basics/` |
| Công cụ | ModelSim, thông qua `scripts/sim.sh` |

Ta bắt đầu từ thư mục của khóa học:

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
```

## 1. Bó dây

Một sợi dây chỉ mang được 0 hoặc 1. Muốn biểu diễn một con số, ta cần nhiều sợi đặt cạnh nhau:

```systemverilog
logic [7:0] a;
```

Dòng này tạo ra tám sợi dây có tên chung là `a`. Hai số trong ngoặc vuông là số thứ tự của sợi đầu và sợi cuối. `a[7]` là bit ngoài cùng bên trái, có giá trị 128. `a[0]` là bit ngoài cùng bên phải, có giá trị 1. Với tám bit, ta biểu diễn được các số từ 0 đến 255.

Bạn cũng có thể lấy riêng một phần: `a[3]` là một sợi, còn `a[3:0]` là bốn sợi thấp nhất.

## 2. Cách viết số

```systemverilog
a = 8'd12;            // decimal
a = 8'b0000_1100;     // binary. You may put _ anywhere to make it easier to read
a = 8'h0C;            // hexadecimal
```

Số đứng trước dấu `'` là số bit. Chữ cái theo sau cho biết cách viết: `d` là thập phân, `b` là nhị phân, `h` là thập lục phân. Cả ba dòng trên đều lưu cùng tám bit như nhau. Viết trơn là `12` cũng được, khi đó số này rộng 32 bit.

## 3. Các phép toán

| Bạn viết | Ý nghĩa | Khi `a` = 12, `b` = 10 |
|---|---|---|
| `a & b` | AND từng bit | `00001000` |
| `a \| b` | OR từng bit | `00001110` |
| `a ^ b` | XOR từng bit: bằng 1 ở chỗ hai số khác nhau | `00000110` |
| `~a` | NOT, đảo ngược mọi bit | `11110011` |
| `a + b` | cộng | 22 |
| `a > b`, `a == b` | so sánh, kết quả là một bit | 1, 0 |
| `!x`, `x && y`, `x \|\| y` | không, và, hoặc cho điều kiện, kết quả là một bit | |
| `{a, b}` | ghép các bit lại cạnh nhau | |

`&` và `&&` rất dễ nhầm. `a & b` làm việc trên từng cặp bit, nên ở đây cho kết quả tám bit. `x && y` là một câu hỏi về hai tín hiệu nguyên vẹn: cả hai có khác 0 không? Bạn dùng nó để nối các điều kiện, như trong `if (a > 5 && b > 5)`. Tương tự, `~` đảo từng bit, còn `!` đổi đúng thành sai.

Phần lớn những phép này có trong `labs/00_basics/tb_bits.sv`. Đây là một testbench không kèm thiết kế nào, chỉ là chỗ để thử nghiệm. Bạn mở file đó bên cạnh bài đọc rồi chạy:

```bash
scripts/sim.sh labs/00_basics/tb_bits.sv
```

```
decimal 12   binary 00001100   hexadecimal 0c
decimal 12   binary 00001100   hexadecimal 0c
decimal 12   binary 00001100   hexadecimal 0c
a[3] = 1, a[0] = 0, a[3:0] = 1100
a & b = 00001000
a | b = 00001110
a ^ b = 00000110
  ~a  = 11110011
a + b = 22
a > b = 1
{a[3:0], b[3:0]} = 11001010
tiny = 4
```

Bạn để ý dòng cuối. `tiny` chỉ có bốn bit, nhưng code lại gán cho nó số 20. Viết ở hệ nhị phân, 20 là `10100`, cần tới năm bit. Bit cao nhất bị mất nên chỉ còn lại 4. ModelSim không hề dừng lại báo lỗi. Trong phần cứng, bạn phải tự lo chuyện độ rộng, và bài 4 sẽ nói kỹ về việc này.

**Thử ngay.** Đổi `8'd10` thành một số khác, tự tính trước kết quả của các dòng có `&`, `|` và `^`, rồi chạy lại để kiểm tra.

## 4. Lựa chọn với always_comb

`assign` hợp với những biểu thức ngắn. Khi mạch phải lựa chọn, dùng `if` sẽ dễ đọc hơn, nhưng phải đặt `if` trong một khối `always_comb`. Đây là file `labs/00_basics/larger.sv`:

```systemverilog
module larger (
  input  logic [7:0] a,
  input  logic [7:0] b,
  output logic [7:0] y
);
  always_comb
    if (a > b) y = a;
    else       y = b;
endmodule
```

`comb` là viết tắt của combinational (tổ hợp), nghĩa là đầu ra chỉ phụ thuộc vào các đầu vào ngay lúc này. Khi `a` hoặc `b` thay đổi, `y` thay đổi theo. Bạn chạy thử:

```bash
scripts/sim.sh labs/00_basics/larger.sv
```

```
a = 5, b = 9, y = 9
a = 200, b = 9, y = 200
a = 7, b = 7, y = 7
```

Nếu sau `if` hoặc `else` có nhiều hơn một dòng, bạn phải bao chúng bằng `begin` và `end`, tương tự `{` và `}` trong C.

## 5. Đặt module này trong module khác

Bạn đã làm việc này trong testbench rồi, ở dòng `press dut (...)`. Trong mạch cũng làm được y như vậy. Ví dụ, để tìm số lớn nhất trong ba số, ta dùng `larger` hai lần. Đây là file `labs/00_basics/largest3.sv`:

```systemverilog
module largest3 (
  input  logic [7:0] a, b, c,
  output logic [7:0] y
);
  logic [7:0] m;                             // a wire inside the box

  larger first  (.a(a), .b(b), .y(m));
  larger second (.a(m), .b(c), .y(y));
endmodule
```

![Hai bản của larger](../../00_basics/images/two_copies.svg)

*Hình 1. `m` là số lớn hơn trong hai số `a` và `b`. Bản thứ hai so sánh `m` với `c`.*

`larger` là tên module, còn `first` và `second` là tên của hai bản. Đây không phải là gọi hàm. Trên chip sẽ có hai mạch riêng biệt, và cả hai cùng hoạt động liên tục. Bạn chạy thử:

```bash
scripts/sim.sh labs/00_basics/largest3.sv
```

```
a = 5, b = 9, c = 3, y = 9
a = 5, b = 9, c = 40, y = 40
a = 80, b = 9, c = 40, y = 80
```

## 6. Clock và always_ff

Những mạch từ đầu đến giờ chưa nhớ được gì. Muốn nhớ, mạch cần có flip-flop và clock. Clock là một sợi dây lên xuống đều đặn không ngừng. Mỗi khi clock đi từ 0 lên 1, flip-flop nhìn vào đầu vào của mình, lấy giá trị đó và giữ nguyên cho đến lần kế tiếp.

File `labs/00_basics/blink.sv` dưới đây là một chiếc đèn nhấp nháy:

```systemverilog
module blink (
  input  logic clk,
  input  logic rst_n,        // 0: lamp off, 1: blink
  output logic lamp
);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) lamp <= 0;
    else        lamp <= ~lamp;
endmodule
```

| Đoạn code | Ý nghĩa |
|---|---|
| `always_ff` | Khối này tạo ra flip-flop (`ff`). |
| `@(posedge clk ...)` | Hoạt động khi `clk` đi từ 0 lên 1. Thời điểm này gọi là cạnh lên. |
| `or negedge rst_n` | Hoạt động cả khi `rst_n` xuống 0. |
| `if (!rst_n) lamp <= 0;` | Khi `rst_n` bằng 0, đèn tắt. Đây là reset, dùng để đưa mạch về trạng thái ban đầu đã biết. |
| `lamp <= ~lamp;` | Ở mỗi cạnh lên, lấy giá trị ngược với giá trị cũ. |

Trong khối `always_ff`, bạn phải viết `<=`, không viết `=`. Lý do sẽ có ở bài 6, còn bây giờ bạn cứ theo đúng quy tắc này. Chạy thử:

```bash
scripts/sim.sh labs/00_basics/blink.sv
```

```
22 ns: lamp = 1
32 ns: lamp = 0
42 ns: lamp = 1
52 ns: lamp = 0
62 ns: lamp = 1
72 ns: lamp = 0
```

Bây giờ xem ở dạng sóng. Bạn chạy lại lệnh trên kèm `gui`, bấm tab `Wave` rồi nhấn `f`:

```bash
scripts/sim.sh labs/00_basics/blink.sv gui
```

![Chiếc đèn trong ModelSim](../../00_basics/images/blink_modelsim.png)

*Hình 2. Các cạnh lên của `clk` nằm ở 5, 15, 25 ns và cứ thế tiếp tục.*

Ở 5 ns có một cạnh lên, nhưng đèn vẫn tắt vì `rst_n` còn bằng 0. Đến 15 ns đèn sáng, đến 25 ns đèn tắt. Giữa hai cạnh thì không có gì thay đổi. Trước khi học tiếp, bạn hãy tìm ba thời điểm này trên cửa sổ của mình.

Trong testbench `tb_blink.sv`, dòng tạo ra clock là:

```systemverilog
always #5 clk = ~clk;
```

Dòng này nghĩa là cứ chờ 5 ns rồi đảo `clk`, lặp đi lặp lại mãi. Nhờ vậy, cứ 10 ns lại có một cạnh lên.

## 7. Các ký hiệu trong testbench

Từ bài 1 trở đi, bạn sẽ thường mở testbench ra xem. Đến bài 9 bạn mới phải tự viết, nhưng bốn ký hiệu sau có trong hầu hết các testbench:

| Đoạn code | Ý nghĩa |
|---|---|
| `press dut (.*);` | Nối mỗi chân với tín hiệu cùng tên. |
| `if (y !== want)` | Nếu hai giá trị khác nhau. Không như `!=`, phép này nhận ra cả những bit chưa biết (`x`). |
| `errors++` | Cộng thêm 1, giống trong C. |
| `repeat (5) ...` | Làm năm lần. |

## Những lỗi ai cũng từng mắc

| Bạn đã viết | Chuyện gì xảy ra | Nên viết |
|---|---|---|
| `=<` | không có phép toán này | `<=` |
| thiếu `;` ở cuối dòng `assign` | báo lỗi ở dòng bên dưới | `assign y = a;` |
| `endmodule;` | cảnh báo | `endmodule` |
| dấu phẩy sau chân cuối cùng | báo lỗi gần dấu `)` | bỏ dấu phẩy đó |
| hai dòng `assign` cho cùng một tín hiệu | báo lỗi `driven by more than one continuous assignment` | mỗi tín hiệu chỉ một dòng |
| tên file khác tên module | script của khóa học không tìm thấy module | `press.sv` chứa `module press` |

## Tóm lại

Bây giờ bạn đã đọc được tất cả những thứ này: `module`, `input`, `output`, `logic [7:0]`, `assign`, `always_comb` với `if`, `always_ff` với clock, và cách đặt một module trong module khác. Năm bài đầu tiên của khóa học gần như không cần gì thêm.

Tiếp theo: [Cơ bản 4, dùng Genus để tạo ra cổng](04_genus.md)
