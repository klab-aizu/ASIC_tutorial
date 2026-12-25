<!-- en: a773c41 -->
# Bài 7: bộ nhớ

Phần lớn thiết kế thật phải nhớ rất nhiều: một dòng ảnh, bộ trọng số của mạng nơ-ron, một giây âm thanh. Dùng flip-flop cho việc này thì quá đắt. Học xong bài này, bạn viết được những bộ nhớ đi vào đúng khối của chip, và biết những lỗi nhỏ biến bộ nhớ thành hàng nghìn LUT.

> **Trước khi bắt đầu:** bạn cần project `fit` từ bài [5](05_code_to_luts.md) và bài [6](06_dsp.md), với tùy chọn `-mode out_of_context`. Không cần board. Các file nằm trong `labs/07_memory`.

## Ba loại bộ nhớ

| | LUTRAM | Block RAM (BRAM) | UltraRAM (URAM) |
|---|---|---|---|
| Nằm ở đâu | trong LUT của một nửa số slice | khối riêng | khối riêng |
| Kích thước mỗi cái | 64 bit cho mỗi LUT | 36 Kbit, cũng dùng được thành hai nửa 18 Kbit | 288 Kbit |
| Hình dạng mỗi cái | độ rộng tùy ý | từ 32768 x 1 đến 512 x 72 | luôn là 4096 x 72 |
| Trên chip của ta | 57600 LUT, khoảng 3.5 Mbit | 144 khối, tổng cộng khoảng 5 Mbit | 64 khối, tổng cộng 18 Mbit |
| Đọc | ngay lập tức, hoặc theo clock | chỉ theo clock | chỉ theo clock |
| Có thể có sẵn giá trị từ file | có | có | không |

Bạn không phải tự tay chọn khối. Bạn viết một bộ nhớ bằng SystemVerilog, và Vivado lấy khối phù hợp. Nhưng nó xem bạn viết *như thế nào*, nhất là cách bạn đọc.

## Bước 1: hai cách đọc

Xem `ram_async.sv` và `ram_sync.sv`. Cả hai chứa 1024 số 8 bit, có một cổng ghi và một cổng đọc. Chỉ khác nhau ở cách đọc.

```systemverilog
  assign rdata = mem[raddr];          // ram_async: outside of the always_ff
```

```systemverilog
  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    rdata <= mem[raddr];              // ram_sync: inside of the always_ff
  end
```

![Đọc bất đồng bộ và đọc đồng bộ](../../02_rtl_for_fpgas/images/read.svg)

*Hình 1. Khi đọc đồng bộ, dữ liệu ra sau cạnh clock tiếp theo.*

Hãy xem trong mô phỏng:

1. Thêm `ram_async.sv`, `ram_sync.sv`, `ram_rst.sv` và `ram_ultra.sv` làm file thiết kế, và `tb_ram.sv` làm file mô phỏng.
2. Trong *Simulation Sources*, đặt `tb_ram` làm top. Bấm **Run Simulation**, **Run Behavioral Simulation**.
3. Bấm **Run All** (F3) trên thanh công cụ rồi xem cuối *Tcl Console*. Phải có `RESULT: PASS`.
4. Vivado mở file ở chỗ `$finish`. Quay lại tab dạng sóng (*Untitled 1*) rồi bấm **Zoom Fit**. Phần đọc bắt đầu ở khoảng 10.3 us. Bấm vào chỗ đó, rồi bấm **Zoom In** cho đến khi đọc được các giá trị. So sánh `r_async` với `r_sync`.

![Hai bộ nhớ trong mô phỏng](../../02_rtl_for_fpgas/images/wave.png)

*Hình 2. `r_async` đổi cùng lúc với `raddr`. `r_sync` có cùng các giá trị, nhưng chỉ sau cạnh lên kế tiếp.*

## Bước 2: vẫn bộ nhớ đó, trên phần cứng

