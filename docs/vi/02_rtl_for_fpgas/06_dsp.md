<!-- en: a773c41 -->
# Bài 6: nhân bằng DSP

Bộ nhân làm bằng LUT vừa to vừa chậm. Vì vậy FPGA của ta có sẵn 1248 bộ nhân, gọi là khối DSP. Trong bài này, bạn sẽ học khi nào Vivado dùng đến chúng, và viết code thế nào cho vừa khít với chúng để phép tính chạy được ở 500 MHz.

> **Trước khi bắt đầu:** bạn cần project `fit` từ [bài 5](05_code_to_luts.md). Không cần board. Các file nằm trong `labs/06_dsp`.

## Bước 1: khi nào Vivado dùng DSP?

`mult.sv` nhân hai số có dấu `W` bit. Trước và sau phép nhân đều có thanh ghi.

```systemverilog
  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    p  <= a1 * b1;
  end
```

**Đoán trước:** ở bài 5, bộ cộng 8 bit cần khoảng 8 LUT. Còn bộ nhân 8 x 8 bit thì sao?

1. Thêm bốn file `mult.sv`, `mult3.sv`, `mac.sv` và `mac_async.sv` trong `labs/06_dsp` vào project `fit`, và thêm `clk.xdc` làm constraint.
2. Đặt `mult` làm top. Sửa `W` trong file, tổng hợp, rồi xem cột **LUT** và **DSP** trong *Design Runs*. Hãy thử 8, 10, 11, 18, 24 và 32.

| W | LUT | DSP |
|---|---|---|
| 4 | 19 | 0 |
| 8 | 70 | 0 |
| 10 | 118 | 0 |
| 11 | 0 | 1 |
| 18 | 0 | 1 |
| 19 | 1 | 1 |
| 24 | 0 | 2 |
| 32 | 47 | 4 |

Bạn thấy ba điều:

- Bộ nhân nhỏ đi vào LUT, bộ nhân lớn đi vào DSP. Ranh giới do Vivado tự quyết định, ở khoảng 10 bit.
- Một DSP nhân được tối đa **27 x 18 bit**. Với 19 x 19 bit, Vivado vẫn xoay xở được nhờ thêm một LUT, nhưng quá đó một chút là bạn phải trả thêm một DSP nữa.
- Bộ nhân bằng LUT phình ra rất nhanh. Số bit tăng gấp đôi thì số LUT tăng khoảng bốn lần.

Bạn cũng có thể tự quyết định. Hãy viết một thuộc tính trước tín hiệu của tích:

```systemverilog
(* use_dsp = "yes" *) logic signed [15:0] p;
```

`"yes"` là yêu cầu dùng DSP, `"no"` là yêu cầu dùng LUT.

## Bước 2: bên trong DSP có gì

![Các phần của một DSP](../../02_rtl_for_fpgas/images/dsp.svg)

*Hình 1. Một DSP, vẽ đơn giản đi một chút. Các ô xám là thanh ghi.*

DSP không chỉ là bộ nhân. Dữ liệu đi từ trái sang phải:

1. **Bộ cộng trước** (pre-adder) tính A + D hoặc D - A.
2. **Bộ nhân** nhận kết quả đó cùng với B: 27 x 18 bit.
3. **Bộ cộng** ở cuối có 48 bit. Nó cộng thêm được kết quả lần trước (*cộng dồn*), hoặc kết quả của DSP bên dưới.

Giữa các phần này có **thanh ghi**. Chúng có sẵn ở đó, và bạn được chọn dùng hay không dùng từng cái. Quy tắc để code chạy nhanh rất đơn giản: hãy dùng chúng. Mỗi thanh ghi nằm đúng chỗ trong code đều không tốn gì.

## Bước 3: một module nhỏ không có chân

Đến giờ bạn mới chỉ chạy bước tổng hợp. Muốn biết tốc độ thật, ta cần cả đặt cell và đi dây. Nhưng module của ta có 87 đầu vào và đầu ra, nếu là top thì tất cả sẽ thành chân chip. Trong một thiết kế thật, chúng chỉ là dây nối bên trong chip.

