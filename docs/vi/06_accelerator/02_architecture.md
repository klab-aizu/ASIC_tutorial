<!-- en: 867c014 -->
# Bài 25: kiến trúc

Học xong bài này, bạn biến được một danh sách phép tính cùng một giới hạn thời gian thành bản kế hoạch gồm nhiều khối, và đã có khối đầu tiên.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/25_architecture/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Mô hình của bài 24 đã xong, và mọi bit của nó đều đã chốt. Trước khi viết code, ta phải quyết định con chip có bao nhiêu bộ nhân, và bộ nào làm việc vào lúc nào.

## Nhiệm vụ

Một khách hàng tìm mã bưu điện trên những kiện hàng đang chạy trên băng chuyền. Phần mềm camera không chắc các chữ số nằm ở đâu, nên nó cắt ra rất nhiều ảnh nhỏ và gửi hết: 50000 ảnh mỗi giây. Clock là 100 MHz, tức 10 ns quen thuộc.

Vậy mỗi ảnh có 2000 chu kỳ. Thiết kế nhỏ nhất làm được việc này sẽ thắng.

Một ảnh cần 6624 phép nhân. Với 2000 chu kỳ thì mỗi chu kỳ phải làm 3.3 phép, nên ta cần ít nhất 4 bộ nhân. Một bộ thì không đủ, 100 bộ thì phí. Đầu mỗi dự án, bạn hãy làm phép chia nhỏ này. Chỉ trong một phút, nó cho biết bạn sắp dựng loại máy gì.

## Ba phương án

![Ba cách dùng thời gian](../../06_accelerator/images/options.svg)

*Hình 1. Hai lớp làm việc vào lúc nào.*

**Phương án A** có một bộ nhân làm tất cả, giống một bộ xử lý nhỏ. Nó cần 6624 chu kỳ, như vậy là quá chậm. Nếu khách hàng chỉ có 10000 ảnh mỗi giây thì đây lại là phương án đúng.

**Phương án B** có chín bộ nhân. Chúng làm lớp tích chập trước: 576 cặp cửa sổ và kernel, mỗi chu kỳ một cặp. Sau đó một trong chín bộ làm tiếp lớp dense. Tổng cộng 2016 chu kỳ, vượt đúng một chút. Trong lúc đó, kết quả của lớp đầu còn cần một bộ nhớ để chờ.

**Phương án C** cho mỗi lớp phần cứng riêng, và cả hai làm việc cùng lúc. Lớp tích chập vừa có một giá trị là khối tiếp theo lấy ngay. Không lớp nào phải chờ lớp trước làm xong cả bức ảnh, nên ngoài vài dòng điểm ảnh thì không phải lưu gì. Kiểu này gọi là kiến trúc streaming (chảy liên tục).

Ta chọn phương án C. Ý tưởng này bạn đã biết từ bài 18: đây là một pipeline, chỉ khác là các tầng lớn hơn và mỗi tầng mất nhiều chu kỳ.

![Các khối](../../06_accelerator/images/blocks.svg)

*Hình 2. Con chip. Số ghi trên mũi tên là số giá trị của một bức ảnh.*

Một ảnh mất bao lâu? Khối nào cũng có thể là khối chậm nhất, nên bạn tính cho từng khối:

| khối | việc phải làm cho một ảnh | số chu kỳ |
|---|---|---|
| `conv_layer` | 144 cửa sổ, mỗi cửa sổ 4 chu kỳ, và 52 điểm ảnh không làm đầy cửa sổ nào | 628 |
| `pool4` | 576 giá trị | 576 |
| `dense` | 144 giá trị, mỗi giá trị 10 chu kỳ | 1440 |

Như trong mọi pipeline, khối chậm nhất quyết định: ít nhất 1440 chu kỳ, cộng thêm những lúc lớp dense không có gì để làm. Ta chờ đợi một con số giữa 1440 và 2000. Bạn sẽ đo nó ở bài 26. Và đúng vậy, chín bộ nhân sẽ rảnh rất nhiều. Bạn nhớ điều này cho bài 27.

