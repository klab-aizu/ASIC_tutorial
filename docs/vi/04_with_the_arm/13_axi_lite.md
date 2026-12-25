<!-- en: a773c41 -->
# Bài 13: đưa số từ Python vào mạch

Đến giờ, các mạch của bạn sống một mình trên chip. Bộ xử lý chỉ nạp chúng vào rồi thôi. Trong bài này, vài dòng Python sẽ ghi hai số vào mạch, cho nó chạy, rồi đọc kết quả ra.

> **Trước khi bắt đầu:** bạn cần board, như ở [bài 3](../01_getting_started/03_the_board.md). Các file nằm trong `labs/13_axi_lite`. Mạch là `gcd.sv` của khóa RTL: nó tìm ước chung lớn nhất của hai số bằng cách lấy số lớn trừ số nhỏ, lặp đi lặp lại.

## Mạch của bạn như một mẩu bộ nhớ

Bộ xử lý chỉ biết hai cách nói chuyện với thế giới xung quanh: ghi một số vào một địa chỉ, và đọc một số từ một địa chỉ. Phần lớn địa chỉ thuộc về bộ nhớ DDR. Nhưng chip có thể dành một ít cho mạch của bạn.

![Các địa chỉ của bộ xử lý](../../04_with_the_arm/images/map.svg)

*Hình 1. Với bộ xử lý, mạch của bạn là bốn con số nằm ở một địa chỉ nào đó.*

Ta gọi các con số này là **thanh ghi**. Mạch của ta có:

| Địa chỉ | Tên | Làm gì |
|---|---|---|
| base + `0x00` | control | ghi 1 để bắt đầu. Khi đọc, 1 nghĩa là "đã xong" |
| base + `0x04` | a | số thứ nhất |
| base + `0x08` | b | số thứ hai |
| base + `0x0C` | result | chỉ để đọc |

Các địa chỉ cách nhau 4, vì mỗi thanh ghi có 32 bit, tức 4 byte, mà địa chỉ thì đếm theo byte.

## AXI-Lite: quy tắc của cuộc trò chuyện

Phía ARM nói **AXI**, một chuẩn mà gần như khối nào trên chip này cũng hiểu. **AXI-Lite** là dạng đơn giản của nó: mỗi lần một số. Nó gồm năm kênh, và mỗi kênh là một phép bắt tay valid/ready như bạn đã học ở khóa RTL: một giá trị được chuyển đi ở chu kỳ mà `valid` và `ready` cùng bằng 1.

![Năm kênh](../../04_with_the_arm/images/lite.svg)

*Hình 2. Ba kênh để ghi, hai kênh để đọc.*

Vì sao ghi mà cũng cần trả lời? Vì bộ xử lý chỉ được đi tiếp khi con số đã đến nơi. Nếu không, nó có thể đọc kết quả trước cả khi lệnh bắt đầu đến được mạch.

![Một lần ghi trên các dây](../../04_with_the_arm/images/writewave.svg)

*Hình 3. Địa chỉ có thể đến trước dữ liệu. Mạch của ta chờ đến khi có đủ cả hai.*

## Bước 1: đọc code

Mở `gcd_axi.sv`. Phần ghi rất ngắn:

```systemverilog
  assign write   = awvalid && wvalid && !bvalid;
  assign awready = write;
  assign wready  = write;
```

Ta nhận địa chỉ và dữ liệu trong cùng một chu kỳ, và chỉ khi câu trả lời trước đã được lấy đi. Sau đó `awaddr[5:2]` cho biết đó là thanh ghi nào. Hai bit thấp nhất luôn bằng 0 nên không ai cần đến.

`start` chỉ bằng 1 trong một chu kỳ. `finished` về 0 khi bắt đầu, lên 1 khi `done` đến, rồi giữ nguyên. **Đoán trước:** vì sao bộ xử lý không thể cứ thế đọc `done`?

`done` bằng 1 trong một chu kỳ, tức 10 ns. Từ Python, bộ xử lý cần vài micro giây để đọc một thanh ghi. Gần như lần nào nó cũng bỏ lỡ. Đây là quy tắc cho mọi thanh ghi: một sự kiện ngắn phải được giữ lại cho đến khi có người nhìn thấy.

`gcd_top.v` chỉ đặt cho các dây những cái tên đúng chuẩn, như `s_axi_awaddr`. Đó là file Verilog (`.v`), vì block design của Vivado không nhận file SystemVerilog làm khối. Các file nằm bên trong thì có thể là SystemVerilog.

## Bước 2: mô phỏng

