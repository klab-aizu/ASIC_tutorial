<!-- en: a773c41 -->
# Bài 5: code của bạn thành LUT như thế nào

Ở khóa RTL, bạn đã học cách viết code chạy đúng. Học xong bài này, bạn còn ước lượng được mạch to cỡ nào trước khi Vivado cho biết. Và bạn sẽ thấy chỉ một dòng thừa cũng đủ làm mạch to lên nhiều lần.

> **Trước khi bắt đầu:** bạn biết LUT là gì ([bài 1](../01_getting_started/01_inside_the_fpga.md)). Bài này chỉ cần Vivado, không cần board. Các file nằm trong `labs/05_luts`.

## Khác gì so với ASIC

Với ASIC, bước tổng hợp chọn trong hàng trăm loại cell lớn nhỏ. Công thức gọn hơn thì cho mạch nhỏ hơn.

Trên FPGA của ta, gần như mọi thứ đều đi vào các LUT 6 đầu vào. Một cổng AND 2 đầu vào chiếm một LUT. Công thức rối rắm nhất mà bạn nghĩ ra được cũng vậy, miễn là nó chỉ có 6 đầu vào. **Hãy đếm đầu vào, đừng đếm cổng.**

Quanh các LUT còn có vài bộ phận phụ, không dùng thì cũng không mất gì: những multiplexer nhỏ, một đường đi nhanh cho số nhớ của bộ cộng, và chính bộ nhớ trong LUT. Ta sẽ xem cả ba.

## Bước 1: một project cho phần B

1. Tạo project mới tên là `fit` trong thư mục `work`, loại RTL, cho KV260, như ở bài 1.
2. Thêm bốn file `mux.sv`, `add.sv`, `delay.sv` và `delay_rst.sv` trong `labs/05_luts`. Không cần constraint.

Bốn module này không liên quan gì đến nhau. Mỗi lần ta chọn một cái làm top. Để đổi, bấm chuột phải vào module trong *Sources* (1) rồi chọn **Set as Top** (2).

![Chọn module top](../../02_rtl_for_fpgas/images/top.png)

*Hình 1. Module top được in đậm và có ba ô vuông nhỏ.*

## Bước 2: multiplexer

```systemverilog
module mux #(
  parameter N = 16
) (
  input  logic [N-1:0]         d,
  input  logic [$clog2(N)-1:0] sel,
  output logic                 y
);
  assign y = d[sel];
endmodule
```

**Đoán trước:** với N = 16, mạch này cần bao nhiêu LUT? Hãy đếm đầu vào: 16 cho dữ liệu và 4 cho `sel`.

1. Đặt `mux` làm top rồi bấm **Run Synthesis**. Khi xong, chọn **Open Synthesized Design**.
2. Bấm **Schematic** trong Flow Navigator, bên dưới *Open Synthesized Design*.
3. Bấm nút *Maximize* ở góc trên bên phải của sơ đồ để nhìn được nhiều hơn.

![Multiplexer bằng LUT](../../02_rtl_for_fpgas/images/mux.png)

*Hình 2. Bốn LUT, phía sau là ba multiplexer nhỏ.*

Một LUT có 6 đầu vào, vừa đủ cho 4 bit dữ liệu và 2 bit của `sel`. Vậy bốn LUT tạo thành bốn nhóm. Sau đó, các multiplexer chuyên dụng F7 và F8 trong slice chọn lấy một nhóm:

![Multiplexer cho 16 bit](../../02_rtl_for_fpgas/images/mux16.svg)

*Hình 3. Vẫn mạch đó, vẽ lại bằng tay.*

F7 và F8 có sẵn trên chip, ngay cạnh các LUT, và chúng rất nhanh. Bạn đã thấy chúng ở bài 1, trong hình vẽ slice.

