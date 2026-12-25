<!-- en: a773c41 -->
# Bài 20: có đáng công không?

Bạn có một mạch đọc được rất nhiều triệu chữ số mỗi giây. Nhưng bộ xử lý ARM nằm ngay cạnh cũng biết đọc chữ số, và viết một chương trình C chỉ mất một giờ. Trong bài cuối này, bạn so sánh hai bên: tốc độ, công suất, và thời gian chờ đến khi có câu trả lời.

> **Trước khi bắt đầu:** bạn cần thiết kế `fast16` và notebook của [bài 19](19_many_readers.md). Các file nằm trong `labs/20_compare`.

## Một đối thủ xứng tầm

Thắng một chương trình dở thì dễ. `model.py` ở bài 17 đọc khoảng 50 chữ số mỗi giây. So với nó, mạch của ta nhanh gấp hàng trăm nghìn lần, và con số đó chẳng nói lên điều gì.

Vì vậy, hãy lấy một chương trình tốt. `reader.c` tính bằng cùng những số nguyên đó và cho kết quả giống hệt. Nó được viết sao cho trình biên dịch dùng được bộ vector của ARM (NEON), vốn tính nhiều số cùng lúc. Và nó dùng cả bốn nhân.

**Trước khi đo**, hãy viết ra dự đoán của bạn:

- Một nhân đọc được bao nhiêu chữ số mỗi giây?
- Bốn nhân thì được bao nhiêu?
- Trong mỗi trường hợp, board cần bao nhiêu công suất?

## Bước 1: biên dịch ngay trên board

1. Chép `reader.c` và `weights.h` vào thư mục `fast16` trong Jupyter.
2. Trong một ô, dòng bắt đầu bằng `!` sẽ được chuyển cho Linux. Biên dịch chương trình:

   ```python
   !gcc -O3 -mcpu=cortex-a53 -shared -fPIC -pthread -o reader.so reader.c
   ```

   `-O3` bật bộ vector. `-shared` tạo ra một thư viện mà Python nạp được.

3. Gọi nó từ Python:

   ```python
   import ctypes
   lib = ctypes.CDLL('./reader.so')

   def pointer(x):
       return x.ctypes.data_as(ctypes.c_void_p)

   def arm(pictures, threads):
       digits = np.zeros(len(pictures), np.uint8)
       lib.read_digits_threads(pointer(pictures), pointer(digits), len(pictures), threads)
       return digits

   print((arm(pictures.copy(), 4) == answers).sum())
   ```

   Bạn phải lại thấy 198. Chỉ so tốc độ của hai thứ sau khi bạn đã thấy chúng cho cùng một kết quả.

## Bước 2: tốc độ

```python
big = np.tile(pictures, (500, 1))          # 100,000 pictures
for threads in (1, 2, 4):
    t = time.perf_counter()
    arm(big, threads)
    print(threads, round(100000 / (time.perf_counter() - t)))
```

| | Số ảnh mỗi giây | |
|---|---|---|
| Python, `model.py` (của bài 17, chạy trên board) | 52 | |
| ARM, 1 nhân, C | 115,000 | |
| ARM, 4 nhân, C | 456,000 | 1 |
| `digit` ở 100 MHz (bài 17) | 53,000 | 0.12 |
| `digit_fast` ở 250 MHz (bài 18) | 1,270,000 | 2.8 |
| 16 bộ đọc (bài 19) | 19,500,000 | 43 |

*Batch lớn. Cột cuối so với bốn nhân ARM.*

Hãy nhìn dòng thứ tư. Mạch của khóa RTL, thứ đã chạy rất đẹp trong mô phỏng, còn chậm hơn chỉ **một** nhân ARM. Clock của ARM nhanh gấp 13 lần, và nó tính nhiều số cùng lúc. FPGA không thắng chỉ vì nó là FPGA. Nó thắng khi có nhiều việc diễn ra đồng thời.

## Bước 3: công suất

KV260 có một cảm biến đo công suất của cả module: bộ xử lý, FPGA và bộ nhớ cộng lại. Linux đưa giá trị của nó ra dưới dạng một file, tính bằng micro watt:

```python
import glob, threading
sensor = glob.glob('/sys/class/hwmon/hwmon*/power1_input')[0]

def watts():
    return int(open(sensor).read()) / 1e6

def average_power(work, seconds=4):
    """Runs work() again and again, and gives the average power and the number of runs."""
    values, end, runs = [], time.time() + seconds, 0
    def look():
        while time.time() < end:
            values.append(watts())
            time.sleep(0.05)
    t = threading.Thread(target=look)
    t.start()
    while time.time() < end:
        work()
        runs += 1
    t.join()
    return sum(values) / len(values), runs
```

Với FPGA, hãy chuẩn bị một batch lớn một lần rồi gửi đi gửi lại:

```python
n = 160000
a = allocate((n // L, 196, L), np.uint8)
b = allocate((n // L, L), np.uint8)
a[:] = np.tile(pictures, (800, 1)).reshape(n // L, L, 196).transpose(0, 2, 1)

def fpga():
    my.write(0x00, n // L)
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()

print('nothing', average_power(lambda: time.sleep(0.1)))
print('ARM    ', average_power(lambda: arm(big, 4)))
print('FPGA   ', average_power(fpga))
```

