<!-- en: 998f108 -->
# Bài 22: nhân ma trận

Học xong bài này, bạn biến được các vòng lặp lồng nhau thành bộ đếm địa chỉ, và hiểu vì sao trong accelerator, chuyển dữ liệu mới là phần lớn công việc, còn tính toán chỉ là phần nhỏ.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/22_matrix/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Gần như mọi việc trong một mạng nơ-ron là nhân ma trận. Ai làm việc đó nhanh và tốn ít năng lượng thì bán được chip. Vì vậy bài này là trái tim của accelerator mà bạn sẽ dựng ở phần F.

## Ba vòng lặp

Mỗi số trong kết quả C được tạo từ một hàng của A và một cột của B:

![Một hàng nhân một cột](../../05_algorithm_to_rtl/images/matmul_idea.svg)

*Hình 1. C[1][2] = A[1][0]·B[0][2] + A[1][1]·B[1][2] + A[1][2]·B[2][2] + A[1][3]·B[3][2]. Các ô có cùng số được nhân với nhau.*

Với ma trận 4 hàng 4 cột, mô hình là:

```python
for i in range(4):
    for j in range(4):
        C[i][j] = 0
        for k in range(4):
            C[i][j] += A[i][k] * B[k][j]
```

Ta đếm như ở bước 3 của phương pháp: 4 · 4 · 4 = 64 phép nhân, sau mỗi phép nhân là một phép cộng. Khối làm cả hai việc này gọi là MAC (multiply and accumulate, nhân rồi cộng dồn). Với ma trận 1000 × 1000 thì cần một tỷ lần như vậy.

Cần bao nhiêu bit? Các số có 8 bit, trong đó một bit là dấu. Một tích nhiều nhất là 2<sup>14</sup>, bốn tích nhiều nhất là 2<sup>16</sup>, nên 18 bit kể cả dấu là đủ.

## Một MAC

Hai ma trận nằm trong hai bộ nhớ ở bên ngoài thiết kế. Ta đưa địa chỉ, và một cạnh clock sau thì có con số, giống RAM ở bài 14.

Ba vòng lặp lồng nhau nghe như cần một bộ điều khiển phức tạp. Nhưng bạn nhìn thứ tự mà xem: k đếm nhanh nhất, rồi đến j, rồi đến i. Đó chỉ là một bộ đếm 6 bit cắt thành ba phần:

```systemverilog
{i, j, k} <= {i, j, k} + 1;
```

Các địa chỉ là những phần của bộ đếm này: `{i, k}` cho A và `{k, j}` cho B. Khi kích thước là lũy thừa của hai, vòng lặp gần như không tốn gì trong phần cứng.

Bạn mở `matmul_1.sv`. Chỗ duy nhất phải cẩn thận là các bit `valid`, `first` và `last`. Chúng cho biết dữ liệu đang ra khỏi bộ nhớ thuộc loại nào, nên phải muộn hơn địa chỉ một chu kỳ. Bạn đã biết điều này từ `sum_ram.sv`.

## Bốn MAC

Mạch trên mất 64 chu kỳ, cộng thêm hai cho bộ nhớ và thanh ghi đầu ra. Bạn thấy vậy là quá chậm? Hãy lấy bốn bộ nhân và tính trọn một số của C trong mỗi chu kỳ. Tức là trải vòng lặp trong cùng ra, như ở bài trước.

![Bốn bộ nhân cần số dây gấp bốn](../../05_algorithm_to_rtl/images/matmul_width.svg)

*Hình 2. Bốn bộ nhân đòi tám con số mới ở mỗi chu kỳ.*

Phần logic thì đơn giản, bạn xem `matmul_4.sv`. Vấn đề nằm ở chỗ khác. Giờ đây mỗi chu kỳ, bộ nhớ phải đưa ra trọn một hàng của A và trọn một cột của B: mỗi bên 32 bit, trong khi trước đó là 8. Cũng từng ấy bit, nhưng phải cắt thành các từ theo kiểu khác.

Bây giờ bạn nghĩ đến 64 bộ nhân. Mỗi chu kỳ chúng đòi 128 con số, tức 1024 bit. Cái khó của accelerator không nằm ở các bộ nhân. Cái khó là cho chúng ăn.