**Đoán trước:** 1024 x 8 bit = 8192 bit. Nếu mỗi LUT chứa 64 bit thì cần bao nhiêu LUT?

1. Đặt `ram_async` làm top trong *Design Sources* rồi tổng hợp. Xem cột **LUT** và **BRAM** trong *Design Runs*.
2. Làm tương tự với `ram_sync`.
3. Mở thiết kế sau tổng hợp của `ram_sync` và xem sơ đồ mạch.

![Bộ nhớ là một block RAM](../../02_rtl_for_fpgas/images/sync.png)

*Hình 3. Cả bộ nhớ là một khối. `RAMB18E2` là nửa BRAM, nên Vivado tính là 0.5.*

| | LUT | BRAM |
|---|---|---|
| `ram_async` | 208 | 0 |
| `ram_sync` | 0 | 0.5 |

BRAM có một thanh ghi ở đầu vào địa chỉ, và bạn không tắt được nó. Vì vậy BRAM không trả lời được trong cùng chu kỳ. Khi đọc bất đồng bộ, Vivado không còn cách nào khác ngoài dùng LUT. 160 LUT giữ dữ liệu (tính theo số bit thì 128 là đủ, nhưng địa chỉ đọc và địa chỉ ghi tách riêng nên tốn thêm), và 48 LUT để chọn giữa chúng. Đó lại là cái multiplexer lớn ở bài 5.

> **Quy tắc:** hãy đọc bộ nhớ bên trong `always_ff @(posedge clk)`, và tính trước một chu kỳ mà nó cần.

## Bước 3: lớn và nhỏ

Sửa `DEPTH` trong `ram_sync.sv` và `ram_async.sv`, rồi tự làm lại hai hoặc ba dòng của bảng này:

| Số lượng số 8 bit | đọc bất đồng bộ | đọc đồng bộ |
|---|---|---|
| 32 | 8 LUT | 8 LUT |
| 64 | 10 LUT | 10 LUT |
| 256 | 52 LUT | 52 LUT |
| 512 | 104 LUT | 0.5 BRAM |
| 2048 | 424 LUT | 0.5 BRAM |
| 4096 | 845 LUT | 1 BRAM |
| 8192 | | 2 BRAM |

Với bộ nhớ nhỏ, Vivado dùng LUT, kể cả khi đọc đồng bộ. Lấy cả một BRAM cho 256 bit thì phí.

Độ rộng cũng đáng kể. Một BRAM cho bạn tối đa 72 bit mỗi chu kỳ:

| Hình dạng | Số bit | BRAM |
|---|---|---|
| 2048 x 8 | 16 K | 0.5 |
| 512 x 36 | 18 K | 0.5 |
| 512 x 72 | 36 K | 1 |
| 1024 x 72 | 72 K | 2 |

Nếu muốn dùng loại khối khác, hãy nói rõ bằng một thuộc tính: `"distributed"` cho LUT, `"block"` hoặc `"ultra"`.

```systemverilog
(* ram_style = "ultra" *) logic [W-1:0] mem [DEPTH];
```

`ram_ultra.sv` chứa 16384 số 64 bit, tức 1 Mbit. Có thuộc tính này, nó cần 4 URAM. Không có thì nó chiếm 28.5 BRAM, một phần năm số ta có. Vậy với bộ nhớ lớn, hãy nghĩ đến URAM.

## Bước 4: cái lỗi mang tên reset

Ở khóa RTL, bạn đã học là phải reset các thanh ghi. `ram_rst.sv` làm điều đó với cả bộ nhớ:

```systemverilog
    if (!rst_n) begin
      for (int i = 0; i < DEPTH; i++) mem[i] <= 0;
      rdata <= 0;
    end else begin
```

**Đoán trước:** Vivado làm gì với vòng lặp này?

1. Đặt `ram_rst` làm top, tổng hợp rồi xem *Design Runs*. Lần này lâu hơn trước.

![Bộ nhớ có reset](../../02_rtl_for_fpgas/images/rst_runs.png)

