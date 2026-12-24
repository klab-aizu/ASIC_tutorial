<!-- en: c61e530 -->
# Bài 11: datapath và bộ điều khiển

Học xong bài này, bạn biến được một thuật toán nhỏ có vòng lặp thành hai phần phối hợp với nhau: một phần làm tính và một phần ra quyết định.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/11_datapath_control/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Ở phần A, bạn tính một phát là xong. Ở phần B, bạn làm những máy trạng thái biết chờ và biết quyết định. Phần lớn mạch hữu ích cần cả hai. Một thuật toán có biến và phép tính, nhưng cũng có `while` và `if`. Trong phần cứng, hai thứ này có hình dạng khác hẳn nhau, nên người thiết kế vẽ chúng thành hai khối riêng.

## Một thuật toán năm dòng

Ước chung lớn nhất của 48 và 18 là 6, tức số lớn nhất mà cả hai đều chia hết. Phương pháp của Euclid tìm ra nó chỉ bằng phép trừ. Viết bằng Python:

```python
def gcd(x, y):
    while x != y:
        if x > y: x = x - y
        else:     y = y - x
    return x
```

Với 48 và 18, ta lần lượt có các cặp (48, 18), (30, 18), (12, 18), (12, 6), (6, 6). Trước khi đọc tiếp, bạn làm thử một lần bằng tay với 20 và 12.

Bây giờ hãy trả lời bốn câu hỏi. Chúng dùng được cho mọi thuật toán có vòng lặp:

1. Những biến nào phải được nhớ từ vòng này sang vòng sau? Mỗi biến thành một thanh ghi. Ở đây là `x` và `y`.
2. Mỗi vòng tính những gì? Phần này thành logic nằm giữa các thanh ghi. Ở đây là `x - y`, `y - x`, `x == y`, `x > y`.
3. Giá trị mới của mỗi thanh ghi có thể đến từ đâu? Phần này thành multiplexer đặt trước thanh ghi. Với `x` thì đó là đầu vào `a`, hoặc `x - y`, hoặc giữ nguyên.
4. Ai quyết định chọn cái nào, và khi nào thì xong? Phần này thành máy trạng thái.

Câu trả lời cho câu 1 đến 3 là datapath (đường dữ liệu). Câu trả lời cho câu 4 là bộ điều khiển (controller).

![Bộ điều khiển và datapath](../../03_building_blocks/images/two_halves.svg)

*Hình 1. Bộ điều khiển gửi lệnh đi, datapath gửi câu trả lời về. Các con số không bao giờ đi qua bộ điều khiển.*

## Datapath

![Datapath của mạch GCD](../../03_building_blocks/images/gcd_datapath.svg)

*Hình 2. Hai thanh ghi, hai bộ trừ và các phép so sánh. Hai vòng ở trên cùng và dưới cùng chính là hai phép gán `x = x - y` và `y = y - x`.*

Bạn mở `labs/11_datapath_control/gcd.sv`. Nửa đầu của file là hình vẽ này viết thành chữ:

```systemverilog
assign equal    = (x == y);
assign x_larger = (x > y);
assign result   = x;

always_ff @(posedge clk)
  if (load) begin
    x <= a;
    y <= b;
  end else begin
    if (sub_x) x <= x - y;
    if (sub_y) y <= y - x;
  end
```

`load`, `sub_x` và `sub_y` là các lệnh. Nếu tất cả bằng 0, cả hai thanh ghi giữ nguyên giá trị. Ở đây không có reset, vì bao giờ `load` cũng đến trước khi có ai đọc `x`.

## Bộ điều khiển

![Các trạng thái của mạch GCD](../../03_building_blocks/images/gcd_states.svg)

*Hình 3. Bộ điều khiển có ba trạng thái. Vòng lặp của thuật toán là mũi tên đi từ RUN về lại RUN.*

Nửa sau của file là một máy trạng thái như ở bài 8. Đầu ra của nó là các lệnh:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) state <= IDLE;
  else
    case (state)
      IDLE:    if (start) state <= RUN;
      RUN:     if (equal) state <= FINISH;
      default: state <= IDLE;
    endcase

