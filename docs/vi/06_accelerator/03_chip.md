<!-- en: 867c014 -->
# Bài 26: con chip hoàn chỉnh

Học xong bài này, bạn có một mạch đọc được chữ số viết tay, kể cả chữ do chính bạn vẽ. Và bạn biết cách tìm ra khối có lỗi khi cả một chuỗi khối cho kết quả sai.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/26_digit_reader/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Cả bốn khối đều đã có: `conv_layer` từ bài 25, `pool4` và `dense` từ bài tập của bài đó, và `argmax` từ bài 24. Nếu bạn bỏ qua bài tập nào, hãy dùng phiên bản của chúng tôi trong `labs/26_digit_reader/`.

## Nối chúng lại

Bạn mở `digit.sv`. Trong đó không có chút logic nào, chỉ có bốn instance và các dây nối giữa chúng:

```systemverilog
conv_layer conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                 .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
pool4      pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                 .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
```

Trong một thiết kế tốt, module trên cùng rất nhàm chán. Mỗi kết nối có một chữ cái: `c_` là từ lớp tích chập, `p_` là từ bước pooling, `s_` là các điểm số. Nếu giữ một quy tắc như vậy, bạn sẽ tìm thấy ngay mọi sợi dây trong dạng sóng.

Trước khi chạy, bạn đoán thử: một ảnh mất bao nhiêu chu kỳ? Hãy dùng bảng ở bài 25. Sau đó chạy testbench với 200 chữ số:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv
```

```
200 pictures, 198 of them read correctly
first result after 1923 cycles, then one every 1884 cycles
cycles in which a pixel waited: 1687, a conv value: 1292, a pool value: 1296, no pool value: 444
RESULT: PASS
```

Mạch chạy đúng, và đủ nhanh: 1884 chu kỳ là ít hơn 2000, vậy con chip đọc được 53000 chữ số mỗi giây. Hai ảnh sai là số 149 và số 167, giống hệt mô hình.

`PASS` ở đây có nghĩa là mạch làm đúng y những gì mô hình làm, kể cả các lỗi của mô hình. Còn mô hình có đủ tốt hay không là một câu hỏi khác, và bạn đã trả lời nó ở bài 24 với 10000 ảnh trong Python. Mô phỏng mạch với ngần ấy ảnh thì chỉ tốn thời gian.

## Tự vẽ chữ số của bạn

Bạn dùng trình soạn thảo tạo một file văn bản tên `my.txt` trong thư mục `rtl_design`. File có 14 dòng. Bạn vẽ một chữ số bằng ký tự `#`, cao khoảng 10 dòng và nằm ở giữa. Dấu chấm và khoảng trắng là màu đen. Ví dụ:

```
.
.
......####
.....#....#
..........#
.........#
.......##
.........#
..........#
.....#....#
......####
.
.
.
```

Trước hết, chạy mô hình với ảnh đó:

```bash
python labs/24_network/model.py my.txt
```

Sau đó mô phỏng con chip với cùng ảnh. Testbench cần đường dẫn đầy đủ, vì chương trình mô phỏng chạy trong một thư mục khác:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv +pic=$PWD/my.txt
```

```
this is a 3
RESULT: PASS
```

Bạn thử thêm vài ảnh nữa. Chẳng mấy chốc bạn sẽ gặp một ảnh mà nó đọc sai. Mạng đã học từ những bức ảnh mềm, có nhiều sắc xám của nét bút, còn ảnh của bạn thì có cạnh sắc. Bạn thử dời chữ số đi hai cột hoặc vẽ nét dày hơn, rồi xem các điểm số. Mạng chỉ giỏi với những gì nó đã thấy lúc huấn luyện. Đây không phải lỗi của phần cứng, nhưng khách hàng thì vẫn sẽ phàn nàn với bạn.

## Thời gian đi đâu

Lớp dense cần ít nhất 1440 chu kỳ, mà ta đo được 1884. Ta đi tìm 444 chu kỳ còn lại. Bạn chạy một ảnh, lần này có dạng sóng:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv gui +n=1
```

