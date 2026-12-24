<!-- en: 867c014 -->
# Bài 23: tích chập ảnh

Học xong bài này, bạn xử lý được một bức ảnh trong lúc nó chảy qua chip mà không bao giờ phải lưu cả bức.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/23_convolution/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Camera gửi ảnh đi từng điểm một: dòng đầu từ trái sang phải, rồi dòng thứ hai, và cứ thế tiếp tục. Rất nhiều việc hữu ích chỉ cần mỗi lúc nhìn vào một ô cửa sổ nhỏ. Bạn có thể làm mờ ảnh, làm nét ảnh, hoặc tìm các đường biên. Những lớp đầu của mạng nơ-ron xử lý ảnh làm đúng việc này, hàng nghìn lần.

## Một ô cửa sổ nhỏ

Ta lấy một cửa sổ 3 × 3 điểm ảnh, nhân mỗi điểm với một trọng số rồi cộng chín tích lại. Đó là một điểm của ảnh mới. Sau đó dời cửa sổ đi một điểm và làm lại. Chín trọng số gọi là kernel, còn phép tính gọi là convolution (tích chập).

Đây là hai kernel và tác dụng của chúng:

| làm mờ, chia cho 16 | tìm biên |
|---|---|
| 1 2 1 | -1 -1 -1 |
| 2 4 2 | -1 8 -1 |
| 1 2 1 | -1 -1 -1 |

Kernel bên trái tính trung bình, trong đó điểm giữa nặng nhất. Kernel bên phải so điểm giữa với tám điểm xung quanh. Nếu tất cả bằng nhau thì kết quả là 0. Kết quả dưới 0 được đưa về 0, kết quả trên 255 được đưa về 255.

![Ảnh gốc, ảnh mờ và đường biên](../../05_algorithm_to_rtl/images/conv_pictures.png)

*Hình 1. Ảnh thử và kết quả thiết kế của ta cho ra. Hai ảnh kết quả có 62 × 46 điểm, vì cửa sổ phải nằm gọn trong ảnh 64 × 48.*

## Cách làm ngây thơ

Trong một chương trình, bạn sẽ nạp ảnh vào bộ nhớ rồi dùng hai vòng lặp cho vị trí và hai vòng lặp cho cửa sổ. Ta đếm số lần truy cập: mỗi điểm kết quả cần chín lần đọc. Bộ nhớ mỗi chu kỳ cho một số, vậy mỗi điểm mất chín chu kỳ, trong khi camera cứ mỗi chu kỳ gửi một điểm. Bạn còn cần bộ nhớ cho cả bức ảnh. Với phim full HD (1920 × 1080) thì đó là 2 triệu byte, chỉ để nhìn chín byte trong số đó.

Từ bài trước, bạn đã biết phải hỏi gì: có thứ gì bị đọc nhiều hơn một lần không? Có, mỗi điểm ảnh bị đọc chín lần, vì nó nằm trong chín cửa sổ.

## Chỉ cần hai dòng

Khi một điểm mới đến, ta còn cần những điểm cũ nào?

![Những điểm ảnh còn cần đến](../../05_algorithm_to_rtl/images/window_slide.svg)

*Hình 2. Điểm mới làm cửa sổ đầy đủ. Những cửa sổ tiếp theo cần các điểm màu xám. Mọi thứ phía trên đều có thể quên đi.*

Chỉ hai dòng và vài điểm, dù ảnh cao đến đâu. Với full HD, đó là 2 · 1920 byte thay vì 2 triệu.

Mạch làm việc này là một trong những mạch đẹp nhất của khóa học:

![Hai bộ đệm dòng và chín thanh ghi](../../05_algorithm_to_rtl/images/line_buffers.svg)

*Hình 3. `window3.sv`. Mỗi bộ đệm dòng cho ra điểm ảnh ở cùng cột, cao hơn một dòng.*

