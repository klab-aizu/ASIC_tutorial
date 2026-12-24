<!-- en: 09d72b6 -->
# Bài 17: throughput, latency, diện tích và công suất

Học xong bài này, bạn mô tả được một thiết kế bằng bốn con số, đo được cả bốn, và dùng chúng để chọn giữa hai thiết kế.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/17_tradeoffs/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

"Thiết kế này có tốt không?" là câu hỏi không có câu trả lời. Tốt cho chiếc đồng hồ phải chạy cả năm bằng một viên pin khác với tốt cho một dàn radar. Từ đầu đến giờ, bạn mới so sánh diện tích và độ trễ. Còn thiếu hai con số: mỗi giây mạch làm được bao nhiêu việc, và việc đó tốn bao nhiêu năng lượng.

## Hai thiết kế cho một công thức

Cả hai thiết kế trong bài đều tính y = ax² + bx + c. Công thức này viết lại được thành (a·x + b)·x + c, cần hai phép nhân và hai phép cộng.

![Hai bộ nhân nối tiếp, hoặc một bộ nhân dùng hai lần](../../04_trade_offs/images/poly_datapaths.svg)

*Hình 1. `poly_fast` có đủ hai bộ cho mọi thứ. `poly_shared` chỉ có một bộ nhân và một bộ cộng, và đưa kết quả đầu tiên quay lại cho bước thứ hai.*

Bạn mở `poly_fast.sv` và `poly_shared.sv` rồi tìm các phép nhân. Trong `poly_shared.sv`, hai flip-flop `first` và `second` cho biết đang ở bước nào.

Chạy testbench. Nó gửi 1000 số cho cả hai, nhanh hết mức mà mỗi thiết kế nhận được:

```bash
scripts/sim.sh labs/17_tradeoffs/tb_poly.sv
```

```
poly_fast:   first result after 2 cycles, 1000 results in 1001 cycles
poly_shared: first result after 3 cycles, 1000 results in 2001 cycles
RESULT: PASS
```

Đây là hai tính chất khác nhau:

- **Latency** là thời gian từ lúc đưa vào đến lúc có kết quả của nó: 2 chu kỳ và 3 chu kỳ.
- **Throughput** là số kết quả trong một đơn vị thời gian: mỗi chu kỳ một kết quả, và hai chu kỳ một kết quả.

![Hai thiết kế qua sáu chu kỳ](../../04_trade_offs/images/latency_throughput.svg)

*Hình 2. Màu nhạt: lưu đầu vào. Màu đậm: tính toán. Với `poly_shared`, số tiếp theo có thể vào trong lúc số trước đang ở bước thứ hai.*

Hai tính chất này không phụ thuộc nhau. Một con tàu chở container từ châu Á sang châu Âu có latency tệ hại nhưng throughput tuyệt vời. Với bộ lọc video, chỉ throughput là quan trọng, vì chẳng ai nhận ra hình đến muộn 1 ms. Với phanh ô tô thì latency mới là thứ quan trọng.

## Chu kỳ không phải là giây

Thiết kế cho ra một nửa số kết quả mỗi chu kỳ chưa chắc đã chậm bằng một nửa. Phần logic giữa hai thanh ghi của nó ngắn hơn, nên clock có thể nhanh hơn. Bạn tổng hợp cả hai với 10 ns:

```bash
scripts/synth.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
poly_fast          -              10       8178       9.99     915     58
poly_shared        -              10       5249       9.99     540     59
```

Cả hai đều đạt 10 ns, vậy với clock này ta có:

| | `poly_fast` | `poly_shared` |
|---|---|---|
| số kết quả mỗi giây | 100 triệu | 50 triệu |
| latency | 20 ns | 30 ns |
| diện tích | 8178 | 5249 |
| diện tích cho mỗi triệu kết quả mỗi giây | 82 | 105 |

Dòng cuối là giá tính theo lượng việc, giống như giá mỗi ký ngoài chợ. Thiết kế nhỏ thì mua rẻ hơn, nhưng tính trên từng kết quả thì thiết kế lớn lại rẻ hơn. Nếu cần 100 triệu kết quả mỗi giây, một `poly_fast` tốt hơn hai `poly_shared`. Nếu 40 triệu là đủ, bạn lấy `poly_shared` và bớt được một phần ba diện tích. Tốc độ không ai dùng đến là diện tích bỏ phí.