1. ModelSim mở ra với toàn bộ lần chạy trong cửa sổ `Wave`. Các tín hiệu được chia thành nhóm, mỗi kết nối một nhóm.
2. Phóng to bằng chuột: giữ nút giữa và kéo xuống dưới sang phải, phủ lên phần muốn xem. Bạn chọn khoảng từ 0 đến 5000 ns, tức 500 chu kỳ đầu.
3. Nhìn `in_ready`. Lúc đầu nó gần như luôn bằng 1, sau đó chỉ có những xung ngắn, rồi đến những khoảng dài bằng 0.
4. So với `p_valid` trong nhóm `pool to dense`. Ở vài chỗ, nó bằng 0 khá lâu.
5. Xem xong thì đóng cửa sổ.

Đây là những gì bạn thấy, với một cặp dòng:

![Dòng trên và dòng dưới](../../06_accelerator/images/two_lines.svg)

*Hình 1. Hai dòng của bức ảnh. Ở các phần gạch chéo, lớp tích chập đứng yên.*

Trong dòng trên, bước pooling không cho ra gì, vì nó chỉ đang ghi nhớ các giá trị lớn nhất. Do đó lớp dense phải chờ 50 chu kỳ. Ở dòng dưới, mỗi cặp cửa sổ cho ra bốn giá trị, và lớp dense cần 40 chu kỳ cho chúng, trong khi lớp tích chập chỉ cần 8. Giữa hai nhóm còn có thêm 4 chu kỳ, cho đến khi các giá trị tiếp theo tới nơi. Cộng lại: 50 + 6 · 44 = 314 chu kỳ cho hai dòng, và 6 · 314 = 1884 cho cả ảnh.

Testbench cũng đếm ra đúng như vậy. Có 444 chu kỳ lớp dense không có giá trị nào để làm. Có 1687 chu kỳ một điểm ảnh phải chờ. Trong chip thật, bạn cũng cần những bộ đếm như thế này. Bạn sẽ dựng một cái ở bài tập 2.

## Khi nó không chạy

Với chúng tôi thì mạch chạy được, vì khối nào cũng đã được kiểm tra từ trước. Thường thì đến đây sẽ có gì đó sai, ví dụ:

```
RESULT: FAIL
picture 0: the chip says 3, the model says 7
```

Bạn có 1884 chu kỳ, 4 khối và 1000 flip-flop. Bắt đầu từ đâu?

Hãy so sánh ở giữa đường. Mô hình Python biết kết quả của mọi lớp, và `tb_digit.sv` kiểm tra từng giá trị trên từng kết nối. Kết nối đầu tiên có giá trị sai cho bạn biết khối nào có lỗi. Số thứ tự của giá trị cho biết cửa sổ nào và kênh nào. Thế là bạn quay về với một bài toán nhỏ, và bài 10 đã chỉ cách giải.

Đó là lý do mô hình ở bài 24 trả về cả `conv` và `pool`, chứ không chỉ các điểm số. Bạn hãy tính trước điều này ngay từ đầu. Một mô hình chỉ cho đáp án cuối cùng thì giá trị chỉ còn một nửa.

## Tốn bao nhiêu?

Bạn ghi ra dự đoán: khối nào lớn nhất trong bốn khối? Sau đó tổng hợp ba khối còn lại (con số của `conv_layer` thì bạn biết rồi):

```bash
scripts/synth.sh labs/26_digit_reader/pool4.sv labs/26_digit_reader/dense.sv labs/26_digit_reader/argmax.sv 10
```

| khối | diện tích, um2 | tỷ lệ | bên trong có gì |
|---|---|---|---|
| `conv_layer` | 30548 | 58% | chín bộ nhân, và hai dòng điểm ảnh |
| `dense` | 12717 | 24% | mười tổng, ROM, một bộ nhân nhỏ |
| `pool4` | 8750 | 16% | chủ yếu là 28 giá trị được lưu |
| `argmax` | 1090 | 2% | một phép so sánh |
| tổng cộng | 53105 | | |

Lớp tích chập cần hơn một nửa diện tích, mà ở Hình 1 bạn đã thấy phần lớn thời gian nó làm gì. Đó sẽ là chủ đề của bài 27.

## Bài tập

### Bài tập 1: suy nghĩ như con chip (trên giấy)