4. Sửa `N` trong `mux.sv` thành 4, lưu lại rồi tổng hợp lần nữa. Xem cột **LUT** trong tab *Design Runs* (có thể phải cuộn sang phải). Sau đó thử 32 và 64. F7, F8 và cả CARRY8 ở phần sau không có trong tab này. Muốn xem chúng, hãy mở thiết kế sau tổng hợp rồi bấm **Report Utilization** trong Flow Navigator.

| N | LUT | F7 | F8 |
|---|---|---|---|
| 4 | 1 | 0 | 0 |
| 8 | 2 | 1 | 0 |
| 16 | 4 | 2 | 1 |
| 32 | 9 | 4 | 0 |
| 64 | 17 | 8 | 4 |
| 128 | 34 | 17 | 8 |

Vậy một multiplexer cần khoảng **N / 4 LUT cho mỗi bit**. Đó mới chỉ là một bit! Nếu bạn chọn giữa 32 số, mỗi số 32 bit, thì phải nhân lên 32 lần: khoảng 290 LUT. Multiplexer lớn rất đắt trên FPGA. Đây là một trong những lý do ta để nhiều số vào bộ nhớ chứ không để trong thanh ghi (bài 7).

Đừng mong đoán đúng đến từng LUT cuối cùng. Với N = 32, Vivado dùng thêm một LUT và không dùng F8. Nó có quy tắc riêng, và quy tắc thay đổi theo phiên bản. Điều bạn cần biết là 10 hay 1000.

## Bước 3: bộ cộng

`add.sv` là `sum = a + b` với 32 bit.

**Đoán trước:** bit cao nhất của tổng phụ thuộc vào cả 64 đầu vào. Cả bộ cộng cần bao nhiêu LUT?

1. Sửa `W` thành 16 để hình không quá to. Đặt `add` làm top rồi tổng hợp.
2. Mở sơ đồ mạch.

![Bộ cộng với chuỗi nhớ](../../02_rtl_for_fpgas/images/add.png)

*Hình 4. Mỗi bit một LUT, còn số nhớ đi qua hai khối CARRY8.*

LUT của bit 3 chỉ nhìn vào `a[3]` và `b[3]`. Số nhớ từ các bit thấp hơn đến theo **chuỗi nhớ** (carry chain), một đường dây nhanh chạy dọc lên qua các slice. Mỗi khối `CARRY8` lo cho 8 bit.

| W | LUT | CARRY8 |
|---|---|---|
| 8 | 8 | 0 |
| 16 | 16 | 2 |
| 32 | 32 | 4 |
| 64 | 64 | 8 |

Vậy bộ cộng cần **mỗi bit một LUT**. Phép trừ, bộ đếm và phép so sánh `<` cũng vậy, vì tất cả đều dùng số nhớ. Với 8 bit, Vivado cho rằng không dùng chuỗi nhớ thì tốt hơn.

Có thể ở khóa RTL bạn đã học những bộ cộng nhanh hơn, như carry lookahead. Đừng dựng chúng trên FPGA. Làm vậy là bạn bỏ chuỗi nhớ nhanh có sẵn để đi bằng dây thường vốn chậm hơn. Cứ viết `+`.

## Bước 4: đường trễ

`delay.sv` trả lại đầu vào của nó sau 32 chu kỳ. Đó là một thanh ghi dịch có 32 flip-flop:

```systemverilog
  always_ff @(posedge clk)
    line <= {line[N-2:0], d};
```

`delay_rst.sv` cũng vậy nhưng có reset:

```systemverilog
  always_ff @(posedge clk)
    if (!rst_n) line <= 0;
    else        line <= {line[N-2:0], d};
```

**Đoán trước:** mỗi mạch cần bao nhiêu flip-flop?

1. Đặt `delay` làm top, tổng hợp rồi mở sơ đồ mạch.

![Đường trễ gần như biến mất](../../02_rtl_for_fpgas/images/delay.png)

*Hình 5. 32 chu kỳ trễ gói gọn trong một LUT và hai flip-flop.*

2. Bây giờ làm tương tự với `delay_rst`, rồi so các con số trong *Design Runs*.

