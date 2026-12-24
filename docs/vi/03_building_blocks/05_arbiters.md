<!-- en: c61e530 -->
# Bài 15: bộ phân xử

Học xong bài này, bạn cho nhiều bên dùng chung được một khối đắt tiền mà không ai phải chờ mãi mãi.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/15_arbiters/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Một bộ nhớ chỉ có một cổng mà có ba khối muốn đọc. Một bộ nhân đắt bằng 16 bộ cộng nên bạn chỉ muốn dựng một cái. Trong cả hai trường hợp, phải có ai đó quyết định ở chu kỳ này ai được dùng. Đó là việc của bộ phân xử (arbiter).

![Bốn khách và một khối dùng chung](../../03_building_blocks/images/arbiter.svg)

*Hình 1. Mỗi khách có một dây `req` để xin và nhận lại một dây `grant`. Ở mỗi chu kỳ, nhiều nhất một `grant` bằng 1.*

Với N khách (client), `req` và `grant` là các vector N bit. `req = 4'b1010` nghĩa là khách 1 và khách 3 đang xin. Nếu khách 1 thắng thì `grant` là `4'b0010`.

## Số nhỏ nhất thắng

Quy tắc đơn giản nhất là thứ tự cố định. `labs/15_arbiters/fixed.sv` chỉ có một dòng:

```systemverilog
assign grant = req & (~req + 1);        // keeps only the lowest 1
```

Bạn thử tính tay với 1010. `~req` là 0101, cộng 1 thành 0110. Rồi 1010 `&` 0110 là 0010. Phép cộng dừng lại ở số 1 thấp nhất, mọi bit phía trên đều bị đảo, và phép AND xóa phần đó đi.

## Thay phiên nhau

Thứ tự cố định thì không công bằng. Nếu khách 0 xin liên tục, những khách khác không được gì. Tình trạng này gọi là starvation (bị bỏ đói). Cách giải quyết thông thường là round robin (xoay vòng): ai vừa được phục vụ thì xuống cuối hàng.

![Thứ tự cố định và xoay vòng](../../03_building_blocks/images/turns.svg)

*Hình 2. Cả bốn khách đều xin ở mọi chu kỳ.*

Làm sao để dựng được quy tắc "ưu tiên những người đứng sau người vừa thắng"? Ta dùng một mặt nạ (mask), có số 1 ở vị trí của mọi khách đứng trên người vừa thắng. Trước tiên chỉ xét những yêu cầu lọt qua mặt nạ. Nếu không có ai, ta xét tất cả.

![Mặt nạ](../../03_building_blocks/images/rr_mask.svg)

*Hình 3. Khách 3, 1 và 0 đang xin, và người vừa thắng là 1. Khách 3 được chọn, dù 0 và 1 có số nhỏ hơn.*

Trong `round_robin.sv`, đoạn này viết như sau:

```systemverilog
assign high       = req & mask;
assign first_high = high & (~high + 1);
assign first_any  = req & (~req + 1);
assign grant      = (high != 0) ? first_high : first_any;

always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)          mask <= 0;
  else if (grant != 0) mask <= ~(grant | (grant - 1));     // the winner and all below it get 0
```

Trong testbench, cả hai bộ phân xử nhận cùng các yêu cầu. Testbench đếm xem trong 1000 chu kỳ mỗi khách thắng bao nhiêu lần. Trước khi chạy, bạn đoán các con số cho trường hợp cuối, khi mỗi khách xin ngẫu nhiên trong một nửa số chu kỳ:

```bash
scripts/sim.sh labs/15_arbiters/round_robin.sv
```

```
all four ask all the time, 1000 cycles:
   fixed        1000    0    0    0
   round robin   250  250  250  250
only 1 and 3 ask:
   fixed           0 1000    0    0
   round robin     0  500    0  500
each one asks in half of the cycles:
   fixed         503  224  126   81
   round robin   245  219  222  248
RESULT: PASS
```

Ở trường hợp thứ hai, round robin không phí chu kỳ nào cho những khách không xin. Một bộ đếm đơn giản chia lượt cố định cho từng người sẽ mất đi một nửa.

## Giá của sự công bằng

Bạn tổng hợp cả hai với 4 đến 32 khách:

```bash
scripts/synth.sh labs/15_arbiters/fixed.sv labs/15_arbiters/round_robin.sv N=4 N=8 N=16 N=32 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fixed              N=4            10         25       0.67       4      0
fixed              N=8            10         68       1.39      10      0
fixed              N=16           10        156       3.75      21      0
fixed              N=32           10        355       8.42      55      0
round_robin        N=4            10        180       3.33      21      3
round_robin        N=8            10        378       4.39      42      7
round_robin        N=16           10        822       8.16      92     15
round_robin        N=32           10       2213       9.79     288     31
```