Vì vậy, câu đầu tiên bạn hỏi khách hàng luôn là: anh chị cần bao nhiêu kết quả mỗi giây?

## Nhìn kỹ hơn bằng PrimeTime

Genus cho bạn biết độ trễ dài nhất, vì chính nó cũng cần con số đó để làm việc. Ở công ty, netlist hoàn chỉnh còn được kiểm tra lại bằng một công cụ riêng, chỉ chuyên về timing và công suất. Thường đó là PrimeTime của Synopsys. PrimeTime chưa báo ổn thì chưa con chip nào được gửi đến nhà máy.

Nếu chưa cài đặt, bạn chép ba dòng dành cho PrimeTime từ `scripts/setup/site.example.sh` sang `site.sh`, rồi nạp lại thiết lập bằng `source scripts/setup/env.sh`. Nếu không có PrimeTime, bạn cứ đọc tiếp và dùng các con số trong bài.

Mở netlist của `poly_shared` trong PrimeTime:

```bash
scripts/timing.sh labs/17_tradeoffs/poly_shared.sv 10
```

Script nạp các cổng, thư viện cell và clock, sau đó dấu nhắc `pt_shell>` hiện ra. (Lần đầu, script còn phải chuyển đổi thư viện cell, mất vài giây.) Bạn gõ lệnh đầu tiên rồi nhấn Enter:

```
report_timing
```

PrimeTime in ra đường chậm nhất của thiết kế, từng cổng một. Bạn đọc từ trên xuống. Đây là đoạn cuối, đã lược bớt đôi chút:

```
  Point                                                   Incr       Path
  ...
  g394__4319/X (sky130_fd_sc_hd__a22o_1)                  0.33       9.71 f
  y_reg[22]/D (sky130_fd_sc_hd__dfxtp_1)                  0.00       9.71 f
  data arrival time                                                  9.71

  clock clk (rise edge)                                  10.00      10.00
  library setup time                                     -0.29       9.71
  data required time                                                 9.71
  ------------------------------------------------------------------------------
  slack (MET)                                                        0.00
```

- `Incr` là độ trễ của một cổng, `Path` là tổng cộng dồn đến chỗ đó.
- Tín hiệu đến lúc 9.71 ns. Flip-flop cần nó sớm hơn cạnh clock 0.29 ns (thời gian setup ở bài 6), nên thời điểm muộn nhất cho phép cũng là 9.71 ns.
- `slack` là hiệu của hai số này. Từ 0 trở lên là tốt và được ghi `MET`. Slack âm thì ghi `VIOLATED`, nghĩa là chip không chạy được với clock này.

Bây giờ xem đường nhanh nhất:

```
report_timing -delay_type min
```

Tín hiệu đến quá sớm cũng là vấn đề: nó có thể chạy tới flip-flop tiếp theo ngay ở cùng cạnh clock và ghi đè giá trị cũ ở đó. Phép kiểm tra này gọi là hold check. Ở đây tín hiệu nhanh nhất cần 0.63 ns, và không có gì sai.

Thoát PrimeTime:

```
exit
```

## Công suất đi đâu

Mỗi sợi dây trong chip là một bình nhỏ chứa điện tích. Khi dây đi từ 0 lên 1, điện tích chảy vào từ nguồn. Khi dây về 0, điện tích chảy xuống đất.

![Một cổng nạp điện cho sợi dây phía sau](../../04_trade_offs/images/charge.svg)

*Hình 3. Lần thay đổi nào cũng tốn năng lượng. Sợi dây giữ nguyên giá trị thì gần như không tốn gì.*

Vì vậy công suất phụ thuộc vào việc các dây thay đổi thường xuyên đến đâu, mà điều đó lại phụ thuộc vào dữ liệu. Nhìn code không thấy được, nhìn netlist cũng không thấy được. Bạn phải cho mạch chạy.

![Ba công cụ nối tiếp nhau](../../04_trade_offs/images/power_flow.svg)

*Hình 4. Cách chúng tôi đo công suất. ModelSim mô phỏng các cổng và ghi lại mọi lần thay đổi. PrimeTime tra trong thư viện cell xem mỗi lần thay đổi tốn bao nhiêu.*