1. Khách hàng mua một lớp dense nhanh hơn, chỉ cần 5 chu kỳ cho mỗi giá trị. Bạn ước lượng số chu kỳ cho một ảnh. (Dùng Hình 1, và bỏ qua 4 chu kỳ thêm vào.)
2. Còn nếu mỗi giá trị chỉ cần 1 chu kỳ?
3. Thỉnh thoảng camera dừng 500 chu kỳ ở giữa bức ảnh. Con chip làm gì? Kết quả có còn đúng không?
4. Kết quả đầu tiên có sau 1923 chu kỳ, từ đó cứ 1884 chu kỳ có một kết quả. 39 chu kỳ chênh lệch từ đâu ra? Bạn không cần tìm ra từng chu kỳ một.

<details>
<summary>Lời giải</summary>

1. Một cặp cửa sổ cần 20 chu kỳ, vẫn nhiều hơn 8 chu kỳ của lớp tích chập. Vậy 50 + 6 · 20 = 170 cho hai dòng, và 6 · 170 = 1020 chu kỳ cho cả ảnh. Thực tế thì nhiều hơn một chút.
2. Bây giờ lớp tích chập là khối chậm: 628 chu kỳ.
3. Sau vài chu kỳ thì mọi thứ dừng lại, vì không khối nào nhận được giá trị mới. Rồi tất cả chạy tiếp. Kết quả vẫn đúng, vì các khối chỉ đếm khi `valid` và `ready` đều bằng 1.
4. Hai dòng đầu không tạo ra cửa sổ nào, nhưng con chip vẫn phải đọc chúng: 28 chu kỳ, và thêm 2 ở đầu dòng thứ ba. Với các ảnh sau, việc này diễn ra trong lúc lớp dense còn bận với ảnh cũ. Phần còn lại là đường đi qua các pipeline.

</details>

### Bài tập 2: đồng hồ đo cho một kết nối

**Yêu cầu.** Một khối nhỏ theo dõi một kết nối có handshake và đếm những gì xảy ra ở đó. Nó chỉ nghe chứ không can thiệp. Các chip lớn có hàng chục khối như vậy, và nhiều khi đó là cách duy nhất để biết vì sao một hệ thống chạy chậm.

| chu kỳ | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `valid` | 1 | 1 | 1 | 0 | 1 | 1 | 1 |
| `ready` | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| | bị chặn | bị chặn | chuyển | rảnh | chuyển | bị chặn | chuyển |

Sau chu kỳ 7: `moved` = 3, `stalled` = 3, `idle` = 1, `longest` = 2.

**Quy định.**

- `moved`: số chu kỳ có `valid` = 1 và `ready` = 1. `stalled`: `valid` = 1 và `ready` = 0. `idle`: `valid` = 0.
- `longest` là độ dài của lần bị chặn lâu nhất từ trước đến giờ, tính bằng số chu kỳ liên tục không ngắt quãng. Nó phải đúng sau mỗi chu kỳ, kể cả khi lần bị chặn đó còn đang tiếp diễn.
- Nếu `clear` bằng 1 thì sau cạnh clock tiếp theo mọi thứ bằng 0. Chu kỳ này không được tính.
- Bạn không cần lo việc các bộ đếm bị tràn.
- Tối đa 4500 micromet vuông và 10 ns.

**Trước khi viết**, bạn nghĩ về `longest`. Bạn cần biết độ dài của lần bị chặn đang diễn ra. Có làm được mà không cần phép so sánh "lớn hơn" không?

**File:** `labs/26_digit_reader/ex/meter.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/26_digit_reader/ex/meter.sv
scripts/synth.sh labs/26_digit_reader/ex/meter.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Một bộ đếm `row` đếm số chu kỳ bị chặn liên tục. `longest` mỗi lần chỉ tăng được một, và chỉ tăng khi `row` vừa đuổi kịp nó.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/26_digit_reader/ex/meter.sv
module meter (
  input  logic        clk, rst_n,
  input  logic        clear,
  input  logic        valid, ready,
  output logic [15:0] moved, stalled, idle, longest
);
  logic [15:0] row;                      // length of the stall that is running now

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)     {moved, stalled, idle, longest, row} <= 0;
    else if (clear) {moved, stalled, idle, longest, row} <= 0;
    else if (!valid) begin
      idle <= idle + 1;
      row  <= 0;
    end else if (ready) begin
      moved <= moved + 1;
      row   <= 0;
    end else begin
      stalled <= stalled + 1;
      row     <= row + 1;
      if (row == longest) longest <= longest + 1;    // this stall is longer than all before
    end
endmodule
```