So với một bộ nhân, diện tích này gần như không đáng kể. Độ trễ thì đáng. Bộ phân xử thường nằm giữa một đường tín hiệu dài: yêu cầu đi ra từ một phần logic, `grant` chọn dữ liệu, rồi dữ liệu đi vào khối dùng chung, tất cả trong một chu kỳ. Khi có nhiều khách, người ta đặt một thanh ghi sau bộ phân xử, hoặc dựng một cây gồm những bộ phân xử nhỏ.

Cũng có lúc thứ tự cố định mới đúng là thứ bạn cần. Nếu camera phải chờ thì mất điểm ảnh, còn bộ xử lý phải chờ chỉ chậm đi một chút, vậy camera được ưu tiên. Khi đó bạn nhớ tính xem có còn phần nào cho những bên khác không.

## Bài tập

### Bài tập 1: ai thắng? (trên giấy)

`req` có các giá trị sau trong sáu chu kỳ. Bit bên trái là khách 3. Mặt nạ bắt đầu bằng 0000.

| chu kỳ | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| `req` | 1100 | 1101 | 0111 | 1010 | 0000 | 0001 |

1. Với `fixed`, ai thắng ở mỗi chu kỳ?
2. Với `round_robin` thì ai thắng? Bạn ghi luôn mặt nạ của từng chu kỳ.
3. Khách 2 xin và cứ xin cho đến khi thắng. Với mỗi bộ phân xử, việc đó mất nhiều nhất bao nhiêu chu kỳ?

<details>
<summary>Lời giải</summary>

1. 2, 0, 0, 1, không ai, 0.
2. Mặt nạ trong bảng là mặt nạ được dùng ở chính chu kỳ đó:

   | chu kỳ | 1 | 2 | 3 | 4 | 5 | 6 |
   |---|---|---|---|---|---|---|
   | `mask` | 0000 | 1000 | 0000 | 1110 | 1100 | 1100 |
   | người thắng | 2 | 3 | 0 | 1 | không ai | 0 |

   Ở chu kỳ 5 không ai thắng nên mặt nạ giữ nguyên. Ở chu kỳ 6, 0001 `&` 1100 bằng 0, nên ta dùng đến lựa chọn thứ hai.
3. Với round robin, ba khách kia mỗi người chỉ thắng trước được một lần, nên muộn nhất là chu kỳ thứ tư khách 2 sẽ thắng. Với thứ tự cố định thì không có giới hạn: 0 và 1 có thể chiếm mãi.

</details>

### Bài tập 2: giữ cho đến khi xong

**Yêu cầu.** Trên một bus, một lần truyền thường kéo dài nhiều chu kỳ và không ai được chen ngang. Vì vậy người thắng giữ quyền cho đến khi báo là đã xong.

**Quy định.**

- Nếu chưa ai có quyền, trao ngay trong chu kỳ này cho khách kế tiếp trong vòng đang xin. Thứ tự giống `round_robin.sv`.
- Người thắng giữ quyền cho đến một chu kỳ có `last` bằng 1. Trong chính chu kỳ này họ vẫn còn quyền. Giữa chừng `req` có thể về 0 mà quyền vẫn giữ.
- Từ chu kỳ sau đó, người kế tiếp có thể thắng.
- Một lần truyền có thể chỉ dài một chu kỳ: khi đó `last` bằng 1 ngay ở chu kỳ đầu.

Ví dụ, khách 0 và khách 2 đang xin, và sau reset thì 0 đi trước:

| chu kỳ | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| `req` | 0101 | 0100 | 0101 | 0101 | 0101 |
| `last` | 0 | 0 | 1 | 1 | 0 |
| `grant` | 0001 | 0001 | 0001 | 0100 | 0001 |

**File:** `labs/15_arbiters/ex/rr_hold.sv`

**Chạy:**