## Các khối chờ nhau

Lớp `dense` chỉ nhận giá trị mới sau mỗi mười chu kỳ. Nếu `pool4` có giá trị sớm hơn thì phải chờ, rồi `conv_layer` phải chờ, và cuối cùng cả camera cũng phải chờ. Vì vậy mỗi mũi tên ở Hình 2 là một handshake với `valid` và `ready` của bài 12. Không khối nào cần biết các khối khác nhanh chậm ra sao. Sau này, bạn có thể thay một khối mà không phải động đến phần còn lại.

Làm như vậy thì không cần bộ điều khiển trung tâm. Điều này rất đáng giá: một máy trạng thái biết hết mọi chuyện của bốn khối là loại code mà một năm sau không ai dám sửa.

## Khối đầu tiên

Bạn mở `labs/25_architecture/conv_layer.sv`. Đây là `conv3` của bài 23 với hai thay đổi: bốn kernel thay phiên nhau, và pipeline biết dừng.

![Bốn kernel cho mỗi cửa sổ](../../06_accelerator/images/conv_schedule.svg)

*Hình 3. a, b và c là các điểm ảnh, a0 đến a3 là bốn kết quả cho cửa sổ mà a làm đầy.*

Cửa sổ giữ nguyên trong bốn chu kỳ. Bộ đếm `k` chọn kernel:

```systemverilog
assign have     = fresh || waiting;
assign in_ready = !have || (step && k == 3);   // the next pixel would move the window
```

`fresh` đến từ `window3` và bằng 1 ở chu kỳ đầu của một cửa sổ mới. `waiting` ghi nhớ điều đó cho đến khi cả bốn kernel làm xong. Nếu chưa có cửa sổ đầy đủ, như ở hai dòng đầu và hai cột đầu của ảnh, điểm ảnh tiếp theo có thể vào ngay.

Bây giờ đến việc dừng lại. Nếu thanh ghi cuối đang có giá trị mà khối sau chưa lấy, không thứ gì được tiến:

```systemverilog
assign step = !out_valid || out_ready;
```

![Mọi tầng đứng yên](../../06_accelerator/images/stall.svg)

*Hình 4. `out_ready` bằng 0 trong ba chu kỳ. Mọi tầng giữ nguyên giá trị.*

`step` là tín hiệu cho phép của mọi thanh ghi trong pipeline. Đây là cách dừng đơn giản nhất. Tất cả dừng cùng lúc, nên không mất gì và cũng không tính hai lần thứ gì. Cái giá là một tín hiệu phải đi đến mọi thanh ghi, và trong thiết kế lớn, nó sẽ trở thành đường chậm nhất. Với con chip của ta thì không sao.

Còn một điểm khác với bài 23 nữa. Bây giờ `window3` đếm các dòng đến hết rồi bắt đầu lại, vì ảnh tiếp theo đến liền ngay sau.

Bạn chạy testbench. Nó gửi ba chữ số và so từng giá trị với mô hình Python. Ảnh thứ ba đến với những khoảng nghỉ, và kết quả phải chờ ở những thời điểm ngẫu nhiên:

```bash
scripts/sim.sh labs/25_architecture/tb_conv_layer.sv
```

```
first picture finished after 633 cycles, the second one 628 cycles later
RESULT: PASS
```

628 chu kỳ, đúng như trong bảng.

## Trọng số không cần bộ nhớ

Các trọng số nằm ở đâu? Chúng không bao giờ thay đổi, nên không cần loại bộ nhớ ghi được. Script `make_rom.py` đã viết chúng vào hai file SystemVerilog, dưới dạng `case` với các hằng số. Bạn mở `weight_rom.sv`:

```systemverilog
case (n)
  8'd0: w = 40'h...;
  8'd1: w = 40'h...;
```

