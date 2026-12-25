<!-- en: 998f108 -->
# Bài 19: một bộ lọc, bốn cách làm

Học xong bài này, bạn biến được một công thức thành những mạch rất khác nhau, và bảo vệ được lựa chọn của mình bằng số đo.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/19_filter/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Bài này không có gì mới. Bạn sẽ dùng tất cả những gì đã biết cho một nhiệm vụ thật, theo đúng cách nó diễn ra ở công ty: có người đưa cho bạn một công thức cùng vài yêu cầu, và bạn phải quay lại với một đề xuất.

## Nhiệm vụ

Bộ lọc nhận lần lượt từng mẫu âm thanh và cho ra âm thanh mượt hơn. Mỗi đầu ra là tổng có trọng số của tám mẫu gần nhất:

y[n] = c0·x[n] + c1·x[n-1] + c2·x[n-2] + c3·x[n-3] + c3·x[n-4] + c2·x[n-5] + c1·x[n-6] + c0·x[n-7]

x[n] là mẫu mới nhất, x[n-7] là mẫu cũ hơn nó bảy mẫu. Các trọng số từ c0 đến c3 gọi là hệ số. Đọc từ trái sang phải hay từ phải sang trái chúng đều như nhau, điều thường gặp ở loại bộ lọc này (bộ lọc FIR). Mẫu và hệ số là số có dấu 8 bit.

Đầu ra cần bao nhiêu bit? Tích lớn nhất là (-128) · (-128) = 2<sup>14</sup>, và có tám tích: 2<sup>17</sup>. Số có dấu 18 bit chỉ lên đến 2<sup>17</sup> - 1, thiếu đúng một chút. Ta lấy 19 bit.

Cả bốn thiết kế có cùng đầu vào và đầu ra, với `in_valid`, `in_ready` và `out_valid`. Chúng cho ra kết quả giống hệt nhau.

## Cách 1: viết y nguyên công thức

![Tám thanh ghi, tám bộ nhân](../../04_trade_offs/images/fir_direct.svg)

*Hình 1. `fir_direct`. Một thanh ghi dịch giữ tám mẫu gần nhất. Mọi việc còn lại diễn ra trong một chu kỳ.*

Phiên bản này đi theo công thức từng chữ một. Nó dễ viết và dễ kiểm tra, nên bạn hãy bắt đầu từ đây. Sau này, bạn có thể đem mọi phiên bản khác ra so với nó.

## Cách 2: tận dụng tính đối xứng

c0 được dùng cho cả mẫu mới nhất lẫn mẫu cũ nhất. c0·x[n] + c0·x[n-7] cũng chính là c0·(x[n] + x[n-7]), mà bộ cộng rẻ hơn bộ nhân rất nhiều. Vậy ta cộng trước, nhân sau:

![Thanh ghi dịch được gập đôi](../../04_trade_offs/images/fir_folded.svg)

*Hình 2. `fir_folded`. Dãy mẫu được gập lại ở giữa để những mẫu có cùng hệ số nằm cạnh nhau. Sau mỗi bước có thanh ghi, tạo thành pipeline ba tầng.*

## Cách 3: lật ngược câu hỏi

Bạn cũng có thể hỏi theo chiều ngược lại: một mẫu mới vừa đến, vậy nó thuộc về những đầu ra nào? Nó là một phần của đầu ra này và của bảy đầu ra tiếp theo. Ta nhân nó với mọi hệ số ngay lập tức, rồi cộng mỗi tích vào một tổng đang chờ các phần còn lại:

![Dạng chuyển vị](../../04_trade_offs/images/fir_transposed.svg)

*Hình 3. `fir_transposed`. Các thanh ghi chứa những tổng chưa xong, đi dần về bên phải. Mỗi hệ số xuất hiện hai lần với cùng một mẫu, nên bốn bộ nhân là đủ.*

