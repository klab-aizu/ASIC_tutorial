<!-- en: 2e3702e -->
# Bài 16: thật ra nó nhanh đến đâu?

100 MHz với bốn điểm ảnh mỗi chu kỳ thì phải được 400 MB/s. Bạn có đạt được không? Trong bài này, bạn đo thử, tìm xem cái gì đang cản đường, rồi làm mạch nhanh gấp chín lần mà không viết thêm dòng RTL nào.

> **Trước khi bắt đầu:** bạn cần thiết kế và notebook của [bài 15](15_dma.md).

## Bước 1: đo thời gian

Đo cho đúng thì có ba quy tắc:

- Chỉ đo phần bạn muốn biết, đừng đo cả phần chuẩn bị.
- Chạy nhiều lần rồi lấy thời gian **nhỏ nhất**. Linux còn làm những việc khác xen vào, và chúng chỉ có thể làm chậm đi.
- Nói ra điều bạn dự đoán trước khi chạy.

```python
import time

def best_time(n, tries=20):
    a = allocate(n, np.uint8)
    b = allocate(n, np.uint8)
    best = 1000
    for i in range(tries):
        t = time.perf_counter()
        run(a, b)
        best = min(best, time.perf_counter() - t)
    a.freebuffer()
    b.freebuffer()
    return best

for n in (1024, 4096, 16384, 65536, 262144, 1048576, 4194304, 16777216):
    t = best_time(n)
    print(n, 'bytes', round(t * 1e6), 'us', round(n / t / 1e6), 'MB/s')
```

**Đoán trước:** bạn mong được 400 MB/s. Với những kích thước nào thì bạn đạt được?

| Kích thước | Thời gian | Tốc độ |
|---|---|---|
| 1024 | 312 us | 3 MB/s |
| 4096 | 311 us | 13 MB/s |
| 16,384 | 335 us | 49 MB/s |
| 65,536 | 449 us | 146 MB/s |
| 262,144 | 947 us | 277 MB/s |
| 1,048,576 | 2905 us | 361 MB/s |
| 4,194,304 | 10,772 us | 389 MB/s |
| 16,777,216 | 42,233 us | 397 MB/s |

Chỉ những lần truyền lớn mới gần đến 400 MB/s. Với 1024 byte, bạn được chưa đến một phần trăm.

![Lần truyền nhỏ và lần truyền lớn](../../04_with_the_arm/images/timeline.svg)

*Hình 1. Phần khởi động và phần kết thúc tốn như nhau ở mọi lần truyền.*

Thời gian tuân theo một công thức đơn giản:

```text
time = fixed part + size / speed
```

Ở đây phần cố định khoảng 300 us, còn tốc độ là 400 MB/s. Thử với 1 MB: 300 + 1,048,576 / 400 = 2921 us. Chúng tôi đo được 2905.

300 us đó không phải của DMA. Đó là Python ghi vài thanh ghi, rồi nhìn đi nhìn lại xem đã xong chưa. Trong thời gian ấy, 120,000 byte đã có thể đi qua mạch của bạn. Vậy với những lần truyền nhỏ, phần cứng gần như chẳng lúc nào làm việc.

## Bước 2: ba cái nút để vặn

Tốc độ của stream bằng clock x độ rộng. Có hai cách để tăng, và cả hai đều chỉ là thiết lập:

| Phiên bản | Clock | Độ rộng | Mong đợi |
|---|---|---|---|
| A | 100 MHz | 32 bit | 400 MB/s |
| B | 250 MHz | 32 bit | 1000 MB/s |
| C | 250 MHz | 128 bit | 4000 MB/s |

**Phiên bản B.** Lưu project thành `bright250`. Mở block design, bấm đúp vào hệ thống bộ xử lý, rồi đặt **PL0** là 250 trong *Clock Configuration*, *Output Clocks*, *Low Power Domain Clocks*, *PL Fabric Clocks*.

