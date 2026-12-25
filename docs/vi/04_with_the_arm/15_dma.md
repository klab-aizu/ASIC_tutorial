<!-- en: a773c41 -->
# Bài 15: một bức ảnh đi qua mạch

Ở bài 14, testbench gửi các điểm ảnh. Bây giờ chúng đến từ bộ nhớ của ARM, và kết quả lại quay về đó. Bạn sẽ dùng chính mạch của mình để xóa sương mù khỏi một bức ảnh.

> **Trước khi bắt đầu:** bạn cần board, và nên học xong [bài 13](13_axi_lite.md) và [bài 14](14_axi_stream.md). Các file nằm trong `labs/15_dma`.

## Ai chở các điểm ảnh?

Python có thể đọc từng điểm ảnh từ bộ nhớ rồi ghi vào thanh ghi. Bạn đã biết như vậy mất bao lâu. Cách hay hơn là dùng một khối chỉ chuyên chở dữ liệu: **DMA** (direct memory access). Bạn cho nó biết dữ liệu nằm ở đâu và dài bao nhiêu, rồi nó tự đi lấy hết. Trong lúc đó, bộ xử lý làm việc khác được.

![Đường đi của một bức ảnh](../../04_with_the_arm/images/dma.svg)

*Hình 1. Python chỉ ra lệnh. Các điểm ảnh không bao giờ đi qua Python.*

DMA có hai nửa làm việc cùng lúc:

- **MM2S** (memory-mapped to stream) đọc từ bộ nhớ và tạo ra một stream.
- **S2MM** (stream to memory-mapped) nhận một stream và ghi vào bộ nhớ.

Bạn sẽ gặp hai cái tên này trong phần thiết lập và trong các thông báo lỗi.

## Các file mới

| File | Làm gì |
|---|---|
| `axil_regs.sv` | phần AXI-Lite của bài 13, nhưng dùng được với số thanh ghi bất kỳ |
| `bright_axi.sv` | `bright` của bài 14, thêm thanh ghi cho `gain` và `offset`, và một bộ đếm từ |
| `bright_top.v` | các tên đúng chuẩn, dành cho block design |

Từ giờ, thiết kế nào ta cũng dùng `axil_regs`. Thanh ghi từ `0x00` trở đi do bộ xử lý ghi. Thanh ghi từ `0x40` trở đi do mạch cung cấp:

| Địa chỉ | Thanh ghi |
|---|---|
| `0x00` | gain, 16 nghĩa là 1.0 |
| `0x04` | offset, từ -255 đến 255 |
| `0x40` | số từ đã đi qua |

## Bước 1: mô phỏng

1. Tạo project mới `bright` với board KV260.
2. Thêm làm file thiết kế: `bright.sv` trong `labs/14_axi_stream`, và `axil_regs.sv`, `bright_axi.sv`, `bright_top.v` trong `labs/15_dma`.
3. Thêm `tb_bright_axi.sv` làm file mô phỏng rồi chạy với **Run All**. Bạn phải thấy `RESULT: PASS`.

## Bước 2: phía ARM

1. Tạo block design `system`, thêm **Zynq UltraScale+ MPSoC**, rồi bấm **Run Block Automation**.
2. Bấm đúp vào khối rồi vào *PS-PL Configuration*, *PS-PL Interfaces*.
3. Trong *Master Interface*, bỏ dấu tích ở **AXI HPM1 FPD** như ở bài 13.
4. Mở *Slave Interface* rồi *AXI HP*. Đánh dấu **AXI HP0 FPD** rồi bấm **OK**.

   ![Hai loại giao diện](../../04_with_the_arm/images/dma_ps.png)

Hai chữ *master* và *slave* là nhìn từ phía ARM. Ở HPM0, ARM ra lệnh và mạch của bạn làm theo. Ở HP0 thì ngược lại: DMA hỏi, và bộ nhớ trả lời.

## Bước 3: DMA

