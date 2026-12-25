<!-- en: 998f108 -->
# Bài 18: pipeline

Học xong bài này, bạn biết làm thiết kế nhanh hơn bằng cách cắt nó thành nhiều tầng, biết cái giá phải trả, và biết khi nào cách này không dùng được.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/18_pipelining/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Một tiệm giặt có máy giặt, máy sấy và bàn gấp đồ. Mỗi bước mất nửa tiếng, nên một mẻ đồ mất một tiếng rưỡi. Chẳng ai chờ mẻ đầu gấp xong rồi mới giặt mẻ thứ hai. Máy giặt vừa trống là mẻ kế tiếp vào ngay, và rốt cuộc cứ nửa tiếng lại xong một mẻ. Pipeline làm điều tương tự với mạch logic.

## Cắt mạch ra

Đường chậm nhất giữa hai thanh ghi quyết định clock (bài 6). Nếu đường đó quá dài, bạn đặt thanh ghi vào giữa.

![Một đường dài hoặc ba đường ngắn](../../04_trade_offs/images/cut.svg)

*Hình 1. Cùng một phần logic, cắt thành ba tầng. Clock có thể nhanh gần gấp ba.*

![Bốn phần tử đi qua ba tầng](../../04_trade_offs/images/pipe_time.svg)

*Hình 2. Bạn đọc theo cột: ở chu kỳ 2, có ba phần tử cùng nằm trong pipeline, mỗi phần tử ở một tầng.*

Những gì thay đổi và những gì không:

- **Throughput** tăng, vì clock nhanh hơn mà mỗi chu kỳ vẫn có một kết quả.
- **Latency** tính bằng chu kỳ thì tăng. Tính bằng nano giây thì gần như không đổi, hoặc kém đi một chút.
- **Diện tích** tăng vì có thêm thanh ghi.

Chỉ "gần" gấp ba, vì bản thân thanh ghi cũng cần thời gian. Từ bài 6, bạn biết flip-flop mất khoảng 0.6 ns để đưa giá trị ra, và cần đầu vào sớm hơn cạnh clock 0.2 đến 0.3 ns. Vậy mỗi tầng phải trả gần 1 ns trước khi làm được việc gì. Với tầng dài 9 ns thì không đáng kể. Với tầng dài 2 ns thì đó là một nửa thời gian.

## Ba phiên bản của a·b + c·d

Công thức này có mặt khắp nơi trong đồ họa và mạng nơ-ron. Thư mục bài học có ba phiên bản của nó, đều dùng số 8 bit và cho một kết quả mỗi chu kỳ.

`dot_1.sv` tính tất cả giữa hai thanh ghi:

```systemverilog
y <= a0 * b0 + c0 * d0;
```

`dot_2.sv` lưu hai tích trước:

```systemverilog
p1 <= a0 * b0;
q1 <= c0 * d0;
y  <= p1 + q1;
```

![Hai tầng](../../04_trade_offs/images/dot_stages.svg)

*Hình 3. `dot_2`. Các bit ở phía dưới đi qua số thanh ghi đúng bằng dữ liệu.*

`dot_3.sv` còn cắt đôi cả bộ nhân. Nó nhân riêng với bốn bit cao và bốn bit thấp của `b0`, rồi cộng hai phần lại ở tầng tiếp theo.

Có hai thói quen giúp bạn tránh rắc rối ở đây:

1. Gắn số tầng vào tên tín hiệu: `a0`, `p1`, `y2`. Trong một dòng, mọi tín hiệu ở vế phải phải có cùng số. Nếu thấy `p1 + c0` thì bạn đang trộn hai phần tử khác nhau.
2. Mọi thứ thuộc về một phần tử phải đi cùng nó, kể cả bit valid. Bit này đi qua một chuỗi flip-flop: `{out_valid, v1, v0} <= {v1, v0, in_valid}`.

Bạn chạy testbench so sánh cả ba:

```bash
scripts/sim.sh labs/18_pipelining/tb_dot.sv
```

```
dot_1: first result after 2 cycles, 1155 results
dot_2: first result after 3 cycles, 1155 results
dot_3: first result after 4 cycles, 1155 results
RESULT: PASS
```

(Số kết quả trên máy bạn có thể hơi khác.) Kết quả giống nhau, chỉ là mỗi tầng thêm vào làm chậm lúc đầu một chu kỳ.

## Tốn gì và được gì

Bạn đoán trước nhé: với clock chậm 10 ns, phiên bản nào nhỏ nhất? Còn với 4 ns? Sau đó tổng hợp cả ba với ba giới hạn thời gian (mất vài phút):