Vì vậy, hãy cho Vivado biết module này là một phần của một thứ lớn hơn. Cách này gọi là **out of context**:

1. Bấm **Settings** trong Flow Navigator, rồi bấm **Synthesis** (1).
2. Kéo xuống dòng cuối cùng, *More Options*. Bấm đúp vào ô bên cạnh (2) rồi gõ `-mode out_of_context`. Nhấn Enter.
3. Bấm **OK** (3). Nếu Vivado hỏi có tạo run mới không, bấm **No**.

![Tùy chọn cho module không có chân](../../02_rtl_for_fpgas/images/ooc.png)

*Hình 2. Không có tùy chọn này, bước đi dây sẽ dừng lại với lỗi về chân.*

File `clk.xdc` cho biết clock là 500 MHz:

```tcl
create_clock -name clk -period 2.000 [get_ports clk]
```

## Bước 4: nhân rồi cộng dồn

Phép tính được dùng nhiều nhất trong xử lý tín hiệu và mạng nơ-ron là đây: nhân hai số, rồi cộng tích vào một tổng. Nó được gọi là **MAC** (multiply and accumulate). `mac.sv` làm việc này:

```systemverilog
  always_ff @(posedge clk)
    if (!rst_n) begin
      {a1, b1, m, total} <= 0;
      {clear1, clear2}   <= 0;
    end else begin
      a1     <= a;       b1     <= b;        clear1 <= clear;
      m      <= a1 * b1;                     clear2 <= clear1;
      total  <= clear2 ? m : total + m;
    end
```

**Đoán trước:** so code với Hình 1. Thanh ghi nào nằm ở đâu? Còn lại gì cho LUT và flip-flop?

1. Đặt `mac` làm top rồi tổng hợp. Mở thiết kế sau tổng hợp và xem sơ đồ mạch.

![Sơ đồ của mac](../../02_rtl_for_fpgas/images/mac.png)

*Hình 3. Khối màu xanh là DSP. Bên ngoài chỉ còn hai flip-flop cho `clear` và hai cổng đảo, mà các cổng đảo này về sau cũng biến mất.*

2. Bấm vào DSP. Trong cửa sổ *Cell Properties*, chọn tab **Properties**.

![Các thanh ghi trong DSP](../../02_rtl_for_fpgas/images/prop.png)

*Hình 4. `AREG`, `BREG`, `MREG` và `PREG` đều bằng 1 (hai cái sau nằm phía dưới danh sách): DSP có dùng các thanh ghi của nó.*

`a1` và `b1` giờ là AREG và BREG, `m` là MREG, còn `total` là PREG. Cả module gọn trong một DSP.

3. Bấm **Run Implementation**. Khi xong, chọn **Cancel** rồi xem cột **WNS** trong *Design Runs*.

![Kết quả của mac](../../02_rtl_for_fpgas/images/mac_runs.png)

*Hình 5. WNS dương, vậy module chạy được ở 500 MHz.*

WNS là slack của đường chậm nhất. Trong 2 ns, ta còn dư 0.528 ns.

## Bước 5: vẫn mạch đó, với reset bất đồng bộ

Trong nhiều dự án ASIC, mọi flip-flop đều có reset bất đồng bộ. `mac_async.sv` được viết như vậy. Chỉ một dòng khác đi:

```systemverilog
  always_ff @(posedge clk or negedge rst_n)
```

**Đoán trước:** các thanh ghi trong DSP có reset đồng bộ nhưng không có reset bất đồng bộ. Vivado sẽ làm gì?

1. Đặt `mac_async` làm top rồi bấm **Run Implementation**.

![Kết quả của mac_async](../../02_rtl_for_fpgas/images/async_runs.png)

*Hình 6. Bây giờ slack đã âm.*

