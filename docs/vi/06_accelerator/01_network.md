<!-- en: 867c014 -->
# Bài 24: mạng đọc chữ số

Học xong bài này, bạn giải thích được một mạng nơ-ron nhỏ hoạt động thế nào, đếm được số phép tính của nó, và chọn được số bit cho nó.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/24_network/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Phần F là một dự án kéo dài bốn bài. Cuối cùng, bạn có một mạch nhận ảnh một chữ số viết tay và cho biết đó là số mấy. Gần như mọi bộ phận của nó bạn đều đã biết.

Bài này nói về thuật toán. Bạn sẽ làm việc với một mô hình Python, vì đó là bước 1 của phương pháp ở bài 20.

## Mạng làm gì

Không ai viết ra được quy tắc cho biết số 7 trông như thế nào. Vì vậy, ta lấy một công thức có nhiều con số được tự do lựa chọn, gọi là trọng số. Sau đó, một chương trình thử công thức trên hàng nghìn bức ảnh đã biết đáp án, và mỗi lần lại chỉnh các trọng số một chút để kết quả tốt lên. Việc này gọi là huấn luyện (training). Nó chỉ diễn ra một lần, trên máy tính bình thường. Con chip chỉ dùng những con số đã hoàn chỉnh.

Mọi phần của công thức đều được ghép từ cùng một mảnh nhỏ:

![Nhân, cộng, rồi bỏ số âm](../../06_accelerator/images/neuron.svg)

*Hình 1. Nhân mỗi đầu vào với một trọng số, cộng tất cả lại cùng một bias, và thay kết quả âm bằng 0. Bước cuối này gọi là ReLU.*

Trọng số cho biết một đầu vào quan trọng đến đâu và theo chiều nào. Bias là một hằng số, cho biết kết quả dễ thành số dương đến mức nào. Bạn đã dựng thứ này rồi: `conv3` ở bài 23 và `matvec` ở bài 22 chính là nó.

Mạng của ta có hai lớp như vậy, ở giữa là một bước max pooling:

![Toàn bộ mạng](../../06_accelerator/images/network.svg)

*Hình 2. Ảnh đi vào từ bên trái. Chữ số có điểm cao nhất là câu trả lời.*

1. Lớp tích chập đưa bốn kernel, mỗi kernel có 3 × 3 trọng số, đi khắp bức ảnh. Mỗi kernel tìm một thứ khác nhau. Các kết quả của chúng gọi là kênh (channel).
2. Bước max pooling giữ giá trị lớn nhất trong mỗi ô 2 × 2, riêng cho từng kênh. Còn lại 6 × 6 vị trí với 4 kênh, tức 144 giá trị.
3. Lớp dense tính ra mười điểm số, mỗi chữ số một điểm. Mỗi giá trị có trọng số riêng cho từng chữ số, nên có tất cả 1440 trọng số.

## Nhìn vào bên trong

Mô hình là `labs/24_network/model.py`. Nó chỉ dùng số nguyên và làm đúng y những gì phần cứng sẽ làm. Trong thư mục còn có 200 ảnh thử ở `digits.txt`. Bạn xem ảnh đầu tiên (trên một số hệ thống, lệnh có tên là `python3`):

```bash
python labs/24_network/model.py 0
```

```
         ::--
         ****%%%%%%%%%%**
                 ....++++
                   ..@@..
                   **==
                 ..%%
                 ##==
               ==##
             ..@@..
             **@@
             --::
   score of 0:   -2950
   score of 1:   -2410
   score of 2:    -381
   score of 3:    1069
   score of 4:   -3957
   score of 5:   -2954
   score of 6:   -8094
   score of 7:    4485   <- the largest
   score of 8:   -1882
   score of 9:      36
right answer: 7
```

Đây là những gì xảy ra với bức ảnh này trên đường đi:

![Số 7 qua tất cả các lớp](../../06_accelerator/images/digit_layers.png)

*Hình 3. Số 7 sau mỗi lớp. Màu đậm nghĩa là giá trị lớn.*

Không ai bảo các kernel phải tìm gì, nhưng bạn đoán được chúng đã học được gì. Kênh 0 phản ứng chủ yếu với nét ngang, kênh 1 và kênh 3 phản ứng với nét dốc. Số 7 có một nét ngang ở trên và một nét xiên ở dưới, và lớp dense đã học được là phải cộng điểm cho điều đó.

Bây giờ bạn chạy mô hình mà không kèm số nào. Nó sẽ đọc cả 200 ảnh:

```bash
python labs/24_network/model.py
```

```
198 of 200 digits are right, wrong: number 149 number 167
a score is always between -51308 and 36996
```