assign load  = (state == IDLE) && start;
assign sub_x = (state == RUN) && !equal && x_larger;
assign sub_y = (state == RUN) && !equal && !x_larger;
assign busy  = (state != IDLE);
assign done  = (state == FINISH);
```

Các tín hiệu nối ra ngoài theo một quy ước quen thuộc: `start` bằng 1 trong một chu kỳ, `busy` bằng 1 khi đang làm việc, `done` bằng 1 trong một chu kỳ khi đã có kết quả. `a` và `b` chỉ cần đúng trong chu kỳ có `start`. Ngay sau đó, testbench đổi chúng thành giá trị ngẫu nhiên, để kiểm tra xem thiết kế đã lưu lại một bản chưa.

## Xem mạch chạy

Bạn chạy testbench trong cửa sổ ModelSim:

```bash
scripts/sim.sh labs/11_datapath_control/gcd.sv gui
```

1. Bấm tab `Wave`.
2. Gõ `wave zoom range 0ns 110ns` vào `Transcript` rồi nhấn Enter.
3. Theo dõi `x` và `y` từ trái sang phải, rồi so với các cặp số ở trên.

![Tính GCD của 48 và 18 trong ModelSim](../../03_building_blocks/images/gcd_wave.png)

*Hình 4. Một lần tính. Bạn nhìn các lệnh trước (`sub_x`, `sub_y`), rồi xem các thanh ghi làm gì ở cạnh clock kế tiếp.*

Lệnh và tác dụng của lệnh cách nhau một cạnh clock. `sub_y` bằng 1 trong khi `y` vẫn là 18. Đến cạnh lên kế tiếp, `y` mới thành 6. Nhớ được điều này, bạn sẽ đọc được phần lớn dạng sóng của các thiết kế thật.

Bạn đóng cửa sổ lại, rồi chạy bài kiểm tra không có `gui` để xem các cặp số khác nhau mất bao lâu:

```bash
scripts/sim.sh labs/11_datapath_control/gcd.sv
```

```
    a     b |   gcd | cycles: gcd  gcd_swap
   48    18 |     6 |      6         8
   18    48 |     6 |      6         9
    7     7 |     7 |      2         2
 1000   999 |     1 |   1001      1002
    1  1000 |     1 |   1001      1002