Đường giữa hai thanh ghi chỉ dài một phép nhân và một phép cộng, dù bộ lọc có bao nhiêu hệ số. Bộ lọc 100 hệ số cũng chạy được với clock như vậy.

Mới nhìn thì trông như ảo thuật, nên bạn hãy kiểm tra trên giấy: theo dõi một mẫu x[0] đi qua Hình 3, và ghi ra nó được nhân với hệ số nào ở đầu ra nào.

## Cách 4: một bộ nhân

![Một bộ nhân cho cả tám tích](../../04_trade_offs/images/fir_serial.svg)

*Hình 4. `fir_serial`. Ở mỗi chu kỳ, một bộ đếm chọn một mẫu và hệ số của nó. Mỗi đầu ra cần tám chu kỳ.*

Đây chính là datapath kèm bộ điều khiển của bài 11.

## Chức năng trước đã

Bạn chạy testbench. Cả bốn bộ lọc nhận cùng 1000 mẫu, nhanh hết mức chúng nhận được:

```bash
scripts/sim.sh labs/19_filter/tb_fir.sv
```

```
                first result    1000 samples
fir_direct        2 cycles       1001 cycles
fir_folded        4 cycles       1003 cycles
fir_transposed    2 cycles       1001 cycles
fir_serial        9 cycles       8001 cycles
RESULT: PASS
```

## Rồi đến giá

Bạn ghi ra dự đoán về thứ tự lớn nhỏ của bốn diện tích, rồi tổng hợp:

```bash
scripts/synth.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fir_direct         -              10      16521      10.00    1497     85
fir_folded         -              10      13821       8.89    1432    191
fir_transposed     -              10      14682       9.96    1826    156
fir_serial         -              10       6026       9.99     703     88
```

Có hai điều có thể làm bạn ngạc nhiên.

`fir_serial` chỉ có một phần tám số bộ nhân, nhưng không hề nhỏ đi tám lần. Nó vẫn còn hơn một phần ba diện tích. Phiên bản nào cũng cần thanh ghi để chứa mẫu, và phiên bản nối tiếp còn cần những multiplexer lớn để chọn mẫu.

`fir_folded` có một nửa số bộ nhân của `fir_direct` mà chỉ nhỏ hơn 16%. Nó có 191 flip-flop thay vì 85, dành cho pipeline. Đổi lại bạn được gì? Tốc độ. Bạn tổng hợp lại với clock 6 ns:

```bash
scripts/synth.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv 6
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fir_direct         -               6      32098       6.37    6641     85
fir_folded         -               6      15072       5.99    1649    191
fir_transposed     -               6      17966       6.00    2207    156
fir_serial         -               6      11071       6.00    1797     88
```

(`fir_direct` có thể bắt Genus chạy mười phút hoặc hơn, vì nó thử đủ mọi cách. Bạn có thể bỏ nó ra và dùng số của chúng tôi.)

`fir_direct` tăng gấp đôi diện tích mà vẫn không đạt 6 ns. `fir_folded` đạt được mà chỉ tốn thêm 9%. Những thanh ghi trông đắt đỏ ở 10 ns trở nên có lãi ngay khi clock nhanh lên.

## Còn năng lượng

Muốn so sánh công bằng, mọi bộ lọc phải làm cùng lượng việc. Cái chậm nhất cần 8 chu kỳ cho mỗi mẫu, nên tất cả đều nhận 8 chu kỳ một mẫu. Bạn chạy với PrimeTime:

```bash
scripts/power.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv +gap=8
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
fir_direct            16521      280         43      162      485      80.0      38.82
fir_folded            13821      630         60      112      801      80.0      64.12
fir_transposed        14682      518         35      163      716      80.0      57.28
fir_serial             6026      292         50      296      638      80.0      51.08
```

Thiết kế lớn nhất lại cần ít công suất nhất! Còn `fir_serial`, cái nhỏ nhất, lại đứng đầu ở cột `logic`. Bộ nhân của nó nhận một mẫu khác và một hệ số khác ở mỗi chu kỳ, nên với mỗi đầu ra, mọi sợi dây của nó đổi tám lần. Trong `fir_direct`, chúng chỉ đổi một lần.