Bạn xem ảnh số 149 và số 167 bằng lệnh đầu tiên. Nếu là bạn thì có đọc đúng không?

## Trọng số từ đâu ra

Các trọng số nằm trong `weights.txt`. Chúng tôi tạo ra chúng bằng `train.py`, và bạn không cần chạy file này. Nếu bạn tò mò thì nó cần numpy và bộ dữ liệu MNIST, gồm 70000 chữ số viết tay do Yann LeCun, Corinna Cortes và Christopher Burges sưu tập. Ảnh gốc có 28 × 28 điểm, và chúng tôi lấy trung bình của từng ô 2 × 2.

Có một chi tiết quan trọng với tất cả những ai làm việc với loại mạng này: dữ liệu được chia thành ba nhóm. Chương trình học từ 55000 ảnh. Chúng tôi so sánh các thiết kế khác nhau bằng 5000 ảnh khác. Còn 10000 ảnh của tập kiểm tra (test set) chỉ được dùng cho con số cuối cùng. Nếu không tách ra như vậy, bạn sẽ chọn trúng thiết kế tình cờ hợp với những bức ảnh của mình, và con số bạn đưa ra sẽ đẹp hơn thực tế.

Trước khi chọn mạng này, chúng tôi đã thử vài mạng khác:

| mạng | số phép nhân | số trọng số | đọc đúng, trên 5000 ảnh |
|---|---|---|---|
| chỉ có lớp dense, đặt thẳng lên điểm ảnh | 1960 | 1960 | 93.7% |
| 2 kernel | 3312 | 738 | 92.5 đến 95.4% |
| **4 kernel** | **6624** | **1476** | **96.5 đến 97.7%** |
| 8 kernel | 13248 | 2952 | 98.0 đến 98.1% |

Các khoảng này đến từ ba lần thử với giá trị khởi đầu ngẫu nhiên khác nhau. Có hai điều trong bảng đáng để suy nghĩ. Mạng 4 kernel có ít trọng số hơn mạng đầu tiên mà số lỗi chưa bằng một nửa. Còn từ 4 lên 8 kernel, bạn trả gấp đôi phần cứng để được thêm chưa đến một phần trăm. Chúng tôi chọn 4, và trong ba lần thử thì lấy lần tốt nhất.

## Số nguyên

Khi huấn luyện, người ta dùng số thực, mỗi số 32 bit. Phần cứng thì nên có số nguyên nhỏ. Để có chúng, ta nhân mỗi lớp với một hằng số sao cho trọng số lớn nhất của lớp vừa khít số bit mong muốn, rồi làm tròn tất cả. Hằng số này không làm thay đổi việc điểm số nào lớn nhất, mà ta chỉ quan tâm đến điều đó.

Sau lớp tích chập, các tổng quá lớn so với 8 bit. Vì vậy phần cứng chia chúng cho 256, tức dịch 8 bit, rồi giới hạn kết quả trong 0..255. Bạn đã biết việc này từ `conv3`. ReLU thì có sẵn mà không tốn gì, vì chặn dưới ở 0 cũng chính là nó.

Trọng số cần bao nhiêu bit? Trước khi nhìn bảng, bạn ghi ra dự đoán của mình cho lớp dense. Đây là kết quả của `train.py`, cho cùng một mạng với số bit ngày càng ít:

| kernel | trọng số | điểm ảnh | giá trị sau lớp 1 | 5000 ảnh | tập kiểm tra |
|---|---|---|---|---|---|
| số thực | | | | 97.64% | 97.31% |
| 8 | 8 | 8 | 8 | 97.62% | 97.26% |
| 8 | 6 | 8 | 8 | 97.64% | 97.25% |
| 8 | 5 | 8 | 8 | 97.68% | 97.22% |
| **8** | **4** | **8** | **8** | **97.44%** | **97.07%** |
| 8 | 3 | 8 | 8 | 94.70% | 94.26% |
| 8 | 2 | 8 | 8 | 59.00% | 57.82% |

Bốn bit là đủ, tức các số từ -8 đến 7. Mạng cộng 144 tích lại, và phần lớn sai số làm tròn triệt tiêu lẫn nhau. Xuống 3 bit thì kết quả xấu đi nhanh chóng, còn với 2 bit thì hỏng hẳn.

Vậy ta dùng 4 bit cho 1440 trọng số. Bộ nhớ của chúng giảm một nửa, và bộ nhân cũng nhỏ đi một nửa. Cái giá là 0.2%, khoảng 20 trong 10000 chữ số kiểm tra. Ở mức cổng logic, bạn có giỏi đến đâu cũng không đổi được một món hời như vậy. Đó là lý do người thiết kế phần cứng nên nói chuyện với người làm thuật toán.

