<!-- en: 1dd4a9e -->
# Bài 27: làm cho tốt hơn

Học xong bài này, bạn nhìn vào một thiết kế đang chạy được, tìm ra điều gì đang kìm nó lại, và thay đổi đúng chỗ.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/27_improve/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Mạch đọc chữ số ở bài 26 làm được việc của nó: 1884 chu kỳ cho một ảnh, trong khi được phép 2000. Bạn có thể dừng ở đây. Nhưng khách hàng sẽ sản xuất một triệu con, và micromet vuông nào cũng tốn tiền. Bây giờ bạn có thứ mà lúc đầu chưa có: số đo của một thiết kế thật. Hãy dùng chúng.

Trong thư mục có ba phiên bản của con chip. `digit_1.sv` là phiên bản ở bài 26. Hai phiên bản kia ta sẽ xem từng bước một.

## Bước 1: cân bằng

Bạn quay lại Hình 1 của bài 26. Ở dòng dưới, chín bộ nhân của lớp tích chập làm việc 8 chu kỳ rồi chờ 36 chu kỳ. Chúng chiếm phần diện tích lớn nhất mà hầu hết thời gian không làm gì. Lớp dense thì chỉ có một bộ nhân nhỏ và lúc nào cũng trễ.

Vậy ta lấy bớt của khối nhanh đem cho khối chậm:

| | phiên bản 1 | phiên bản 2 |
|---|---|---|
| số bộ nhân trong lớp tích chập | 9 | 3 |
| số chu kỳ cho một cửa sổ | 4 | 12 |
| số bộ nhân trong lớp dense | 1 | 2 |
| số chu kỳ cho một giá trị | 10 | 5 |
| số chu kỳ cho hai cửa sổ: lớp tích chập | 8 | 24 |
| số chu kỳ cho hai cửa sổ: lớp dense | 40 | 20 |

Phiên bản 2 có 5 bộ nhân, phiên bản 1 có 10. Bạn đoán xem: nó chậm hơn hay nhanh hơn? Bây giờ lớp tích chập quyết định tốc độ. 144 cửa sổ, mỗi cửa sổ 12 chu kỳ, và 52 điểm ảnh khác, tổng cộng 1780. Đáng ra nó còn phải nhanh hơn một chút.

Rồi chúng tôi nối các khối mới y như các khối cũ và chạy thử. Kết quả là 2054 chu kỳ, nhiều hơn mức khách hàng cho phép.

## Dữ liệu đến dồn dập

Phép tính ở trên không sai. Các giá trị trung bình đều đúng, và tính trung bình thì lớp dense đủ nhanh. Nhưng các giá trị không đến đều. Bước pooling cho ra bốn giá trị trong 12 chu kỳ, rồi 12 chu kỳ sau không có gì. Lớp dense cần 5 chu kỳ cho mỗi giá trị. Khi giá trị thứ hai đến, giá trị đầu vẫn chưa làm xong. Giá trị này phải chờ, bước pooling chờ theo, lớp tích chập phải dừng, và thời gian đã mất thì không ai trả lại.

Cách giải quyết bạn đã biết từ bài 13. Một hàng đợi nhận cả đợt dồn dập rồi đưa ra với nhịp đều đặn:

![Các giá trị đến từng đợt](../../06_accelerator/images/queue.svg)

*Hình 1. Khi có hàng đợi. Lớp dense làm xong bốn giá trị trước khi nhóm tiếp theo đến.*

Hàng đợi phải sâu bao nhiêu? Ở Hình 1, nhiều nhất có ba giá trị đang chờ hoặc đang được xử lý. Một trong số đó đã có chỗ trong thanh ghi đầu ra của bước pooling. Vậy hàng đợi cho **hai** giá trị là đủ. `fifo.sv` của bài 13 làm được việc này với `DEPTH` = 2. Bây giờ bạn chạy phiên bản 2:

```bash
scripts/sim.sh labs/27_improve/digit_2.sv
```

```
200 pictures, 198 read correctly, one result every 1780 cycles
RESULT: PASS
```

