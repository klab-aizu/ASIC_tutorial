<!-- en: d86d935 -->
# Bài 19: mười sáu bộ đọc cùng lúc

Một bộ đọc nhanh nhận mỗi chu kỳ một điểm ảnh, và chỉ chiếm vài phần trăm con chip. Trong bài này, bạn đặt 16 bộ cạnh nhau. Câu hỏi khó không nằm ở mạch, mà ở chỗ làm sao cho nó ăn đủ dữ liệu.

> **Trước khi bắt đầu:** bạn đã làm xong `fast` ở [bài 18](18_faster.md). Lần này không có file RTL mới. `fast_axi.sv` đã làm được việc này rồi.

## Ai nhận điểm ảnh nào?

Ở 250 MHz, cổng bộ nhớ mang được 16 byte mỗi chu kỳ. Một bộ đọc cần 1 byte mỗi chu kỳ. Vậy một cổng nuôi được 16 bộ đọc.

Ý tưởng đầu tiên là một bộ phân phát: ảnh 0 cho bộ đọc 0, ảnh 1 cho bộ đọc 1, và cứ thế. Nhưng bộ phân phát sẽ nhận 16 điểm ảnh của cùng một bức ảnh một lúc. Nó phải cất chúng lại rồi đưa ra từng điểm một, mỗi bộ đọc một FIFO. Cách đó làm được, nhưng tốn công.

Có một mẹo. Hãy cho mỗi bộ đọc một **lane** riêng, tức là một byte của từ:

![Mỗi byte có bộ đọc riêng](../../05_digit_reader/images/lanes.svg)

*Hình 1. Byte 0 luôn đi đến bộ đọc 0. Không có gì phải phân phát.*

Trong RTL, đó chỉ là một dòng trong vòng lặp `for generate`:

```systemverilog
  for (genvar i = 0; i < LANES; i++) begin : lane
    digit_fast digit (.clk, .rst_n(clean_n), .in_valid(take), .pixel(in_data[8*i +: 8]),
                      .out_valid(valid[i]), .result(result[8*i +: 4]));
```

Mọi bộ đọc bắt đầu cùng nhau, làm việc cùng nhau và xong cùng nhau. Một bộ đếm và một FIFO là đủ cho tất cả.

Cái giá là gì? Các điểm ảnh phải nằm trong bộ nhớ theo thứ tự khác. 16 byte đầu tiên phải là điểm ảnh đầu tiên của 16 bức ảnh khác nhau.

![Thứ tự mới](../../05_digit_reader/images/inter.svg)

*Hình 2. Ví dụ với bốn lane và ảnh có bốn điểm. `2.3` là điểm số 3 của ảnh số 2.*

Với NumPy, việc này gói trong một dòng. Bảng có mỗi ảnh là một hàng trở thành bảng có mỗi ảnh là một cột. Đó là phép **chuyển vị** (transpose):

```python
a[:] = pictures.reshape(-1, 16, 196).transpose(0, 2, 1)
```

**Đoán trước:** bạn có 17 bức ảnh. Bạn phải gửi bao nhiêu bức?

32. Các lane luôn làm việc cùng nhau, nên bạn phải lấp đầy nhóm thứ hai bằng 15 bức ảnh trống rồi vứt kết quả của chúng đi. Với batch lớn thì chuyện này không đáng kể.

## Bước 1: mô phỏng

Trong project `fast`, mở `tb_fast.sv` và đặt `LANES` là 4 (200 ảnh phải chia hết cho nó). Chạy mô phỏng:

```text
groups of pictures finished: 50
cycles: 9827
cycles in which a pixel waited: 0
cycles in which the circuit waited: 27
RESULT: PASS
```

Số lane gấp bốn, số chu kỳ còn một phần tư.

## Bước 2: có vừa không?

**Trước khi thử**, hãy tính. Ở bài 18, bạn đã thấy một bộ đọc to cỡ nào. Trong báo cáo utilization của `fast`, mở *Hierarchy* rồi tìm dòng của khối `my`. Nhân nó với 16 và so với con chip. Cột thứ ba là số cuối cùng chúng tôi nhận được:

| | Một bộ đọc | x 16 | Làm ra | Trên chip | Tỉ lệ |
|---|---|---|---|---|---|
| LUT | 3527 | 56,432 | 54,404 | 117,120 | 46 % |
| Flip-flop | 2619 | 41,904 | 38,560 | 234,240 | 16 % |
| DSP | 0 | 0 | 0 | 1248 | 0 % |

Vừa. Các thanh ghi và FIFO chỉ có một bản, nên con số thật nhỏ hơn một chút. DMA và các kết nối thì phải cộng thêm. Cả thiết kế có 59,968 LUT, bằng 51 % con chip.

## Bước 3: làm ra nó