Bạn đi theo một điểm ảnh. Nó vào từ phía dưới, đi qua ba thanh ghi sang bên trái, đồng thời được cất vào `line1` ở đúng ô của cột mình. Một dòng sau, ô này phải nhường cho điểm mới. Lúc đó điểm cũ được đọc ra, đi vào hàng giữa của cửa sổ, rồi chuyển sang `line2`. Thêm một dòng nữa, nó xuất hiện ở hàng trên cùng. Vậy mỗi điểm chỉ được đọc từ bộ nhớ hai lần, mà chu kỳ nào cũng có đủ chín giá trị.

Bạn mở `window3.sv`. Phần cốt lõi là đây:

```systemverilog
line1[x] <= pixel;       // each column moves one line up
line2[x] <= above1;
```

`above1` là `line1[x]`, tức giá trị cũ. Cả hai dòng dùng chung địa chỉ `x`, mà nó chỉ đơn giản là bộ đếm cột.

Đầu ra `out_valid` chỉ bằng 1 khi cửa sổ nằm trọn trong ảnh: từ dòng thứ ba và cột thứ ba trở đi.

## Phần còn lại là pipeline

![Pipeline phía sau cửa sổ](../../05_algorithm_to_rtl/images/conv_pipe.svg)

*Hình 4. `conv3.sv`. Chín bộ nhân, rồi hai tầng phép cộng.*

Đến đây bạn đã tự đọc được `conv3.sv`. Trước khi đi tiếp, hãy kiểm tra các độ rộng. Điểm ảnh có 8 bit không dấu, kernel có 8 bit có dấu. Tích cần bao nhiêu bit, và chín tích cộng lại cần bao nhiêu bit?

Tích nằm giữa 255 · (-128) = -32640 và 255 · 127 = 32385, nên vừa trong 16 bit có dấu. Nhưng điểm ảnh phải được thêm số 0 vào đầu để thành số có dấu, và 9 × 8 bit cho ra 17 bit. Ta giữ nguyên 17 bit này. Công cụ sẽ tự nhận ra hai bit cao nhất lúc nào cũng giống nhau. Chín tích cộng lại nhiều nhất là 9 · 32640 = 293760, cần 20 bit. Code dùng 21 bit để cho chắc.

## Xem ảnh

Ở đây mô hình tự tạo ra ảnh thử cùng đáp án cho cả hai kernel: `gen_conv3.py`. Bạn chạy testbench:

```bash
scripts/sim.sh labs/23_convolution/tb_conv3.sv
```

```
blur  2852 pixels came, the first one after 134 cycles, the last one before cycle 3080
edges 2852 pixels came, the first one after 171 cycles, the last one before cycle 4030
RESULT: PASS
```

Kết quả đầu tiên có sau hai dòng và vài điểm: 2 · 64 + 3 điểm ảnh, cộng 3 chu kỳ cho pipeline. Đó là latency. Từ đó trở đi, mỗi điểm vào có một kết quả ra. Ở lần chạy thứ hai, testbench có nghỉ giữa chừng nên mất nhiều thời gian hơn.

Testbench còn ghi kết quả thành file ảnh. Bạn mở bằng một chương trình xem ảnh:

```bash
eog work/sim/conv3/edges.pgm
```

(`eog` là chương trình xem ảnh của desktop GNOME. Chương trình nào mở được file PGM cũng dùng được.) Bạn nhấn `+` vài lần để phóng to. Bạn phải thấy bức bên phải ở Hình 1. Trong cùng thư mục còn có `input.pgm` và `blur.pgm`.

Khi làm về xử lý ảnh, bạn hãy nhìn ảnh kể cả khi bài kiểm tra đã báo đúng. Một dòng sai hay một cột bị lệch thì nhìn là thấy ngay.

## Diện tích đi đâu

Chín bộ nhân, hay hai dòng điểm ảnh ngắn: bên nào lớn hơn? Bạn ghi dự đoán ra, rồi tổng hợp thiết kế với ba độ rộng ảnh:

```bash
scripts/synth.sh labs/23_convolution/conv3.sv W=16 W=32 W=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
conv3              W=16           10      32265       8.37    3282    544
conv3              W=32           10      41258       8.56    3968    801
conv3              W=64           10      58885       8.79    5433   1314
```

