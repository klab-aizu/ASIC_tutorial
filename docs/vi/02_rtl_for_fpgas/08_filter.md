<!-- en: 9e70062 -->
# Bài 8: một bộ lọc, cho ASIC và cho FPGA

Trong bài này, bạn lấy một bộ lọc chạy đúng, đem làm ASIC cũng ổn, rồi đưa nó lên FPGA. Nó chậm khủng khiếp. Sau đó bạn viết lại, lần này để ý đến hình dạng của FPGA. Bộ lọc mới nhanh gấp 8 lần, mà còn nhỏ hơn.

> **Trước khi bắt đầu:** bạn cần học xong các bài từ [5](05_code_to_luts.md) đến [7](07_memories.md), và có project `fit` với tùy chọn `-mode out_of_context`. Không cần board. Các file nằm trong `labs/08_filter`.

## Bộ lọc làm gì

**Bộ lọc FIR** tính trung bình của những số gần đây nhất, nhưng mỗi số có một trọng số riêng. Bộ lọc của ta có 16 trọng số, còn gọi là 16 **tap**:

```text
y = C[0] * x  +  C[1] * x[one cycle ago]  +  ...  +  C[15] * x[15 cycles ago]
```

Với bộ trọng số này, đây là bộ lọc thông thấp. Những thay đổi chậm đi qua được, những thay đổi nhanh thì biến mất. Bạn có thể dùng nó để khử nhiễu trong âm thanh. Hãy xem nó hoạt động trước:

1. Thêm `fir_asic.sv` và `fir_fpga.sv` trong `labs/08_filter` làm file thiết kế, và `tb_fir.sv` cùng `tb_wave.sv` làm file mô phỏng.
2. Đặt `tb_wave` làm top của mô phỏng rồi chạy với **Run All**.
3. Với `x`, `asic` và `fpga`, chọn radix *Signed Decimal* và kiểu dạng sóng *Analog*, như ở bài 7. Sau đó bấm **Zoom Fit**.

![Đầu vào và hai đầu ra](../../02_rtl_for_fpgas/images/fir_wave.png)

*Hình 1. Phần nhiễu nhanh trong `x` đã mất ở cả hai đầu ra. `fpga` ra muộn hơn `asic` 16 chu kỳ. Đoạn đỏ lúc đầu nghĩa là giá trị chưa xác định, vì phiên bản này không có reset.*

4. Bây giờ đặt `tb_fir` làm top và chạy. Nó so cả hai bộ lọc với công thức trên 5000 số ngẫu nhiên, và phải báo `RESULT: PASS`.

Vậy cả hai phiên bản đều đúng. Giờ hãy xem chúng nhanh đến đâu.

## Bước 1: bộ lọc cho ASIC

`fir_asic.sv` được viết y như công thức: một hàng thanh ghi giữ các đầu vào cũ, rồi tính tất cả trong một chu kỳ.

```systemverilog
  always_comb begin
    sum = 0;
    for (int i = 0; i < 16; i++) sum += line[i] * C[i];
  end
```

![Bộ lọc viết theo công thức](../../02_rtl_for_fpgas/images/fir_direct.svg)

*Hình 2. 16 phép nhân và một tổng lớn nằm giữa hai thanh ghi.*

Mọi thanh ghi đều có reset bất đồng bộ, như trong nhiều dự án ASIC.

**Đoán trước:** Vivado làm gì với 16 phép nhân và với tổng? Mạch có đạt 500 MHz không?

1. Đặt `fir_asic` làm top. Clock vẫn lấy từ `clk.xdc`, 500 MHz.
2. Bấm **Run Implementation** rồi xem *Design Runs*.
3. Mở thiết kế sau implementation, bấm **Report Timing Summary**, **OK**. Bấm vào con số màu xanh cạnh *Worst Negative Slack*. Bạn sẽ thấy danh sách các đường chậm nhất.

![Đường chậm nhất của bộ lọc đầu tiên](../../02_rtl_for_fpgas/images/asic_path.png)

*Hình 3. Đường chậm nhất đi qua 35 tầng logic và mất 16.4 ns.*

Slack khoảng -14.4 ns. Đường này cần 16.4 ns thay vì 2 ns, nên bộ lọc chỉ chạy được đến khoảng **61 MHz**.