1. Tạo project mới tên là `gcd` trong thư mục `work`. Chọn board KV260 như ở bài 1.
2. Thêm `gcd.sv`, `gcd_axi.sv` và `gcd_top.v` làm file thiết kế, và `tb_gcd_axi.sv` làm file mô phỏng.
3. Chạy behavioral simulation, rồi **Run All**.

```text
RESULT: PASS
```

Testbench làm đúng những gì bộ xử lý sẽ làm. Nó còn nghỉ ngẫu nhiên giữa địa chỉ, dữ liệu và câu trả lời. Bộ xử lý thật cũng vậy.

## Bước 3: block design

Ở bài 2, block design chỉ có một khối. Bây giờ nó có thêm mạch của bạn, và Vivado sẽ vẽ các dây nối.

1. Bấm **Create Block Design** và đặt tên `system`.
2. Bấm dấu cộng, thêm **Zynq UltraScale+ MPSoC**, rồi bấm **Run Block Automation** như ở bài 2.
3. Bấm đúp vào khối. Trong *PS-PL Configuration*, *PS-PL Interfaces*, *Master Interface*, giữ dấu tích ở **AXI HPM0 FPD** và bỏ dấu tích ở **AXI HPM1 FPD**. Một kết nối là đủ. Bấm **OK**.

   ![Giữ lại một giao diện](../../04_with_the_arm/images/gcd_ps.png)

4. Bấm chuột phải vào chỗ trống trên sơ đồ rồi chọn **Add Module**. Danh sách hiện ra những module trong project có thể làm khối. Chọn `gcd_top` rồi bấm **OK**.

   ![Module của bạn trong danh sách](../../04_with_the_arm/images/gcd_module.png)

5. Khối này có tên `gcd_top_0`. Bấm vào nó, rồi đổi *Name* trong cửa sổ **Block Properties** thành `gcd`. Ta sẽ dùng tên này trong Python.

   ![Khối mới và tên của nó](../../04_with_the_arm/images/gcd_block.png)

   Vivado đã nhận ra các tên `s_axi_...` và gom cả 17 dây vào một đầu cắm.

6. Bấm **Run Connection Automation** ở dòng màu xanh lá. Đánh dấu **All Automation** rồi bấm **OK**.

   ![Vivado tự nối dây](../../04_with_the_arm/images/gcd_auto.png)

7. Bấm **Regenerate Layout** (vòng tròn có mũi tên) rồi **Validate Design**.

   ![Hệ thống hoàn chỉnh](../../04_with_the_arm/images/gcd_bd.png)

   *Hình 4. Vivado đã thêm hai khối. Một khối tạo reset. Khối kia, AXI Interconnect, xem từng địa chỉ rồi đưa đến đúng khối.*

8. Mở tab **Address Editor** cạnh *Diagram*.

   ![Địa chỉ của mạch](../../04_with_the_arm/images/gcd_address.png)

   *Hình 5. Mạch của bạn bắt đầu ở địa chỉ `0xA000_0000` và có 4 KB.*

9. Lưu lại. Trong *Sources*, bấm chuột phải vào `system`, chọn **Create HDL Wrapper**, rồi **OK**.
10. Lần này ta không cần tự viết `top.sv`. Bấm chuột phải vào `system_wrapper` rồi chọn **Set as Top**.
11. Bấm **Generate Bitstream**. Lần này lâu hơn trước, vì các khối của Vivado cũng phải được tổng hợp: khoảng 5 đến 10 phút.

## Bước 4: nói chuyện với nó

1. Chép hai file ra và đặt cho chúng cùng tên, như ở bài 3:

   | Từ `work/gcd` | Tên mới |
   |---|---|
   | `gcd.runs/impl_1/system_wrapper.bit` | `gcd.bit` |
   | `gcd.gen/sources_1/bd/system/hw_handoff/system.hwh` | `gcd.hwh` |

2. Đưa chúng vào một thư mục mới tên `gcd` trong Jupyter, rồi tạo notebook ở đó. Ô đầu tiên:

   ```python
   from pynq import Overlay
   ol = Overlay('gcd.bit')
   ol.ip_dict.keys()
   ```

   Kết quả có `'gcd'`, và có cả hệ thống bộ xử lý. (Chúng tôi đặt tên nó là `ps` nên trong hình là tên này. Của bạn là `zynq_ultra_ps_e_0`.) PYNQ đã đọc file `.hwh`, nên nó biết khối của bạn cùng địa chỉ của khối đó.

3. Bây giờ hãy tự tay làm những gì testbench đã làm:

   ```python
   g = ol.gcd
   g.write(0x04, 48)
   g.write(0x08, 36)
   g.write(0x00, 1)
   print(g.read(0x00), g.read(0x0C))
   ```

   Bạn nhận được `1 12`: đã xong, và kết quả là 12.