## Điểm số rộng bao nhiêu bit?

Điểm số là những con số lớn nhất trong thiết kế. Ước lượng đơn giản: 144 tích, mỗi tích nhiều nhất 255 · 8, vậy là 293760. Kể cả dấu thì cần 20 bit.

Nhưng ta biết trước các trọng số. Để một chữ số có điểm cao nhất có thể, mọi giá trị có trọng số dương phải bằng 255, còn các giá trị khác bằng 0. Mô hình tính điều này cho cả mười chữ số, và bạn đã thấy kết quả rồi: điểm số luôn nằm giữa -51308 và 36996. Khoảng này vừa trong 17 bit, và không bức ảnh nào vượt ra ngoài được. Bớt ba bit cho mỗi tổng trong mười tổng mà chẳng tốn gì.

Bạn có thể đi xa hơn. Trong 10000 ảnh kiểm tra, không có điểm nào nằm ngoài khoảng -10161 đến 6126, tức chỉ cần 15 bit. Nhưng đó là điều quan sát được, không ai bảo đảm cả. Sẽ có người đưa cho mạch của bạn một bức ảnh mà bạn chưa từng nghĩ tới. Với 17 bit thì bạn ngủ ngon.

## Bài tập

### Bài tập 1: đếm (trên giấy)

Có người nhờ bạn làm phiên bản lớn hơn: ảnh 28 × 28 điểm, 8 kernel 3 × 3, max pooling 2 × 2, và vẫn mười chữ số.

1. Lớp tích chập có bao nhiêu cửa sổ? Bao nhiêu phép nhân?
2. Có bao nhiêu giá trị ra khỏi bước pooling?
3. Lớp dense có bao nhiêu trọng số, và bao nhiêu phép nhân?
4. Các trọng số của lớp dense cần bao nhiêu bit bộ nhớ, nếu mỗi trọng số 4 bit?
5. Trong mạng nhỏ của ta, lớp tích chập cần 78% số phép nhân nhưng chỉ có 2% số trọng số. Vì sao?

<details>
<summary>Lời giải</summary>

1. 26 × 26 = 676 cửa sổ. Mỗi cửa sổ được nhân với 8 kernel, mỗi kernel 9 trọng số: 676 · 72 = 48672.
2. 13 × 13 vị trí với 8 kênh: 1352.
3. 1352 · 10 = 13520 trọng số, và cũng từng ấy phép nhân. Mỗi trọng số được dùng một lần cho mỗi ảnh.
4. 54080 bit.
5. Lớp tích chập dùng đi dùng lại vài trọng số ấy cho mọi cửa sổ. Vì vậy lớp tích chập cần tính nhanh, còn lớp dense cần bộ nhớ. Trong accelerator thật, đây là lý do hai lớp này thường có phần cứng khác nhau.

</details>

### Bài tập 2: ai thắng?

**Yêu cầu.** Khối cuối cùng của con chip. Nó nhận lần lượt mười điểm số, bắt đầu từ chữ số 0, và cho biết điểm nào lớn nhất.

| điểm của | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | `digit` |
|---|---|---|---|---|---|---|---|---|---|---|---|
| bộ 1 | -50 | 20 | 7 | 90 | 3 | -8 | 0 | 12 | 5 | 1 | 3 |
| bộ 2 | -9 | -4 | -6 | -9 | -5 | -7 | -8 | -4 | -9 | -6 | 1 |

**Quy định.**

- Mỗi chu kỳ có `in_valid` = 1 thì có một điểm số đi vào. Giữa chúng có thể có khoảng nghỉ.
- Sau điểm thứ mười, `out_valid` bằng 1 trong một chu kỳ, cùng lúc với `digit` đúng. Bộ tiếp theo có thể đến liền ngay sau.
- Nếu hai điểm bằng nhau thì điểm đến trước thắng, như ở bộ 2.
- Tối đa 1300 micromet vuông và 10 ns. Không đủ chỗ để lưu cả mười điểm.

**Trước khi viết**, bạn nhìn bộ 2. Mọi điểm đều âm. Vậy bạn so điểm đầu tiên với giá trị nào?