Cột `clock` phụ thuộc vào số flip-flop, dù chúng có làm gì hay không. Từ bài 17, bạn đã biết phải làm gì. Chạy lại với `gating`:

```bash
scripts/power.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv +gap=8 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
fir_direct            16835       51         25      102      178      80.0      14.27
fir_folded            12157      112         37       70      219      80.0      17.53
fir_transposed        14251       85         32      107      224      80.0      17.90
fir_serial             5411      126         46      277      450      80.0      36.01
```

Tất cả đều giảm mạnh, và `fir_serial` giờ kém nhất thấy rõ: chu kỳ nào nó cũng bận nên chẳng có mấy chỗ để ngắt. Bạn xem cả cột `logic`. `fir_folded` có con số thấp nhất, vì nó chỉ có bốn bộ nhân và mỗi cái làm việc một lần. Nhưng phần clock lớn hơn lại ăn mất lợi thế này.

## Bản đề xuất

Bây giờ bạn đưa tất cả vào một bảng. Đây là thứ bạn mang đến cuộc họp:

| | `fir_direct` | `fir_folded` | `fir_transposed` | `fir_serial` |
|---|---|---|---|---|
| diện tích ở 10 ns | 16521 | 13821 | 14682 | 6026 |
| triệu mẫu mỗi giây ở 10 ns | 100 | 100 | 100 | 12.5 |
| chu kỳ clock ngắn nhất đạt được | 6.37 ns | 5.99 ns | 6.00 ns | 6.00 ns |
| diện tích ở chu kỳ đó | 32098 | 15072 | 17966 | 11071 |
| năng lượng mỗi mẫu, 8 chu kỳ một mẫu, có gating | 14 pJ | 18 pJ | 18 pJ | 36 pJ |

Trong bảng này không có thiết kế nào tốt nhất, nhưng với mỗi khách hàng thì có một cái phù hợp nhất. Trước khi đọc tiếp, bạn hãy chọn bộ lọc cho từng khách hàng sau:

1. Một máy trợ thính với 16000 mẫu mỗi giây. Nó phải nhỏ và chạy được cả tuần.
2. Một máy thu vô tuyến với 150 triệu mẫu mỗi giây.
3. Một con chip đã có sẵn clock 100 MHz và nhận 100 triệu mẫu mỗi giây.

<details>
<summary>Lựa chọn của chúng tôi</summary>

1. `fir_serial`. Với 16000 mẫu mỗi giây, 36 pJ cho mỗi mẫu chỉ là 0.6 µW. Dòng rò của một thiết kế cỡ này còn lớn hơn thế vài lần, và nó tăng theo diện tích. Vậy ở đây thiết kế nhỏ nhất cũng là thiết kế tốn ít năng lượng nhất. Clock 128 kHz là đủ.
2. 150 triệu mẫu mỗi giây cần chu kỳ clock 6.67 ns. `fir_folded` đạt được 5.99 ns và là cái nhỏ nhất trong những cái đủ nhanh. `fir_direct` cũng làm được, nhưng diện tích gấp đôi.
3. Tất cả đều làm được, trừ `fir_serial`. `fir_folded` nhỏ nhất, `fir_direct` tốn ít năng lượng nhất. Chúng tôi đã đo lại với `+gap=1`, tức chu kỳ nào cũng có một mẫu, và năng lượng mỗi mẫu gần như không đổi: 14 pJ cho `fir_direct` và 17 pJ cho `fir_folded`. Vậy là bớt 20% năng lượng để đổi lấy thêm gần 40% diện tích (khi có `gating`: 16835 so với 12157), và khách hàng phải cho biết bên nào khiến họ đau hơn.

</details>

## Bài tập

### Bài tập 1: đọc bảng như người thiết kế (trên giấy)