```bash
scripts/sim.sh labs/15_arbiters/ex/rr_hold.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Bạn chép phần logic của `round_robin.sv`, rồi thêm một thanh ghi `owner` rộng N bit, bằng 0 khi chưa ai có quyền. Nếu `owner` khác 0 thì `grant` là `owner`. Ở cạnh clock, `owner` nhận gì khi `last` bằng 1, và nhận gì khi `last` bằng 0?

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/15_arbiters/ex/rr_hold.sv
module rr_hold #(parameter N = 4) (
  input  logic         clk, rst_n,
  input  logic [N-1:0] req,
  input  logic         last,
  output logic [N-1:0] grant
);
  logic [N-1:0] mask, high, winner;
  logic [N-1:0] owner;                    // 0 if nobody has it

  assign high   = req & mask;
  assign winner = (high != 0) ? high & (~high + 1) : req & (~req + 1);
  assign grant  = (owner != 0) ? owner : winner;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      mask  <= 0;
      owner <= 0;
    end else if (grant != 0) begin
      mask  <= ~(grant | (grant - 1));
      owner <= last ? 0 : grant;
    end
endmodule
```

</details>

### Bài tập 3: dùng chung một bộ nhân

**Yêu cầu.** Hai khách muốn nhân các số 8 bit, mà bạn chỉ có một bộ nhân.

**Quy định.**

- Mỗi khách đưa ra hai số kèm `valid` rồi chờ `ready`, như ở bài 12. Mỗi chu kỳ chỉ nhận nhiều nhất một khách.
- Nếu có ít nhất một khách xin thì phải nhận một. Không được phí chu kỳ nào.
- Nếu cả hai xin liên tục thì họ thay phiên nhau.
- Một cạnh clock sau khi khách được nhận, tích của khách đó có ở `p`, và bit tương ứng trong `p_valid` bằng 1 trong một chu kỳ.
- Tối đa 2700 micromet vuông và 10 ns. Riêng một bộ nhân 8 bit đã chiếm 1380 khi không bị ép thời gian.

Ví dụ, cả hai cùng xin và khách 0 đi trước:

| chu kỳ | 1 | 2 | 3 |
|---|---|---|---|
| `valid` | 11 | 10 | 00 |
| `ready` của khách 0, của khách 1 | 1, 0 | 0, 1 | - |
| `p_valid` | 00 | 01 | 10 |
| `p` | - | `a0 * b0` | `a1 * b1` |

**Trước khi viết**, bạn vẽ mạch ra. Multiplexer nằm ở đâu, trước hay sau phép nhân?

**File:** `labs/15_arbiters/ex/share_mul.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/15_arbiters/ex/share_mul.sv
scripts/synth.sh labs/15_arbiters/ex/share_mul.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Với hai khách thì không cần mặt nạ. Một flip-flop nhớ xem ai vừa được phục vụ. Nếu cả hai cùng xin thì người kia thắng. Nếu chỉ một người xin thì người đó thắng.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/15_arbiters/ex/share_mul.sv
// budget: 2700 um2, 10 ns, limit 10 ns
module share_mul (
  input  logic        clk, rst_n,
  input  logic [1:0]  valid,
  output logic [1:0]  ready,
  input  logic [7:0]  a0, b0, a1, b1,
  output logic [1:0]  p_valid,
  output logic [15:0] p
);
  logic last;                                   // who was served last
  logic pick;                                   // who is served now

  assign pick  = (valid == 2'b11) ? !last : valid[1];
  assign ready = pick ? 2'b10 : 2'b01;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      last    <= 1;
      p_valid <= 0;
    end else begin
      p_valid <= valid & ready;
      if (valid != 0) last <= pick;
    end

  logic [7:0] x, y;                             // choose first, then multiply once
  assign x = pick ? a1 : a0;
  assign y = pick ? b1 : b0;

  always_ff @(posedge clk)
    if (valid != 0) p <= x * y;
endmodule
```

Chúng tôi được 2187 micromet vuông và 9.97 ns.

Nếu viết kiểu khác thì sao? Chúng tôi thử `p <= pick ? a1 * b1 : a0 * b0;`, trong code có hai dấu `*`. Kết quả vẫn là 2187: Genus nhận ra mỗi lúc chỉ có một tích được dùng, nên đã dùng chung bộ nhân. Sau đó chúng tôi cho mỗi tích một thanh ghi riêng rồi mới chọn ở phía sau. Lúc này về sau có thể cần đến cả hai tích, nên Genus buộc phải dựng cả hai bộ nhân, và diện tích là 4199.

Vậy là công cụ làm giúp được những trường hợp đơn giản. Dù vậy, nếu thiết kế trông cậy vào việc dùng chung, bạn hãy viết rõ ra. Như thế, vài tháng sau một thay đổi nhỏ trong code sẽ không thể lặng lẽ làm diện tích tăng gấp đôi.

</details>

Tiếp theo: [Bài 16, miền clock](06_clock_domains.md)