4. Gói lại thành một hàm rồi so với Python 1000 lần:

   ```python
   import math, random

   def gcd(a, b):
       g.write(0x04, a)
       g.write(0x08, b)
       g.write(0x00, 1)
       while g.read(0x00) == 0:
           pass
       return g.read(0x0C)

   errors = 0
   for i in range(1000):
       a, b = random.randint(1, 65535), random.randint(1, 65535)
       if gcd(a, b) != math.gcd(a, b):
           errors += 1
   print(errors, 'errors')
   ```

![Mạch trả lời](../../04_with_the_arm/images/gcd_run.png)

*Hình 6. Trong notebook của chúng tôi.*

## Bước 5: có nhanh không?

**Đoán trước:** với 48 và 36, mạch cần 5 chu kỳ. Đó là 50 ns. Vậy lệnh gọi `gcd(48, 36)` mất bao lâu?

```python
%timeit gcd(48, 36)
%timeit math.gcd(48, 36)
%timeit g.read(0x00)
```

| | Thời gian trên board của chúng tôi |
|---|---|
| riêng cái mạch | 0.05 us |
| `g.read(0x00)`, một thanh ghi | 7.4 us |
| `gcd(48, 36)` dùng mạch | 41 us |
| `math.gcd` trong Python | 0.8 us |

Mạch thì nhanh, nhưng trò chuyện với nó thì chậm. Mỗi lần gọi phải đọc hoặc ghi năm thanh ghi, và Python cần 7 đến 8 us cho mỗi cái. Chỉ một phần nhỏ thời gian đó là ở trên dây. Phần còn lại là của chính Python.

Vậy AXI-Lite hợp với vài con số lẻ: thiết lập, lệnh bắt đầu, trạng thái. Nó không hợp với một bức ảnh có cả triệu điểm ảnh. Việc đó cần đến stream ở bài sau.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| module của bạn không có trong danh sách *Add Module* | file top là file `.sv`, hoặc nó có lỗi | dùng file `.v` làm lớp vỏ ngoài, và xem *Messages* |
| không có đầu cắm `s_axi` mà là 17 dây rời | có tên viết sai | mọi tên phải bắt đầu bằng cùng một từ và kết thúc đúng như chuẩn, ví dụ `s_axi_awvalid` |
| `AttributeError` với `ol.gcd` | khối mang tên khác | in `ol.ip_dict.keys()` ra xem |
| board treo khi bạn đọc | mạch không bao giờ trả lời. Bộ xử lý chờ `rvalid` mãi | rút điện. Mô phỏng đúng trường hợp bạn vừa dùng |
| vòng lặp trong Python không bao giờ dừng | một trong hai số bằng 0. Khi đó mạch cứ trừ 0 mãi | **Kernel > Interrupt**, rồi nạp lại thiết kế bằng `ol.download()`. `gcd.sv` đã ghi rõ là không được dùng số 0 |
| thanh ghi mới luôn cho 0, dù mô phỏng đạt | block design vẫn giữ phiên bản cũ của module | **Refresh Changed Modules**, xem bài tập 2 |
| luôn nhận kết quả cũ | bạn không chờ đến lúc "đã xong" | đọc thanh ghi control trong một vòng lặp |

> **Đừng coi thường chuyện treo board.** Một chương trình Python thường mà lỗi thì dừng lại với một thông báo. Còn đọc từ một mạch không trả lời thì cả bộ xử lý dừng lại, kéo theo cả Linux. Vì vậy testbench kiểm tra cả các phép bắt tay, chứ không chỉ kết quả.

## Bài tập

### Bài tập 1: địa chỉ (trên giấy)

**Yêu cầu.** Trả lời mà không cần board.

1. Một mạch có 10 thanh ghi 32 bit. Cái cuối nằm ở địa chỉ nào, nếu cái đầu ở `0x00`?
2. `gcd_axi` có 6 bit địa chỉ. Bạn nhận được gì khi đọc `base + 0x40`? Hãy xem code.
3. Có người ghi `a`, `b` và lệnh bắt đầu, rồi đọc kết quả ngay mà không chờ. Với những số nào thì vẫn đúng?

**Hoàn thành khi** cả ba câu đều có đáp án.

<details>
<summary>Lời giải</summary>

1. 9 x 4 = 36, tức `0x24`.
2. Giống như ở `0x00`. Mạch chỉ thấy 6 bit thấp nhất, mà `0x40` viết theo hệ nhị phân là `100_0000`, nên cả sáu bit đó đều bằng 0. Các thanh ghi lặp lại sau mỗi 64 byte.
3. Với phần lớn các số. Một lần đọc từ Python mất khoảng 7 us, tức 700 chu kỳ. Nếu phép tính mất ít chu kỳ hơn thì kết quả đã có kịp. Với 65535 và 1, nó cần hơn 65,000 chu kỳ, và bạn nhận được một số sai. Lỗi chỉ xuất hiện với vài con số là loại tệ nhất, vì vậy hãy luôn chờ.