1. Bộ lọc của bạn nhận 25 triệu mẫu mỗi giây, clock là 100 MHz. Mỗi mẫu bạn có bao nhiêu chu kỳ? Cần bao nhiêu bộ nhân cho tám tích, và bao nhiêu nếu tận dụng tính đối xứng?
2. Số hệ số tăng từ 8 lên 64. Trong bốn phiên bản, cái nào gặp vấn đề về độ trễ, cái nào gặp vấn đề về throughput?
3. Một đồng nghiệp nói `fir_serial` tiết kiệm công suất vì nó nhỏ. Bạn trả lời thế nào?

<details>
<summary>Lời giải</summary>

1. 4 chu kỳ. Tám tích trong bốn chu kỳ cần 2 bộ nhân. Tận dụng tính đối xứng thì chỉ còn bốn tích, nên 1 là đủ. Bạn sẽ làm mạch này ở bài tập 2.
2. `fir_direct` có chuỗi phép cộng trong một chu kỳ ngày càng dài. `fir_folded` cũng vậy ở tầng cuối, nhưng bạn có thể cắt tầng đó thêm lần nữa. `fir_serial` cần 64 chu kỳ cho mỗi mẫu. `fir_transposed` giữ nguyên cả độ trễ lẫn throughput, chỉ có sợi dây mang mẫu mới là dài ra, vì nó phải đi đến mọi bộ nhân.
3. Nhỏ hơn không có nghĩa là ít năng lượng hơn. Với mỗi đầu ra, nó vẫn làm đủ tám phép nhân ấy, mà các dây lại đổi thường xuyên hơn vì các số trong bộ nhân thay đổi liên tục. Trong phép đo của chúng tôi, phần logic của nó cần gần gấp đôi công suất của `fir_direct`.

</details>

### Bài tập 2: cách thứ năm

**Yêu cầu.** Cũng bộ lọc này, với một bộ nhân và chỉ bốn chu kỳ cho mỗi mẫu. Bạn đi từ ý tưởng của `fir_folded`: trước hết cộng hai mẫu có cùng hệ số.

| bước | tổng hai mẫu | hệ số |
|---|---|---|
| 0 | x[n] + x[n-7] | c0 |
| 1 | x[n-1] + x[n-6] | c1 |
| 2 | x[n-2] + x[n-5] | c2 |
| 3 | x[n-3] + x[n-4] | c3 |

**Quy định.**

- Đầu vào và đầu ra hoạt động như trong `fir_serial.sv`. Khi bên gửi luôn có dữ liệu thì cứ 4 chu kỳ có một đầu ra.
- Trong code chỉ có một dấu `*`.
- Tối đa 7000 micromet vuông và 10 ns.

**Trước khi viết**, bạn lấy hình vẽ ở Hình 4 rồi sửa lại. Tổng của hai mẫu có bao nhiêu bit? Tích có bao nhiêu bit?

**File:** `labs/19_filter/ex/fir_four.sv`. Bạn được phép chép các phần của `fir_serial.sv`.

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ:

