<!-- en: a773c41 -->
# Bài 18: tìm nút thắt

Bộ đọc chữ số đã chạy, nhưng một nhân của ARM còn nhanh gấp đôi nó. Trong bài này, bạn tìm xem thời gian mất vào đâu. Trước hết bạn đổi cách dùng mạch, sau đó đổi chính cái mạch.

> **Trước khi bắt đầu:** bạn cần thiết kế ở [bài 17](17_reader.md) trên board. Các file mới nằm trong `labs/18_faster`.

## Vấn đề 1: mỗi lần một ảnh

Lấy hàm `read_digits` ở bài 17 rồi đọc 200 bức ảnh, từng bức một:

```python
import time
t = time.perf_counter()
for p in pictures:
    read_digits([p])
print(200 / (time.perf_counter() - t), 'pictures per second')
```

Sau đó đọc tất cả một lần, gọi là một **batch**:

```python
t = time.perf_counter()
read_digits(pictures)
print(200 / (time.perf_counter() - t), 'pictures per second')
```

**Đoán trước:** chênh nhau bao nhiêu?

![Từng bức một, và cả batch](../../05_digit_reader/images/batch_run.png)

| | Số ảnh mỗi giây |
|---|---|
| từng bức một | 811 |
| 200 bức thành một batch | 26,152 |

Mạch vẫn là một. Nhưng với mỗi gói, Python phải xin bộ nhớ, ghi thanh ghi, khởi động hai kênh rồi chờ chúng. Việc này mất khoảng 1200 us, trong khi mạch chỉ cần 19 us cho một bức ảnh.

![Python và mạch](../../05_digit_reader/images/batch.svg)

*Hình 1. Trong một batch, bạn chỉ phải trả phần của Python một lần.*

Vậy quy tắc đầu tiên là: gửi nhiều nhất có thể trong một gói. Cái giá phải trả là bức ảnh đầu tiên phải chờ bức cuối cùng. Với một chồng ảnh chụp thì chẳng ai quan tâm. Với camera trên ô tô thì có.

## Vấn đề 2: bản thân mạch

Bây giờ đến các bộ đếm. Sau một batch 100 ảnh, bạn có những số này:

| Bộ đếm | Số chu kỳ | Cho mỗi ảnh |
|---|---|---|
| tất cả các chu kỳ | 188,439 | 1884 |
| điểm ảnh phải chờ | 168,791 | 1688 |
| mạch phải chờ điểm ảnh | 45 | 0.5 |

Chúng cho biết bên nào chậm. Các điểm ảnh chờ gần như suốt, còn mạch thì không bao giờ chờ chúng. Vậy DMA đủ nhanh. Đường truyền nhanh hơn cũng chẳng ích gì. Cái phanh nằm trong mạch.

| Bạn thấy gì | Cái gì chậm |
|---|---|
| điểm ảnh chờ, mạch thì không | mạch |
| mạch chờ, điểm ảnh thì không | bộ nhớ, DMA, hoặc clock và độ rộng của stream |
| cả hai gần như không chờ | chúng vừa khít nhau |

Ở chỗ nào trong mạch? Hãy đếm số phép nhân cho một bức ảnh, và xem mỗi lớp làm được bao nhiêu phép cùng lúc:

| Lớp | Số phép nhân | Cùng lúc | Ít nhất số chu kỳ |
|---|---|---|---|
| conv | 144 vị trí x 4 bộ trọng số x 9 = 5184 | 9 | 576 |
| dense | 144 giá trị x 10 chữ số = 1440 | 1 | **1440** |

Lớp dense là nút thắt. Nó ít việc hơn, nhưng chỉ có một bộ nhân. Phần còn lại cho đến 1884 là do chờ đợi: pool đưa giá trị ra theo từng nhóm, và các lớp không khớp nhau hoàn toàn.

## Đặt mục tiêu

Một bức ảnh có 196 điểm ảnh, mỗi chu kỳ một điểm. Với stream này, không thể nhanh hơn 196 chu kỳ. Vậy hãy để lớp nào cũng xong trong 196 chu kỳ:

