<!-- en: a773c41 -->
# Bài 17: bộ đọc chữ số trên board

Ở khóa RTL, bạn đã làm một mạch đọc chữ số viết tay. Khi đó nó chỉ sống trong phần mềm mô phỏng. Bây giờ nó vào phần cứng thật: bạn vẽ một chữ số trong Python rồi để chip đọc.

> **Trước khi bắt đầu:** bạn đã học xong [bài 15](../04_with_the_arm/15_dma.md), nên đã biết DMA và block design. Nếu chưa làm dự án của [khóa RTL](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth) thì cũng đừng lo. Mọi file của nó đều có trong `labs/17_reader`, và phần tiếp theo nói những gì bạn cần biết.

## Mạch này làm gì

Một bức ảnh có 14 x 14 điểm ảnh, mỗi điểm 8 bit. Mạch là một mạng nơ-ron nhỏ có hai lớp, và mọi con số trong đó đều là số nguyên:

![Các phần của mạng](../../05_digit_reader/images/network.svg)

*Hình 1. 196 điểm ảnh đi vào, một chữ số đi ra.*

- **conv** trượt một cửa sổ 3 x 3 điểm ảnh trên bức ảnh. Ở mỗi chỗ, nó nhân chín điểm ảnh với chín trọng số rồi cộng tất cả lại. Nó làm vậy với bốn bộ trọng số.
- **pool** giữ lại số lớn nhất trong 2 x 2 số cạnh nhau. Bức ảnh nhỏ đi.
- **dense** có mười tổng, mỗi chữ số một tổng. Mỗi giá trị trong 144 giá trị được nhân với mười trọng số, mỗi tổng một trọng số.
- **argmax** cho biết tổng nào trong mười tổng là lớn nhất.

`digits.txt` có 200 bức ảnh kèm đáp án đúng. `model.py` là cũng mạng đó viết bằng Python, và nó đọc đúng 198 trên 200. Hai bức còn lại thật sự khó đọc. Bạn có thể thử trên máy tính, trong thư mục của khóa học: `python labs/17_reader/model.py` đọc tất cả, còn `python labs/17_reader/model.py 7` cho bạn xem bức số 7.

## Lớp vỏ bọc

Module `digit` nhận điểm ảnh bằng valid và ready, nhưng đầu ra của nó chỉ có `out_valid`. Nó không hỏi xem có ai đang nghe không. Với DMA thì như vậy chưa đủ, vì stream cần cả `ready` và `last`. `reader_axi.sv` thêm vào những gì còn thiếu:

| Vấn đề | Cách giải quyết trong `reader_axi.sv` |
|---|---|
| DMA chưa sẵn sàng khi có một chữ số ra | một FIFO 16 chỗ giữ các chữ số |
| FIFO có thể tràn | chỉ được bắt đầu ảnh mới khi có ít hơn 16 ảnh đang dở |
| phải có ai đó tạo `tlast` | một thanh ghi cho biết một gói có bao nhiêu ảnh, và một bộ đếm so với nó |
| ta muốn biết bên trong đang xảy ra gì | bốn bộ đếm, bạn sẽ dùng ở bài 18 |

Dòng thứ hai cần nhìn kỹ hơn. Khi FIFO đã đầy thì dừng lại là quá muộn: đang có đến hai bức ảnh nằm trong mạch, và các chữ số của chúng kiểu gì cũng ra. Vì vậy ta đếm ảnh ngay ở **cửa vào**. `open` tăng khi một bức ảnh bắt đầu, giảm khi một chữ số rời đi. Nhiều nhất chỉ có 16 bức đang trên đường, mà 16 thì lúc nào cũng đủ chỗ.

**Đoán trước:** nếu thiếu quy tắc này và DMA nghỉ một quãng dài, bạn sẽ thấy gì trên board? Có thông báo lỗi nào không?

