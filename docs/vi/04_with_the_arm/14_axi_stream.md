<!-- en: afebf36 -->
# Bài 14: dữ liệu theo dòng

Mỗi lần truy cập thanh ghi tốn 7 us. Một bức ảnh hai triệu điểm ảnh sẽ mất 14 giây, mà đó mới chỉ là đưa nó vào mạch. Trong bài này, bạn làm một mạch nhận bốn điểm ảnh trong mỗi chu kỳ clock. Sang bài sau, bạn nối nó với bộ nhớ.

> **Trước khi bắt đầu:** bạn chỉ cần Vivado, không cần board. Các file nằm trong `labs/14_axi_stream`. Bạn đã biết valid và ready từ khóa RTL.

## AXI-Stream

Với AXI-Lite, số nào cũng có địa chỉ. Với một bức ảnh thì không cần: các điểm ảnh đến lần lượt, luôn theo cùng một thứ tự. **AXI-Stream** bỏ địa chỉ đi. Còn lại chỉ một kênh:

| Dây | Ai điều khiển | Ý nghĩa |
|---|---|---|
| `tdata` | bên gửi | dữ liệu, ở đây là 32 bit chứa bốn điểm ảnh |
| `tvalid` | bên gửi | "dữ liệu dùng được" |
| `tready` | bên nhận | "tôi nhận được" |
| `tlast` | bên gửi | "đây là từ cuối của gói" |

![Bốn từ được chuyển đi](../../04_with_the_arm/images/stream.svg)

*Hình 1. Một từ được chuyển đi ở cạnh clock mà `tvalid` và `tready` cùng bằng 1.*

Hãy nhìn từ B. Bên nhận chưa sẵn sàng, nên bên gửi phải giữ B trên dây. Nó không được đổi B, cũng không được hạ `tvalid` xuống. Đây là quy tắc quan trọng nhất của stream.

`tlast` đánh dấu chỗ kết thúc một **gói** (packet), ví dụ một bức ảnh. Mạch trong bài này chỉ chuyển nó đi tiếp. DMA ở bài 15 thì cần nó: không có `tlast`, DMA không biết bức ảnh đã đủ, và nó sẽ chờ mãi.

## Mạch

`bright.sv` thay đổi độ sáng của ảnh. Với mỗi điểm ảnh, nó tính

```text
out = in * gain / 16 + offset
```

rồi giới hạn kết quả trong khoảng 0..255. Với `gain` = 16 và `offset` = 0 thì không có gì thay đổi. Với `gain` = 24, độ tương phản tăng 1.5 lần.

Bốn điểm ảnh đến cùng lúc, nên mạch có bốn bản giống nhau. `LANES` đặt con số này.

![Hai thanh ghi cùng tiến](../../04_with_the_arm/images/step.svg)

*Hình 2. Chu kỳ đầu nhân, chu kỳ sau cộng rồi giới hạn.*

Chuyện gì xảy ra khi bên nhận chưa sẵn sàng? Khi đó thanh ghi cuối không nhả giá trị ra được, nên thanh ghi đầu cũng vậy, và không điểm ảnh mới nào được vào. Một tín hiệu lo hết việc này:

```systemverilog
  assign step     = !out_valid || out_ready;  // if the result can't leave, everything stands still
  assign in_ready = step;
```

Nếu thanh ghi cuối đang trống (`!out_valid`), pipeline vẫn được tiến dù chưa có bên nhận. Mọi thanh ghi trong file đều có `if (step)` đứng trước, kể cả các thanh ghi cho `valid` và `last`.

**Đoán trước:** vì sao `last` cần hai thanh ghi, dù chẳng ai dùng nó để tính gì?

Vì nó phải đi sát các điểm ảnh của mình. Điểm ảnh cần hai chu kỳ thì `last` cũng phải mất hai chu kỳ. Nếu quên, gói sẽ kết thúc sớm hai từ.

## Bước 1: mô phỏng

1. Tạo project mới `stream` trong thư mục `work`, với board KV260.
2. Thêm `bright.sv` và `bright_bad.sv` làm file thiết kế, và `tb_bright.sv` làm file mô phỏng.
3. Chạy mô phỏng, rồi **Run All**:

```text
980 words sent, 980 words received
RESULT: PASS
```

Testbench gửi 20 gói. Cứ bốn chu kỳ thì bên gửi nghỉ một, bên nhận cũng vậy. Nó kiểm tra kết quả và thứ tự, và kiểm tra cả việc một từ đang chờ có bị thay đổi không.

Xem dạng sóng, ở gần đầu. Chúng tôi chỉ giữ lại tín hiệu của hai stream (chọn các tín hiệu khác rồi nhấn **Delete**):

![Stream trong mô phỏng](../../04_with_the_arm/images/stream_wave.png)

*Hình 3. Khi `out_ready` bằng 0 và `out_valid` bằng 1, mọi thứ đứng yên, và `in_ready` về 0 ngay trong chu kỳ đó.*

## Bước 2: nếu bỏ qua ready thì sao?

`bright_bad.sv` vẫn là mạch đó, chỉ đổi một chỗ:

```systemverilog
  assign step     = 1;
```

Nó không bao giờ dừng. Nhiều thiết kế đầu tay trông như thế này, vì gặp bên nhận nhanh thì chúng vẫn chạy.

**Đoán trước:** trong 980 từ, bao nhiêu từ đến nơi? Bên nhận sẵn sàng ba trong bốn chu kỳ.

1. Trong `tb_bright.sv`, sửa `BAD` thành 1.
2. Chạy lại mô phỏng.

```text
               85000: valid or the data changed before ready came
               95000: got 076ff10f9, but it should be 06a0031b8
              105000: got 09dffffb7, but it should be 076ff10f9
980 words sent, 727 words received
RESULT: FAIL, 979 errors
```

Khoảng một phần tư số từ bị mất. Hãy nhìn dòng thứ hai và thứ ba: giá trị đến quá sớm ở dòng này chính là giá trị được mong đợi ở dòng sau. Sau từ bị mất đầu tiên, mọi từ còn lại đều nằm sai chỗ. Trên một bức ảnh, bạn sẽ thấy mọi thứ trôi dần sang trái, càng lúc càng nhiều.

Sửa `BAD` lại thành 0.

> **Vì sao phải thử với những quãng nghỉ ngẫu nhiên?** Với một testbench mà `out_ready` luôn bằng 1, `bright_bad` vẫn đạt. Trên board, bộ nhớ không phải lúc nào cũng sẵn sàng, và thế là ảnh hỏng. Vì vậy, hãy để testbench làm một đối tác khó tính.

## Một stream nhanh cỡ nào?

Nếu không ai phải chờ, mỗi chu kỳ chuyển được một từ. Vậy

```text
speed = clock x bytes in a word
```

| Clock | Độ rộng | Tốc độ | Ảnh 1920 x 1080 điểm ảnh |
|---|---|---|---|
| 100 MHz | 32 bit | 400 MB/s | 5.2 ms |
| 250 MHz | 32 bit | 1000 MB/s | 2.1 ms |
| 250 MHz | 128 bit | 4000 MB/s | 0.5 ms |

Pipeline thêm hay bớt hai thanh ghi cũng không làm thay đổi điều này. Chúng chỉ khiến từ đầu tiên đến muộn hơn vài nano giây. Ở bài 16, bạn sẽ đo xem board thật đạt được bao nhiêu trong tốc độ này.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| có từ bị mất hoặc đến hai lần | một thanh ghi vẫn tiến dù bên nhận chưa sẵn sàng | thanh ghi nào cũng cần `if (step)` |
| mô phỏng treo | hai bên chờ nhau: bên gửi chờ ready, bên nhận chờ valid | `tvalid` không bao giờ được chờ `tready` |
| gói có độ dài sai | `last` có độ trễ khác với dữ liệu | cho nó số thanh ghi bằng dữ liệu |
| các kết quả đầu tiên là `x` | thanh ghi dữ liệu không có reset. Khi `out_valid` còn bằng 0 thì không sao | chỉ xem dữ liệu khi valid bằng 1 |

## Bài tập

### Bài tập 1: đọc dạng sóng (trên giấy)

**Yêu cầu.** Xem lại Hình 1.