```bash
scripts/synth.sh labs/18_pipelining/dot_1.sv labs/18_pipelining/dot_2.sv labs/18_pipelining/dot_3.sv 10 6 4
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
dot_1              -              10       4139       9.94     390     51
dot_1              -               6       5301       6.00     440     51
dot_1              -               4       8760       4.49    1714     51
dot_2              -              10       5044       9.94     496     84
dot_2              -               6       5729       5.99     584     84
dot_2              -               4       7716       4.00    1179     84
dot_3              -              10       6309       8.43     588    133
dot_3              -               6       6548       5.84     735    133
dot_3              -               4       7697       4.00     834    133
```

Ở 10 ns, các thanh ghi thêm vào chỉ tốn chỗ: `dot_3` lớn hơn `dot_1` một nửa, mà không ai cần đến tốc độ của nó.

Ở 4 ns thì ngược lại. Genus thử đủ cách để `dot_1` nhanh hơn. Diện tích tăng hơn gấp đôi mà vẫn chỉ đạt 4.49 ns. Hai phiên bản có pipeline đạt được 4 ns và còn nhỏ hơn. Khi một đường quá dài, thêm một thanh ghi rẻ hơn là phóng to các cổng.

Nếu đòi hẳn 3 ns thì sao? Chúng tôi đã thử với hai phiên bản có pipeline. `dot_2` dừng ở 3.69 ns với 9339 micromet vuông, `dot_3` dừng ở 3.12 ns với 9597. Lúc này tầng thứ ba đã có ích, nhưng không cái nào đạt được 3 ns. Bước tiếp theo sẽ là tầng thứ tư, hoặc một cách cắt khéo hơn.

Vì vậy, đừng thêm tầng chỉ vì nhanh thì thích. Hãy thêm khi báo cáo timing cho thấy có một đường quá dài so với clock bạn cần.

## Cắt ở đâu

Cắt tốt là làm cho mọi tầng dài bằng nhau, vì clock phải chờ tầng chậm nhất. Trong `dot_2`, tầng đầu là phép nhân, tầng sau là phép cộng. Tầng nào giới hạn clock? Bạn mở `dot_2` đã tổng hợp với 6 ns trong PrimeTime:

```bash
scripts/timing.sh labs/18_pipelining/dot_2.sv 6
```

Gõ hai lệnh này ở dấu nhắc. Lệnh đầu cho xem đường chậm nhất đi đến các thanh ghi chứa tích, lệnh sau cho xem đường chậm nhất đi đến `y`:

```
report_timing -to p1_reg*/D
report_timing -to y_reg*/D
```

Bạn xem `data arrival time` trong cả hai báo cáo. Chúng tôi được 5.70 ns cho phép nhân và 5.38 ns cho phép cộng. Bạn có ngờ là chênh nhau ít như vậy không?

Phép cộng đâu cần đến 5 ns. Nhưng Genus có sẵn 5 ns, nên nó dùng một bộ cộng nhỏ và chậm để tiết kiệm diện tích. Công cụ tổng hợp nào cũng làm thế, vì vậy báo cáo ở clock thoải mái không cho biết tầng nào mới thật sự khó. Bạn chỉ thấy điều đó khi clock quá nhanh. Trong lần chạy 3 ns của chúng tôi, đường tệ nhất của `dot_2` đi từ `a0` đến `p1`, tức phép nhân. Đó là lý do `dot_3` cắt bộ nhân và để yên phép cộng.

Bạn thoát PrimeTime bằng `exit`.

## Vòng lặp thì không cắt được

Một phép cộng dồn trông rất vô hại:

```systemverilog
sum <= sum + x;
```

![Vòng lặp có một thanh ghi và có hai thanh ghi](../../04_trade_offs/images/loop_limit.svg)

*Hình 4. Trái: tổng mới phải có trước cạnh clock kế tiếp, vì phép cộng sau cần đến nó. Phải: thêm thanh ghi thứ hai vào vòng thì tổng quay về quá muộn, và bạn có hai tổng riêng biệt.*

Nếu đặt thêm một thanh ghi vào vòng này, mạch sẽ tính ra thứ khác. Đây chính là giới hạn của pipeline: **kết quả nào cần đến ngay ở chu kỳ sau thì không thể mất hai chu kỳ.** Còn những gì nằm ngoài vòng như vậy, bạn cắt bao nhiêu lần cũng được.

Có vài cách vượt qua, nhưng cách nào cũng phải đổi thuật toán. Bên phải Hình 4 là một ví dụ: mạch tính một tổng cho các số ở vị trí chẵn và một tổng cho các số ở vị trí lẻ, đến cuối thì cộng hai tổng lại. Với phép cộng thì làm vậy được, vì thứ tự cộng không quan trọng.