Đúng 1780. Chỉ hai byte lưu trữ mà bớt được 274 chu kỳ cho mỗi ảnh.

Bạn hãy nhớ kiểu tình huống này. Khi hai khối khớp nhau về trung bình mà hệ thống vẫn quá chậm, hãy tìm xem dữ liệu có đến dồn dập không, rồi đặt một hàng đợi nhỏ vào giữa.

Bạn xem `conv_three.sv` và `dense_two.sv` để thấy một khối thay đổi ra sao khi có ít hoặc nhiều bộ nhân hơn. Trong `conv_three`, có thêm một bộ đếm đi qua các dòng của cửa sổ, và ba tổng được cộng dồn trong một thanh ghi. Trong `dense_two`, vòng tròn các tổng dời đi hai chỗ mỗi lần. Đến cuối thì hai điểm số xong cùng lúc, nhưng `argmax` mỗi lần chỉ nhận một. Vì vậy các điểm số ở lại trong thanh ghi rồi lần lượt đi ra.

## Bước 2: số nhỏ hơn

Bây giờ bạn nhìn vào phần lưu trữ: các dòng của ảnh, cửa sổ và các giá trị lớn nhất đều dùng 8 bit cho mỗi giá trị. Ở bài 24, ta đã hỏi trọng số cần bao nhiêu bit. Với điểm ảnh thì ta chưa hỏi.

| kernel | trọng số | điểm ảnh | giá trị sau lớp 1 | 5000 ảnh | tập kiểm tra |
|---|---|---|---|---|---|
| 8 | 4 | 8 | 8 | 97.44% | 97.07% |
| **5** | **4** | **4** | **4** | **96.92%** | **96.47%** |
| 5 | 4 | 2 | 4 | 96.40% | 95.86% |
| 5 | 4 | 1 | 4 | 91.72% | 91.44% |

Với 4 bit cho mỗi điểm ảnh, tức 16 sắc xám, mạng sai thêm 60 lần trong 10000 ảnh. Toàn bộ phần lưu trữ nhỏ đi một nửa, và các bộ nhân còn giảm nhiều hơn thế. Ngay cả với 2 bit, tức chỉ có đen, xám đậm, xám nhạt và trắng, kết quả vẫn tốt đến bất ngờ.

Phiên bản 3 là phiên bản 2 với dòng in đậm trong bảng. Các điểm số giờ chỉ cần 13 bit. Bạn chạy mô hình cho phiên bản này:

```bash
python labs/24_network/model.py small
```

```
198 of 200 digits are right, wrong: number 149 number 167
a score is always between -3018 and 2176
```

(Trên 200 ảnh của ta, hai phiên bản mắc cùng hai lỗi. Phải có tập kiểm tra lớn mới thấy được chênh lệch 0.6%.) Rồi chạy mạch:

```bash
scripts/sim.sh labs/27_improve/digit_3.sv
```

## Ta được gì?

Bạn ghi ra dự đoán về diện tích của cả ba, rồi tổng hợp chúng (mất khoảng năm phút, phiên bản 1 là cái chậm):

```bash
scripts/synth.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
digit_1            -              10      53334      10.00    5697   1000
digit_2            -              10      45142       9.94    4942    900
digit_3            -              10      27879       8.65    3147    538
```

Bạn có ngạc nhiên về phiên bản 2 không? Nó chỉ có một nửa số bộ nhân mà mới nhỏ đi 15%. Tổng hợp từng phần thì bạn sẽ thấy lý do:

| phần | phiên bản 1 | phiên bản 2 | phiên bản 3 |
|---|---|---|---|
| lớp tích chập | 30548 | 19614 | 9524 |
| trong đó, cửa sổ và hai dòng | 10290 | 10290 | khoảng một nửa |
| lớp dense | 12717 | 14986 | 12240 |

Một phần ba lớp tích chập là phần lưu trữ, và phần đó vẫn còn nguyên. Bước pooling cũng giữ nguyên, còn lớp dense thì lớn lên. Nếu chỉ cắt bớt ở một phần của thiết kế, bạn chỉ được lợi ở phần đó. (Với máy tính, điều này có tên là định luật Amdahl.)