![Clock của phần FPGA](../../04_with_the_arm/images/clock250.png)

Tạo bitstream rồi xem timing. Mạch của ta có một thanh ghi sau phép nhân nên theo kịp. Trên máy của chúng tôi, slack xấu nhất là 0.54 ns.

**Phiên bản C.** Lưu thêm một bản tên `wide`, rồi đổi ba chỗ:

1. `my`: bấm đúp rồi đặt **LANES** là 16.
2. `dma`, *Read Channel*: *Memory Map Data Width* 128, *Stream Data Width* 128, *Max Burst Size* 64.
3. `dma`, *Write Channel*: *Max Burst Size* 64. Hai độ rộng ở đây đang để *AUTO*. Lúc này chúng vẫn hiện 32, và sẽ đổi thành 128 khi bạn bấm **Validate Design**.

![Rộng hơn, và burst dài hơn](../../04_with_the_arm/images/dma_wide.png)

Cổng HP0 của hệ thống bộ xử lý vốn đã có 128 bit. Đến giờ ta mới chỉ dùng một phần tư. Slack xấu nhất là 0.38 ns.

> **Nhanh hơn với một script.** `labs/15_dma/system.tcl` làm mọi bước của bài 15 mà không cần bấm chuột. Tham số của nó là clock, độ rộng vào, độ rộng ra, và các thiết lập cho module của bạn. Hãy đóng project để về trang mở đầu của Vivado. Gõ các dòng sau vào **Tcl Console** ở phía dưới, dòng đầu thì thay bằng thư mục của bạn. Script tạo một project mới trong `work`. Khi nó xong, bấm **Generate Bitstream**. Nếu bạn đã tự tay làm `bright250` rồi, hãy đặt tên khác, vì script sẽ dừng khi project đã tồn tại.
>
> ```tcl
> source D:/fpga_kv260/labs/15_dma/system.tcl
> set files {14_axi_stream/bright.sv 15_dma/axil_regs.sv 15_dma/bright_axi.sv 15_dma/bright_top.v}
> dma_system bright250 bright_top $files 250 32 32
> ```
>
> Với phiên bản C, dòng cuối là `dma_system wide bright_top $files 250 128 128 {CONFIG.LANES 16}`.

## Bước 3: đo cả ba

Chép các file của hai phiên bản mới vào thư mục `bright` trên board:

| Từ `work` | Tên mới |
|---|---|
| `bright250/bright250.runs/impl_1/system_wrapper.bit` | `bright250.bit` |
| `bright250/bright250.gen/sources_1/bd/system/hw_handoff/system.hwh` | `bright250.hwh` |
| hai file tương tự của `wide` | `wide.bit` và `wide.hwh` |

Nạp một trong hai vào notebook. `run` và `best_time` dùng `dma`, nên chúng chạy được ngay với thiết kế mới:

```python
ol = Overlay('bright250.bit')
dma, my = ol.dma, ol.my
```

Sau đó chạy lại vòng lặp ở bước 1, rồi làm tương tự với `wide.bit`.

**Đoán trước:** C có nhanh gấp bốn lần B không?

| Kích thước | A | B, tính ra | B, đo được | C |
|---|---|---|---|---|
| 1,024 | 3 | 3 | 3 | 3 |
| 4,096 | 13 | 13 | 13 | 13 |
| 16,384 | 49 | 52 | 53 | 53 |
| 65,536 | 146 | 179 | 185 | 212 |
| 262,144 | 277 | 466 | 476 | 741 |
| 1,048,576 | 361 | 778 | 787 | 1,901 |
| 4,194,304 | 389 | 933 | 938 | 3,085 |
| 16,777,216 | 397 | 982 | 984 | 3,644 |

*MB/s, kết quả tốt nhất của 20 lần chạy. Cột tính ra lấy từ công thức ở bước 1, với 300 us và 1000 MB/s.*