Script `power.sh` làm cả ba bước này. Tùy chọn `+gap=2` bảo testbench cứ hai chu kỳ mới gửi một số, để cả hai thiết kế làm cùng lượng việc trong cùng thời gian. Bạn đoán trước nhé: `poly_shared` nhỏ hơn một phần ba, vậy công suất của nó ít hơn bao nhiêu? Chạy thử (mất một hai phút):

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=2
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              8178      190         79      333      602      20.1      12.07
poly_shared            5249      194         79      295      567      20.1      11.38
```

Chỉ ít hơn 6%. Cả hai đều làm hai phép nhân cho mỗi kết quả, và một bộ nhân làm hai lần hay hai bộ nhân mỗi cái làm một lần cũng không khác nhau mấy. Diện tích là những gì bạn dựng lên. Năng lượng là những gì bạn làm.

Các cột cho biết công suất đi vào đâu:

- `clock` là đầu vào clock của mọi flip-flop. Chu kỳ nào nó cũng đổi hai lần, dù có việc hay không.
- `registers` là các flip-flop, khi giá trị của chúng thay đổi.
- `logic` là tất cả các cổng còn lại.
- `energy` là công suất nhân với thời gian của bài kiểm tra. Ở đây tính cho 1000 kết quả, vậy 12.07 nJ nghĩa là 12 pJ mỗi kết quả.

Khi hai thiết kế cần thời gian khác nhau, con số để so sánh là năng lượng cho mỗi kết quả. Pin chứa năng lượng, còn công suất chỉ cho biết bạn rút nó ra nhanh đến đâu.

Báo cáo đầy đủ của PrimeTime nằm trong một file. Bạn in ra rồi so với dòng trong bảng:

```bash
cat work/power/poly_shared/power.rpt
```

`Leakage Power` trong báo cáo là phần công suất mà cổng vẫn tốn dù không có gì thay đổi. Ở đây nó khoảng 3 µW, chưa đến 1% tổng số. Nhưng nó không bao giờ ngừng, nên tỷ lệ của nó tăng lên khi mạch ít việc: ở phép đo cuối cùng trong bài này, nó chiếm gần 8% của `poly_fast`.

## Clock không bao giờ ngủ

Bây giờ ta cho các thiết kế ít việc hơn: cứ 20 chu kỳ mới có một số. Bạn chạy lại với khoảng cách khác:

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=20
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              8178      190          9       37      236     199.9      47.13
poly_shared            5249      194          9       45      248     199.9      49.49
```

Lượng việc vẫn như trước, 1000 kết quả. Phần logic và thanh ghi giờ cần ít công suất hơn hẳn, vì phần lớn thời gian chúng được nghỉ. Nhưng clock vẫn cần 190 µW, tức 80% tổng số. Tính ra mỗi kết quả tốn năng lượng gấp bốn lần lúc trước.

Các thanh ghi có tín hiệu cho phép nên hầu hết thời gian chúng giữ nguyên giá trị. Nhưng đầu vào clock của chúng thì vẫn đổi đều. Cách giải quyết là ngắt clock ở những flip-flop không có việc gì làm. Kỹ thuật này gọi là clock gating.