![Các con số trong Design Runs](../../02_rtl_for_fpgas/images/runs.png)

*Hình 6. `delay_rst` với 32 bit: 32 flip-flop.*

| N | không có reset | có reset |
|---|---|---|
| 32 | 1 LUT, 2 flip-flop | 32 flip-flop |
| 128 | 4 LUT, 2 flip-flop | 128 flip-flop |

LUT là một bộ nhớ nhỏ 64 bit. Ở một nửa số slice, LUT còn làm được thanh ghi dịch 32 bit. Vivado gọi khối này là **SRL** (shift register LUT).

![Thanh ghi dịch bằng flip-flop và bằng LUT](../../02_rtl_for_fpgas/images/srl.svg)

*Hình 7. Bộ nhớ của LUT không có dây reset.*

Nhưng bộ nhớ này không reset được. Nếu code của bạn đòi mọi bit phải bằng 0 sau reset, Vivado đành dùng flip-flop thật. Thế là tín hiệu reset làm mạch to lên, dù chẳng ai cần đến nó.

> **Quy tắc reset trên FPGA:** chỉ reset những gì điều khiển mạch, như trạng thái, bộ đếm và bit valid. Đừng reset dữ liệu. Khi bit valid còn bằng 0 thì chẳng ai nhìn vào dữ liệu cả.

Còn một lý do nữa. Sau khi nạp bitstream, mọi flip-flop trên FPGA đều có giá trị xác định, thường là 0. Trên ASIC, chúng bắt đầu bằng một giá trị ngẫu nhiên.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| sửa rồi mà con số không đổi | bạn đang xem kết quả cũ | lưu file, tổng hợp lại, rồi bấm **Reload** ở dòng màu vàng |
| sơ đồ có nhiều khối nhỏ `IBUF` | đó là các chân chip, vì module nhỏ của ta đang là top | không cần làm gì, chúng không tính là LUT |
| Vivado hỏi có lưu top hay tham số không | bạn vừa thay đổi project | **OK** |

## Bài tập

### Bài tập 1: đếm (trên giấy, rồi trong Vivado)

**Yêu cầu.** Đoán số LUT cho mỗi dòng rồi ghi lại. Mọi tín hiệu đều là đầu vào hoặc đầu ra của một module nhỏ.

| | Code | Bạn đoán |
|---|---|---|
| a | `y = (a & b) \| (c ^ d);` mỗi tín hiệu 1 bit | |
| b | như trên, mỗi tín hiệu 8 bit | |
| c | `y = (a == b);` mỗi số 3 bit | |
| d | `y = (a == b);` mỗi số 32 bit | |
| e | `y = s ? a + b : a - b;` mỗi số 16 bit | |
| f | `y = s ? a + b : c + d;` mỗi số 16 bit | |

Sau đó viết mỗi dòng thành một module nhỏ, thêm vào project và kiểm tra. Để tạo file mới, bấm **Add Sources**, chọn *Add or create design sources*, rồi bấm **Create File**. Chọn kiểu *SystemVerilog* và đặt tên. Vivado mở một cửa sổ hỏi về các cổng. Bạn cứ bấm **OK** và **Yes** mà không điền gì, rồi tự viết file. Đây là dòng b:

```systemverilog
module line_b (
  input  logic [7:0] a, b, c, d,
  output logic [7:0] y
);
  assign y = (a & b) | (c ^ d);
endmodule
```

**Hoàn thành khi** mỗi dòng có đủ hai con số, và bạn giải thích được chỗ khác nhau.

<details>
<summary>Lời giải</summary>

| | LUT | Vì sao |
|---|---|---|
| a | 1 | 4 đầu vào |
| b | 8 | mỗi bit có 4 đầu vào |
| c | 1 | 6 đầu vào, vừa khít |
| d | 11 | 64 đầu vào. Mỗi LUT so sánh 3 bit của hai số (11 x 3 = 33), và chuỗi nhớ gom các câu trả lời lại |
| e | 16 | bộ cộng có 2 đầu vào cho mỗi bit, nên `s` nằm vừa trong cùng LUT đó |
| f | 16 | `a`, `b`, `c`, `d` và `s` là 5 đầu vào cho mỗi bit, nên phần chọn vẫn vừa chỗ trước bộ cộng |