1. Bấm dấu cộng rồi thêm **AXI Direct Memory Access**.
2. Bấm đúp vào nó rồi đổi các thiết lập sau:

   | Thiết lập | Giá trị mới | Vì sao |
   |---|---|---|
   | Enable Scatter Gather Engine | bỏ tích | mỗi lần ta chỉ gửi một khối bộ nhớ, nên chế độ đơn giản là đủ |
   | Width of Buffer Length Register | 26 | độ dài của một lần truyền là một số có từng này bit. 26 bit đủ cho 64 MB. Với 14 bit mà Vivado đặt sẵn thì đến 16 KB là hết |

   ![Các thiết lập của DMA](../../04_with_the_arm/images/dma_settings.png)

3. Bấm **OK**, rồi đổi tên khối thành `dma` trong **Block Properties**.

> Thiết lập thứ hai là cái bẫy kinh điển. Với 14 bit, thử nhỏ thì chạy, đến bức ảnh thật đầu tiên thì không.

## Bước 4: mạch của bạn và các dây nối

1. Bấm chuột phải vào chỗ trống, chọn **Add Module**, rồi lấy `bright_top`. Đổi tên nó thành `my`.
2. Có hai kết nối bạn phải tự nối, vì chỉ bạn mới biết các điểm ảnh đi đường nào. Đưa chuột lên đầu cắm `M_AXIS_MM2S` của DMA cho đến khi con trỏ thành cây bút chì, nhấn giữ nút chuột rồi kéo dây đến `s_axis` của `my`.
3. Tương tự, nối `m_axis` của `my` với `S_AXIS_S2MM` của DMA.

   ![Hai stream](../../04_with_the_arm/images/dma_streams.png)

   *Hình 2. Ra khỏi DMA, qua mạch của bạn, rồi quay về.*

4. Bấm **Run Connection Automation**, đánh dấu **All Automation**, rồi bấm **OK**.
5. Dòng màu xanh lá vẫn còn, vì giờ lại nối thêm được một chỗ nữa. Bấm **Run Connection Automation** lần nữa, đánh dấu tất cả, rồi bấm **OK**. Lặp lại cho đến khi dòng đó biến mất.
6. Bấm **Regenerate Layout** rồi **Validate Design**.

   ![Hệ thống hoàn chỉnh](../../04_with_the_arm/images/dma_bd.png)

   *Hình 3. Các thanh ghi được nối qua AXI Interconnect, còn hai nửa của DMA đi qua AXI SmartConnect để đến bộ nhớ.*

7. Lưu lại, tạo wrapper, và đặt `system_wrapper` làm top như ở bài 13. Sau đó bấm **Generate Bitstream**.

## Bước 5: thử với các con số

Chép `system_wrapper.bit` và `system.hwh` lên board, đặt tên là `bright.bit` và `bright.hwh`. Tạo thư mục `bright` với một notebook mới.

```python
from pynq import Overlay, allocate
import numpy as np
ol = Overlay('bright.bit')
dma, my = ol.dma, ol.my
```

Bây giờ là hai mẩu bộ nhớ, một cho các điểm ảnh và một cho kết quả:

```python
a = allocate(16, np.uint8)
b = allocate(16, np.uint8)
a[:] = range(0, 160, 10)
```

Sao không dùng mảng NumPy bình thường? Linux cắt bộ nhớ thành các trang 4 KB rồi đặt chúng vào bất cứ chỗ nào còn trống. Chương trình thì không nhận ra, nhưng DMA sẽ đi lạc sang trang của người khác. `allocate` cho bạn một mẩu liền mạch, và nó biết địa chỉ thật của mình: hãy xem `hex(a.physical_address)`. Ngoài chuyện đó ra, bạn dùng nó như mọi mảng khác.

```python
def run(a, b):
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()

my.write(0x00, 24)
my.write(0x04, -30 & 0xFFFFFFFF)
run(a, b)
print(a)
print(b)
```

![Mười sáu điểm ảnh](../../04_with_the_arm/images/bright_small.png)

Tính tay thử một số: 100 x 24 / 16 - 30 = 120.

`transfer` chỉ khởi động DMA. `wait` thì chờ đến khi nó xong. Ta khởi động bên nhận trước, để nó sẵn sàng khi điểm ảnh đầu tiên đến.

Thanh ghi không giữ được dấu trừ, nó chỉ có 32 bit. `-30 & 0xFFFFFFFF` tạo ra đúng 32 bit của `-30` ở dạng bù hai, và mạch lấy chín bit thấp nhất trong đó.

## Bước 6: một bức ảnh thật