## Mười sáu MAC với cùng bộ nhớ đó

Bạn nhìn lại Hình 1. Hàng A[1] đâu chỉ dùng cho C[1][2]. Cả bốn số trong hàng này của C đều cần nó. Vậy mà `matmul_4` đọc mỗi số của A bốn lần từ bộ nhớ.

Nếu một bộ nhân dùng xong con số rồi chuyền cho người bên cạnh thì sao? Đó là ý tưởng của systolic array (mảng tâm thu). Cái tên lấy từ trái tim, bơm máu đi khắp cơ thể theo từng nhịp.

![Dữ liệu chảy qua mảng](../../05_algorithm_to_rtl/images/systolic.svg)

*Hình 3. Mười sáu ô, mỗi ô ứng với một số của C. Các số của A đi sang phải, các số của B đi xuống dưới, mỗi chu kỳ một ô.*

Ô nào cũng làm cùng một việc đơn giản: nhân hai số vừa đến, cộng vào tổng của mình, rồi chuyền cả hai số đi tiếp.

![Một ô](../../05_algorithm_to_rtl/images/pe.svg)

*Hình 4. Một ô, `pe.sv`. PE là viết tắt của processing element (phần tử xử lý).*

Các hàng bắt đầu lệch nhau một chu kỳ, các cột cũng vậy. Vì thế các số ở Hình 3 xếp thành bậc thang. Nếu không lệch như vậy, những số không thuộc về nhau sẽ gặp nhau. Bạn kiểm tra thử với ô C[1][1]: số a10 bắt đầu muộn hơn a00 một chu kỳ và cần thêm một chu kỳ để đến cột thứ hai, nên nó đến ở chu kỳ 2. b01 cũng chờ một chu kỳ rồi cần một bước đi xuống. Cả hai cùng có mặt ở chu kỳ 2 và được nhân với nhau. Chu kỳ sau, a11 và b11 gặp nhau ở đó.

Bạn mở `matmul_sys.sv`. Bậc thang được tạo bằng `wait_n`, một khối làm trễ 0, 1, 2 hoặc 3 chu kỳ. Hai vòng `generate` đặt 16 ô và nối các ô cạnh nhau. Bộ điều khiển chỉ việc đếm đến 10.

## So sánh

Bạn chạy testbench. Nó nhân 200 cặp ma trận bằng cả ba thiết kế:

```bash
scripts/sim.sh labs/22_matrix/tb_matmul.sv
```

```
matmul_1:   1 multiplier,   last result after 66 cycles
matmul_4:   4 multipliers,  last result after 18 cycles
matmul_sys: 16 multipliers, last result after 12 cycles
RESULT: PASS
```

Mười sáu bộ nhân mà chỉ nhanh gấp 5.5 lần một bộ? Mảng này đọc các ma trận trong 4 chu kỳ. Sau đó phải thêm 7 chu kỳ nữa thì những con số cuối mới đi hết đến góc dưới bên phải. Với mảng nhỏ, phần lớn thời gian là chờ như vậy. Với ma trận lớn hơn hoặc nhiều ma trận liên tiếp, những con số tiếp theo có thể nối ngay sau, và ta chỉ phải chờ một lần.

Bạn đoán diện tích rồi tổng hợp cả ba:

```bash
scripts/synth.sh labs/22_matrix/matmul_1.sv labs/22_matrix/matmul_4.sv labs/22_matrix/matmul_sys.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
matmul_1           -              10       3187       9.98     362     29
matmul_4           -              10       7610      10.00     701     25
matmul_sys         -              10      47641       9.99    4971    583
```

Ta gom tất cả vào một bảng:

| | `matmul_1` | `matmul_4` | `matmul_sys` |
|---|---|---|---|
| số bộ nhân | 1 | 4 | 16 |
| số chu kỳ | 66 | 18 | 12 |
| diện tích | 3187 | 7610 | 47641 |
| diện tích × chu kỳ | 210000 | 137000 | 572000 |
| số lần đọc cho một phép nhân ma trận | 128 | 128 | 32 |
| độ rộng bộ nhớ, A và B cộng lại | 16 bit | 64 bit | 64 bit |