Đây là một bảng chân trị có 8 đầu vào và 40 đầu ra. Mỗi giá trị trong 144 giá trị có một dòng, chứa mười trọng số. Công cụ tổng hợp biến nó thành cổng như mọi phần logic khác. Đây gọi là ROM, bộ nhớ chỉ đọc được.

Tất cả là 5760 bit. Nếu dùng flip-flop, mỗi bit cần khoảng 35 micromet vuông, tổng cộng 200000. Bạn đoán ROM cần bao nhiêu? Hãy tổng hợp nó, cùng với lớp đầu tiên và riêng phần cửa sổ (mất vài phút, vì có chín bộ nhân):

```bash
scripts/synth.sh labs/25_architecture/weight_rom.sv labs/25_architecture/window3.sv labs/25_architecture/conv_layer.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
weight_rom         -              10       5057       4.97     914      0
window3            -              10      10290       6.12     846    305
conv_layer         -              10      30548      10.00    3230    528
```

Mỗi bit chưa đến một micromet vuông, ít hơn flip-flop 40 lần. Một hằng số thì không được lưu ở đâu cả, nó chỉ quyết định có những cổng nào. Công cụ còn tìm ra những phần chung, và nhờ vậy cả một bảng trông như ngẫu nhiên cũng thu nhỏ được.

Cái giá là các trọng số này nằm trong chip mãi mãi. Nếu sang năm khách hàng muốn đọc chữ cái, bạn phải làm bộ mask mới. Vì lý do này, sản phẩm thật thường để trọng số trong SRAM. Với ta thì ROM là hợp, vì nó cho ta thấy rõ phần tính toán.

Dòng cuối của bảng cũng đáng chú ý. Một phần ba của lớp đầu tiên là cửa sổ cùng hai dòng của nó, dù ảnh của ta chỉ rộng 14 điểm. Phần còn lại chủ yếu là chín bộ nhân. Và độ trễ đúng bằng 10.00 ns. Công cụ đã thu nhỏ các cổng đến hết mức giới hạn cho phép, không còn dư gì nữa. Đường chậm nhất của cả con chip sẽ nằm ở đây.

## Bài tập

Ở bài tập 2 và 3, bạn dựng hai khối tiếp theo. Bạn sẽ gặp lại chúng ở bài 26, khi cả con chip được ghép lại. (Trong thư mục `labs/26_digit_reader` có phiên bản của chúng tôi. Bạn hãy tự làm trước đã.)

### Bài tập 1: những khách hàng khác (trên giấy)

1. Một khách hàng chỉ có 8000 ảnh mỗi giây, với clock 100 MHz. Bạn chọn phương án nào, và mỗi ảnh có bao nhiêu chu kỳ?
2. Một khách khác có 1 triệu ảnh mỗi giây. Bạn cần ít nhất bao nhiêu bộ nhân?
3. Với khách hàng thứ hai, bạn dựng phương án C, và mỗi lớp chỉ được mất tối đa 100 chu kỳ. Mỗi lớp có bao nhiêu bộ nhân? (Lớp tích chập có 5184 phép nhân, lớp dense có 1440.) Mỗi ảnh lại có tới 196 điểm. Còn điều gì khác phải thay đổi?
4. Ở phương án B, bạn phải lưu bao nhiêu bit giữa hai lớp? Còn ở phương án C, `pool4` phải nhớ bao nhiêu?

<details>
<summary>Lời giải</summary>

1. 12500 chu kỳ. Phương án A với một bộ nhân cần hơn 6624 một chút, và nó nhỏ nhất.
2. 100 chu kỳ, vậy mỗi chu kỳ 66.2 phép nhân, ít nhất 67 bộ.
3. 52 và 15 (5184 / 100 và 1440 / 100, làm tròn lên). Trên thực tế, bạn sẽ chọn con số hợp với các vòng lặp, ví dụ 54, tức sáu cửa sổ với một kernel. Các điểm ảnh phải đến nhanh hơn một điểm mỗi chu kỳ, ít nhất hai điểm cùng lúc. Dữ liệu gây vướng trước cả phần tính toán.
4. Nếu làm max pooling ngay, phương án B lưu 144 giá trị 8 bit, tức 1152 bit. Ở phương án C, `pool4` nhớ một giá trị lớn nhất cho mỗi cặp trong một dòng, 6 · 4 = 24 giá trị, và 4 giá trị cho điểm bên trái: 224 bit. Làm được như vậy chỉ vì lớp dense nhận các giá trị theo đúng thứ tự chúng đi ra.