## Dừng lại!

Cho đến giờ, bên nhận lúc nào cũng lấy kết quả ngay. Nếu nó có thể nói "khoan đã" như ở bài 12 thì mọi tầng đều phải dừng. Nếu không, phần tử ở cuối sẽ bị những phần tử phía sau ghi đè. Cách đơn giản nhất là dùng một tín hiệu chung cho cả pipeline, và bạn sẽ làm việc đó ở bài tập 3.

## Bài tập

### Bài tập 1: tìm chỗ cắt tốt nhất (trên giấy)

Một phép tính có năm bước nối tiếp, lần lượt mất 2 ns, 3 ns, 1 ns, 4 ns và 2 ns. Mỗi tầng tốn thêm 1 ns cho thanh ghi (gồm độ trễ của nó và thời gian setup).

1. Khi không cắt, chu kỳ clock ngắn nhất là bao nhiêu? Latency tính bằng ns, từ thanh ghi đầu vào đến thanh ghi đầu ra, là bao nhiêu?
2. Bạn được cắt một lần. Cắt ở đâu? Chu kỳ mới và latency mới là bao nhiêu?
3. Bạn được cắt hai lần. Cắt ở đâu?
4. Nếu chỉ được cắt giữa các bước, thêm tầng thứ sáu có làm nhanh hơn không?

<details>
<summary>Lời giải</summary>

1. 12 ns logic cộng 1 ns cho thanh ghi: 13 ns. Latency là một chu kỳ, cũng 13 ns.
2. Sau bước thứ ba: 6 ns và 6 ns. Chu kỳ là 7 ns, latency là 2 chu kỳ tức 14 ns. Throughput cao hơn 1.86 lần.
3. Tầng chậm nhất phải ngắn nhất có thể. Chia thành 2 + 3, 1 + 4 và 2 thì được các tầng 5, 5 và 2 ns, vậy chu kỳ là 6 ns. Không cách nào tốt hơn: bước 4 ns cộng với một bước cạnh nó, hoặc ba bước đầu gộp lại, đều ít nhất là 5.
4. Không. Khi sau mỗi bước đều đã có thanh ghi thì ta có năm tầng, tầng dài nhất là 4 + 1 = 5 ns. Không còn chỗ nào để cắt. Muốn đi tiếp, bạn phải nhìn vào bên trong bước 4 ns.

</details>

### Bài tập 2: trộn hai màu

**Yêu cầu.** Để hiện một cửa sổ trong suốt, màn hình trộn điểm ảnh `a` của cửa sổ với điểm ảnh `b` ở phía sau. `alpha` cho biết bạn thấy `a` rõ đến đâu:

y = (a · alpha + b · (255 - alpha) + 128) / 256

| `a` | `b` | `alpha` | `y` |
|---|---|---|---|
| 200 | 100 | 255 | 199 |
| 200 | 100 | 0 | 100 |
| 200 | 100 | 128 | 150 |

Trong file đã có một phiên bản chạy đúng. Nó làm tất cả trong một chu kỳ nên quá chậm. Bạn hãy cắt thành nhiều tầng.

**Quy định.**

- Cạnh clock nào cũng có thể có điểm ảnh mới đi vào.
- Bạn dùng bao nhiêu tầng cũng được. `out_valid` phải bằng 1 ở đúng chu kỳ mà `y` là kết quả của điểm ảnh đó.
- Tối đa 7500 micromet vuông và 4 ns.

**Trước khi viết**, bạn vẽ các phép tính: một phép trừ, hai phép nhân, hai phép cộng. Đặt thanh ghi ở đâu? Gắn số tầng cho từng tín hiệu. Giá trị `255 - alpha` phải đến bộ nhân cùng lúc với `b`.

**File:** `labs/18_pipelining/ex/blend.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ. Lần này giới hạn là 4 ns nên cuối lệnh có số 4:

```bash
scripts/sim.sh labs/18_pipelining/ex/blend.sv
scripts/synth.sh labs/18_pipelining/ex/blend.sv 4
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn bắt đầu với một thanh ghi cho các đầu vào (tầng 0), một thanh ghi sau các bộ nhân (tầng 1), và một thanh ghi sau các phép cộng. Mô phỏng thử. Nếu điểm ảnh đúng nhưng đến sai lúc, hãy đếm số flip-flop trong chuỗi của bit valid.

</details>

<details>
<summary>Gợi ý 2</summary>