```bash
scripts/sim.sh labs/19_filter/ex/fir_four.sv
scripts/synth.sh labs/19_filter/ex/fir_four.sv 10
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bộ đếm `k` giờ chỉ có 2 bit. Ở khối `case` mà `fir_serial` dùng để chọn hệ số, bạn chọn luôn tổng của hai mẫu.

</details>

<details>
<summary>Gợi ý 2</summary>

Nếu kết quả chỉ sai với các mẫu lớn, hãy xem lại độ rộng. -128 + -128 là -256, cần 9 bit. Mọi tín hiệu phải là `signed`, nếu không bộ nhân sẽ hiểu số âm thành số dương rất lớn.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/19_filter/ex/fir_four.sv
module fir_four (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0]  d [0:7];
  logic        [1:0]  k;
  logic               run, last;
  logic signed [7:0]  c;
  logic signed [8:0]  s;                          // the sum of two samples
  logic signed [16:0] p;
  assign last     = run && (k == 3);
  assign in_ready = !run || last;

  always_comb
    case (k)
      0:       begin s = d[0] + d[7];  c = c0; end
      1:       begin s = d[1] + d[6];  c = c1; end
      2:       begin s = d[2] + d[5];  c = c2; end
      default: begin s = d[3] + d[4];  c = c3; end
    endcase
  assign p = s * c;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      k         <= 0;
      out_valid <= 0;
      for (int i = 0; i < 8; i++) d[i] <= 0;
    end else begin
      out_valid <= last;
      if (run) k <= k + 1;
      if (in_ready) run <= in_valid;
      if (in_valid && in_ready) begin
        d[0] <= x;
        for (int i = 1; i < 8; i++) d[i] <= d[i-1];
      end
    end

  always_ff @(posedge clk)
    if (run) y <= (k == 0) ? p : y + p;
endmodule
```

Chúng tôi được 6296 micromet vuông, nhiều hơn `fir_serial` 4%, mà throughput gấp đôi. Trong cả năm phiên bản, đây là cái đáng chú ý nhất khi clock chậm, vậy mà nhìn công thức ban đầu thì không ai thấy nó. Xem kỹ phần toán trước khi vẽ thường đáng giá hơn hàng giờ tối ưu về sau.

</details>

### Bài tập 3: bộ lọc không có bộ nhân

**Yêu cầu.** Một bộ lọc cho camera, làm mượt một dòng điểm ảnh. Các hệ số không bao giờ thay đổi, đó là 1, 4, 6, 4 và 1:

y[n] = (x[n] + 4·x[n-1] + 6·x[n-2] + 4·x[n-3] + x[n-4] + 8) / 16

Một dòng điểm ảnh toàn 0 với một điểm sáng duy nhất bằng 160 sẽ thành:

| n | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| x | 160 | 0 | 0 | 0 | 0 | 0 |
| y | 10 | 40 | 60 | 40 | 10 | 0 |

**Quy định.**

- Điểm ảnh có 8 bit, không dấu. Trước điểm đầu tiên, mọi điểm cũ coi như bằng 0.
- Cạnh clock nào cũng có thể có điểm ảnh mới, và cũng có thể có khoảng nghỉ. Khoảng nghỉ không tính là một điểm ảnh.
- Bạn dùng bao nhiêu tầng cũng được. `out_valid` phải bằng 1 cùng lúc với đúng `y` của nó.
- Code không có dấu `*`.
- Tối đa 4000 micromet vuông và 4 ns.

**Trước khi viết**, bạn quyết định xem trong bốn cách trên, cách nào hợp nhất ở đây. Làm sao ghép 4 · x và 6 · x từ phép dịch và phép cộng? Tổng lớn nhất là bao nhiêu, cần mấy bit?

**File:** `labs/19_filter/ex/smooth.sv`

**Chạy:** kiểm tra chức năng trước, rồi đến diện tích và độ trễ với giới hạn 4 ns:

```bash
scripts/sim.sh labs/19_filter/ex/smooth.sv
scripts/synth.sh labs/19_filter/ex/smooth.sv 4
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`.

<details>
<summary>Gợi ý 1</summary>

Dạng chuyển vị rất hợp: mỗi điểm ảnh mới được dùng ở dạng x, 4x và 6x, và giữa hai thanh ghi chỉ có một phép cộng. 6x là 4x + 2x.

</details>

<details>
<summary>Gợi ý 2</summary>

Khoảng nghỉ mới là phần khó. Các thanh ghi chứa tổng dở dang chỉ được tiến khi có điểm ảnh mới. Nếu bạn tính 6x sớm hơn một tầng thì bit valid cũng cần thêm một tầng.

</details>

<details>
<summary>Gợi ý 3: chỉ vài điểm đầu sai, lệch 1</summary>