| | LUT | Flip-flop | DSP | WNS ở 500 MHz |
|---|---|---|---|---|
| `mac` | 0 | 2 | 1 | 0.528 ns |
| `mac_async` | 48 | 87 | 1 | -0.275 ns |

Các thanh ghi không vào được DSP nên trở thành flip-flop thường ở bên ngoài, và bộ cộng 48 bit rơi vào LUT. Cả khối DSP gần như chỉ còn mỗi bộ nhân được dùng. Mạch to hơn nhiều, mà lại không còn đạt 500 MHz.

> **Quy tắc:** trên FPGA, hãy dùng reset đồng bộ, `always_ff @(posedge clk)`, hoặc không dùng reset. Điều này đúng với DSP và cả block RAM.

## Bước 6: thêm một thanh ghi

So `mult.sv` với `mult3.sv`. File thứ hai có thêm một thanh ghi, ngay sau phép nhân:

```systemverilog
    m  <= a1 * b1;
    p  <= m;
```

1. Đặt `mult` làm top rồi tổng hợp. Trong thuộc tính của DSP, bạn thấy AREG, BREG và PREG bằng 1, còn MREG bằng 0, đúng như trong code.
2. Chạy implementation, mở thiết kế sau implementation và xem lại. Bây giờ MREG bằng 1 còn **PREG bằng 0**.

Vivado đã dời thanh ghi cuối của bạn! Từ AREG, qua bộ nhân *và* bộ cộng, rồi mới đến PREG là một quãng đường dài. Vì vậy, trong lúc implementation, nó lấy thanh ghi ở cuối đem đặt vào giữa, nơi có ích hơn. Nó được phép làm thế, vì kết quả vẫn ra ở đúng chu kỳ cũ.

3. Làm tương tự với `mult3`. Mạch này có đủ thanh ghi cho cả hai chỗ, nên không phải dời gì.

| W = 18 | Có kết quả sau | Thanh ghi trong DSP | Từ thanh ghi cuối đến đầu ra |
|---|---|---|---|
| `mult` | 2 chu kỳ | AREG, BREG, MREG | 1.21 ns |
| `mult3` | 3 chu kỳ | AREG, BREG, MREG, PREG | 0.30 ns |

Cột cuối là cái giá phải trả. Trong `mult`, sau thanh ghi cuối, kết quả vẫn phải đi qua bộ cộng, dù bạn chẳng cộng gì. Như vậy phần logic phía sau mất đi 0.9 ns. Ở 500 MHz, đó là gần nửa chu kỳ. Trong `mult3`, kết quả ra thẳng từ PREG.

Vậy muốn bộ nhân chạy nhanh, hãy dùng đủ các thanh ghi: một ở đầu vào, một sau phép nhân, và một ở cuối. Kích thước mạch vẫn vậy.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `Incorrect Loc for kria boards` hoặc lỗi về chân, và `Router not run` | các cổng của module nhỏ đã thành chân chip | đặt `-mode out_of_context` như ở bước 3 |
| cột DSP hiện 0 cho một phép nhân lớn | một đầu vào là lũy thừa của 2 như 8, hoặc không ai dùng kết quả | đọc các thông báo của bước tổng hợp |
| số DSP gấp đôi bạn nghĩ | một số có hơn 18 bit và số kia cũng vậy | thu nhỏ một trong hai số |
| kết quả âm trong mô phỏng và trên FPGA khác nhau | có một số không phải `signed`, nên cả phép tính thành không dấu | khai báo tất cả là `signed` |

## Bài tập

### Bài tập 1: bao nhiêu DSP?

**Yêu cầu.** Đoán trước, rồi kiểm tra bằng các module nhỏ như ở bài tập 1 của bài 5. Mọi đầu vào đều có thanh ghi, mọi số đều có dấu. Bạn có thể bắt đầu từ `mult.sv` rồi đổi độ rộng, hoặc đổi dòng tính tích.

| | Code | Bạn đoán |
|---|---|---|
| a | 25 bit x 18 bit | |
| b | 25 bit x 25 bit | |
| c | 16 bit x hằng số 8 | |
| d | 16 bit x hằng số 100 | |