`255 - alpha` không cần bộ trừ. Bạn viết 255 ở hệ nhị phân: 11111111. Trừ một số khỏi nó thì chuyện gì xảy ra? Nếu độ trễ đã đạt mà diện tích vẫn quá lớn thì đó là vì Genus phải dùng cell to và nhanh trong bộ nhân. Bạn cắt đôi bộ nhân như trong `dot_3.sv`, diện tích cũng sẽ giảm.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/18_pipelining/ex/blend.sv
module blend (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] a, b, alpha,
  output logic       out_valid,
  output logic [7:0] y
);
  logic        v0, v1, v2;
  logic [7:0]  a0, b0, al0, be0;                 // stage 0: 255 - alpha is alpha with all bits inverted
  logic [11:0] pl1, ph1, ql1, qh1;               // stage 1: products of 8 x 4 bits
  logic [15:0] p2, q2;                           // stage 2: put the halves together
  logic [16:0] sum;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1, v0} <= 0;
    else        {out_valid, v2, v1, v0} <= {v2, v1, v0, in_valid};

  assign sum = p2 + q2 + 17'd128;                // stage 3

  always_ff @(posedge clk) begin
    a0  <= a;   al0 <= alpha;
    b0  <= b;   be0 <= ~alpha;
    pl1 <= a0 * al0[3:0];   ph1 <= a0 * al0[7:4];
    ql1 <= b0 * be0[3:0];   qh1 <= b0 * be0[7:4];
    p2  <= pl1 + {ph1, 4'd0};
    q2  <= ql1 + {qh1, 4'd0};
    y   <= sum[15:8];
  end
endmodule
```

Chúng tôi được 6873 micromet vuông và 4.00 ns. Phiên bản có sẵn trong file, làm tất cả trong một tầng, chỉ đạt 4.10 ns với 8538 micromet vuông dù Genus đã cố hết sức.

255 - alpha cũng chính là `~alpha`: khi mọi bit đều bằng 1 thì không bao giờ phải mượn, mỗi bit chỉ đơn giản là đảo lại.

</details>

### Bài tập 3: pipeline biết chờ

**Yêu cầu.** File có một pipeline với ba thanh ghi nối tiếp, tính (a + b) · c. Nó chạy đúng khi bên nhận lấy ngay mọi kết quả. Bạn thêm `in_ready` và `out_ready` để không mất dữ liệu nào khi bên nhận tạm nghỉ.

**Quy định.**

- Cả hai phía theo đúng quy tắc của bài 12.
- `out_valid` và `y` không thay đổi trong lúc `out_valid` bằng 1 và `out_ready` bằng 0.
- Khi không ai phải chờ, chu kỳ nào cũng có một kết quả.
- Không cần thêm thanh ghi nào.

**Trước khi viết**, bạn xem lại `stage.sv` ở bài 12. Ở đó, một thanh ghi tự hỏi: tôi có được nhận cái mới không? Bây giờ có ba thanh ghi. Câu trả lời đơn giản nhất mà lúc nào cũng an toàn là gì?

**File:** `labs/18_pipelining/ex/pipe_stall.sv`

**Chạy:**

```bash
scripts/sim.sh labs/18_pipelining/ex/pipe_stall.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Một tín hiệu `go` cho tất cả: hoặc mọi tầng cùng tiến, hoặc không tầng nào tiến. Khi nào thì được tiến? Khi thanh ghi cuối đang trống hoặc đang được lấy ra. Đừng quên các bit valid, chúng cũng phải dừng.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/18_pipelining/ex/pipe_stall.sv
module pipe_stall (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  a, b, c,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [16:0] y
);
  logic        v0, v1;
  logic [7:0]  a0, b0, c0, c1;
  logic [8:0]  s1;
  logic        go;                       // all stages move, or none of them

  assign go       = !out_valid || out_ready;
  assign in_ready = go;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  {out_valid, v1, v0} <= 0;
    else if (go) {out_valid, v1, v0} <= {v1, v0, in_valid};

  always_ff @(posedge clk)
    if (go) begin
      {a0, b0, c0} <= {a, b, c};
      s1 <= a0 + b0;   c1 <= c0;
      y  <= s1 * c1;
    end
endmodule
```

Cách này đơn giản và đúng, nhưng có hai điểm yếu. `go` phải điều khiển mọi flip-flop của pipeline, nên khi pipeline lớn thì nó trở nên chậm. Và nếu ở giữa có một chỗ trống, chỗ đó không được lấp đầy trong lúc đầu ra đang chờ. Với pipeline dài, người ta cho dữ liệu chạy không ngừng vào một FIFO ở cuối, và chỉ nhận phần tử mới khi FIFO còn đủ chỗ cho tất cả những gì đang trên đường.

</details>

Tiếp theo: [Bài 19, một bộ lọc, bốn cách làm](03_filter.md)