Kết quả nào cũng cần số 8 để làm tròn. Nếu bạn cộng nó ở đầu chuỗi thì những kết quả đầu tiên lại lấy từ các thanh ghi chưa hề được cộng số 8. Sau reset, các thanh ghi đó nên chứa giá trị gì?

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/19_filter/ex/smooth.sv
module smooth (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic       out_valid,
  output logic [7:0] y
);
  logic [7:0]  xr;
  logic        v;
  logic [9:0]  x4;                        // 4 * x
  logic [10:0] x6;                        // 6 * x = 4 * x + 2 * x
  logic [7:0]  x1;
  logic        v1;
  logic [11:0] r1, r2, r3, r4, sum;       // the largest sum is 16 * 255 + 8 = 4088

  assign sum = r1 + x1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {out_valid, v1, v} <= 0;
      {r1, r2, r3, r4}   <= {12'd8, 12'd8, 12'd8, 12'd8};    // the 8 for rounding is inside from the start
    end else begin
      {out_valid, v1, v} <= {v1, v, in_valid};
      if (v1) begin
        r4 <= x1 + 12'd8;
        r3 <= r4 + x4;
        r2 <= r3 + x6;
        r1 <= r2 + x4;
      end
    end

  always_ff @(posedge clk) begin
    xr <= x;
    x1 <= xr;
    x4 <= {xr, 2'b00};
    x6 <= {xr, 2'b00} + {xr, 1'b0};
    if (v1) y <= sum[11:4];
  end
endmodule
```

Chúng tôi được 3543 micromet vuông và 3.99 ns. Số 8 dùng để làm tròn ở đây không tốn gì: nó được cộng ở đầu chuỗi vào một số 8 bit, và sau reset các thanh ghi bắt đầu bằng 8 để bốn đầu ra đầu tiên cũng có nó.

</details>

## Ôn tập thiết kế: phần D

1. "Chúng tôi cần phiên bản nhanh nhất." Trước khi bắt đầu, bạn hỏi gì? (17)
2. Một khối có latency 100 chu kỳ. Như vậy có tệ không? (17, 18)
3. Thiết kế của bạn thiếu 0.3 ns để đạt clock. Đồng nghiệp bảo thêm một tầng pipeline. Bạn kiểm tra điều gì trước? (18)
4. Hai phiên bản có cùng chức năng, một cái lớn bằng nửa cái kia. Cái nào tốn ít năng lượng hơn? (17, 19)
5. Công suất quá cao, và báo cáo cho biết 60% nằm ở clock. Bạn làm gì? (17)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Mỗi giây cần bao nhiêu kết quả, một kết quả được phép mất bao lâu, và clock là bao nhiêu. Nếu phiên bản chậm đã đủ nhanh thì nó mới là phiên bản tốt hơn.
2. Còn tùy ai phải chờ. Với một dòng dữ liệu thì chỉ throughput là quan trọng, và 100 chu kỳ ở 100 MHz là 1 µs. Nếu đầu vào kế tiếp phụ thuộc vào kết quả thì 100 chu kỳ là thảm họa.
3. Xem đó là đường nào, trong PrimeTime hoặc trong báo cáo của Genus. Nếu nó nằm trong một vòng lặp thì thêm thanh ghi sẽ làm thay đổi chức năng. Nếu tầng bên cạnh còn dư thời gian thì chỉ cần dời thanh ghi. Và mọi thứ khác đi kèm phần tử đó cũng phải được làm trễ thêm.
4. Không đo thì không biết được. Nếu cả hai làm cùng các phép tính, năng lượng có thể gần bằng nhau, hoặc cái nhỏ hơn lại tệ hơn.
5. Tìm những thanh ghi cứ nạp giá trị mới dù không ai cần, rồi cho chúng tín hiệu cho phép. Sau đó bật clock gating khi tổng hợp.

</details>

Tiếp theo: [Bài 20, từ thuật toán đến RTL](../05_algorithm_to_rtl/01_method.md), bài đầu tiên của phần E