**File:** `labs/24_network/ex/argmax.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/24_network/ex/argmax.sv
scripts/synth.sh labs/24_network/ex/argmax.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Đây là mạch tìm giá trị lớn nhất của bài 1, chỉ khác là bên cạnh điểm cao nhất, bạn lưu thêm số thứ tự của nó. Một bộ đếm cho biết đang đến chữ số nào. Điểm đầu tiên của mỗi bộ thắng luôn mà không cần so sánh.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/24_network/ex/argmax.sv
module argmax (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  output logic               out_valid,
  output logic        [3:0]  digit
);
  logic signed [16:0] best;
  logic        [3:0]  n;
  logic               better;

  assign better = (n == 0) || (score > best);

  always_ff @(posedge clk)
    if (in_valid && better) begin
      best  <= score;
      digit <= n;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (n == 9);
      if (in_valid) n <= (n == 9) ? 0 : n + 1;
    end
endmodule
```

Chúng tôi được 1090 micromet vuông.

</details>

### Bài tập 3: có chắc không?

**Yêu cầu.** Máy phân loại thư thì không nên đoán bừa. Nếu máy không chắc, sẽ có người xem lại lá thư đó. Một cách đơn giản để đo độ chắc chắn là khoảng cách dẫn trước: điểm cao nhất trừ điểm cao thứ hai. Bạn mở rộng `argmax`, thêm một tín hiệu cho biết khoảng cách này có đủ lớn không.

| các điểm số | cao nhất | cao thứ hai | dẫn trước | `is_sure` với `margin` = 500 |
|---|---|---|---|---|
| 0, 1, 2, **3000**, 4, 5, 6, 2499, 8, 9 | 3000 | 2499 | 501 | 1 |
| 0, 1, 2, **3000**, 4, 5, 6, 2501, 8, 9 | 3000 | 2501 | 499 | 0 |

**Quy định.**

- `digit` và `out_valid` như ở bài tập 2.
- `is_sure` bằng 1 nếu khoảng dẫn trước ít nhất bằng `margin`. Nó phải đúng ở chu kỳ có `out_valid` = 1.
- `margin` là số từ 0 đến 65535 và không thay đổi trong lúc các điểm số đi vào.
- Tối đa 2900 micromet vuông và 10 ns.

**Trước khi viết**, bạn trả lời hai câu hỏi. Các điểm số có 17 bit kể cả dấu, vậy khoảng dẫn trước cần bao nhiêu bit? Và khi có điểm cao hơn đến, chuyện gì xảy ra với điểm cao nhất cũ?

**File:** `labs/24_network/ex/sure.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/24_network/ex/sure.sv
scripts/synth.sh labs/24_network/ex/sure.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Một điểm mới rơi vào một trong ba trường hợp. Nó cao hơn điểm cao nhất: khi đó điểm cao nhất cũ trở thành thứ hai. Nó chỉ cao hơn điểm thứ hai: nó chiếm chỗ này. Hoặc nó thấp hơn cả hai.

</details>

<details>
<summary>Gợi ý 2</summary>

Khoảng dẫn trước có thể lên đến 65535 + 65536, cần 18 bit kể cả dấu. Còn `margin` không có dấu: bạn thêm số 0 vào đầu trước khi so nó với một số có dấu.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/24_network/ex/sure.sv
module sure (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  input  logic        [15:0] margin,
  output logic               out_valid,
  output logic        [3:0]  digit,
  output logic               is_sure
);
  logic signed [16:0] best, second;
  logic signed [17:0] lead;                      // up to 65535 - (-65536): one bit more
  logic        [3:0]  n;
  logic               better;

  assign better  = (n == 0) || (score > best);
  assign lead    = best - second;
  assign is_sure = (lead >= $signed({2'b00, margin}));

  always_ff @(posedge clk)
    if (in_valid)
      if (better) begin
        best   <= score;
        digit  <= n;
        second <= (n == 0) ? -17'sd65536 : best; // the old winner is the second one now
      end else if (score > second) second <= score;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (n == 9);
      if (in_valid) n <= (n == 9) ? 0 : n + 1;
    end
endmodule
```

Chúng tôi được 2531 micromet vuông.

Có đáng không? Chúng tôi đã thử trên 10000 ảnh kiểm tra:

| margin | số ảnh máy trả lời | sai trong số đó |
|---|---|---|
| 0 | 100% | 2.93% |
| 250 | 97.1% | 1.72% |
| 500 | 94.2% | 1.06% |
| 1000 | 85.9% | 0.42% |
| 2000 | 54.0% | 0.00% |

Với margin 500, cứ 100 ảnh thì có người phải xem lại 6 ảnh, và trong số còn lại, tỷ lệ lỗi chỉ còn khoảng một phần ba. Như vậy là rất nhiều, chỉ với một thanh ghi và hai phép so sánh thêm vào.

</details>

Tiếp theo: [Bài 25, kiến trúc](02_architecture.md)