*Hình 4. 8200 flip-flop cho một bộ nhớ vốn nằm vừa trong nửa BRAM.*

Vòng lặp muốn xóa cả 1024 số trong một chu kỳ clock. Không bộ nhớ nào làm được, vì nó chỉ có một hoặc hai cổng. Thế là mỗi bit thành một flip-flop: 8200 flip-flop và 3293 LUT, bằng 2.8 % cả con chip chỉ để chứa 1 KB.

Bộ nhớ trong FPGA không cần reset. Sau khi nạp bitstream, nó chứa toàn số 0, hoặc các giá trị trong file của bạn. Nếu thật sự cần xóa nó về sau, hãy dùng bộ đếm để ghi số 0 vào, mỗi chu kỳ một địa chỉ.

## Bước 5: khởi đầu với giá trị từ file

Bộ nhớ không ai ghi vào gọi là **ROM**. Nội dung của nó lấy từ một file và là một phần của bitstream. `rom.sv` chứa một chu kỳ sóng sin:

```systemverilog
  logic signed [7:0] mem [1024];

  initial $readmemh("sine.mem", mem);

  always_ff @(posedge clk) data <= mem[addr];
```

Trên ASIC, khối `initial` chẳng làm gì. Trên FPGA, `$readmemh` trong khối `initial` có tác dụng thật, cả trong mô phỏng lẫn trên phần cứng.

1. Thêm `rom.sv` **và** `sine.mem` làm file thiết kế, và `tb_rom.sv` làm file mô phỏng. Đặt `tb_rom` làm top của mô phỏng.
2. Chạy mô phỏng rồi bấm **Run All**.
3. Bấm chuột phải vào `data` trong cửa sổ dạng sóng. Chọn **Radix**, **Signed Decimal**, rồi **Waveform Style**, **Analog**. Sau đó bấm **Zoom Fit**.

![Sóng sin từ ROM](../../02_rtl_for_fpgas/images/sine.png)

*Hình 5. Các con số lấy từ file.*

4. Đặt `rom` làm top của thiết kế rồi tổng hợp. Nó cần 0.5 BRAM.

Ở phần E, trọng số của mạng nơ-ron cũng vào FPGA theo cách này.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| hàng trăm LUT mà không có BRAM | đọc bất đồng bộ, hoặc bộ nhớ nhỏ | đọc bên trong `always_ff` |
| hàng nghìn flip-flop, và tổng hợp rất lâu | bộ nhớ có reset, hoặc dùng hơn hai địa chỉ trong một chu kỳ | bỏ reset; chỉ dùng một lần ghi và một lần đọc |
| mọi dữ liệu là `X` trong mô phỏng, hoặc bước tổng hợp cảnh báo không mở được file `.mem` | file chưa có trong project | thêm nó làm file thiết kế |
| mọi kết quả đều chậm một nhịp | đọc đồng bộ mất một chu kỳ | làm trễ các tín hiệu khác một chu kỳ luôn |

## Bài tập

### Bài tập 1: chọn bộ nhớ (trên giấy)

**Yêu cầu.** Bạn sẽ dùng loại bộ nhớ nào, và bao nhiêu khối?

| | Bộ nhớ |
|---|---|
| a | 16 số 32 bit, các thanh ghi của một bộ xử lý nhỏ |
| b | một dòng của ảnh full HD, 1920 điểm ảnh 24 bit |
| c | cả một bức ảnh 1920 x 1080 điểm ảnh, 24 bit |
| d | 1000 trọng số 8 bit không bao giờ đổi |

**Hoàn thành khi** mỗi dòng có đáp án kèm lý do.

<details>
<summary>Lời giải</summary>