65535     1 |     1 |  65536     65536
RESULT: PASS
```

Thời gian phụ thuộc vào con số. 48 và 18 cần bốn phép trừ cộng thêm hai chu kỳ: một để nạp, một để nhận ra hai số đã bằng nhau. 65535 và 1 cần tới 65534 phép trừ. Trong phần mềm, bạn sẽ gọi đây là thuật toán chậm. Trong phần cứng, bạn còn phải báo cho đồng nghiệp biết, vì ai dùng khối này cũng phải chờ `done` chứ không trông vào một khoảng thời gian cố định được.

## Một bộ trừ thay vì hai

`x - y` và `y - x` không bao giờ cần đến trong cùng một chu kỳ. Vậy sao phải dựng cả hai? File `gcd_swap.sv` chỉ có `x - y`. Nếu kết quả âm, mạch đổi chỗ `x` và `y`, và việc đó tốn một chu kỳ (cột cuối ở bảng trên).

Bạn đoán trước xem nó nhỏ hơn bao nhiêu? Sau đó tổng hợp cả hai thiết kế, một lần với chu kỳ 10 ns và một lần với 3 ns:

```bash
scripts/synth.sh labs/11_datapath_control/gcd.sv labs/11_datapath_control/gcd_swap.sv 10 3
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
gcd                -              10       2032       8.63     252     34
gcd                -               3       3030       3.00     519     34
gcd_swap           -              10       1931       8.38     232     34
gcd_swap           -               3       2325       3.00     348     34
```

Với 10 ns, hai bên chỉ chênh nhau 5%. Bạn bớt được một bộ trừ, nhưng việc đổi chỗ cần thêm multiplexer, mà chúng cũng không miễn phí. Với 3 ns, mức chênh là 23%, vì lúc này mỗi bộ trừ đều phải nhanh và do đó rất lớn, nên bớt đi một cái là đáng kể.

Vậy câu hỏi "có nên dùng chung phép toán này không?" phải trả lời theo độ lớn của phép toán và theo clock. Một bộ cộng 16 bit có giá xấp xỉ một multiplexer 16 bit với vài đầu vào, nên dùng chung nó hiếm khi có lợi. Bộ nhân thì lớn gấp 16 lần (bài 5), và dùng chung nó gần như lúc nào cũng có lợi. Bạn sẽ làm việc đó ở bài 15.

## Bài tập

### Bài tập 1: đóng vai con mạch (trên giấy)

1. Bạn điền bảng này cho `gcd.sv` với `a` = 100 và `b` = 75. Mỗi dòng là một chu kỳ clock, dòng đầu là chu kỳ có `start`. Điền tiếp cho đến khi `done` bằng 1.

   | chu kỳ | trạng thái | `x` | `y` | lệnh đang bằng 1 |
   |---|---|---|---|---|
   | 0 | IDLE | ? | ? | `load` |
   | 1 | RUN | 100 | 75 | `sub_x` |
   | 2 | | | | |

2. Nếu `a` và `b` chỉ có 8 bit, từ `start` đến `done` mất nhiều nhất bao nhiêu chu kỳ?
3. Chú thích trong file nói rằng `a` và `b` không được bằng 0. Chuyện gì xảy ra với `a` = 5 và `b` = 0? Bạn sẽ sửa thiết kế thế nào?

<details>
<summary>Lời giải</summary>

1. Phần còn lại của bảng:

   | chu kỳ | trạng thái | `x` | `y` | lệnh đang bằng 1 |
   |---|---|---|---|---|
   | 2 | RUN | 25 | 75 | `sub_y` |
   | 3 | RUN | 25 | 50 | `sub_y` |
   | 4 | RUN | 25 | 25 | không có, `equal` bằng 1 |
   | 5 | FINISH | 25 | 25 | không có, `done` bằng 1 |

2. 255 và 1 cần 254 phép trừ, vậy là 256 chu kỳ.
3. 5 và 0 không bằng nhau, 5 lớn hơn, nên mạch tính 5 - 0 = 5, cứ thế mãi mãi. `done` không bao giờ đến, và ai chờ nó cũng treo theo. Bạn có thể cho mạch rời RUN cả khi `x` hoặc `y` bằng 0. Khi đó kết quả là số còn lại, tức là phải thêm một multiplexer. Hoặc bạn ghi vào tài liệu rằng không được dùng số 0, như chúng tôi đã làm, và ai dùng khối này thì thêm một phép kiểm tra vào testbench của mình.

</details>

### Bài tập 2: nhân từng bước một

**Yêu cầu.** Bạn làm một bộ nhân cho hai số 16 bit mà chỉ dùng một bộ cộng. Cách làm giống phép nhân trên giấy, nhưng với chữ số nhị phân: cứ mỗi bit của `b` bằng 1 thì cộng thêm `a` đã dời đến đúng vị trí.

![Một thanh ghi dùng chung cho tổng và b](../../03_building_blocks/images/mul_steps.svg)

*Hình 5. Thanh ghi `p` rộng 32 bit. Lúc đầu, `b` nằm ở nửa dưới. Ở mỗi bước, bit thấp nhất quyết định có cộng `m` (bản sao của `a`) vào nửa trên hay không. Sau đó tất cả dịch sang phải một vị trí.*

Đây là ví dụ 5 × 3 với 4 bit thay vì 16. `m` là 0101, và `p` bắt đầu bằng 0000 0011:

| bước | `p[0]` | cộng vào nửa trên | sau khi dịch |
|---|---|---|---|
| 1 | 1 | 0000 + 0101 = 0101 | 0010 1001 |
| 2 | 1 | 0010 + 0101 = 0111 | 0011 1100 |
| 3 | 0 | 0011 + 0 = 0011 | 0001 1110 |
| 4 | 0 | 0001 + 0 = 0001 | 0000 1111 |

0000 1111 là 15.

**Quy định.**

- Khi `start` = 1 và `busy` = 0, mạch lấy `a` và `b`. Sau chu kỳ đó, chúng có thể thay đổi.
- `busy` bằng 1 trong lúc làm việc.
- `done` bằng 1 trong đúng một chu kỳ, và `p` phải đúng ở chu kỳ này.
- Từ `start` đến `done` mất tối đa 20 chu kỳ.
- Code không được có dấu `*`.

**Trước khi viết**, bạn trả lời bốn câu hỏi ở đầu bài. Cần những thanh ghi nào? Điều gì báo cho bộ điều khiển biết là đã xong?

**File:** `labs/11_datapath_control/ex/mul_steps.sv`

**Chạy:**

```bash
scripts/sim.sh labs/11_datapath_control/ex/mul_steps.sv
```

Testbench nhân 504 cặp số.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý 1</summary>

Các thanh ghi gồm: `m` rộng 16 bit, `p` rộng 32 bit, một bộ đếm cho 16 bước, và trạng thái. Hai trạng thái là đủ: đang làm hoặc không. Bạn có thể dùng luôn `busy` làm trạng thái.

</details>

<details>
<summary>Gợi ý 2</summary>

Tổng của hai số 16 bit có 17 bit. Bit cao nhất không được để mất, nó sẽ đi vào `p[31]`. Một bước viết gọn trong một dòng là `p <= {sum, p[15:1]}`. Bạn đếm thử số bit: 17 + 15 = 32.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/11_datapath_control/ex/mul_steps.sv
module mul_steps (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [15:0] a, b,
  output logic        busy,
  output logic        done,
  output logic [31:0] p
);
  logic [15:0] m;                  // one factor, stays as it is
  logic [4:0]  count;              // steps that are left
  logic [16:0] sum;
  assign sum = p[31:16] + (p[0] ? m : 16'd0);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy  <= 0;
      done  <= 0;
      count <= 0;
    end else begin
      done <= 0;
      if (!busy) begin
        if (start) begin busy <= 1;  count <= 16; end
      end else if (count != 0) begin
        count <= count - 1;
        if (count == 1) done <= 1;
      end else busy <= 0;
    end

  always_ff @(posedge clk)
    if (!busy && start) begin
      m <= a;
      p <= {16'd0, b};             // the other factor waits in the lower half
    end else if (busy && count != 0)
      p <= {sum, p[15:1]};         // add, then shift everything to the right
endmodule
```