Bạn đừng bao giờ tự tay chèn một cổng vào đường clock. Chỉ một xung ngắn sai thời điểm là mọi flip-flop phía sau lưu phải rác. Genus thì làm việc này an toàn được nhờ một loại cell đặc biệt, ở mọi chỗ nó thấy thanh ghi có tín hiệu cho phép. Tùy chọn `gating` cho phép nó làm vậy. Bạn chạy lại đúng phép đo trên:

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=20 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              7874       22          6       36       64     199.9      12.83
poly_shared            4776       30         10       45       84     199.9      16.88
```

Phần clock giảm từ 190 xuống 22 µW, và năng lượng mỗi kết quả gần như trở lại mức của lúc mạch bận rộn. Diện tích thậm chí còn nhỏ đi một chút: bình thường, thanh ghi có tín hiệu cho phép có một multiplexer trước mỗi flip-flop, và khi đã ngắt được clock thì không cần đến nó nữa.

Với bạn, điều này có nghĩa là: hãy viết `if (en)` trước mọi thanh ghi không cần giá trị mới ở từng chu kỳ. Không có tín hiệu cho phép thì Genus chẳng có gì để ngắt.

## Bài tập

### Bài tập 1: chọn bằng con số (trên giấy)

Bạn dùng kết quả của bài này: với clock 10 ns, `poly_fast` chiếm 8178 micromet vuông và cho một kết quả mỗi chu kỳ, `poly_shared` chiếm 5249 và cho một kết quả trong hai chu kỳ.

1. Một khách hàng cần 30 triệu kết quả mỗi giây. Bạn chọn thiết kế nào?
2. Khách khác cần 150 triệu. Bạn dựng gì, và nó lớn bao nhiêu?
3. Thiết kế A cần 2 mW trong 50 µs cho một việc. Thiết kế B cần 5 mW trong 15 µs cho cùng việc đó rồi được tắt. Với thiết bị chạy pin, cái nào tốt hơn?
4. Một khối có latency 40 chu kỳ và throughput mỗi chu kỳ một kết quả. 1000 kết quả mất bao lâu? Một kết quả mất bao lâu?

<details>
<summary>Lời giải</summary>

1. `poly_shared`. Nó làm được 50 triệu và nhỏ hơn.
2. Có hai câu trả lời tốt. Hai `poly_fast` làm được 200 triệu với 16356 micromet vuông. Một `poly_fast` cộng một `poly_shared` làm được đúng 150 triệu với 13427. Cách sau nhỏ hơn nhưng không có dư, và phải có ai đó phân chia đúng các số cho từng khối.
3. A cần 2 mW × 50 µs = 100 nJ, B cần 5 mW × 15 µs = 75 nJ. B tốt hơn, dù công suất của nó cao hơn.
4. Kết quả đầu tiên có sau 40 chu kỳ, từ đó mỗi chu kỳ một kết quả, vậy khoảng 1040 chu kỳ. Riêng một kết quả thì mất 40.

</details>

### Bài tập 2: chỉ nhanh vừa đủ

**Yêu cầu.** Một chip camera so sánh những mảnh nhỏ của hai bức ảnh. Với bốn cặp điểm ảnh, nó cần tổng của các hiệu lấy giá trị tuyệt đối:

sum = |a0 - b0| + |a1 - b1| + |a2 - b2| + |a3 - b3|

| `a` (a3 a2 a1 a0) | `b` (b3 b2 b1 b0) | `sum` |
|---|---|---|
| 10, 20, 30, 40 | 12, 20, 25, 41 | 2 + 0 + 5 + 1 = 8 |
| 255, 255, 255, 255 | 0, 0, 0, 0 | 1020 |

Khách hàng chỉ cần 4 chu kỳ một kết quả. Vậy một mạch tính hiệu là đủ, nếu nó làm việc bốn lần.

**Quy định.**

- `a` và `b` rộng 32 bit. `a0` là `a[7:0]`, `a3` là `a[31:24]`.
- Bên gửi giữ nguyên `in_valid`, `a` và `b` cho đến khi `in_ready` bằng 1. Bạn không cần lưu chúng.
- Với mỗi kết quả, `out_valid` bằng 1 trong một chu kỳ, cùng lúc với `sum`.
- Khi bên gửi luôn có dữ liệu, tối đa 4 chu kỳ phải có một kết quả.
- Tối đa 1700 micromet vuông và 10 ns.

**Trước khi viết**, bạn vẽ datapath: một mạch tính trị tuyệt đối của hiệu, một bộ cộng, một thanh ghi. Tín hiệu nào chọn cặp điểm ảnh? `in_ready` bằng 1 ở bước nào?

**File:** `labs/17_tradeoffs/ex/sad4.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/17_tradeoffs/ex/sad4.sv
scripts/synth.sh labs/17_tradeoffs/ex/sad4.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn cần một bộ đếm `step` từ 0 đến 3. `a[8*step +: 8]` là nhóm 8 bit bắt đầu từ bit `8*step`. Genus sẽ biến nó thành một multiplexer.

</details>

<details>
<summary>Gợi ý 2</summary>