**Hoàn thành khi** bạn giải thích được từng kết quả.

<details>
<summary>Lời giải</summary>

| | DSP | Vì sao |
|---|---|---|
| a | 1 | vừa trong 27 x 18 |
| b | 2 | cả hai số đều hơn 18 bit |
| c | 0 | nhân 8 là dịch 3 bit, nên chỉ là dây |
| d | 1 | 100 không phải lũy thừa của 2, và Vivado dùng DSP |

</details>

### Bài tập 2: tất cả trong một DSP

**Yêu cầu.** Viết module `diff_mac`. Nó tính tổng của `(a - b) * c` trên nhiều đầu vào. Phép tính này được dùng chẳng hạn để so sánh hai bức ảnh.

| Tín hiệu | Số bit | Ý nghĩa |
|---|---|---|
| `a`, `b`, `c` | 16, có dấu | đầu vào mới ở mỗi chu kỳ |
| `clear` | 1 | bắt đầu tổng mới, tính từ đầu vào của chu kỳ này |
| `total` | 48, có dấu | tổng, ra **4 chu kỳ** sau đầu vào |

**Quy tắc.**

- Một DSP và không có LUT nào. Được phép dùng ba flip-flop cho `clear`.
- Mạch phải chạy được ở 500 MHz.

**Trước khi viết**, hãy tìm từng phần của `(a - b) * c` trong Hình 1. `a - b` cần bao nhiêu bit? `c` phải đến bộ nhân ở chu kỳ nào?

**File:** `labs/06_dsp/ex/diff_mac.sv`

**Chạy:** mô phỏng với `labs/06_dsp/ex/tb_diff_mac.sv` và **Run All**. Sau đó đặt `diff_mac` làm top rồi chạy implementation.

**Hoàn thành khi** testbench báo `RESULT: PASS`, *Design Runs* hiện 1 DSP và 0 LUT, và WNS dương.

<details>
<summary>Gợi ý</summary>

Mỗi ô xám trên đường từ A đến P là một thanh ghi trong code của bạn: đầu tiên là `a1` và `b1`, rồi `diff`, rồi `m`, rồi `total`. `c` và `clear` phải chờ các tín hiệu khác, nên chúng cần nhiều thanh ghi hơn.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module diff_mac (
  input  logic               clk, rst_n,
  input  logic               clear,
  input  logic signed [15:0] a, b, c,
  output logic signed [47:0] total
);
  logic signed [15:0] a1, b1, c1, c2;
  logic signed [16:0] diff;
  logic signed [32:0] m;
  logic               clear1, clear2, clear3;

  always_ff @(posedge clk)
    if (!rst_n) begin
      {a1, b1, c1, c2, diff, m, total} <= 0;
      {clear1, clear2, clear3}         <= 0;
    end else begin
      a1    <= a;  b1 <= b;  c1 <= c;    clear1 <= clear;
      diff  <= a1 - b1;      c2 <= c1;   clear2 <= clear1;
      m     <= diff * c2;                clear3 <= clear2;
      total <= clear3 ? m : total + m;
    end
endmodule
```

`diff` cần 17 bit, vì -32768 - 32767 không vừa trong 16 bit. Kết quả: 1 DSP, 0 LUT, 3 flip-flop, và WNS là 0.639 ns.

</details>

## Cần nhớ

- Từ khoảng 11 bit trở lên, phép nhân đi vào DSP. Một DSP làm được tối đa 27 x 18 bit.
- DSP có bộ cộng trước, bộ nhân, bộ cộng 48 bit, và thanh ghi ở giữa. Hãy viết code theo đúng thứ tự đó.
- Dùng reset đồng bộ. Với reset bất đồng bộ, các thanh ghi không vào được DSP.
- Để thử riêng một module nhỏ, dùng `-mode out_of_context`.

Ở [bài 7](07_memories.md), bạn sẽ xem phần lớn thứ ba của con chip: bộ nhớ.