![Ba phép đo](../../05_digit_reader/images/power_run.png)

| | Công suất | Số ảnh mỗi giây | Năng lượng cho một triệu ảnh |
|---|---|---|---|
| không làm gì, đã nạp `fast16` | 3.4 W | | |
| ARM, 4 nhân | 4.1 W | 456,000 | 9.0 J |
| 16 bộ đọc | 4.9 W | 19,500,000 | 0.25 J |

Năng lượng bằng công suất x thời gian. Với một triệu ảnh, ARM mất 2.2 giây, FPGA chỉ mất 0.05 giây.

FPGA cần công suất **lớn hơn** ARM. Nhưng nó xong nhanh gấp 43 lần, nên với cùng một khối lượng công việc, nó tốn ít năng lượng hơn 36 lần.

Hãy nhìn cả dòng đầu tiên. Không làm gì mà board cũng cần 3.4 W: cho Linux, cho bộ nhớ, và cho clock trong FPGA. Nếu trừ phần đó đi, ARM cần 0.7 W để làm việc, còn FPGA cần 1.5 W.

## Bước 4: chỉ một bức ảnh

Đến giờ toàn nói về batch lớn. Nếu chỉ có một bức ảnh đến, và bạn cần câu trả lời ngay thì sao?

```python
one = pictures[:1].copy()
%timeit arm(one, 1)
```

| Một bức ảnh | Thời gian đến khi có câu trả lời |
|---|---|
| ARM, 1 nhân | 178 us |
| FPGA, cùng Python và DMA | 319 us, hoặc 1171 us nếu tạo bộ đệm mới |
| FPGA, chỉ riêng mạch | khoảng 1 us |

Ở đây ARM thắng. Nhưng hãy nhìn kỹ hơn: với 115,000 ảnh mỗi giây, một bức ảnh chỉ là 9 us công việc. 170 us còn lại là Python gọi thư viện, cộng với việc khởi động một luồng. Với FPGA, Python phải ghi thanh ghi, khởi động hai kênh rồi chờ chúng, và như vậy còn lâu hơn.

**Đoán trước:** từ batch bao nhiêu ảnh trở lên thì FPGA nhanh hơn?

| Batch | ARM, 1 nhân | ARM, 4 nhân | FPGA, bộ đệm có sẵn | FPGA với bộ đệm mới |
|---|---|---|---|---|
| 1 | 174 us | 306 us | 319 us | 1171 us |
| 16 | 300 us | 331 us | 321 us | 1177 us |
| 100 | 1032 us | 518 us | 324 us | 1481 us |
| 400 | 3637 us | 1158 us | 325 us | 1951 us |
| 1600 | 14,121 us | 3809 us | 369 us | 3959 us |

*Tốt nhất trong 30 lần chạy. Cột cuối là `read_all` của bài 19, gồm cả `allocate` và chép dữ liệu.*

Ô này tạo ra bảng trên. Hàm `fpga` ở bước 3 dùng các biến `n`, `a` và `b`, nên vòng lặp gán cho chúng giá trị mới:

```python
def best(work, tries=30):
    times = []
    for i in range(tries):
        t = time.perf_counter()
        work()
        times.append(time.perf_counter() - t)
    return round(min(times) * 1e6)

many = np.tile(pictures, (8, 1))           # 1600 pictures
for count in (1, 16, 100, 400, 1600):
    some = many[:count].copy()
    n = (count + L - 1) // L * L           # filled up to whole groups
    a = allocate((n // L, 196, L), np.uint8)
    b = allocate((n // L, L), np.uint8)
    print(count, best(lambda: arm(some, 1)), best(lambda: arm(some, 4)),
          best(fpga), best(lambda: read_all(some)))
    a.freebuffer()
    b.freebuffer()
```

Nếu bộ đệm có sẵn, khoảng 20 bức ảnh là đủ để thắng. Nếu lần nào cũng tạo bộ đệm mới, đến 1600 bức ảnh vẫn chưa thắng được bốn nhân. Vậy hãy xin bộ đệm một lần rồi dùng lại mãi.

Nếu bức ảnh đi thẳng từ camera vào các chân của FPGA thì không cần Python, cũng không cần DMA. Câu trả lời sẽ có 1 us sau điểm ảnh cuối cùng. Đây là một chỗ khác mà FPGA được dùng nhiều: khi dữ liệu đến qua dây, và câu trả lời phải thật nhanh.

## Khi nào nên chọn FPGA?

| Hợp với FPGA | Làm bằng phần mềm thì hơn |
|---|---|
| cùng một phép tính đơn giản cho lượng dữ liệu khổng lồ | rất nhiều trường hợp khác nhau, mỗi loại ít dữ liệu |
| số nguyên nhỏ | số có dấu thập phân và khoảng giá trị rộng |
| dữ liệu đến thành dòng | dữ liệu nhảy lung tung trong bộ nhớ |
| cần câu trả lời trong vòng một micro giây | câu trả lời trong một mili giây đã là sớm |
| cần tốn ít năng lượng cho mỗi kết quả | chương trình thay đổi mỗi tuần |