</details>

### Bài tập 2: đếm chu kỳ

**Yêu cầu.** Một thanh ghi mới ở `0x10` cho biết phép tính vừa rồi mất bao nhiêu chu kỳ clock. Nó đếm những chu kỳ mà `busy` của module `gcd` bằng 1.

| a | b | Thanh ghi `0x10` |
|---|---|---|
| 5 | 5 | 2 |
| 48 | 36 | 5 |
| 1000 | 1 | 1001 |

**Quy tắc.**

- Với mỗi phép tính, nó đếm lại từ 0, rồi giữ giá trị cho đến phép tính sau.
- Các thanh ghi khác không thay đổi.

**Trước khi viết**, hãy xem `gcd` được nối thế nào trong `gcd_axi.sv`. Hiện giờ `busy` đi đâu?

**File:** `labs/13_axi_lite/gcd_axi.sv`

**Chạy:**

1. Thêm `tb_cycles.sv` trong `labs/13_axi_lite/ex` làm file mô phỏng, đặt nó làm top ở đó, rồi mô phỏng với **Run All**.
2. Khi đã đạt, mở block design. Nó giữ một bản sao riêng của module, và bản đó vẫn là bản cũ! Bấm **Refresh Changed Modules** ở dòng màu vàng phía trên sơ đồ. Nếu không có dòng màu vàng, gõ `update_module_reference [get_ips *gcd*]` trong Tcl Console.
3. Lưu lại, tạo lại bitstream, chép cả hai file lên board, rồi đọc thanh ghi từ Python.

**Hoàn thành khi** bạn thấy `RESULT: PASS`, và `tb_gcd_axi` vẫn đạt.

<details>
<summary>Gợi ý</summary>

Bạn cần ba thứ: một dây cho `busy`, một bộ đếm được `start` đưa về 0, và một dòng mới trong `case` của phần đọc.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
  logic        busy;
  logic [31:0] cycles;

  gcd gcd (.clk, .rst_n, .start, .a, .b, .busy, .done, .result);

  always_ff @(posedge clk)
    if (!rst_n || start) cycles <= 0;
    else if (busy)       cycles <= cycles + 1;
```

Và trong `case` của phần đọc:

```systemverilog
        4: rdata <= cycles;
```

Một bộ đếm như vậy tốn 32 flip-flop, và cho bạn biết điều gì thật sự xảy ra trên chip, không có Python chen vào giữa. Ta sẽ dùng lại mẹo này ở bài 18.

</details>

### Bài tập 3: khi nào mạch nhanh hơn Python?

**Yêu cầu.** Đo xem `gcd(a, 1)` mất bao lâu với `a` = 10, 1000, 10000 và 65535, rồi chấm các điểm ra giấy và kẻ một đường qua chúng. Mạch này cần một chu kỳ cho mỗi phép trừ.

**Quy tắc.** Với mỗi số, lấy trung bình của 200 lần gọi (`%timeit` làm việc này giúp bạn).

**Chạy:** trong notebook của bạn.

**Hoàn thành khi** với mỗi số trong bốn số, bạn nói được bao nhiêu thời gian là trò chuyện, bao nhiêu là tính toán.

<details>
<summary>Lời giải</summary>

Trên board của chúng tôi, `gcd(48, 36)` mất 41 us và `gcd(65535, 1)` mất 702 us. Phép tính thứ hai cần 65,536 chu kỳ, tức 655 us. Vậy việc trò chuyện luôn tốn khoảng 40 đến 45 us, và cứ thêm 1000 phép trừ thì thêm 10 us.

`math.gcd` của Python chỉ cần tối đa 1 đến 2 us, vì nó dùng cách hay hơn, bằng phép chia. Một mạch chỉ đáng làm khi nó có nhiều việc để làm với mỗi con số nhận được. Mạch này thì không.

</details>

## Cần nhớ

- Với bộ xử lý, một mạch là một mẩu bộ nhớ. Các thanh ghi cách nhau 4 byte.
- AXI-Lite có năm kênh, mỗi kênh là một phép bắt tay valid/ready.
- Sự kiện ngắn phải được giữ lại cho đến khi bộ xử lý đọc.
- Từ Python, mỗi lần truy cập thanh ghi tốn khoảng 7 us. Hãy dùng thanh ghi cho thiết lập, đừng dùng cho dữ liệu.

Ở [bài 14](14_axi_stream.md), dữ liệu chảy đi mà không cần địa chỉ, mỗi chu kỳ một từ.