Công thức đúng: với phiên bản B, nó chỉ lệch nhiều nhất khoảng 3 % so với số đo được. Vậy bạn biết được tốc độ của một lần truyền trước khi dựng bất cứ thứ gì. Hãy kiểm tra lại với cả số đo của chính bạn.

Với những lần truyền lớn, C nhanh gấp 9 lần A: 3644 MB/s, bằng 91 % mức mà clock và độ rộng cho phép. Với 1 MB thì chỉ còn một nửa. Còn với 4 KB, cả ba phiên bản như nhau. Phần cố định của chúng giống nhau, vì nó đến từ Python chứ không từ mạch.

## Bước 4: so với NumPy

Lần này là một bức ảnh 1920 x 1080 điểm ảnh. NumPy dùng các vòng lặp nhanh viết bằng C, nên đây là đối thủ xứng tầm.

```python
def with_numpy(p):
    return np.clip(p.astype(np.int16) * 24 // 16 - 30, 0, 255).astype(np.uint8)

picture = np.random.randint(0, 256, (1080, 1920)).astype(np.uint8)
table = with_numpy(np.arange(256))            # the result for each possible pixel

%timeit with_numpy(picture)
%timeit np.take(table, picture)
print(best_time(1920 * 1080))                 # the circuit that is loaded now, in seconds
```

Giá trị của điểm ảnh không ảnh hưởng đến thời gian, nên dùng số ngẫu nhiên là được.

| 1920 x 1080 điểm ảnh | Thời gian |
|---|---|
| NumPy, như trên | 18 ms |
| NumPy với bảng 256 giá trị, `np.take(table, picture)` | 15 ms |
| phiên bản A | 5.5 ms |
| phiên bản B | 2.4 ms |
| phiên bản C | 0.85 ms |

Dòng thứ hai là để cho công bằng. Mỗi giá trị điểm ảnh chỉ có một kết quả, nên ta có thể tính sẵn cả 256 kết quả một lần rồi tra bảng. Chúng tôi cũng thử `table[picture]`, cùng một việc nhưng mất 35 ms. Hãy luôn so mạch của bạn với chương trình tốt nhất bạn nghĩ ra được, đừng so với một chương trình chậm.

Còn một điều nữa rất dễ quên. Bức ảnh phải vào được bộ đệm trước đã:

```python
a = allocate(picture.shape, np.uint8)
%timeit a[:] = picture
```

Với bức ảnh này, việc đó mất 1.1 ms, lâu hơn cả lần truyền ở phiên bản C. Còn `np.array(b)`, lệnh chép kết quả sang một mảng mới, mất 15 ms, lâu bằng NumPy tính cả bức ảnh.

Vậy hãy chép càng ít càng tốt. `a` và `b` là mảng NumPy bình thường: hãy để camera hoặc chương trình phía trước ghi thẳng vào `a`, rồi làm việc tiếp ngay trên `b`.

## Điều gì giới hạn tốc độ?

| Giới hạn | Ở đây | Làm sao nhận ra |
|---|---|---|
| việc khởi động lần truyền | khoảng 300 us | truyền ít thì chậm, truyền nhiều thì nhanh |
| clock x độ rộng của stream | 400 đến 4000 MB/s | mọi kích thước lớn đều cho cùng một tốc độ, gần với số tính ra |
| cổng vào bộ nhớ | 128 bit x clock cho mỗi chiều | thêm lane cũng không nhanh hơn nữa |
| bản thân bộ nhớ | 19,200 MB/s cho tất cả cộng lại | chậm đi khi các chương trình khác dùng bộ nhớ |
| mạch của bạn | ở đây thì không, chu kỳ nào nó cũng nhận một từ | các bộ đếm ở bài 18 sẽ cho thấy |

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| các con số nhảy lung tung giữa các lần chạy | có chương trình khác đang chạy trên ARM | lấy số nhỏ nhất của 20 lần chạy, và đóng các notebook khác |
| rộng hơn mà không nhanh hơn | chỉ một phía được làm rộng | *Memory Map Data Width* và *Stream Data Width* phải cùng là 128. Validate thiết kế, rồi xem lại kênh ghi |
| `Clocks.fclk0_mhz` là 100, dù bạn đã chọn 250 | file `.hwh` thuộc về một thiết kế cũ hơn | chép lại cả hai file |
| không đạt timing ở 250 MHz | có một đường quá dài | xem bài 10. Clock 200 MHz vẫn cho bạn 80 % |