1. Lưu project `fast` với tên mới: **File > Project > Save As**, `fast16`.
2. Mở block design rồi bấm đúp vào khối `my`. Đặt **LANES** là 16.

   ![Mười sáu lane](../../05_digit_reader/images/lanes_setting.png)

3. Bấm đúp vào DMA. Trong *Read Channel*, đặt *Memory Map Data Width* và *Stream Data Width* là 128, *Max Burst Size* là 64. Trong *Write Channel*, đặt *Max Burst Size* là 64. Các độ rộng ở đây để *AUTO*, và Vivado sẽ đổi chúng thành 128 khi bạn validate.

   Một **burst** là một lệnh gửi cho bộ nhớ: "cho tôi 64 từ, bắt đầu từ đây". Một lệnh cho nhiều từ thì đỡ tốn thời gian. Một burst không được dài quá 4 KB, còn 64 x 16 byte là 1 KB.

4. Validate, lưu, rồi tạo bitstream. Lần này lâu hơn, vì có nhiều thứ phải đặt hơn.

Hoặc dùng script. Gõ bốn dòng đầu ở bài 18 (`source`, `set files` và hai dòng `foreach`), rồi gõ dòng này. Phần cuối đặt tham số cho module của ta:

```tcl
dma_system fast16 fast_top $files 250 128 128 {CONFIG.LANES 16}
```

![Báo cáo timing](../../05_digit_reader/images/fast16_timing.png)

Slack xấu nhất là 0.056 ns. Chỉ vừa đủ. Ở bài 18, nó là 0.54 ns, mà mạch vẫn y như vậy. Hãy xem đường chậm nhất: nó đi từ một thanh ghi qua đúng một LUT đến thanh ghi kế tiếp, và 91 % của 3.9 ns là dây. Phép tính không chậm, chỉ là quãng đường đã dài ra. Chip đầy thì thường như vậy.

Con số của bạn có thể hơi khác. Nếu nó âm, hãy đặt clock là 200 MHz.

![Mười sáu bộ đọc trên chip](../../05_digit_reader/images/fast16_chip.png)

*Hình 3. Con chip với 16 bộ đọc. Vivado đã gom mỗi bộ vào một vùng riêng.*

Bạn cũng tự làm được hình này. Mở thiết kế sau implementation rồi gõ vào Tcl Console:

```tcl
for {set i 0} {$i < 16} {incr i} {
  highlight_objects -color_index [expr {$i + 1}] [get_cells -hier -filter "IS_PRIMITIVE && NAME =~ *lane?$i?.digit/*"]
}
```

## Bước 4: đo

Tạo thư mục `fast16` trên board rồi đưa `fast16.bit`, `fast16.hwh` và `digits.txt` lên. Tạo một notebook mới với ô đầu tiên như ở bài 17, chỉ khác `Overlay('fast16.bit')`. Sau đó:

```python
import time

L = 16

def measure(n):
    a = allocate((n // L, 196, L), np.uint8)
    b = allocate((n // L, L), np.uint8)
    big = np.tile(pictures, (n // 200 + 1, 1))[:n]
    a[:] = big.reshape(n // L, L, 196).transpose(0, 2, 1)
    best = 1000
    for i in range(5):
        t = time.perf_counter()
        my.write(0x00, n // L)
        dma.recvchannel.transfer(b)
        dma.sendchannel.transfer(a)
        dma.sendchannel.wait()
        dma.recvchannel.wait()
        best = min(best, time.perf_counter() - t)
    digits = np.array(b).reshape(-1)
    a.freebuffer()
    b.freebuffer()
    return n / best, digits

for n in (16, 1600, 16000, 160000):
    speed, digits = measure(n)
    print(n, round(speed), 'pictures per second')
```

`digits` quay về theo thứ tự bình thường: từng hàng một, mỗi lane một kết quả. Hãy so với đáp án như trước.

| Batch | 1 bộ đọc | 16 bộ đọc |
|---|---|---|
| 1 / 16 | 3,000 | 49,000 |
| 1600 | | 4,127,000 |
| 2000 | 1,073,000 | |
| 16,000 | | 14,690,000 |
| 20,000 | 1,251,000 | |
| 100,000 / 160,000 | 1,270,000 | 19,510,000 |

*Số ảnh mỗi giây, ở 250 MHz.*

19.5 triệu bức ảnh mỗi giây, và vẫn đúng 99 %. Với batch lớn, 16 bộ đọc nhanh gấp 15.4 lần một bộ.

Mức cao nhất có thể là 250 triệu / 196 x 16 = 20.4 triệu. Phần còn thiếu đi đâu? Hãy đọc các bộ đếm sau batch cuối cùng:

| Bộ đếm | Giá trị |
|---|---|
| số nhóm | 10,000 |
| số chu kỳ | 1,975,490 |
| điểm ảnh phải chờ | 0 |
| mạch phải chờ | 15,490 |