Không có thông báo nào. Vài chữ số bị mất, các chữ số còn lại dồn lên, nên ảnh này nhận đáp án của ảnh khác. Và cuối cùng DMA chờ mãi những chữ số bị mất.

Các thanh ghi:

| Địa chỉ | Thanh ghi |
|---|---|
| `0x00` | số ảnh trong một gói. Ghi vào đây cũng là reset mạch và mọi bộ đếm |
| `0x40` | số ảnh đã xong |
| `0x44` | số chu kỳ từ điểm ảnh đầu tiên đến chữ số cuối cùng |
| `0x48` | số chu kỳ mà điểm ảnh phải chờ mạch |
| `0x4C` | số chu kỳ mà mạch phải chờ điểm ảnh |

## Bước 1: mô phỏng

1. Tạo project mới `reader` với board KV260.
2. Thêm làm file thiết kế: mọi file `.sv` trong `labs/17_reader` trừ `tb_reader.sv`, cùng `reader_top.v` và `axil_regs.sv` trong `labs/15_dma`.
3. Thêm `tb_reader.sv` và `pictures.txt` làm file **mô phỏng**. Trong cửa sổ chọn file, đặt *Files of type* là *All Files*, nếu không bạn sẽ không thấy file văn bản.
4. Chạy mô phỏng, rồi **Run All**. Mất khoảng nửa phút.

```text
pictures finished: 100
cycles: 188439
cycles in which a pixel waited: 168791
cycles in which the circuit waited: 45
pictures finished: 100
cycles: 188443
cycles in which a pixel waited: 168791
cycles in which the circuit waited: 49
RESULT: PASS
```

Testbench gửi hai gói, mỗi gói 100 ảnh, rồi so từng chữ số với mô hình Python. Ở gói thứ hai, bên nhận chỉ thỉnh thoảng mới lấy một chữ số.

Hãy giữ lại các con số của gói đầu tiên. Ta sẽ so chúng với con chip thật.

## Bước 2: hệ thống

Dựng block design như ở [bài 15](../04_with_the_arm/15_dma.md), từ bước 2 đến bước 4, với những thay đổi sau:

1. Module là `reader_top`. Vẫn đặt tên nó là `my`.
2. Lần này stream có 8 bit, mỗi chu kỳ một điểm ảnh. Đặt điều này trong DMA: trong *Read Channel*, *Stream Data Width* là 8.

   ![Stream 8 bit](../../05_digit_reader/images/reader_dma.png)

   Với kênh ghi thì bạn không phải làm gì. Vivado thấy được độ rộng stream của bạn.

3. Mọi thứ khác giữ như cũ: không dùng Scatter Gather, 26 bit cho độ dài, HP0 được bật.

Tạo bitstream.

> **Nhanh hơn: để script bấm thay bạn.** Đến giờ bạn đã tự tay dựng hệ thống này và biết bên trong có gì. `labs/15_dma/system.tcl` làm lại y như vậy trong một lần. Mở Vivado mà chưa mở project nào, rồi gõ vào **Tcl Console** ở phía dưới:
>
> ```tcl
> source D:/fpga_kv260/labs/15_dma/system.tcl
> set files {17_reader/reader_top.v 15_dma/axil_regs.sv}
> foreach f {digit pool4 dense argmax window3 kernels conv_layer weight_rom fifo reader_axi} {lappend files 17_reader/$f.sv}
> dma_system reader2 reader_top $files 100 8 8
> ```
>
> Dòng cuối nghĩa là: project `reader2` (tên `reader` đã dùng từ bước 1) với module `reader_top`, 100 MHz, vào 8 bit, ra 8 bit. Hãy đọc script một lần. Mỗi dòng là một bước bạn đã làm bằng chuột.

## Bước 3: đọc chữ số