Phiên bản 3 làm nhỏ mọi thứ cùng lúc: phần lưu trữ, các bộ nhân, các bộ cộng và các tổng. Nó chỉ lớn bằng khoảng một nửa phiên bản 1. Và bước tiến lớn nhất lại đến từ việc thay đổi thuật toán.

## Còn năng lượng?

Bạn đo cả ba với cùng lượng việc: cứ 2000 chu kỳ một ảnh mới, tổng cộng năm ảnh. PrimeTime tính công suất từ các cổng đã được mô phỏng. Chạy lệnh sau (mất khoảng năm phút):

```bash
scripts/power.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv +n=5 +every=2000
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
digit_1               53334     3280        242      532     4054      99.4     403.13
digit_2               45142     2953        198      684     3835      98.3     376.98
digit_3               27879     1768        138      254     2161      98.3     212.43
```

Khoản lớn nhất ở đây không phải là chín hay năm bộ nhân mà là clock, chiếm khoảng 80% công suất, như ở bài 17. Phần lớn thời gian, đa số thanh ghi trong con chip này giữ nguyên giá trị, ví dụ các dòng của bức ảnh. Gần như thanh ghi nào cũng có tín hiệu cho phép, nên Genus có thể ngắt clock của chúng. Bạn chạy lại phép đo với `gating`:

```bash
scripts/power.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv +n=5 +every=2000 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
digit_1               45624     1020        210      330     1559      99.4     155.03
digit_2               39235      837        189      658     1683      98.3     165.44
digit_3               24795      618        124      208      950      98.3      93.39
```

Thêm một từ vào dòng lệnh mà bớt được hơn một nửa năng lượng và 11 đến 15% diện tích. Ngày nay, gần như con chip nào cũng được làm như vậy.

Bây giờ bạn nhìn phiên bản 2. Khi có `gating`, nó cần nhiều năng lượng hơn phiên bản 1 một chút, dù nhỏ hơn. Cả hai đều làm 6624 phép nhân cho mỗi ảnh, vậy mà phần logic của phiên bản 2 cần công suất gấp đôi cho chúng. Một lý do là: trong phiên bản 1, mỗi điểm ảnh ở lại bộ nhân của nó bốn chu kỳ, chỉ kernel thay đổi. Trong phiên bản 2, chu kỳ nào cả hai đầu vào cũng thay đổi. Mạch nhỏ hơn không đương nhiên tiết kiệm năng lượng hơn. Bạn đã thấy điều này ở bài 17.

Phiên bản 3 thắng ở cả hai cột: 19 nJ cho mỗi chữ số, bằng 60% phiên bản 1 khi cùng dùng gating.

## Bài tập

### Bài tập 1: tìm khối chậm (trên giấy)

1. Phiên bản 2 được lắp một lớp dense có 5 bộ nhân, chỉ cần 2 chu kỳ cho mỗi giá trị. Bây giờ một ảnh cần bao nhiêu chu kỳ?
2. Một đồng nghiệp muốn phiên bản 1 nhanh hơn nên tăng gấp đôi số bộ nhân của lớp tích chập lên 18. Bạn nói gì?
3. Trong phiên bản 2, hàng đợi cho 2 giá trị là đủ. Bây giờ con chip có 8 kernel, vẫn 3 bộ nhân ở lớp tích chập và 5 chu kỳ cho mỗi giá trị ở lớp dense. Mỗi đợt có bao nhiêu giá trị đến, trong bao lâu? Tính trung bình, lớp dense còn đủ nhanh không?
4. Có người nghĩ ra cách tiết kiệm diện tích: mười tổng trong lớp dense của phiên bản 2 dùng 15 bit thay vì 17, vì không ảnh nào trong 10000 ảnh kiểm tra cần nhiều hơn. Bạn có đồng ý không?

<details>
<summary>Lời giải</summary>