Mạch chờ bộ nhớ trong 0.8 % số chu kỳ. Phần còn lại là lúc bắt đầu và kết thúc lần truyền, khoảng 0.3 ms trong Python. Với 160,000 bức ảnh chỉ cần 8 ms, bạn đã thấy được khoảng đó.

Giờ thì batch nhỏ mới là vấn đề. Một bộ đọc cần khoảng 20,000 bức ảnh để đến gần tốc độ tốt nhất, còn 16 bộ đọc cần gấp mười lần.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| cứ 16 chữ số mới có một chữ số đúng | các điểm ảnh vẫn theo thứ tự cũ | xem lại `transpose(0, 2, 1)` và hình dạng của `a` |
| `cannot reshape array` | số ảnh không chia hết cho 16 | thêm ảnh trống |
| bước validate phàn nàn về độ rộng | DMA vẫn còn 8 bit | đặt *Stream Data Width* là 128 |
| timing trượt một chút | chip đầy hơn, quãng đường dài hơn | thử 200 MHz trước, rồi xem đường chậm nhất |
| `allocate` lỗi với batch lớn | Linux chỉ dành một phần bộ nhớ có hạn cho nó | dùng batch nhỏ hơn |

## Bài tập

### Bài tập 1: được tối đa bao nhiêu bộ? (trên giấy)

**Yêu cầu.** Dùng các số trong bảng ở bước 2.

1. Nếu chỉ muốn lấp tối đa 70 % số LUT, bạn đặt vừa bao nhiêu bộ đọc?
2. Ở 250 MHz, chúng cần kết nối thế nào với bộ nhớ? KV260 có bốn cổng HP, mỗi cổng 128 bit.
3. Bộ nhớ của board là DDR4 64 bit, 2400 triệu lần truyền mỗi giây. Tối đa được bao nhiêu byte mỗi giây? Có đủ cho đáp án câu 1 không?

**Hoàn thành khi** bạn biết giới hạn nào chạm đến trước trong ba thứ: LUT, cổng, hay bộ nhớ.

<details>
<summary>Lời giải</summary>

1. 70 % của 117,120 là 81,984 LUT. DMA và các kết nối cần khoảng 5,600 trong số đó. Phần còn lại đủ cho 76,400 / 3400 = 22 bộ đọc.
2. 22 bộ đọc cần 22 byte mỗi chu kỳ. Một cổng mang được 16, vậy cần hai cổng. Đó là 22 x 250 triệu = 5500 MB/s.
3. 8 byte x 2400 triệu = 19,200 MB/s. Chừng đó đủ cho hơn 70 bộ đọc.

Vậy LUT chạm giới hạn trước. Nhiều hơn 16 bộ đọc thì cần thêm cổng thứ hai, nhưng cổng thì có sẵn. Timing là giới hạn thứ tư: với 16 bộ đọc, slack gần như đã hết.

</details>

### Bài tập 2: một hàm không bao giờ phàn nàn

**Yêu cầu.** Một hàm Python `read_all(pictures)` nhận số ảnh bất kỳ, kể cả 1, 17 hay 200.

**Quy tắc.**

- Nó lấp đầy nhóm cuối bằng ảnh trống, và chỉ trả về các kết quả thật.
- Thứ tự kết quả đúng bằng thứ tự các bức ảnh.

**Trước khi viết**, hãy tính ra giấy: 17 bức ảnh cần bao nhiêu nhóm? 32 thì sao, 33 thì sao?

**Ở đâu:** một ô mới trong notebook của bạn.

**Chạy:** `(read_all(pictures) == answers).sum()`, rồi làm tương tự với 17 bức đầu tiên.

**Hoàn thành khi** bạn được 198 với tất cả các bức ảnh, và một mảng 17 số với 17 bức đầu.

<details>
<summary>Gợi ý</summary>

Số nhóm là `(n + 15) // 16`.

</details>

<details>
<summary>Lời giải</summary>

```python
def read_all(pictures):
    n = len(pictures)
    groups = (n + L - 1) // L
    full = np.zeros((groups * L, 196), np.uint8)
    full[:n] = pictures
    a = allocate((groups, 196, L), np.uint8)
    b = allocate((groups, L), np.uint8)
    a[:] = full.reshape(groups, L, 196).transpose(0, 2, 1)
    my.write(0x00, groups)
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()
    result = np.array(b).reshape(-1)[:n]
    a.freebuffer()
    b.freebuffer()
    return result
```

</details>

## Cần nhớ

- Khi một bản đã nhanh và nhỏ, hãy làm nhiều bản.
- Mỗi bản một lane thì không cần bộ phân phát. Phần mềm xếp dữ liệu theo đúng thứ tự.
- Khi có nhiều bản, đường nối đến bộ nhớ trở thành giới hạn. Hãy tính số byte mỗi giây trước khi làm.
- Chip càng đầy thì quãng đường càng dài, nên timing càng khó.

Đến [bài 20](20_compare.md) là câu hỏi thật lòng nhất: có đáng công không?