Bạn có thể đưa ảnh của mình lên. Ở đây ta lấy một bức có sẵn trên board, vì nó đi kèm Jupyter:

```python
from PIL import Image
import glob
name = glob.glob('/usr/local/share/pynq-venv/lib/python3*/site-packages/**/zenmode/images/back3.jpg', recursive=True)[0]
photo = np.array(Image.open(name).convert('L'))
print(photo.shape, photo.min(), photo.max())
Image.fromarray(photo)
```

`convert('L')` chuyển nó thành ảnh đen trắng, mỗi điểm ảnh một byte. Ảnh chụp cây cối trong sương mù. Độ tương phản gần như không có: mọi điểm ảnh đều nằm giữa 117 và 227.

**Đoán trước:** bạn sẽ chọn gain và offset bao nhiêu để xóa sương mù?

```python
a = allocate(photo.shape, np.uint8)
b = allocate(photo.shape, np.uint8)
a[:] = photo
my.write(0x00, 36)
my.write(0x04, -255 & 0xFFFFFFFF)
run(a, b)
Image.fromarray(np.array(b))
```

![Trước và sau](../../04_with_the_arm/images/fog.png)

*Hình 4. Trái: bức ảnh gốc. Phải: vẫn bức ảnh đó sau một chuyến đi qua mạch của bạn.*

Điểm ảnh nào cũng đúng chứ? Hãy để NumPy tính lại rồi so sánh:

```python
want = np.clip(photo.astype(np.int32) * 36 // 16 - 255, 0, 255)
print((b == want).all(), my.read(0x40))
```

Bạn phải thấy `True`. Số thứ hai là số từ đã đi qua mạch kể từ khi bạn nạp nó.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `recvchannel.wait()` không bao giờ quay về | mạch đưa ra ít từ hơn DMA cần, hoặc `tlast` không bao giờ đến | bấm **Kernel > Interrupt**. So hai kích thước với nhau, và xem `last` trong mô phỏng |
| `ValueError` về kích thước lần truyền | bộ đệm dài hơn mức DMA cho phép | đặt *Width of Buffer Length Register* là 26 |
| chương trình chạy được một lần rồi thôi | sau một lỗi, DMA bị kẹt | nạp lại thiết kế bằng `ol.download()` |
| kết quả là cũ, hoặc cũ một phần | bộ xử lý giữ một bản sao của bộ nhớ trong cache | lần chạy nào cũng dùng `transfer` và `wait`. Chúng lo phần cache. Nếu bạn ghi vào `a` trong lúc DMA đang chạy thì không có gì bảo vệ bạn |
| `RuntimeError: DMA channel not idle` | lần truyền trước chưa xong | gọi `wait()` trước lần `transfer()` tiếp theo |
| board treo ở `my.write` | khối không có clock, hoặc không có địa chỉ | xem các chân clock trong block design, và xem *Address Editor* |

## Bài tập

### Bài tập 1: để Python tìm các con số

**Yêu cầu.** Một hàm Python `stretch(photo)`. Nó tìm điểm ảnh tối nhất và sáng nhất, tính `gain` và `offset` sao cho hai điểm đó thành (gần) 0 và 255, gửi ảnh qua mạch, rồi trả kết quả về.

**Quy tắc.**

- `gain` là số nguyên từ 1 đến 255, `offset` là số nguyên từ -255 đến 0.
- Trước bước giới hạn, điểm sáng nhất không được vượt quá 255, nên hãy làm tròn `gain` xuống.
- Nếu offset không nằm trong khoảng cho phép, dùng giá trị gần nhất có thể.

**Trước khi viết**, hãy giải hai phương trình ra giấy: `low * gain / 16 + offset = 0` và `(high - low) * gain / 16 = 255`.

**Ở đâu:** một ô mới trong notebook của bạn.

**Chạy:** `Image.fromarray(stretch(photo))`

**Hoàn thành khi** kết quả không còn sương mù, và `stretch(photo).max()` lớn hơn 220.

<details>
<summary>Gợi ý</summary>

Thường có vài điểm ảnh tối hơn hoặc sáng hơn hẳn mọi điểm khác. Hãy thử `np.percentile(photo, 1)` và `np.percentile(photo, 99)` thay cho `min` và `max`, rồi so hai bức ảnh.