Vì sao? Vivado dùng một DSP cho mỗi tap, và dùng bộ cộng trong DSP để tính tổng. Nhưng như vậy tín hiệu phải đi qua tất cả các DSP, cái này nối cái kia, trong đúng một chu kỳ.

Với ASIC, bước tổng hợp sẽ dựng một cây cộng tốt và chọn cổng lớn hơn cho đường chậm. Ở đây, các bộ phận đã cố định. Chỉ có bạn mới đổi được hình dạng của mạch.

## Bước 2: bộ lọc cho FPGA

Từ bài 6, bạn đã biết DSP làm được gì: nhân, cộng kết quả của DSP bên dưới, và giữ mọi thứ trong thanh ghi. Bộ lọc chính là việc đó, lặp lại 16 lần. Vậy hãy cho mỗi tap một DSP, và để tổng đi từ cái này sang cái kia:

![Bộ lọc với tổng di chuyển](../../02_rtl_for_fpgas/images/fir_systolic.svg)

*Hình 4. Mỗi tap cộng tích của mình vào, rồi chuyển tổng cho tap kế tiếp ở chu kỳ sau.*

Ở đây có một mẹo. Mỗi chu kỳ, tổng tiến một tap. Nếu `x` cũng tiến một tap mỗi chu kỳ thì tổng luôn gặp cùng một `x`, và như vậy là sai. Vì thế `x` phải đi chậm hơn tổng: ở mỗi tap, nó đi qua **hai** thanh ghi.

```systemverilog
  always_ff @(posedge clk)
    for (int i = 0; i < 16; i++) begin
      a[i] <= (i == 0) ? x : b[i-1];
      b[i] <= a[i];
      m[i] <= a[i] * C[i];
      p[i] <= (i == 0) ? m[i] : p[i-1] + m[i];
    end
```

Mạch không có reset. Sau 32 chu kỳ, mọi số cũ đã trôi đi hết.

1. Đặt `fir_fpga` làm top rồi bấm **Run Implementation**.

![Kết quả của bộ lọc thứ hai](../../02_rtl_for_fpgas/images/fpga_runs.png)

*Hình 5. 16 DSP, không có LUT, không có flip-flop.*

Cuộn sang trái để xem WNS: 0.737 ns, vậy phiên bản này chạy được ở 500 MHz.

2. Mở thiết kế sau implementation. Trong cửa sổ *Netlist*, mở **Leaf Cells** rồi chọn từ `p_reg[0]` đến `p_reg[15]` (bấm vào cái đầu, rồi giữ Shift bấm vào cái cuối). Trong cửa sổ *Device*, bấm **Auto-fit Selection**.

![Bộ lọc trên chip](../../02_rtl_for_fpgas/images/fpga_device.png)

*Hình 6. 16 DSP (màu trắng) đứng thành một cột, cái này trên cái kia.*

Giữa hai DSP cạnh nhau trong một cột có những dây riêng, chỉ dành cho việc này. Chúng rất ngắn, và không chiếm dây thường của chip.

## Bước 3: so sánh

| | `fir_asic` | `fir_fpga` |
|---|---|---|
| LUT | 18 | 0 |
| Flip-flop | 257 | 0 |
| DSP | 16 | 16 |
| Slack ở 500 MHz | -14.4 ns | 0.7 ns |
| Chạy được đến | khoảng 61 MHz | hơn 500 MHz |
| Số kết quả mỗi chu kỳ | 1 | 1 |
| Có kết quả sau | 2 chu kỳ, ở 61 MHz là 33 ns | 18 chu kỳ, ở 500 MHz là 36 ns |

Hãy nhìn dòng cuối. Bộ lọc thứ hai cần thêm 16 chu kỳ, nhưng các chu kỳ đều ngắn, nên thời gian gần như bằng nhau. Và mỗi giây nó cho ra 500 triệu kết quả, chứ không phải 61 triệu.

Đây là ý quan trọng nhất của phần B: **trên FPGA, thêm thanh ghi gần như không tốn gì, mà lại làm mạch nhanh lên.** LUT nào cũng có flip-flop bên cạnh, DSP nào cũng có thanh ghi bên trong. Dùng hay không thì chúng vẫn nằm đó.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| bộ lọc đúng với các số không đổi, nhưng sai với số ngẫu nhiên | `x` và tổng đi cùng tốc độ | dùng hai thanh ghi cho `x` ở mỗi tap |
| 16 DSP nhưng kèm hàng trăm flip-flop | có reset bất đồng bộ | bỏ reset |
| tổng sai khi số lớn | tổng có quá ít bit | 16 tích 32 bit cần 36 bit |
| sau tổng hợp slack âm, nhưng chạy lại thì cột không hiện gì | kết quả đã cũ | chạy lại implementation |