</details>

### Bài tập 2: max pooling cho bốn kênh

**Yêu cầu.** `maxpool` của bài 23, dùng cho dòng dữ liệu đi ra từ `conv_layer`. Giá trị của bốn kênh đến lần lượt: cửa sổ 0 với kênh 0, 1, 2, 3, rồi cửa sổ 1 với kênh 0, 1, 2, 3, và cứ thế tiếp tục. Mỗi dòng có 12 cửa sổ, và có 12 dòng.

| | cửa sổ 0 | cửa sổ 1 |
|---|---|---|
| dòng 0 | 5 100 3 8 | 7 102 1 9 |
| dòng 1 | 2 110 4 0 | 6 105 2 1 |
| đầu ra, sau dòng cuối | **7 110 4 9** | |

**Quy định.**

- Hai phía đều có handshake. Một giá trị chỉ được tính ở chu kỳ có `valid` = 1 và `ready` = 1.
- Chừng nào `out_valid` bằng 1 và `out_ready` bằng 0 thì `out` không được thay đổi.
- Khi không ai phải chờ, khối nhận mỗi chu kỳ một giá trị.
- Sau 12 dòng, ảnh tiếp theo đến liền ngay sau.
- Tối đa 9500 micromet vuông và 10 ns.

**Trước khi viết**, bạn trả lời: cần lưu bao nhiêu giá trị lớn nhất cho một dòng? Và bao nhiêu giá trị bên trái, khi bốn kênh đến thay phiên nhau?

**File:** `labs/25_architecture/ex/pool4.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/25_architecture/ex/pool4.sv
scripts/synth.sh labs/25_architecture/ex/pool4.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn bắt đầu từ `maxpool` của mình. Thêm một bộ đếm kênh ở trước bộ đếm cột. Chỗ lưu giá trị bên trái trở thành một mảng 4 ô, chỗ lưu các giá trị lớn nhất có 6 · 4 ô.

</details>

<details>
<summary>Gợi ý 2</summary>

Handshake ở đây là của một tầng pipeline đơn lẻ: `in_ready = !out_valid || out_ready`. Bạn đặt `take = in_valid && in_ready`, và không có nó thì không gì được thay đổi, kể cả các bộ đếm lẫn chỗ lưu.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/25_architecture/ex/pool4.sv
module pool4 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] value,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out
);
  logic [7:0] best [0:23];               // 6 pairs with 4 channels: the larger one of each pair in the upper line
  logic [7:0] left [0:3];
  logic [7:0] pair, above;
  logic [1:0] c;                         // channel
  logic [3:0] x;                         // column, 0 to 11
  logic       lower, take, last;
  logic [4:0] place;

  assign in_ready = !out_valid || out_ready;
  assign take     = in_valid && in_ready;
  assign place    = {x[3:1], c};
  assign pair     = (left[c] > value) ? left[c] : value;
  assign above    = best[place];
  assign last     = (c == 3) && (x == 11);

  always_ff @(posedge clk)
    if (take) begin
      if (!x[0])       left[c] <= value;
      else if (!lower) best[place] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {x, c}    <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      if (in_ready) out_valid <= in_valid && lower && x[0];
      if (take) begin
        {x, c} <= last ? 0 : {x, c} + 1;
        if (last) lower <= !lower;
      end
    end
endmodule
```

Chúng tôi được 8750 micromet vuông. `{x, c}` là một bộ đếm 6 bit duy nhất. Nó đếm các kênh và tự nhớ sang phần cột.

</details>

### Bài tập 3: lớp dense