- conv phải làm 5184 / 196 = 26.4 phép nhân mỗi chu kỳ. Chạy cả bốn bộ trọng số cùng lúc cần 4 x 9 = 36.
- dense phải làm 1440 / 196 = 7.3. Nhưng giờ pool đưa ra bốn giá trị một lúc. Nếu ta nhận cả bốn, và tính cả mười chữ số, ta cần 4 x 10 = 40.

![Phiên bản nhanh](../../05_digit_reader/images/fast.svg)

*Hình 2. Số cạnh mũi tên là số giá trị được chuyển đi trong một chu kỳ.*

36 + 40 = 76 bộ nhân, thay vì 10. Với một con chip chỉ làm một việc, bạn sẽ phải nghĩ kỹ. Còn ở đây, FPGA đã mua rồi, và phần lớn của nó đang trống.

**Đoán trước:** các tín hiệu `ready` giữa các lớp sẽ ra sao?

Chúng biến mất! Nếu lớp nào cũng nhận được dữ liệu trong mọi chu kỳ thì không ai phải chờ ai. Bộ điều khiển của `conv_layer` với `step` và `waiting` không còn nữa, chỉ còn lại một pipeline chạy thẳng. Riêng cửa vào vẫn có `ready`, phòng khi DMA không lấy các chữ số đi.

Mở các file mới và so với file cũ:

| File | Ý mới |
|---|---|
| `conv_four.sv` | bốn lần chín bộ nhân. Với mỗi bộ, `k` là hằng số, nên các trọng số cũng là hằng số, và Vivado làm ra những bộ nhân nhỏ cho chúng |
| `pool_four.sv` | như cũ, nhưng cho bốn kênh cùng lúc |
| `weight_rom4.sv` | 36 dòng, mỗi dòng 40 trọng số, thay cho 144 dòng, mỗi dòng 10 |
| `dense_four.sv` | 40 bộ nhân và mười tổng, trong bốn bước |
| `argmax_ten.sv` | mười tổng đến cùng lúc, nhưng phải 196 chu kỳ sau mới có mười tổng tiếp theo. Một bộ so sánh là thừa thời gian |

Dòng cuối cũng quan trọng. Nhanh ở mọi chỗ là lãng phí. `argmax` có thể so cả mười số trong một chu kỳ bằng chín bộ so sánh, và kết quả sẽ ra sớm hơn 9 chu kỳ. Nhưng số ảnh mỗi giây vẫn vậy.

## Bước 1: mô phỏng

1. Tạo project mới `fast` với board KV260.
2. Thêm làm file thiết kế: mọi file trong `labs/18_faster` trừ `tb_fast.sv`, rồi `window3.sv`, `kernels.sv` và `fifo.sv` trong `labs/17_reader`, và `axil_regs.sv` trong `labs/15_dma`.
3. Thêm `tb_fast.sv` và `labs/17_reader/pictures.txt` làm file mô phỏng.
4. Trong `tb_fast.sv`, đặt `LANES` là 1. (Ta sẽ quay lại con số này ở bài 19.)
5. Chạy mô phỏng:

```text
groups of pictures finished: 200
cycles: 39224
cycles in which a pixel waited: 0
cycles in which the circuit waited: 24
RESULT: PASS
```

39,224 chu kỳ cho 200 ảnh là 196 chu kỳ mỗi ảnh, cộng 24 chu kỳ để đi qua pipeline. Không điểm ảnh nào phải chờ. Trước đây là 1884 chu kỳ.

## Bước 2: thêm clock nhanh hơn

Pipeline mới có một thanh ghi sau mỗi bước nhỏ. `dense_four` nhân trong một chu kỳ, cộng bốn tích ở chu kỳ sau, rồi cộng chúng vào tổng ở chu kỳ thứ ba. Vì vậy nó chạy được nhanh hơn 100 MHz.

1. Dựng block design như ở bài 17, lần này với module `fast_top`.
2. Bấm đúp vào khối hệ thống bộ xử lý. Trong *Clock Configuration*, *Output Clocks*, *Low Power Domain Clocks*, *PL Fabric Clocks*, đặt **PL0** là 250.
3. Tạo bitstream rồi xem timing.

   ![Timing ở 250 MHz](../../05_digit_reader/images/fast_timing.png)

Hoặc dùng script. Nó tạo một project mới, nên nếu bạn đã tự tay làm `fast` rồi thì phải đặt tên khác:

```tcl
source D:/fpga_kv260/labs/15_dma/system.tcl
set files {15_dma/axil_regs.sv 18_faster/fast_top.v}
foreach f {fifo window3 kernels} {lappend files 17_reader/$f.sv}
foreach f {conv_four pool_four weight_rom4 dense_four argmax_ten digit_fast fast_axi} {lappend files 18_faster/$f.sv}
dma_system fast fast_top $files 250 8 8
```

| Khối `my` | `digit` | `digit_fast` |
|---|---|---|
| LUT | 1086 | 3527 |
| Flip-flop | 662 | 2619 |
| DSP | 0 | 0 |
| Clock | 100 MHz | 250 MHz |
| Slack xấu nhất | 5.59 ns | 0.54 ns |
| Số chu kỳ cho một ảnh | 1884 | 196 |

Mỗi chu kỳ xử lý được nhiều gần gấp mười lần, mà số LUT chỉ tăng hơn ba lần một chút. Còn vì sao không có khối DSP nào, dù ta nhân suốt? Vì các trọng số nhỏ và không bao giờ đổi khi mạch đang chạy, nên Vivado làm các bộ nhân bằng LUT.

## Bước 3: đo

Chép hai file lên board thành `fast.bit` và `fast.hwh`, vào thư mục `reader`, nơi đã có `digits.txt`. Tạo một notebook mới ở đó. Ô đầu tiên giống bài 17, chỉ khác `Overlay('fast.bit')`. Bây giờ đo các batch với kích thước khác nhau. Lần này ta không tính phần xin bộ nhớ vào phép đo:

```python
import time

def measure(n):
    a = allocate((n, 196), np.uint8)
    b = allocate(n, np.uint8)
    a[:] = np.tile(pictures, (n // 200 + 1, 1))[:n]
    best = 1000
    for i in range(5):
        t = time.perf_counter()
        my.write(0x00, n)
        dma.recvchannel.transfer(b)
        dma.sendchannel.transfer(a)
        dma.sendchannel.wait()
        dma.recvchannel.wait()
        best = min(best, time.perf_counter() - t)
    a.freebuffer()
    b.freebuffer()
    return n / best

for n in (1, 200, 2000, 20000, 100000):
    print(n, round(measure(n)))
```

| Batch | `digit`, 100 MHz | `digit_fast`, 250 MHz |
|---|---|---|
| 1 | 3,000 | 3,000 |
| 200 | 49,500 | 450,000 |
| 2000 | 52,700 | 1,073,000 |
| 20,000 | 53,000 | 1,251,000 |
| 100,000 | 53,100 | 1,270,000 |

*Số ảnh mỗi giây.*

250 triệu / 196 = 1.28 triệu là mức cao nhất mạch này làm được, và với batch lớn thì bạn đạt đến đó. Như vậy là gấp 24 lần trước đây. Cấu trúc mới đóng góp 9.6 lần, clock đóng góp 2.5 lần.

Với một bức ảnh lẻ thì gần như không có gì thay đổi. Mạch giờ chỉ cần chưa đến 1 us cho nó, nhưng Python vẫn cần thời gian của mình.

Hãy đọc lại các bộ đếm sau batch lớn. Bây giờ điểm ảnh không bao giờ phải chờ, còn mạch chỉ chờ tổng cộng 22 chu kỳ. Nút thắt đã chuyển từ mạch sang stream: nó chỉ mang được một điểm ảnh mỗi chu kỳ. Lúc nào cũng vậy cả. Bạn sửa phần chậm nhất, rồi một phần khác lại thành chậm nhất.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| không đạt timing ở 250 MHz | có một đường quá dài | xem đó là đường nào (bài 9). Nếu nằm trong phần của bạn, thêm một thanh ghi. Nếu nằm trong khối của Vivado, thử 200 MHz |
| số đo trong Python nhỏ hơn nhiều so với các bộ đếm | bạn đo luôn cả `allocate` và việc chép dữ liệu | chỉ đo từ lúc ghi thanh ghi đến lần `wait` cuối |
| mô phỏng đúng, trên board lại sai | clock nhanh hơn mức timing cho phép | in `Clocks.fclk0_mhz` rồi so với báo cáo timing |
| lỗi bộ nhớ ở `allocate` | các bộ đệm cũ vẫn còn | `freebuffer()`, hoặc khởi động lại kernel |