Nếu chỉ nhìn ba thiết kế của ta thì systolic array thua. Với ma trận 4 × 4, nó lớn gấp sáu lần `matmul_4` mà nhanh chưa được gấp đôi. Mỗi ô có tổng riêng 18 bit và các thanh ghi riêng để chuyền số đi, còn phần lớn thời gian thì hầu hết các ô ngồi chờ.

Vậy sao vẫn có người dựng nó? TPU đầu tiên của Google là một systolic array 256 × 256 ô. Bạn nhìn hai dòng cuối của bảng. Với cùng độ rộng bộ nhớ, mảng này có số bộ nhân gấp bốn, và nó chỉ đọc mỗi con số một lần. Khi một hàng có 256 ô, mỗi con số được dùng 256 lần. Và dù mảng lớn đến đâu, dây nối cũng chỉ đi đến ô bên cạnh, trong khi `matmul_4` phải cộng ngày càng nhiều tích trong một chu kỳ.

Trong một accelerator lớn, dòng về số lần đọc mới là dòng quyết định. Đọc một số từ bộ nhớ lớn tốn nhiều năng lượng hơn nhân số đó, còn đọc từ bộ nhớ nằm ngoài chip thì tốn gấp hàng trăm lần. Kiến trúc nào đọc một lần rồi dùng mỗi số nhiều lần sẽ thắng, dù trông có phức tạp hơn.

## Thứ tự các vòng lặp

Còn một thứ nữa bạn được chọn mà chẳng tốn gì. Ba vòng lặp cho cùng một kết quả dù xếp theo thứ tự nào:

| vòng trong cùng | chuyện gì xảy ra | hợp khi |
|---|---|---|
| k | tính xong một số của C rồi mới sang số tiếp theo | bạn muốn ít thanh ghi: chỉ có một tổng dở dang |
| j | một số của A được dùng cho cả một hàng của C | đọc A thì đắt |
| i | một số của B được dùng cho cả một cột của C | đọc B thì đắt, hoặc B đến từng số một |

Cách nào cũng có cái giá của nó. Nếu k không nằm trong cùng thì có nhiều tổng dở dang cùng lúc, và mỗi tổng cần một thanh ghi. Bạn sẽ cần đến điều này ở bài tập 2.

## Bài tập

### Bài tập 1: cho các bộ nhân ăn (trên giấy)

Một lớp của mạng nơ-ron nhân ma trận trọng số 64 × 64 với ma trận dữ liệu 64 × 64. Mọi số đều có 8 bit. Clock là 100 MHz.

1. Cần bao nhiêu MAC?
2. Bạn có 16 bộ nhân, chu kỳ nào cũng làm việc. Mất bao nhiêu chu kỳ, và bao nhiêu micro giây?
3. 16 bộ nhân này làm việc như `matmul_4`: mỗi chu kỳ mỗi bộ nhận hai số mới. Hai bộ nhớ cộng lại phải đưa ra bao nhiêu bit mỗi chu kỳ?
4. Một systolic array 4 × 4 ô cũng có 16 bộ nhân. Mỗi chu kỳ nó cần bao nhiêu bit?
5. Mỗi số trong kết quả cần bao nhiêu bit nếu bạn không muốn bị tràn?

<details>
<summary>Lời giải</summary>

1. 64³ = 262144.
2. 262144 / 16 = 16384 chu kỳ, tức 164 µs.
3. 16 · 2 · 8 = 256 bit.
4. Bốn số của A và bốn số của B: 64 bit, bằng một phần tư.
5. Một tích nhiều nhất là 2<sup>14</sup>. 64 = 2<sup>6</sup> tích thì nhiều nhất là 2<sup>20</sup>. Kể cả dấu là 22 bit. (21 bit chỉ lên đến 2<sup>20</sup> - 1, thiếu đúng một.) Thực tế người ta dùng 24 hoặc 32.

</details>

### Bài tập 2: một lớp của mạng nơ-ron

**Yêu cầu.** y = W · x, trong đó W là ma trận 4 hàng 8 cột, x là vector gồm 8 số:

y0 = W[0][0]·x[0] + W[0][1]·x[1] + ... + W[0][7]·x[7], và tương tự cho y1, y2, y3 với các hàng còn lại.