## Bài tập: vẫn bộ lọc đó với 8 DSP

**Yêu cầu.** Bộ trọng số đối xứng từ hai đầu: `C[0] = C[15]`, `C[1] = C[14]`, và cứ thế. Vậy bạn có thể cộng hai đầu vào trước rồi chỉ nhân một lần:

```text
C[0] * x[0] + C[15] * x[15]  =  C[0] * (x[0] + x[15])
```

Trong DSP, phía trước bộ nhân có một bộ cộng. Hãy viết `fir_half` cho cùng kết quả mà chỉ dùng 8 DSP.

| Tín hiệu | Số bit | Ý nghĩa |
|---|---|---|
| `x` | 16, có dấu | một số mới ở mỗi chu kỳ |
| `y` | 36, có dấu | kết quả, ra **11 chu kỳ** sau đầu vào mới nhất của nó |

**Quy tắc.**

- 8 DSP, và chạy được ở 500 MHz.
- Mỗi chu kỳ một kết quả mới, như trước.

**Trước khi viết**, hãy vẽ ba tap ra giấy như Hình 4. Vẽ bên cạnh một hàng 16 thanh ghi cho `x`. Tổng đến tap `i` muộn hơn tap 0 đúng `i` chu kỳ. Trong thời gian đó, mọi số trong hàng đã dịch đi `i` chỗ. Vậy tap `i` phải đọc hai chỗ nào?

**File:** `labs/08_filter/ex/fir_half.sv`

**Chạy:** mô phỏng với `labs/08_filter/ex/tb_half.sv`. Sau đó đặt `fir_half` làm top rồi chạy implementation.

**Hoàn thành khi** testbench báo `RESULT: PASS`, *Design Runs* hiện 8 DSP, và WNS dương.

<details>
<summary>Gợi ý 1</summary>

Với tap 0: `line[0]` và `line[15]`. Tap 1 cần cặp `C[1]` và `C[14]`, tức `x[1]` và `x[14]`. Nhưng nó nhìn muộn hơn một chu kỳ. Lúc đó hai số này đang ở chỗ 2 và 15.

</details>

<details>
<summary>Gợi ý 2</summary>

Tap `i` cần `line[2*i]` và luôn cần `line[15]`. Các thanh ghi lần lượt là: tổng của hai số, rồi tích, rồi tổng di chuyển.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module fir_half (
  input  logic               clk,
  input  logic signed [15:0] x,
  output logic signed [35:0] y
);
  // the first half of the numbers; the second half is the same, from the other end
  localparam logic signed [15:0] C [8] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601};

  logic signed [15:0] line [16];         // x from 1 to 16 cycles ago
  logic signed [16:0] s [8];
  logic signed [32:0] m [8];
  logic signed [35:0] p [8];

  always_ff @(posedge clk) begin
    line[0] <= x;
    for (int i = 1; i < 16; i++) line[i] <= line[i-1];
    for (int i = 0; i < 8; i++) begin
      s[i] <= line[2*i] + line[15];
      m[i] <= s[i] * C[i];
      p[i] <= (i == 0) ? m[i] : p[i-1] + m[i];
    end
  end

  assign y = p[7];
endmodule
```

Kết quả: 8 DSP, 8 LUT, 16 flip-flop, và WNS là 0.408 ns. Các LUT là SRL của bài 5. Chúng giữ một phần của hàng, vì hàng này không có reset.

</details>

## Cần nhớ

- Code có thể đúng mà hình dạng vẫn không hợp với con chip.
- Mỗi tap một DSP, và một tổng đi từ cái này sang cái kia: hình dạng này được dùng cho bộ lọc và cả cho mạng nơ-ron.
- Nếu tổng có một thanh ghi ở mỗi tap thì `x` cần hai.
- Nhiều chu kỳ hơn không có nghĩa là chậm hơn. Hãy đếm số kết quả mỗi giây.

Phần B kết thúc ở đây. Phần C bắt đầu từ [bài 9](../03_timing_and_debug/09_timing_reports.md): bạn sẽ học cách đọc báo cáo timing, tìm đường chậm trong một thiết kế bất kỳ, rồi sửa nó.