- **a:** LUTRAM. 512 bit thì quá ít để dùng BRAM.
- **b:** BRAM. Hình dạng 2048 x 24 cần 48 Kbit, tức 1.5 BRAM: một khối 2048 x 18 và nửa khối 2048 x 9.
- **c:** 1920 x 1080 x 24 = 49.8 Mbit. Toàn bộ BRAM và URAM cộng lại chỉ có 23 Mbit. Bức ảnh phải nằm trong bộ nhớ DDR của board, và mỗi lúc chỉ có vài dòng ở trong FPGA.
- **d:** nửa BRAM, giá trị lấy từ file. URAM không có sẵn giá trị ban đầu được.

</details>

### Bài tập 2: một đường trễ rất dài

**Yêu cầu.** Ở bài 5, đường trễ không có reset cần một LUT cho 32 chu kỳ và 1 bit. Bây giờ bạn cần trễ 1920 chu kỳ cho các số 8 bit, đúng bằng một dòng ảnh full HD. Nếu dùng SRL thì mất 480 LUT. Hãy viết `delay_ram` làm việc này chỉ với nửa BRAM.

| Tín hiệu | Số bit | Ý nghĩa |
|---|---|---|
| `d` | 8 | một số mới ở mỗi chu kỳ |
| `q` | 8 | số của `N` chu kỳ trước, giống hệt một thanh ghi dịch `N` tầng |

**Quy tắc.**

- Một bộ nhớ và một bộ đếm. Không số nào phải di chuyển.
- Trong `N` chu kỳ đầu sau reset, `q` có giá trị gì cũng được.

**Trước khi viết**, hãy tưởng tượng 1920 hòm thư xếp thành vòng tròn. Mỗi chu kỳ, bạn bước đến hòm tiếp theo, lấy lá thư cũ ra và bỏ lá thư mới vào. Khi bạn quay lại, lá thư đã nằm đó bao lâu? Và việc đọc mất mấy chu kỳ?

**File:** `labs/07_memory/ex/delay_ram.sv`

**Chạy:** mô phỏng với `labs/07_memory/ex/tb_delay_ram.sv`. Sau đó đặt `delay_ram` làm top rồi tổng hợp.

**Hoàn thành khi** testbench báo `RESULT: PASS`, và *Design Runs* hiện 0.5 BRAM cùng không quá 20 LUT.

<details>
<summary>Gợi ý 1</summary>

Chỉ cần một địa chỉ, dùng cho cả đọc và ghi. Nhờ có `<=`, lệnh đọc vẫn lấy được số cũ.

</details>

<details>
<summary>Gợi ý 2</summary>

Nếu testbench nói bạn chậm một chu kỳ: việc đọc đồng bộ đã là một trong N chu kỳ rồi. Vậy vòng tròn chỉ cần N - 1 hòm thư.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module delay_ram #(
  parameter N = 1920
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  logic [7:0]           mem [N-1];
  logic [$clog2(N)-1:0] pos;

  always_ff @(posedge clk)
    if (!rst_n || pos == N - 2) pos <= 0;
    else                        pos <= pos + 1;

  always_ff @(posedge clk) begin
    q        <= mem[pos];           // the old number, from N-1 cycles ago
    mem[pos] <= d;                  // the new one takes its place
  end
endmodule
```

Kết quả: 0.5 BRAM, 10 LUT và 11 flip-flop. Reset chỉ dành cho bộ đếm. Bộ nhớ kiểu này gọi là **bộ đệm vòng** (ring buffer), còn trong xử lý ảnh thì gọi là **line buffer**.

</details>

## Cần nhớ

- Đọc theo clock, và không bao giờ reset bản thân bộ nhớ.
- Bộ nhớ nhỏ vào LUT, cỡ vừa vào BRAM 36 Kbit, cỡ lớn vào URAM 288 Kbit.
- `$readmemh` trong khối `initial` nạp sẵn dữ liệu cho BRAM, kể cả trên phần cứng.
- Đừng di chuyển dữ liệu. Hãy di chuyển địa chỉ.

Ở [bài 8](08_filter.md), bạn sẽ gom ba bài vừa rồi lại để làm một bộ lọc nhanh gấp 8 lần.