Nếu muốn biết làm vậy có đáng không, bạn tổng hợp thử: `scripts/synth.sh labs/11_datapath_control/ex/mul_steps.sv 10`. Chúng tôi được 2360 micromet vuông. Phép `*` 16 bit ở bài 5 chiếm 4911, mà chưa kể thanh ghi nào. Bạn trả một nửa diện tích và chờ 17 chu kỳ cho mỗi kết quả. Có hời hay không còn tùy người ta cần bao nhiêu phép nhân mỗi giây.

</details>

### Bài tập 3: từ vòng lặp đến mạch

**Yêu cầu.** Bạn lấy một số `n`. Nếu chẵn thì chia cho 2, nếu lẻ thì nhân 3 rồi cộng 1, lặp lại cho đến khi được 1. Với 6, ta có 6, 3, 10, 5, 16, 8, 4, 2, 1, tức 8 bước. Mạch của bạn đếm số bước:

```python
def collatz(n):
    steps = 0
    while n != 1:
        n = n // 2 if n % 2 == 0 else 3 * n + 1
        steps = steps + 1
    return steps
```

| `n` | 1 | 2 | 3 | 6 | 27 |
|---|---|---|---|---|---|
| `steps` | 0 | 1 | 7 | 8 | 111 |

**Quy định.**

- `n` có 8 bit và không bao giờ bằng 0.
- `start`, `busy` và `done` hoạt động như ở bài tập 2. `steps` phải đúng khi `done` bằng 1.
- Mỗi bước mất một chu kỳ clock. Testbench cho thêm 3 chu kỳ cho lúc bắt đầu và kết thúc.
- Không dùng `*`.

**Trước khi viết**, bạn tìm xem thanh ghi chứa con số cần bao nhiêu bit. Bản thân `n` có 8 bit, nhưng những số gặp trên đường đi thì lớn hơn. Bạn viết đoạn Python ở trên, thêm một dòng để nhớ giá trị lớn nhất, rồi thử mọi `n` từ 1 đến 255.

**File:** `labs/11_datapath_control/ex/collatz.sv`

**Chạy:**

```bash
scripts/sim.sh labs/11_datapath_control/ex/collatz.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Giá trị lớn nhất là 13120, cần 14 bit. 3 × v + 1 viết được là `(v << 1) + v + 1`. Số chẵn có bit thấp nhất bằng 0, và chia cho 2 là dịch đi một vị trí.

Nếu testbench báo `done` không đến, nhưng chỉ với vài giá trị, thì thanh ghi của bạn quá hẹp.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/11_datapath_control/ex/collatz.sv
module collatz (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [7:0]  n,
  output logic        busy,
  output logic        done,
  output logic [7:0]  steps
);
  logic [13:0] v;                  // the largest value on the way is 13120

  assign done = busy && (v == 1);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)              busy <= 0;
    else if (!busy && start) busy <= 1;
    else if (done)           busy <= 0;

  always_ff @(posedge clk)
    if (!busy) begin
      if (start) begin v <= n;  steps <= 0; end
    end else if (!done) begin
      steps <= steps + 1;
      v     <= v[0] ? (v << 1) + v + 1 : v >> 1;
    end
endmodule
```

Ở đây bộ điều khiển nhỏ đến mức chẳng cần đặt tên trạng thái: `busy` là một flip-flop, còn `v == 1` là câu trả lời từ datapath. Dù vậy, hai khối ở Hình 1 vẫn có đủ.

</details>

Tiếp theo: [Bài 12, handshake](02_handshakes.md)