Chúng tôi được 3975 micromet vuông.

</details>

### Bài tập 3: bốn lỗi

**Yêu cầu.** File `labs/26_digit_reader/ex/broken.sv` chứa toàn bộ mạch đọc chữ số, với bốn lỗi. Đó là những lỗi mà ai cũng từng mắc. `window3`, hai ROM và `argmax` đều đúng, lỗi nằm ở các module khác.

**Quy định.**

- Tìm một lỗi, sửa nó, rồi chạy lại. Sau mỗi lần sửa, các thông báo sẽ thay đổi.
- Với mỗi lỗi, trước khi động vào code, bạn ghi ra ba điều: lớp nào sai đầu tiên, các giá trị sai có điểm gì chung, và sau khi sửa bạn chờ đợi thấy gì.
- Đừng so file này với các module đúng. Làm vậy là gian lận, và ở dự án sau sẽ chẳng ai đưa cho bạn một bản đúng cả.

**File:** `labs/26_digit_reader/ex/broken.sv`

**Chạy** testbench với ba ảnh. Nhiều ảnh hơn cũng không cho bạn biết thêm gì:

```bash
scripts/sim.sh labs/26_digit_reader/ex/broken.sv +n=3
```

Nó bắt đầu như sau:

```
conv : picture 0, value 0 is 0, the model says 7
conv : picture 0, value 3 is 7, the model says 0
conv : picture 0, value 4 is 0, the model says 7
conv : picture 0, value 7 is 7, the model says 0
```

**Hoàn thành khi** chính lệnh này kết thúc bằng `RESULT: PASS`, rồi cả khi bỏ `+n=3` cũng vậy.

<details>
<summary>Gợi ý 1: lớp tích chập</summary>

Số 7 có xuất hiện, nhưng sai chỗ: nó thuộc về kernel 0 mà lại hiện ra ở kernel 3. Những điểm ảnh đầu tiên đều bằng 0, nên ở đây chỉ có bias mới tạo ra khác biệt. Bạn đếm số tầng mà bias đi qua, rồi đếm số tầng của các tích.

</details>

<details>
<summary>Gợi ý 2: bước pooling</summary>

Vài giá trị bị mất và những giá trị khác dồn lên. Nghe có mùi handshake. Khối này được phép lưu ở những chu kỳ nào?

</details>

<details>
<summary>Gợi ý 3: lớp dense, ảnh đầu tiên</summary>

Mọi điểm số đều sai ngay từ ảnh đầu. Những giá trị nào của `x` là nguy hiểm? Bạn nhớ lại bài 4 và các số từ 128 đến 255.

</details>

<details>
<summary>Gợi ý 4: lớp dense, ảnh thứ hai</summary>

Ảnh đầu giờ đã đúng, ảnh thứ hai thì chưa. Vậy có thứ gì đó chưa trở về giá trị ban đầu. Và `n` có 8 bit.

</details>

<details>
<summary>Lời giải</summary>

1. Trong `conv_b`, `bias2 <= bias;` bỏ qua một tầng. Bias đến sớm một chu kỳ và bị cộng vào các tích của kernel trước. Bạn thêm một thanh ghi `bias1`: `bias1 <= bias;` và `bias2 <= bias1;`.
2. Trong `pool_b`, khối chứa phần lưu trữ bắt đầu bằng `if (in_valid)`. Đáng ra phải là `if (take)`. Như hiện tại, nó ghi vào `left`, `best` và `out` ngay cả lúc đang chờ. `out` thay đổi trước khi lớp dense kịp đọc.
3. Trong `dense_b`, `$signed(xr)` biến 200 thành -56. Phải là `$signed({1'b0, xr})`.
4. Trong `dense_b`, `n <= n + 1` sau 143 vẫn đếm tiếp đến 255, nên ảnh thứ hai dùng nhầm trọng số và không bao giờ xong đúng lúc. Phải là `n <= (n == 143) ? 0 : n + 1;`.

Lỗi thứ tư là lỗi nguy hiểm. Nếu chỉ kiểm tra với một ảnh thì nó đã lọt qua.

</details>

Tiếp theo: [Bài 27, làm cho tốt hơn](04_better.md)