Mỗi cột thêm vào tốn khoảng 550 micromet vuông cho hai điểm ảnh, tức 34 cho mỗi bit. Mọi thứ còn lại, kể cả chín bộ nhân, cần khoảng 23500. Vậy ở độ rộng 43 điểm thì hai bên bằng nhau, còn ở 64 điểm thì bộ đệm dòng chiếm 60% thiết kế.

Với full HD, hai dòng này sẽ cần hơn một triệu micromet vuông, khoảng 45 lần toàn bộ phần tính toán. Không ai làm chúng bằng flip-flop. Ở bài 14, bạn đã thấy macro SRAM có 1024 từ 8 bit. Bốn macro là đủ cho trường hợp này, chiếm 812000 micromet vuông, và loại bộ nhớ dày đặc hơn của nhà máy thương mại sẽ còn nhỏ hơn thế nhiều.

Trong accelerator thật, bức tranh thường là như vậy. Bạn cứ mải nghĩ về các bộ nhân, trong khi phần lớn diện tích là bộ nhớ.

## Còn phần rìa thì sao?

Kết quả của ta nhỏ hơn ảnh gốc. Nếu cần cùng kích thước, người ta giả vờ có một viền toàn số 0 bao quanh ảnh. Cách này gọi là padding. Trong phần cứng, nó có nghĩa là hai việc: cửa sổ cần thêm multiplexer để đưa số 0 vào ở rìa, và sau điểm ảnh cuối cùng thiết kế phải chạy thêm một dòng nữa để đẩy nốt phần còn lại ra. Việc này không khó, nhưng các bộ đếm phải làm thật cẩn thận. Vì vậy nhiều mạng nơ-ron không dùng padding, và mạng của ta ở phần F cũng vậy.

## Bài tập

### Bài tập 1: cần bao nhiêu bộ nhớ? (trên giấy)

1. Camera gửi 1920 × 1080 điểm, mỗi điểm 8 bit. Các bộ đệm dòng cần bao nhiêu bit cho cửa sổ 3 × 3? Còn cho 5 × 5?
2. Camera gửi 60 ảnh mỗi giây. Nếu mỗi chu kỳ xử lý một điểm, clock ít nhất phải là bao nhiêu?
3. Phép tích chập 3 × 3 thực hiện bao nhiêu phép nhân mỗi giây?
4. Camera được xoay 90 độ và gửi ảnh 1080 × 1920. Điều gì thay đổi?
5. Thiết kế của bạn có chín bộ nhân, nhưng cứ 9 chu kỳ mới nhận một điểm. Bạn sẽ thay đổi gì?

<details>
<summary>Lời giải</summary>

1. 2 · 1920 · 8 = 30720 bit, và 4 · 1920 · 8 = 61440 bit. Cửa sổ có n dòng cần n - 1 bộ đệm dòng.
2. 1920 · 1080 · 60 = 124.4 triệu điểm mỗi giây, vậy ít nhất 124.4 MHz. (Camera thật còn nghỉ giữa các dòng, nên clock của điểm ảnh cao hơn, 148.5 MHz với định dạng này.)
3. Gấp chín lần: 1.12 tỷ. Đó là lý do việc này được làm bằng phần cứng.
4. Các dòng ngắn hơn, nên mỗi bộ đệm dòng chỉ cần 1080 điểm. Clock giữ nguyên.
5. Một bộ nhân là đủ. Một bộ đếm lần lượt đi qua chín ô của cửa sổ, như trong `fir_serial`. Các bộ đệm dòng vẫn như cũ.

</details>

### Bài tập 2: thu nhỏ ảnh

**Yêu cầu.** Các mạng nơ-ron thường thu ảnh lại còn một nửa chiều rộng và một nửa chiều cao, mỗi ô 2 × 2 chỉ giữ giá trị lớn nhất. Cách này gọi là max pooling.

| dòng | điểm ảnh vào | điểm ảnh ra |
|---|---|---|
| 0 | 3 7 1 0 | |
| 1 | 5 2 4 9 | 7 9 |
| 2 | 8 8 6 5 | |
| 3 | 1 0 7 2 | 8 7 |