Các số của x đến lần lượt từng số một, ví dụ từ một cảm biến. Số tiếp theo chỉ đến khi bạn đã nhận số trước. Bạn có một bộ nhân.

**Quy định.**

- `x` giữ nguyên cho đến khi `in_ready` bằng 1. **Bạn không có chỗ để lưu cả tám số của x.**
- W nằm trong bộ nhớ bên ngoài. Bạn đưa địa chỉ `{column, row}` (cột trước, hàng sau), và một cạnh clock sau thì `w_data` có con số đó.
- Sau mỗi nhóm tám số, `out_valid` bằng 1 trong một chu kỳ. Ở chu kỳ đó, cả y0 đến y3 đều phải đúng.
- Khi luôn có số mới, mỗi x mất tối đa 4 chu kỳ.
- Tối đa 6500 micromet vuông và 10 ns.

**Trước khi viết**, bạn chọn thứ tự các vòng lặp. Khi có x[0], bạn tính được bốn tích nào? Phải nhớ những gì cho đến khi x[1] đến? Sau đó lập lịch cho sáu chu kỳ đầu với các dòng: địa chỉ, `w_data`, bộ nhân.

**File:** `labs/22_matrix/ex/matvec.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/22_matrix/ex/matvec.sv
scripts/synth.sh labs/22_matrix/ex/matvec.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Vòng ngoài chạy theo cột, vòng trong chạy theo hàng: x[0] được nhân với W[0][0], W[1][0], W[2][0] và W[3][0], mỗi tích vào một tổng khác nhau. Địa chỉ là một bộ đếm 5 bit.

</details>

<details>
<summary>Gợi ý 2</summary>

`w_data` đến sau địa chỉ của nó một chu kỳ. Vậy mọi thứ đi kèm cũng phải chờ một chu kỳ: giá trị của `x`, số thứ tự hàng, và bit cho biết "đây là cột đầu tiên, bắt đầu tổng mới". Nếu mọi kết quả đều sai, bạn xem chỗ này trước.

</details>

<details>
<summary>Gợi ý 3: diện tích quá lớn</summary>

Bạn đếm xem mình có mấy bộ cộng. Bốn dòng kiểu `y0 <= y0 + p` tạo ra bốn bộ cộng, trong khi mỗi chu kỳ chỉ một bộ làm việc. Dùng mảng thì chỉ cần một: `y[row_d] <= ... + p`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/22_matrix/ex/matvec.sv
module matvec (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  output logic        [4:0]  w_addr,              // {column, row}: column 0 to 7, row 0 to 3
  input  logic signed [7:0]  w_data,
  output logic               out_valid,
  output logic signed [18:0] y0, y1, y2, y3       // all four together
);
  logic signed [18:0] y [0:3];
  logic signed [15:0] p;
  logic signed [7:0]  xr;
  logic        [2:0]  col;
  logic        [1:0]  row, row_d;
  logic               valid, first, last;

  // cycle 1: the address goes to the memory
  assign w_addr   = {col, row};
  assign in_ready = (row == 3);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {col, row} <= 0;
      valid      <= 0;
      last       <= 0;
      out_valid  <= 0;
    end else begin
      if (in_valid) {col, row} <= {col, row} + 1;
      valid     <= in_valid;
      last      <= in_valid && ({col, row} == 31);
      out_valid <= last;
    end

  // cycle 2: the weight is here, x and the row have waited for it
  always_ff @(posedge clk) begin
    xr    <= x;
    row_d <= row;
    first <= (col == 0);
    if (valid) y[row_d] <= first ? p : y[row_d] + p;
  end
  assign p  = xr * w_data;
  assign y0 = y[0];
  assign y1 = y[1];
  assign y2 = y[2];
  assign y3 = y[3];
endmodule
```

Chúng tôi được 5557 micromet vuông. Bốn tổng dở dang rộng 19 bit là cái giá để không phải lưu x. Nếu thêm bias và một hàm kiểu "số âm thành 0", đây là một lớp mạng nơ-ron hoàn chỉnh. Bạn sẽ gặp lại nó ở phần F.

</details>

### Bài tập 3: vào theo hàng, ra theo cột