1. Đặt tên hai file là `reader.bit` và `reader.hwh`, rồi đưa chúng cùng `digits.txt` vào một thư mục mới `reader` trên board.
2. Trong một notebook mới, nạp thiết kế và các bức ảnh:

   ```python
   from pynq import Overlay, allocate
   import numpy as np
   ol = Overlay('reader.bit')
   dma, my = ol.dma, ol.my

   data = np.loadtxt('digits.txt', dtype=np.uint8)
   answers, pictures = data[:, 0], data[:, 1:]
   print(pictures.shape)
   ```

3. Một hàm gửi số ảnh tùy ý trong một gói:

   ```python
   def read_digits(pictures):
       n = len(pictures)
       a = allocate((n, 196), np.uint8)
       b = allocate(n, np.uint8)
       a[:] = pictures
       my.write(0x00, n)
       dma.recvchannel.transfer(b)
       dma.sendchannel.transfer(a)
       dma.sendchannel.wait()
       dma.recvchannel.wait()
       result = np.array(b)
       a.freebuffer()
       b.freebuffer()
       return result
   ```

4. Đọc cả 200 bức:

   ```python
   digits = read_digits(pictures)
   print((digits == answers).sum(), 'of 200 are right')
   print('wrong:', np.nonzero(digits != answers)[0])
   ```

![Những kết quả đầu tiên](../../05_digit_reader/images/reader_run.png)

Chip đọc đúng 198 bức, và sai đúng hai bức mà mô hình Python cũng sai: số 149 và số 167. Đó là dấu hiệu tốt. Một mạch có lỗi sẽ sai ở những chỗ khác.

Hãy nhìn hai bức khó này và tự quyết định:

```python
from PIL import Image
two = np.hstack([pictures[149].reshape(14, 14), pictures[167].reshape(14, 14)])
print(answers[[149, 167]], digits[[149, 167]])
Image.fromarray(two).resize((560, 280), Image.NEAREST)
```

![Hai chỗ đọc sai](../../05_digit_reader/images/reader_wrong.png)

*Hình 2. Bức 149 là số 2, mạng nói là 8. Bức 167 là số 5, mạng nói là 3.*

## Bước 4: so với mô phỏng

```python
digits = read_digits(pictures[:100])
for address in (0x40, 0x44, 0x48, 0x4C):
    print(my.read(address))
```

| | Mô phỏng | Board |
|---|---|---|
| số ảnh | 100 | 100 |
| số chu kỳ | 188,439 | 188,439 |
| điểm ảnh phải chờ | 168,791 | 168,791 |
| mạch phải chờ | 45 | 45 |

Mọi con số đều giống nhau, đến tận chu kỳ cuối cùng. Các bộ đếm bắt đầu từ điểm ảnh đầu tiên, nên khoảng thời gian trước đó, khi Python và DMA chuẩn bị, không được tính.

100 ảnh trong 1.88 ms là khoảng 53,000 ảnh mỗi giây. Như vậy có nhiều không? Ở bài sau, bạn sẽ thấy chỉ một nhân của ARM đã nhanh hơn thế. Vậy là còn việc để làm.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| mô phỏng kết thúc với `x`, hoặc mọi ảnh đều sai | không tìm thấy `pictures.txt`. Trong log có cảnh báo về `$readmemh` | thêm nó làm file mô phỏng, hoặc ghi đường dẫn đầy đủ trong testbench |
| `recvchannel.wait()` treo | thanh ghi `0x00` không đúng bằng số ảnh bạn gửi | ghi `n` trước mỗi gói |
| chữ số đúng, nhưng bị lệch đi vài chỗ | một gói bị dừng giữa chừng | ghi thanh ghi `0x00`. Mọi thứ sẽ bắt đầu lại từ đầu |
| mọi chữ số đều sai | thứ tự điểm ảnh khác, hoặc đen trắng bị đảo | chữ số phải sáng trên nền tối, xếp theo từng dòng |

## Bài tập

### Bài tập 1: tự vẽ chữ số

**Yêu cầu.** Để chip đọc một chữ số mà bạn vẽ bằng các ký tự.