**Yêu cầu.** Lớp thứ hai với một bộ nhân: 144 giá trị đi vào, mười điểm số đi ra. Mỗi giá trị được dùng mười lần, mỗi chữ số một lần. Đây là `matvec` của bài 22, với mười tổng, có thêm bias và trọng số lấy từ ROM.

Với mỗi giá trị x thứ n: score[d] = score[d] + x · w[n][d], cho d = 0 đến 9. Ở đầu mỗi ảnh, score[d] là bias của chữ số d.

| bộ phận | nhiệm vụ |
|---|---|
| `weight_rom` | bạn đưa cho nó `n`, và ngay trong chu kỳ đó có cả mười trọng số ở `w`: chữ số d nằm ở `w[4*d +: 4]`. Các bias nằm ở `bias[8*d +: 8]`. Tất cả đều có dấu |
| `x` | 8 bit **không** dấu |
| `score` | các điểm đã tính xong, chữ số 0 ra trước, mỗi điểm đi kèm `out_valid` = 1 |

**Quy định.**

- Chỉ có một bộ nhân. Mỗi giá trị mất mười chu kỳ, và ở chu kỳ cuối thì `in_ready` bằng 1.
- Các điểm số có thể ra liên tiếp mỗi chu kỳ một điểm, hoặc có khoảng nghỉ. Không ai bắt chúng dừng, nên không có `out_ready`.
- Ảnh tiếp theo có thể đến liền ngay sau. Năm ảnh được mất tối đa 1440 chu kỳ mỗi ảnh.
- Tối đa 14000 micromet vuông và 10 ns.

**Trước khi viết**, bạn lập kế hoạch cho hai chu kỳ: chu kỳ đầu chọn trọng số rồi lưu lại, chu kỳ sau nhân và cộng. Rồi nghĩ về mười tổng. Nếu viết `y[d] <= y[d] + p`, bạn cần một multiplexer mười đầu vào trước bộ cộng. Có cách nào rẻ hơn để đưa đúng tổng đến đó không?

**File:** `labs/25_architecture/ex/dense.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/25_architecture/ex/dense.sv
scripts/synth.sh labs/25_architecture/ex/dense.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Các tổng luôn được dùng theo cùng một thứ tự: 0, 1, 2, ... 9, 0, 1. Vậy chúng có thể chạy vòng tròn. Mỗi chu kỳ, tất cả dời đi một chỗ, còn bộ cộng đứng yên ở một vị trí.

![Mười tổng xếp thành vòng tròn](../../06_accelerator/images/ring.svg)

*Hình 5. Tổng cần dùng tiếp theo luôn nằm ở y0.*

</details>

<details>
<summary>Gợi ý 2</summary>

Với giá trị cuối cùng của ảnh, số 143, mỗi tổng mới chính là một điểm số đã tính xong. Chúng đi ra đúng thứ tự, mỗi chu kỳ một điểm. Bạn không cần thêm trạng thái nào để gửi chúng.

</details>

<details>
<summary>Gợi ý 3</summary>

`wr * x` sẽ sai nếu một bên có dấu còn bên kia thì không: khi đó SystemVerilog tính cả hai như số không dấu. Bạn viết `$signed({1'b0, x})`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/25_architecture/ex/dense.sv
module dense (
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
  logic               valid, first, last;

  weight_rom rom (.n, .w, .bias);
  assign in_ready = (d == 9);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      d         <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      valid     <= in_valid;
      out_valid <= valid && last;
      if (in_valid) begin
        d <= (d == 9) ? 0 : d + 1;
        if (d == 9) n <= (n == 143) ? 0 : n + 1;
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

Chúng tôi được 12717 micromet vuông, trong đó 40% là ROM. Vòng tròn này cũng có giá của nó: chu kỳ nào cả mười tổng cũng dời chỗ, tốn nhiều công suất hơn là chỉ đổi một tổng. Chúng tôi đã chọn diện tích nhỏ hơn.

</details>

Tiếp theo: [Bài 26, con chip hoàn chỉnh](03_chip.md)