## Bài tập

### Bài tập 1: đọc các bộ đếm (trên giấy)

**Yêu cầu.** Ba mạch, mỗi mạch đã xử lý 1000 ảnh. Với từng mạch, hãy nói phần nào chậm và bạn sẽ làm gì.

| | Số chu kỳ | Điểm ảnh chờ | Mạch chờ |
|---|---|---|---|
| A | 400,000 | 204,000 | 0 |
| B | 400,000 | 0 | 204,000 |
| C | 196,100 | 20 | 80 |

**Hoàn thành khi** cả ba đều có đáp án.

<details>
<summary>Lời giải</summary>

- A: mạch là cái phanh. Hãy tìm lớp cần nhiều chu kỳ nhất cho một ảnh (ở đây là 400), rồi cho nó thêm bộ nhân.
- B: điểm ảnh đến quá chậm, hai chu kỳ mới có một. Hãy xem đường đi từ bộ nhớ: stream có đủ rộng không, và phía DMA có cùng clock không?
- C: không ai phải chờ. Stream đã đầy. Muốn nhanh hơn, bạn cần nhiều điểm ảnh hơn trong một chu kỳ, hoặc clock nhanh hơn.

</details>

### Bài tập 2: mạng chắc chắn đến đâu?

**Yêu cầu.** Một mạch cho thêm một con số thứ hai: khoảng cách giữa điểm số lớn nhất và lớn thứ hai. Nếu nó nhỏ, mạng gần như chỉ đoán mò.

| Điểm số | `digit` | `margin` |
|---|---|---|
| 5, 90, 20, 70, và sáu số 0 | 1 | 20 |
| mười số 7 | 0 | 0 |

**Quy tắc.**

- `margin` phải đúng ở chu kỳ mà `out_valid` bằng 1.
- Không được dùng nhiều chu kỳ hơn trước.
- Điểm số cũng có thể âm.

**Trước khi viết**, hãy làm bằng tay: đi qua mười con số và nhớ hai số lớn nhất. Khi nào thì vị trí thứ hai thay đổi? Có hai trường hợp khác nhau.

**File:** `labs/18_faster/ex/argmax_sure.sv`

**Chạy:** thêm `argmax_sure.sv` làm file thiết kế và `tb_sure.sv` trong cùng thư mục làm file mô phỏng. Đặt `tb_sure` làm top ở đó, rồi mô phỏng với **Run All**.

**Hoàn thành khi** bạn thấy `RESULT: PASS`. Nó thử 1000 bộ điểm số.

<details>
<summary>Gợi ý</summary>

Nếu số mới thắng, số thắng cũ thành số thứ hai. Nếu số mới không thắng, nó vẫn có thể tốt hơn số thứ hai. Còn với số đầu tiên thì chưa có số thứ hai nào cả.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
  logic signed [16:0] now, best, second;

  always_ff @(posedge clk)
    if (busy && (n == 0 || now > best)) begin
      best   <= now;
      second <= (n == 0) ? 17'h10000 : best;    // the smallest number, then the old winner
      digit  <= n;
    end else if (busy && now > second) second <= now;

  assign margin = best - second;
```

`17'h10000` là số nhỏ nhất mà 17 bit chứa được, -65536. Số nào cũng lớn hơn nó, nên số thứ hai trong dãy lúc đầu luôn chiếm được vị trí thứ hai.

Với mạch này, bạn làm được một cỗ máy có ích: những bức chắc chắn thì đọc tự động, những bức còn lại thì đưa cho người xem.

</details>

## Cần nhớ

- Đo trước đã. Các bộ đếm cho biết cái phanh nằm ở phía nào.
- Batch lớn che được thời gian của phần mềm. Một bức ảnh lẻ thì không.
- Lớp chậm nhất quyết định tốc độ. Hãy cho nó thêm bộ nhân, và để yên các lớp khác.
- Nếu phần nào cũng nhận được dữ liệu trong mọi chu kỳ thì giữa chúng không cần bắt tay.
- Sửa xong một nút thắt, hãy tìm nút thắt tiếp theo.

Ở [bài 19](19_many_readers.md), bạn sẽ dùng nốt phần còn lại của chip.