**Quy định.**

- Điểm ảnh đến theo từng dòng. Chiều rộng `W` là số chẵn. Sau dòng cuối, ảnh tiếp theo đến liền.
- Giữa các điểm ảnh có thể có khoảng nghỉ.
- Với mỗi kết quả, `out_valid` bằng 1 trong một chu kỳ. Kết quả có thể đến muộn bao nhiêu chu kỳ cũng được sau điểm ảnh cuối cùng mà nó cần.
- Tối đa 3800 micromet vuông và 10 ns, với `W` = 16.

**Trước khi viết**, bạn đặt câu hỏi của Hình 2: khi dòng thứ hai đến, bạn còn phải biết gì về dòng đầu? Giữ cả dòng là nhiều hơn mức cần, và sẽ không vừa ngân sách.

**File:** `labs/23_convolution/ex/maxpool.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/23_convolution/ex/maxpool.sv
scripts/synth.sh labs/23_convolution/ex/maxpool.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Từ dòng trên, bạn chỉ cần số lớn hơn của mỗi cặp. Tức là `W/2` số.

</details>

<details>
<summary>Gợi ý 2</summary>

Có bốn loại điểm ảnh: trái hoặc phải, dòng trên hoặc dòng dưới. Bạn ghi ra chuyện gì xảy ra với từng loại. Chỉ một trong bốn loại tạo ra kết quả.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/23_convolution/ex/maxpool.sv
module maxpool #(parameter W = 16) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [7:0] out
);
  logic [7:0] best [0:W/2-1];            // the larger one of each pair in the upper line
  logic [7:0] left, pair, above;
  logic [$clog2(W)-1:0] x;
  logic       lower;                     // 1 in every second line

  assign pair  = (left > pixel) ? left : pixel;
  assign above = best[x / 2];

  always_ff @(posedge clk)
    if (in_valid) begin
      if (!x[0])       left <= pixel;
      else if (!lower) best[x / 2] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      x         <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && lower && x[0];
      if (in_valid) begin
        x <= (x == W - 1) ? 0 : x + 1;
        if (x == W - 1) lower <= !lower;
      end
    end
endmodule
```

Chúng tôi được 3264 micromet vuông. Nếu bộ đệm giữ trọn một dòng thì cần thêm 64 flip-flop nữa.

</details>

### Bài tập 3: đường biên có hướng

**Yêu cầu.** Bộ lọc Sobel tìm đường biên bằng hai kernel, mỗi kernel cho một hướng. Đầu vào là một cửa sổ đầy đủ, đúng như `window3` đưa ra:

| w0 | w1 | w2 |
|---|---|---|
| **w3** | **w4** | **w5** |
| **w6** | **w7** | **w8** |

- gx = (w2 + 2·w5 + w8) - (w0 + 2·w3 + w6), phía phải trừ phía trái
- gy = (w6 + 2·w7 + w8) - (w0 + 2·w1 + w2), phía dưới trừ phía trên
- out = |gx| + |gy|, nhưng nhiều nhất là 255

**Quy định.**

- Chu kỳ nào cũng có thể có cửa sổ mới.
- Bạn dùng bao nhiêu tầng cũng được. `out_valid` phải bằng 1 cùng lúc với đúng `out` của nó.
- Code không có dấu `*`.
- Tối đa 5000 micromet vuông và **5 ns**.

**Trước khi viết**, bạn tìm số bit: tổng của một phía có thể lớn đến đâu? |gx| + |gy| có thể lớn đến đâu? Và nghĩ về dấu: có cách nào tính |gx| mà không chỗ nào phải dùng đến số âm không?

**File:** `labs/23_convolution/ex/sobel.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ, lần này với giới hạn 5 ns:

```bash
scripts/sim.sh labs/23_convolution/ex/sobel.sv
scripts/synth.sh labs/23_convolution/ex/sobel.sv 5
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Mỗi phía nhiều nhất là 4 · 255 = 1020, vậy 10 bit. Bạn tính bốn phía ở tầng đầu. Ở tầng thứ hai, so phía phải với phía trái rồi lấy số lớn trừ số nhỏ.