**Quy tắc.**

- Bức ảnh có 14 dòng, mỗi dòng 14 ký tự. Dấu chấm là đen, mọi ký tự khác là trắng (255).
- Chừa mỗi cạnh một viền hai dấu chấm, như các ảnh trong `digits.txt`.

**Trước khi viết**, hãy xem vài bức trong file: `Image.fromarray(pictures[3].reshape(14, 14)).resize((280, 280))`. Các nét dày cỡ nào?

**Ở đâu:** một ô mới trong notebook của bạn.

**Chạy:** viết hàm `from_text(text)` biến một đoạn văn bản thành 196 con số, rồi đưa kết quả cho `read_digits`.

**Hoàn thành khi** chip đọc đúng ít nhất ba chữ số của bạn, và bạn tìm được một chữ số nó đọc sai.

<details>
<summary>Gợi ý</summary>

`text.split()` cắt văn bản thành từng dòng. `read_digits` cần một bảng, nên với một bức ảnh duy nhất bạn phải viết `[picture]`.

</details>

<details>
<summary>Lời giải</summary>

```python
def from_text(text):
    lines = text.split()
    return np.array([0 if c == '.' else 255 for line in lines for c in line], np.uint8)

seven = from_text('''
..............
..............
..#########...
..#########...
.........##...
........##....
.......##.....
.......##.....
......##......
......##......
.....##.......
.....##.......
..............
..............
''')
print(read_digits([seven]))
```

Nó nói là 3! Mạng đã học từ chữ viết tay có viền mềm, màu xám. Kiểu đen trắng rõ rệt của bạn là thứ mới với nó, nên nét mảnh hay chữ số nằm lệch góc rất dễ làm nó nhầm. Số 2 này thì dễ hơn, và mạng đọc đúng:

```python
two = from_text('''
..............
..............
....#####.....
...##...##....
........##....
........##....
.......##.....
......##......
.....##.......
....##........
...########...
...########...
..............
..............
''')
print(read_digits([two]))
```

</details>

### Bài tập 2: nếu FIFO nhỏ hơn thì sao? (trên giấy)

**Yêu cầu.** Xem `reader_axi.sv`.

1. FIFO có 16 chỗ. Bạn muốn tiết kiệm vài flip-flop nên chỉ lấy 4. Phải đổi hai con số nào?
2. Với 4 chỗ, mạch có chậm đi không nếu DMA luôn sẵn sàng?
3. Nếu chỉ có một chỗ, và nhiều nhất một ảnh đang dở, thì chuyện gì xảy ra?

**Hoàn thành khi** cả ba câu đều có đáp án kèm lý do.

<details>
<summary>Lời giải</summary>

1. `DEPTH(16)` ở FIFO, và số 16 trong `!(first && open == 16)`. Chúng đi với nhau. Nếu chỉ đổi số đầu, chữ số có thể bị mất.
2. Không. Bên trong cùng lúc chỉ có hai bức ảnh: một bức đang vào trong khi bức trước còn đang được tính. Khi DMA sẵn sàng, FIFO gần như luôn trống.
3. Bức ảnh sau chỉ được bắt đầu khi chữ số của bức trước đã rời đi. Mạch không còn xử lý hai bức cùng lúc được nữa nên chậm đi. Giới hạn cho số việc đang dở ít nhất phải bằng số thứ mà pipeline chứa được.

</details>

## Cần nhớ

- Một mạch không có `ready` ở đầu ra thì cần một FIFO, và một giới hạn ở cửa vào.
- Đếm số vào và số ra. Phần chênh lệch là những gì còn ở bên trong.
- Khi chip mắc đúng những lỗi mà mô hình mắc, tức là nó chạy đúng.
- Nhờ các bộ đếm trong mạch, bạn so được con chip với mô phỏng.

Ở [bài 18](18_faster.md), bạn sẽ tìm xem điều gì làm nó chậm.