## Bài tập

### Bài tập 1: tính trước khi làm (trên giấy)

**Yêu cầu.** Một camera cho 60 bức ảnh mỗi giây, mỗi bức 3840 x 2160 điểm ảnh, mỗi điểm 3 byte.

1. Như vậy là bao nhiêu MB/s?
2. Trong ba phiên bản A, B và C, cái nào làm được?
3. Mạch của bạn xử lý từng bức ảnh trên đường từ bộ nhớ ra rồi quay lại bộ nhớ. Việc này chiếm bao nhiêu trong 19,200 MB/s?

**Hoàn thành khi** bạn có ba con số.

<details>
<summary>Lời giải</summary>

1. 3840 x 2160 x 3 x 60 = 1493 MB/s.
2. Chỉ có C. A đạt 400 MB/s, còn B không bao giờ vượt được 1000 MB/s.
3. Mỗi bức ảnh được đọc một lần và ghi một lần, vậy 2 x 1493 = 2986 MB/s, tức 16 %. Nếu camera cũng ghi vào bộ nhớ thì thêm 1493 MB/s nữa.

</details>

### Bài tập 2: tìm công thức

**Yêu cầu.** Dùng các số bạn đo được ở phiên bản A. Tìm phần cố định và tốc độ trong `time = fixed + size / speed`, rồi dự đoán thời gian cho 100,000 byte. Sau đó đo thử.

**Quy tắc.** Lấy một kích thước nhỏ và một kích thước lớn để tìm hai số chưa biết. Đừng dùng 100,000 trước khi bạn viết ra dự đoán của mình.

**Ở đâu:** một ô mới trong notebook của bạn.

**Chạy:** `best_time(100000)`

**Hoàn thành khi** dự đoán của bạn lệch chưa đến 10 % so với số đo được.

<details>
<summary>Gợi ý</summary>

Với kích thước rất lớn, phần cố định hầu như không đáng kể. Vậy tốc độ gần bằng kích thước / thời gian. Với kích thước rất nhỏ, gần như tất cả là phần cố định.

</details>

<details>
<summary>Lời giải</summary>

Từ 16,777,216 byte trong 42,233 us, bạn được 397 MB/s. Con số này hơi thấp hơn thực tế, vì phần cố định vẫn còn nằm trong đó. 1024 byte mất 312 us, mà chỉ 3 us trong đó là cho dữ liệu. Vậy công thức là khoảng 300 us + kích thước / 400.

Với 100,000 byte, ta được 300 + 250 = 550 us. Hãy so với số bạn đo được. Với 262,144 byte, công thức cho 955 us, còn chúng tôi đo được 947.

Công thức này dùng được cho mọi đường truyền, từ DMA đến internet. Số đầu gọi là latency (độ trễ), số sau gọi là bandwidth (băng thông).

</details>

## Cần nhớ

- Thời gian = phần cố định + kích thước / tốc độ. Hãy gửi những khối lớn.
- Tốc độ = clock x độ rộng, chừng nào bộ nhớ còn theo kịp.
- Đo nhiều lần, rồi lấy giá trị nhỏ nhất.
- So với phần mềm tốt nhất.

Phần D kết thúc ở đây. Giờ bạn đã nối được mạch bất kỳ với ARM. Sang [phần E](../05_digit_reader/17_reader.md), bạn làm điều đó với bộ đọc chữ số.