1. 1780, như trước. Lớp tích chập quyết định.
2. Không có gì nhanh hơn, vì lớp tích chập vốn đã phải chờ hầu hết thời gian. Lớp dense mới là chỗ cần thêm bộ nhân.
3. Mỗi cửa sổ giờ cần 24 chu kỳ. 8 giá trị đến trong 24 chu kỳ, rồi 24 chu kỳ sau không có gì. Tính trung bình là 40 chu kỳ làm việc trong 48 chu kỳ, vậy vẫn đủ nhanh. Hàng đợi thì phải sâu hơn: sau 24 chu kỳ, lớp dense mới xong chưa đến 5 trong 8 giá trị.
4. Không. 15 bit chỉ an toàn với những bức ảnh ta đã thử. Nếu một tổng bị tràn, dấu của nó đổi, và chữ số điểm cao nhất bỗng thành chữ số điểm thấp nhất. Phần tiết kiệm được cũng nhỏ, chỉ 20 flip-flop và vài bit của bộ cộng. Nếu thật sự cần, bạn hãy cho các tổng dừng lại ở số lớn nhất.

</details>

### Bài tập 2: không làm gì, nhưng làm nhanh

**Yêu cầu.** ReLU biến mọi kết quả âm thành 0. Trong các ảnh thử của ta, 39% số giá trị đến lớp dense là 0. Một giá trị như vậy không làm thay đổi tổng nào, nhưng lớp dense vẫn dành cho nó mười chu kỳ như mọi giá trị khác. Bạn sửa lớp dense để nó nhận một số 0 chỉ trong một chu kỳ.

| các giá trị đi vào | số chu kỳ trước đây | số chu kỳ sau khi sửa |
|---|---|---|
| 12, 7, 200 | 30 | 30 |
| 12, 0, 0, 200 | 40 | 22 |

**Quy định.**

- File chứa lớp dense của bài 26. Các điểm số phải giữ nguyên, đúng đến từng bit.
- 25 ảnh được mất trung bình tối đa 960 chu kỳ mỗi ảnh.
- Tối đa 14000 micromet vuông và 10 ns.

**Trước khi viết**, bạn tìm những giá trị còn kiêm thêm việc khác. Khi giá trị số 0 (giá trị đầu tiên) đến, trong mạch còn xảy ra chuyện gì nữa? Còn với giá trị số 143? Nếu một trong hai giá trị đó bằng 0 thì sao?

**File:** `labs/27_improve/ex/dense_skip.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/27_improve/ex/dense_skip.sv
scripts/synth.sh labs/27_improve/ex/dense_skip.sv 10
```

Lúc đầu, các giá trị đều đúng nhưng testbench báo `too slow`.

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn cần một tín hiệu mới, `skip`. Khi nó bằng 1, `in_ready` bằng 1 ngay lập tức, bộ đếm `n` đi tiếp, và không có gì vào pipeline.

</details>

<details>
<summary>Gợi ý 2</summary>