Và hãy tính cả thời gian của chính bạn. Chương trình C dài khoảng 70 dòng và viết xong trong một giờ. Còn cái mạch thì bạn mất vài bài học.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `undefined symbol`, hoặc C trả về số lạ | mảng không phải một mẩu `uint8` liền mạch | dùng `np.uint8` và `.copy()` |
| ARM chậm hơn trong bài rất nhiều | thiếu `-O3`, hoặc có notebook khác đang chạy | biên dịch lại, và đóng các notebook khác |
| `IndexError` ở cảm biến | board của bạn đặt tên khác cho nó | xem `cat /sys/class/hwmon/hwmon*/name`. Chúng tôi dùng cái có `ina260` |
| công suất nhảy lên nhảy xuống | quạt và Linux cũng tốn điện | lấy trung bình trong thời gian dài hơn |

## Bài tập

### Bài tập 1: một năm tốn bao nhiêu? (trên giấy)

**Yêu cầu.** Một bưu điện đọc 200 triệu chữ số mỗi ngày. Hãy dùng bảng ở bước 3.

1. Mỗi bên mất bao lâu cho một ngày công việc?
2. Mỗi bên tốn bao nhiêu năng lượng trong một năm, nếu board được tắt khi xong việc? Tính bằng kWh (1 kWh = 3.6 triệu joule).
3. Bây giờ board bật cả ngày, kể cả lúc không có việc. Điều gì thay đổi?

**Hoàn thành khi** bạn nói được với một người bạn, trong hai câu, là bạn sẽ mua cái nào.

<details>
<summary>Lời giải</summary>

1. ARM cần 200 triệu / 456,000 = 439 giây, khoảng 7 phút. FPGA cần 10 giây.
2. ARM: 200 x 9.0 J = 1800 J mỗi ngày, tức 0.18 kWh mỗi năm. FPGA: 200 x 0.25 J = 50 J mỗi ngày, tức 0.005 kWh mỗi năm.
3. Ngồi chờ cũng tốn 3.4 W. Đó là 30 kWh mỗi năm cho cả hai, và phần làm việc thật gần như chẳng đáng gì so với nó.

Vậy với bưu điện này, ARM là đủ. Nó có cả một ngày mà chỉ cần 7 phút. FPGA đáng dùng khi có gấp 100 lần công việc, hoặc khi phải đọc chữ số ngay lúc các lá thư bay qua.

</details>

### Bài tập 2: dự án của riêng bạn

**Yêu cầu.** Hãy tự làm một bộ tăng tốc của riêng mình, dùng mọi thứ trong khóa học. Chọn một việc có dữ liệu đến thành dòng và phép tính đơn giản, ví dụ:

- làm mờ ảnh hoặc tìm đường viền trong ảnh: đã có sẵn `window3`
- một histogram đếm xem mỗi mức sáng xuất hiện bao nhiêu lần, dùng block RAM
- giá trị lớn nhất, nhỏ nhất và trung bình của một triệu số đo

**Quy tắc.** Hãy làm lần lượt theo các bước sau:

1. Viết một mô hình bằng Python, và giữ lại vài đầu vào kèm kết quả đúng.
2. Viết RTL có cổng stream, cùng một testbench có những quãng nghỉ ngẫu nhiên. So với mô hình.
3. Tính tốc độ bạn mong đợi: số chu kỳ, clock, số byte mỗi giây.
4. Dựng hệ thống bằng `dma_system`, rồi xem timing.
5. Thử trên board với đúng dữ liệu ở bước 1.
6. Đo, rồi so với con số bạn đã tính và với một chương trình tốt.

**Trước khi viết**, hãy làm bước 3 cho cả chương trình C. Nếu trên giấy mà FPGA còn không thắng được, hãy chọn ý tưởng khác.

**Hoàn thành khi** bạn có một bảng như ở bước 2, với những con số của chính mình.

<details>
<summary>Gợi ý</summary>

Hãy bắt đầu bằng một thay đổi nhỏ trên thứ đang chạy được. Với bộ tìm đường viền, lấy `bright_axi.sv` rồi thay `bright` bằng module của bạn có cùng các cổng. Khi đó block design và code Python gần như giữ nguyên.

</details>

## Cần nhớ

- Hãy so với một chương trình tốt, chạy trên mọi nhân, và kiểm tra trước rằng hai bên cho cùng kết quả.
- FPGA thắng nhờ làm nhiều phép tính cùng lúc, không phải nhờ clock.
- Năng lượng = công suất x thời gian. Mạch nhanh thì xong sớm.
- Với việc nhỏ lẻ, đường đến FPGA còn lâu hơn bản thân công việc.

Khóa học kết thúc ở đây. Bạn đã bắt đầu với năm cổng trong một LUT. Giờ thì bạn đã dựng một hệ thống có bộ xử lý, DMA và mười sáu mạng nơ-ron, và đã tự tay đo nó. Những gì còn lại cũng chỉ là làm thêm những thứ như vậy, và ý tưởng tiếp theo là của bạn.