1. Hình vẽ có bao nhiêu chu kỳ, và bao nhiêu chu kỳ trong đó có một từ được chuyển đi?
2. Ở 100 MHz với 32 bit, tốc độ trung bình trong hình này là bao nhiêu?
3. Ở chu kỳ thứ hai, vì B chưa được lấy nên bên gửi hạ `tvalid` xuống. Chuyện gì sẽ sai?

**Hoàn thành khi** cả ba câu đều có đáp án.

<details>
<summary>Lời giải</summary>

1. Bảy cạnh lên, tính cả cạnh ở sát mép trái. Có từ được chuyển đi ở bốn cạnh trong đó.
2. 4 trên 7 chu kỳ, vậy 400 MB/s x 4/7 = khoảng 230 MB/s.
3. Như vậy là phạm quy tắc. Bên nhận có thể đã thấy có một từ ở đó và đã chuẩn bị cho nó. Trong Hình 1, B sẽ bị mất, và không có thông báo nào cho bạn biết.

</details>

### Bài tập 2: cộng cả gói

**Yêu cầu.** Một module `add_up`. Nó cộng tất cả các số trong một gói. Sau số cuối cùng, nó gửi tổng đi dưới dạng một gói chỉ có một từ.

| Đầu vào | Đầu ra |
|---|---|
| 3, 5, 10 (cuối) | 18 (cuối) |
| 7 (cuối) | 7 (cuối) |

**Quy tắc.**

- Các số có 16 bit không dấu, tổng có 32 bit.
- Bên nhận tổng rất chậm. Một tổng phải ở lại cho đến khi được lấy đi, và không số nào được mất.
- Khi không có tổng nào đang chờ, mạch nhận mỗi chu kỳ một số.

**Trước khi viết**, hãy nghĩ về `in_ready`. Chính xác thì lúc nào mạch phải nói "chờ đã"?

**File:** `labs/14_axi_stream/ex/add_up.sv`

**Chạy:** thêm `add_up.sv` và `tb_add_up.sv` trong cùng thư mục đó vào project, rồi đặt `tb_add_up` làm top của mô phỏng.

**Hoàn thành khi** bạn thấy `200 of 200 sums came` và `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn cần một thanh ghi cho tổng đang cộng dở, và `out_data` cùng `out_valid` cho tổng đã xong. Quy tắc đơn giản nhất giống như trong `bright`: chỉ nhận một số khi `!out_valid || out_ready`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
  logic [31:0] sum;                            // of the numbers so far
  logic        take;

  assign in_ready = !out_valid || out_ready;   // the place for the result must be free
  assign take     = in_valid && in_ready;
  assign out_last = 1;                         // each result is a packet of its own

  always_ff @(posedge clk)
    if (!rst_n) begin
      sum       <= 0;
      out_valid <= 0;
    end else begin
      if (out_ready) out_valid <= 0;
      if (take) begin
        sum <= in_last ? 0 : sum + in_data;
        if (in_last) begin
          out_data  <= sum + in_data;
          out_valid <= 1;
        end
      end
    end
```

`out_valid <= 1` đứng sau `out_valid <= 0`. Nếu trong cùng chu kỳ có một tổng rời đi và một tổng mới vừa xong, dòng cuối sẽ thắng, và đó là điều ta muốn.

Bạn có thể làm tốt hơn nữa: trong lúc một tổng đang chờ, mạch vẫn nhận được các số của gói tiếp theo, và chỉ dừng trước số cuối của gói đó. Hãy thử `assign in_ready = !out_valid || out_ready || !in_last;`. Trong testbench, bên gửi khi đó chỉ phải chờ 412 chu kỳ thay vì 1010.

</details>

## Cần nhớ

- AXI-Stream là dữ liệu đi kèm valid, ready và last. Không có địa chỉ.
- Một từ đang chờ thì không được thay đổi.
- Khi đầu ra phải chờ, cả pipeline cùng chờ. Một tín hiệu `step` là đủ cho việc này.
- `last` và `valid` cần số thanh ghi bằng dữ liệu.
- Tốc độ = clock x độ rộng.

Ở [bài 15](15_dma.md), stream lấy dữ liệu từ bộ nhớ của ARM, và bạn gửi một bức ảnh thật đi qua nó.