Bạn đoán câu f từ 32 trở lên? Trong code có hai dấu `+`, nhưng Vivado chỉ làm một bộ cộng. Nó chọn đầu vào trước rồi mới cộng.

</details>

### Bài tập 2: sửa một đường trễ

**Yêu cầu.** `labs/05_luts/ex/delay_valid.sv` được viết cho ASIC. Nó làm trễ các số 8 bit đi 256 chu kỳ, và flip-flop nào cũng có reset bất đồng bộ. Sau reset, `q` phải bằng 0 cho đến khi số mới đầu tiên ra đến cuối đường.

Đáng lẽ như vậy cần 256 x 8 = 2048 flip-flop. Nhưng Vivado khá thông minh: nó để các số vào SRL, rồi dựng thêm một hàng 256 flip-flop để nhớ xem số mới đang ở đâu. Bạn có thể làm tốt hơn thế nhiều.

Hãy giữ nguyên cách hoạt động. Testbench sẽ kiểm tra điều đó.

| | LUT | Flip-flop |
|---|---|---|
| hiện tại | 69 | 271 |
| mục tiêu của bạn | không quá 100 | không quá 30 |

**Quy tắc.**

- Các cổng giữ nguyên.
- Sau reset, `q` bằng 0 trong khoảng thời gian như trước. Các số cũ từ trước khi reset không được lọt ra.

**Trước khi viết**, hãy nghĩ: nếu bản thân đường trễ không có reset, làm sao biết được số ở cuối đường là số mới?

**File:** `labs/05_luts/ex/delay_valid.sv`

**Chạy:** thêm `delay_valid.sv` làm file thiết kế và `tb_delay_valid.sv` làm file mô phỏng. Mô phỏng trước, dùng **Run All**. Nó phải báo `RESULT: PASS`, kể cả khi bạn chưa sửa gì. Sau đó đặt `delay_valid` làm top rồi tổng hợp.

**Hoàn thành khi** testbench báo `RESULT: PASS` và kích thước nằm dưới mục tiêu.

<details>
<summary>Gợi ý 1</summary>

Để đường trễ không có reset, và đếm các số mới.

</details>

<details>
<summary>Gợi ý 2</summary>

Bộ đếm dừng ở N. Trước lúc đó, đầu ra bằng 0.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module delay_valid #(
  parameter N = 256
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  logic [7:0]         line [N];
  logic [$clog2(N):0] count;        // how many new numbers are in the line, up to N

  always_ff @(posedge clk) begin    // no reset here
    line[0] <= d;
    for (int i = 1; i < N; i++) line[i] <= line[i-1];
  end

  always_ff @(posedge clk)
    if (!rst_n)          count <= 0;
    else if (count != N) count <= count + 1;

  assign q = (count == N) ? line[N-1] : 0;
endmodule
```

Mạch cần 81 LUT và 25 flip-flop. Chỉ bộ đếm có reset. Các số cũ vẫn nằm trong đường trễ, nhưng không ai nhìn thấy chúng.

</details>

## Cần nhớ

- Đếm đầu vào. Tối đa 6 đầu vào thì vừa một LUT.
- Multiplexer cần khoảng N / 4 LUT cho mỗi bit, bộ cộng cần 1 LUT cho mỗi bit.
- Thanh ghi dịch không có reset gần như miễn phí. Có reset thì mỗi bit tốn một flip-flop.
- Reset phần điều khiển, đừng reset dữ liệu.

Ở [bài 6](06_dsp.md), bạn sẽ làm phép nhân. LUT làm việc này rất kém, nhưng chip có thứ tốt hơn.