**Yêu cầu.** `matmul_4` cần một hàng của A và một cột của B. Nhưng bộ nhớ thường lưu cả hai ma trận theo từng hàng. Vì vậy ta cần một khối nhận các hàng của ma trận 4 × 4 và đưa ra các cột của nó. Khối này phải làm liên tục không nghỉ: trong lúc một ma trận đi ra thì ma trận tiếp theo đi vào.

| bước | `row` (số đầu tiên ở bên trái) | `col` |
|---|---|---|
| 0 đến 3 | 11 12 13 14, rồi 21 22 23 24, 31 32 33 34, 41 42 43 44 | chưa có gì, `out_valid` = 0 |
| 4 | hàng đầu của ma trận tiếp theo | 11 21 31 41 |
| 5 | hàng thứ hai của ma trận tiếp theo | 12 22 32 42 |
| 6, 7 | và cứ thế tiếp tục | 13 23 33 43, rồi 14 24 34 44 |

**Quy định.**

- Mỗi chu kỳ có `in_valid` = 1 là một bước. Ở các chu kỳ khác, không có gì thay đổi và `out_valid` bằng 0.
- `col` và `out_valid` thuộc về chính chu kỳ của bước đó.
- Số đầu tiên nằm ở các bit [7:0] của `row` và `col`.
- Tối đa 5500 micromet vuông và 10 ns. Không đủ chỗ cho hai ma trận, chỉ đủ cho 16 số.

**Trước khi viết**, bạn lấy 16 đồng xu hoặc vẽ một ô vuông 4 × 4. Ma trận đầu tiên đi vào từ phía dưới, mọi thứ dời lên trên. Bây giờ cột 0 nằm ở đâu? Ma trận phải dời theo hướng nào để các cột lần lượt đi ra? Và phía nào trống ra cho ma trận tiếp theo?

**File:** `labs/22_matrix/ex/transpose.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/22_matrix/ex/transpose.sv
scripts/synth.sh labs/22_matrix/ex/transpose.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Ma trận 1 dời lên để vào ô vuông, rồi đi ra bên trái, từng cột một. Trong lúc nó đi ra, ma trận 2 đi vào từ bên phải. Ma trận 2 bây giờ nằm nghiêng nên phải đi ra ở phía trên. Sau đó ma trận 3 lại đi vào từ phía dưới như ma trận đầu.

</details>

<details>
<summary>Gợi ý 2</summary>

Một bit cho biết tất cả đang dời theo hướng nào. Bit này đổi sau mỗi bốn bước. Mỗi thanh ghi trong 16 thanh ghi có hai nguồn có thể lấy: ô bên dưới hoặc ô bên phải. Ở rìa thì nguồn là `row`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/22_matrix/ex/transpose.sv
module transpose (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [31:0] row,               // column 0 is in [7:0]
  output logic        out_valid,         // 1 in each step, but not during the very first matrix
  output logic [31:0] col                // row 0 is in [7:0]. It belongs to the same cycle as the step
);
  logic [7:0] m [0:3][0:3];
  logic [1:0] n;
  logic       sideways, filled;          // sideways: this matrix moves to the left

  assign out_valid = in_valid && filled;
  always_comb
    for (int i = 0; i < 4; i++) col[8*i +: 8] = sideways ? m[i][0] : m[0][i];

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n        <= 0;
      sideways <= 0;
      filled   <= 0;
    end else if (in_valid) begin
      n <= n + 1;
      if (n == 3) begin
        sideways <= !sideways;
        filled   <= 1;
      end
    end

  always_ff @(posedge clk)
    if (in_valid)
      for (int r = 0; r < 4; r++)
        for (int c = 0; c < 4; c++)
          if (sideways) m[r][c] <= (c == 3) ? row[8*r +: 8] : m[r][c+1];
          else          m[r][c] <= (r == 3) ? row[8*c +: 8] : m[r+1][c];
endmodule
```

Chúng tôi được 4975 micromet vuông. Cách làm đơn giản với hai bộ nhớ, một bên đang ghi trong lúc bên kia được đọc, cần 256 flip-flop, và riêng chỗ đó đã lớn hơn cả thiết kế này.

</details>

Tiếp theo: [Bài 23, tích chập ảnh](04_convolution.md)