Giá trị đầu tiên (số 0) nạp các bias, còn giá trị số 143 đưa các điểm số ra. Bạn xử lý hai giá trị này như bình thường, kể cả khi chúng bằng 0.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/27_improve/ex/dense_skip.sv
module dense_skip (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic        [7:0]  x,
  output logic               out_valid,
  output logic signed [16:0] score
);
  logic        [39:0] w;
  logic        [79:0] bias;
  logic        [7:0]  n;                 // number of the value, 0 to 143
  logic        [3:0]  d;                 // number of the digit, 0 to 9
  logic signed [16:0] y [0:9], next;     // the sum that is needed next is always y[0]
  logic signed [3:0]  wr;
  logic signed [7:0]  br;
  logic        [7:0]  xr;
  logic               valid, first, last, skip;

  weight_rom rom (.n, .w, .bias);
  assign skip     = (x == 0) && (n != 0) && (n != 143);   // the first and the last value have more to do
  assign in_ready = (d == 9) || skip;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      d         <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      valid     <= in_valid && !skip;
      out_valid <= valid && last;
      if (in_valid) begin
        d <= in_ready ? 0 : d + 1;
        if (in_ready) n <= (n == 143) ? 0 : n + 1;
      end
    end

  always_ff @(posedge clk) begin
    if (in_valid) begin                  // stage 1: fetch the weight
      wr    <= w[4*d +: 4];
      br    <= bias[8*d +: 8];
      xr    <= x;
      first <= (n == 0);
      last  <= (n == 143);
    end
    if (valid) begin                     // stage 2: multiply and add
      y[9] <= next;
      for (int i = 0; i < 9; i++) y[i] <= y[i+1];
    end
  end
  assign next  = (first ? br : y[0]) + wr * $signed({1'b0, xr});
  assign score = y[9];
endmodule
```

Chúng tôi được 12789 micromet vuông, gần như không đổi, và 954 chu kỳ thay vì 1440.

Nhưng bạn hãy cẩn thận khi hứa với khách hàng. Bây giờ thời gian phụ thuộc vào bức ảnh. Một ảnh không có số 0 nào vẫn cần 1440 chu kỳ ở lớp này. Nếu khách hàng cần thời gian được bảo đảm cho từng ảnh thì bạn chưa được gì cả. Nếu điều quan trọng là trung bình, hoặc là năng lượng, thì bạn bớt được một phần ba. Lúc nào cũng phải hỏi xem khách cần cái nào.

</details>

### Bài tập 3: nhanh gấp đôi

Đây là bài tập cuối cùng của dự án, và không chỉ có một đáp án đúng.

**Yêu cầu.** Một khách hàng mới cần 100000 ảnh mỗi giây. Bạn sửa con chip để mỗi ảnh mất tối đa 1000 chu kỳ, đúng với mọi ảnh, và dùng phiên bản đầy đủ của mạng.

**Quy định.**

- File chứa phần nối dây của phiên bản 1. Bạn được dùng mọi khối của phần này: `conv_layer`, `conv_three`, `pool4`, `dense`, `dense_two`, `fifo`, `argmax`. Bạn cũng có thể sửa chúng hoặc viết khối mới, trong cùng file và với tên mới.
- Kết quả phải giống mô hình.
- Tối đa 58500 micromet vuông và 10 ns. Tức là nhiều hơn phiên bản 1 10%, để có tốc độ gấp đôi.

**Trước khi viết**, bạn lập một bảng như ở bước 1 cho ít nhất ba cách kết hợp: số chu kỳ cho hai cửa sổ ở lớp tích chập, và số chu kỳ cho bốn giá trị ở lớp dense. Loại đi những cách mà ngay cả tính trung bình cũng không đạt nổi 1000 chu kỳ. Sau đó nghĩ đến chuyện dữ liệu dồn dập.

**File:** `labs/27_improve/ex/fast.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ (lệnh thứ hai mất vài phút):

```bash
scripts/sim.sh labs/27_improve/ex/fast.sv
scripts/synth.sh labs/27_improve/ex/fast.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

`conv_three` cần 1780 chu kỳ, dù phía sau nó là gì đi nữa. Vậy lớp tích chập phải giữ chín bộ nhân. Lớp dense với một bộ nhân cần ít nhất 1440. Còn với hai bộ? 144 · 5 = 720 chu kỳ.

</details>

<details>
<summary>Gợi ý 2</summary>

Với `conv_layer` và `dense_two`, hai cửa sổ cần 8 chu kỳ, còn bốn giá trị của chúng cần 20. Ở dòng dưới, các giá trị đến quá nhanh, còn ở dòng trên thì không có giá trị nào. Hãy cất bớt một ít, để lớp dense có việc làm trong lúc dòng trên đi qua. Bạn thử hàng đợi với các độ sâu khác nhau.

</details>

<details>
<summary>Lời giải</summary>

`conv_layer` với chín bộ nhân, `dense_two`, và một hàng đợi giữa bước pooling và lớp dense. Không có khối nào mới, chỉ có cách nối dây mới:

```systemverilog
// labs/27_improve/ex/fast.sv
module fast (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic       c_valid, c_ready, p_valid, p_ready, q_valid, q_ready, s_valid;
  logic [7:0] c_data, p_data, q_data;
  logic signed [16:0] s_data;

  conv_layer conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                   .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
  pool4      pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                   .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
  fifo #(.DEPTH(4)) queue (.clk, .rst_n, .in_valid(p_valid), .in_ready(p_ready), .in_data(p_data),
                   .out_valid(q_valid), .out_ready(q_ready), .out_data(q_data));
  dense_two  full (.clk, .rst_n, .in_valid(q_valid), .in_ready(q_ready), .x(q_data),
                   .out_valid(s_valid), .score(s_data));
  argmax     pick (.clk, .rst_n, .in_valid(s_valid), .score(s_data), .out_valid, .digit(result));
endmodule
```

Chúng tôi đã thử vài độ sâu:

| độ sâu của hàng đợi | số chu kỳ cho một ảnh |
|---|---|
| 2 | 1014 |
| 4 | 954 |
| 8 | 834 |
| 16 | 731 |
| 32 | 731 |

Với 4 chỗ thì đã đủ nhanh, và con chip chiếm 56937 micromet vuông. Tức là nhiều hơn phiên bản 1 7%, để có tốc độ gấp đôi. Với 16 chỗ, hàng đợi không bao giờ cạn ở giữa bức ảnh, và lớp dense gần như lúc nào cũng làm việc. Sâu hơn nữa thì không giúp gì.

Một cách tốt khác là dùng lớp dense có năm bộ nhân, mỗi giá trị hai chu kỳ. Khi đó lớp tích chập lại quyết định tốc độ, với 628 chu kỳ. Nếu bạn đã dựng cách này, hãy so diện tích.

</details>

## Ôn tập thiết kế: phần F

1. Khách hàng hỏi con chip tốt đến đâu. Bạn đưa ra con số nào, và nó được đo như thế nào? (24)
2. Khi chưa có dòng code nào, bạn quyết định số bộ nhân bằng cách nào? (25)
3. Vì sao nối các khối bằng handshake lại tốt hơn dùng một bộ điều khiển chung đếm chu kỳ? (25)
4. Con chip đọc sai một trong 200 ảnh, còn mô hình thì đúng. Ba bước đầu tiên của bạn là gì? (26)
5. Có người tăng gấp đôi tốc độ của một khối mà con chip không nhanh hơn chút nào. Bạn giải thích thế nào, và đo những gì? (27)
6. Khi nào bạn quay lại gặp những người làm thuật toán? (24, 27)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Kết quả trên những bức ảnh chưa từng được dùng để huấn luyện hay để ra quyết định: 97.07% của 10000 ảnh. Chúng tôi đo bằng mô hình, và đã cho thấy với 200 ảnh rằng mạch và mô hình giống nhau đến từng bit.
2. Lấy số phép tính chia cho số chu kỳ có được. Đó là mức tối thiểu. Sau đó xem các vòng lặp chia ra được như thế nào, rồi chọn một con số hợp với chúng.
3. Mỗi khối có thể được kiểm tra riêng, được thay bằng khối nhanh hơn, hoặc bị dừng lại, mà các khối khác vẫn chạy. Với bộ điều khiển chung, thay đổi khối nào cũng kéo theo thay đổi bộ điều khiển.
4. Chỉ mô phỏng bức ảnh đó. So kết quả của từng lớp với mô hình và lấy chỗ khác nhau đầu tiên. Sau đó xem khối này trong dạng sóng, ở đúng thời điểm của giá trị đó.
5. Có một khối khác chậm hơn và nó quyết định tốc độ. Ở mỗi kết nối, bạn đếm xem bao nhiêu chu kỳ có giá trị phải chờ và bao nhiêu chu kỳ không có giá trị nào. Các giá trị dồn lại ở trước khối chậm, còn những khối phía sau nó thì không có việc.
6. Trước dòng code đầu tiên, và một lần nữa khi đã có số đo. Ít bit hơn, ít kernel hơn hoặc ảnh nhỏ hơn có thể tiết kiệm nhiều hơn mọi mẹo trong RTL. Nhưng chỉ người đo được cái giá của chúng mới đánh giá được.

</details>

Tiếp theo: [Bài 28, bàn giao](../../07_hand_off/01_hand_off.md)