</details>

<details>
<summary>Lời giải</summary>

```python
def stretch(photo):
    low, high = int(photo.min()), int(photo.max())
    gain = min(255, 255 * 16 // max(1, high - low))
    offset = max(-255, -(low * gain // 16))
    a = allocate(photo.shape, np.uint8)
    b = allocate(photo.shape, np.uint8)
    a[:] = photo
    my.write(0x00, gain)
    my.write(0x04, offset & 0xFFFFFFFF)
    run(a, b)
    print('gain', gain / 16, 'offset', offset)
    result = np.array(b)
    a.freebuffer()
    b.freebuffer()
    return result
```

Bộ nhớ dành cho `allocate` có hạn, nên cuối hàm trả nó lại bằng `freebuffer()`.

Với bức ảnh này, ta được gain 2.3125 (trong thanh ghi là 37) và offset -255. Điểm tối nhất thành 15, vì offset đã chạm giới hạn. Điểm sáng nhất thành 255.

</details>

### Bài tập 2: đen và trắng

**Yêu cầu.** Một thanh ghi mới `threshold` ở `0x08`. Nếu nó bằng 0, mạch hoạt động như trước. Với mọi giá trị `t` khác, kết quả nào từ `t` trở lên thì thành 255, còn lại thành 0.

**Quy tắc.**

- `gain` và `offset` được dùng trước, rồi mới đến ngưỡng.
- Stream vẫn phải nhận mỗi chu kỳ một từ.

**Trước khi viết**, hãy xem `axil_regs`. Tham số nào cho bạn thanh ghi thứ ba, và những bit nào của `set` thuộc về nó? Bạn cũng cần tách từng điểm ảnh: `x[8*i +: 8]` nghĩa là 8 bit của `x`, bắt đầu từ bit 8*i.

**File:** `labs/15_dma/bright_axi.sv`

**Chạy:** thêm `tb_threshold.sv` trong `labs/15_dma/ex` làm file mô phỏng, đặt nó làm top ở đó, rồi mô phỏng với **Run All**. Sau đó mở block design và bấm **Refresh Changed Modules** như ở bài tập 2 của bài 13. Nếu không, chip vẫn nhận mạch cũ. Tạo bitstream rồi thử với bức ảnh.

**Hoàn thành khi** bạn thấy `RESULT: PASS`, và `tb_bright_axi` vẫn đạt.

<details>
<summary>Gợi ý</summary>

Đầu ra của `bright` không còn là đầu ra của module nữa. Hãy cho nó một dây riêng, và đặt giữa hai bên một phép so sánh cho mỗi điểm ảnh.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
  logic [95:0]        set;
  logic [8*LANES-1:0] pixels;

  axil_regs #(.N_SET(3), .N_GET(1), .START({32'd0, 32'd0, 32'd16})) regs (.*, .written(), .get(words));

  bright #(.LANES(LANES)) bright (.*, .gain(set[7:0]), .offset(set[40:32]), .out_data(pixels));

  always_comb
    for (int i = 0; i < LANES; i++)
      if (set[71:64] == 0) out_data[8*i +: 8] = pixels[8*i +: 8];
      else                 out_data[8*i +: 8] = (pixels[8*i +: 8] >= set[71:64]) ? 255 : 0;
```

Phép so sánh là logic thuần túy nằm sau thanh ghi cuối, nên valid, ready và last giữ nguyên. Nếu timing trở nên căng, nó cần một thanh ghi riêng, và khi đó `step` cũng phải điều khiển thanh ghi này.

</details>

## Cần nhớ

- DMA chở dữ liệu giữa bộ nhớ và stream của bạn. Bộ xử lý chỉ khởi động nó.
- MM2S đọc bộ nhớ, S2MM ghi bộ nhớ. Khởi động bên nhận trước.
- Dùng `allocate` cho mỗi bộ đệm, và `freebuffer` khi không cần nữa.
- `tlast` kết thúc lần truyền ở bên nhận.
- Thiết lập đi qua AXI-Lite, dữ liệu đi qua AXI-Stream. Phần lớn các bộ tăng tốc đều như vậy.

Ở [bài 16](16_performance.md), bạn đo xem nó nhanh đến đâu, rồi làm nó nhanh hơn.