</details>

<details>
<summary>Gợi ý 2</summary>

`w[0] + w[3] * 2 + w[6]` là tổng của các số 8 bit. Nếu gán nó cho một tín hiệu 10 bit thì phép tính được làm với 10 bit. Nếu dùng thẳng trong một phép so sánh thì không phải lúc nào cũng vậy. Bạn hãy cho mỗi tổng một tín hiệu riêng.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/23_convolution/ex/sobel.sv
module sobel (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [71:0] win,
  output logic        out_valid,
  output logic [7:0]  out
);
  logic [7:0]  w [0:8];
  logic [9:0]  right1, left1, low1, top1;       // up to 4 * 255
  logic [9:0]  ax2, ay2;
  logic [10:0] sum;
  logic        v1, v2;

  always_comb
    for (int i = 0; i < 9; i++) w[i] = win[8*i +: 8];
  assign sum = ax2 + ay2;

  always_ff @(posedge clk) begin
    right1 <= w[2] + {w[5], 1'b0} + w[8];       // stage 1: four sums
    left1  <= w[0] + {w[3], 1'b0} + w[6];
    low1   <= w[6] + {w[7], 1'b0} + w[8];
    top1   <= w[0] + {w[1], 1'b0} + w[2];
    ax2    <= (right1 > left1) ? right1 - left1 : left1 - right1;   // stage 2: the differences without sign
    ay2    <= (low1 > top1)    ? low1 - top1    : top1 - low1;
    out    <= (sum > 255) ? 255 : sum;          // stage 3
  end
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1} <= 0;
    else        {out_valid, v2, v1} <= {v2, v1, in_valid};
endmodule
```

Chúng tôi được 4219 micromet vuông và 4.93 ns. Nếu thích, bạn nối nó với `window3` rồi chạy trên ảnh thử.

</details>

## Ôn tập thiết kế: phần E

1. Một đồng nghiệp đưa cho bạn một đoạn Python và hỏi xin con chip. Trong giờ đầu tiên, bạn làm gì? (20)
2. Kết quả của bạn khác mô hình ở bit cuối, trong một trên 1000 trường hợp. Như vậy đã đủ tốt chưa? (20)
3. Bạn cần một hàm chưa từng thấy trong phần cứng, ví dụ logarit. Bạn bắt đầu thế nào? (21)
4. "Accelerator mới của chúng tôi có 1024 bộ nhân." Bạn hỏi gì? (22)
5. Một khối phải xử lý dòng dữ liệu nhưng lại cần dữ liệu trong quá khứ. Làm sao biết nó cần bao nhiêu bộ nhớ? (23)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Chạy thử và hiểu nó. Đếm số phép tính, hỏi xem mỗi giây cần bao nhiêu kết quả, và tìm một phiên bản chỉ duyệt dữ liệu một lần. Chưa viết RTL vội.
2. Tìm xem chỗ lệch từ đâu ra. Nếu do làm tròn khác nhau, sửa một trong hai bên cho giống nhau. Nếu bạn chấp nhận những chỗ lệch nhỏ, bạn cũng sẽ bỏ qua lỗi thật tiếp theo.
3. Tìm cách dò ra kết quả từng bit một bằng phép cộng và phép dịch, hoặc tính nó từ một bảng nhỏ. Sau đó viết bằng Python và đo sai số trước khi vẽ bất cứ thứ gì.
4. Bộ nhớ rộng bao nhiêu, và trung bình có bao nhiêu bộ nhân thật sự có việc làm? Nếu dữ liệu không đủ, phần lớn thời gian chúng ngồi chờ.
5. Lấy đầu vào mới nhất rồi hỏi xem trong những đầu vào cũ, cái nào còn cần cho bất kỳ kết quả nào về sau. Đó là mức tối thiểu. Sau đó tìm dạng gọn hơn của cùng thông tin ấy, như các giá trị lớn nhất ở bài tập 2.

</details>

Tiếp theo: [Bài 24, mạng đọc chữ số](../../06_accelerator/01_network.md)