Ở bước 0, thanh ghi `sum` nhận thẳng hiệu vừa tính. Ở các bước khác, nó nhận `sum` cộng với hiệu. Nhờ vậy bạn không mất thêm chu kỳ nào để đưa nó về 0.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/17_tradeoffs/ex/sad4.sv
module sad4 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [31:0] a, b,
  output logic        out_valid,
  output logic [9:0]  sum
);
  logic [1:0] step;
  logic [7:0] p, q, diff;

  assign p = a[8*step +: 8];            // the pair of this step
  assign q = b[8*step +: 8];
  assign diff = (p > q) ? p - q : q - p;
  assign in_ready = (step == 3);        // after the last pair the sender may go on

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      step      <= 0;
      out_valid <= 0;
    end else begin
      if (in_valid) step <= step + 1;   // 3 + 1 is 0 again
      out_valid <= in_valid && (step == 3);
    end

  always_ff @(posedge clk)
    if (in_valid) sum <= (step == 0) ? diff : sum + diff;
endmodule
```

Mạch chiếm 1411 micromet vuông. Khi tính cả bốn hiệu cùng lúc, chúng tôi được 2464. Tức là 1.7 lần diện tích cho 4 lần throughput, nên tính trên từng kết quả thì mạch lớn lợi hơn. Nhưng khách hàng này không cần nhiều kết quả hơn.

</details>

### Bài tập 3: một bộ nhân yên lặng

**Yêu cầu.** Trong file có một bộ nhân chạy đúng. Trong bài kiểm tra, mười chu kỳ nó mới được dùng một lần, nhưng đầu vào thì thay đổi suốt, vì các khối khác cũng dùng chung những dây này. Nó cứ nhân hết đống rác đó mà không ai xem kết quả. Bạn hãy sửa để nó tốn ít công suất hơn.

| | công suất |
|---|---|
| hiện tại | 986 µW |
| mục tiêu của bạn | tối đa 400 µW |

**Quy định.**

- Thời điểm ở đầu ra giữ nguyên: `out_valid` bằng 1 sau `in_valid` hai cạnh clock, cùng lúc với `p`.
- Khi `out_valid` bằng 0, `p` là gì cũng được.

**Trước khi viết**, bạn xét từng thanh ghi một. Với mỗi thanh ghi, hãy hỏi: ở những chu kỳ nào thì có người cần giá trị mới ở đây?

**File:** `labs/17_tradeoffs/ex/quiet.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến công suất:

```bash
scripts/sim.sh labs/17_tradeoffs/ex/quiet.sv
scripts/power.sh labs/17_tradeoffs/ex/quiet.sv
```

Chức năng thì ngay từ đầu đã đúng, lần này chỉ tính công suất. (Lệnh thứ hai cần PrimeTime. Với công cụ miễn phí, bạn vẫn sửa được thiết kế rồi so với lời giải.)

**Hoàn thành khi** lệnh thứ hai kết thúc bằng `POWER BUDGET: PASS`.

<details>
<summary>Gợi ý</summary>

Bộ nhân chỉ là logic. Nó được nghỉ khi hai đầu vào `ar` và `br` giữ nguyên giá trị. Bạn cần hai tín hiệu cho phép, và trong code đã có sẵn tín hiệu cho cả hai.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/17_tradeoffs/ex/quiet.sv
module quiet (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [15:0] a, b,
  output logic        out_valid,
  output logic [31:0] p
);
  logic        valid;
  logic [15:0] ar, br;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, valid} <= 0;
    else        {out_valid, valid} <= {valid, in_valid};

  always_ff @(posedge clk) begin
    if (in_valid) begin            // the inputs of the multiplier move only when there is work
      ar <= a;
      br <= b;
    end
    if (valid) p <= ar * br;
  end
endmodule
```

Chúng tôi được 308 µW. Phần logic giảm từ 628 xuống 71 µW, vì trong mười chu kỳ thì bộ nhân nghỉ chín. Phần còn lại chủ yếu là clock, 216 µW. Bạn thử chạy lại với `gating` ở cuối lệnh: lúc này clock chỉ cần 35 µW, và tổng cộng là 120 µW. Con số đó bằng một phần tám phiên bản đầu, mà chức năng và tốc độ vẫn y nguyên.

</details>

Tiếp theo: [Bài 18, pipeline](02_pipelining.md)
