<!-- en: 2ccfd34 -->
# Bài 6: flip-flop và clock

Học xong bài này, bạn biết thanh ghi thật sự làm gì ở cạnh clock, clock có thể nhanh đến đâu, và vì sao `<=` khác với `=`.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/06_flip_flops/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Ở phần A, hầu hết mạch đều là mạch tổ hợp: đầu ra chạy theo đầu vào và không có gì được ghi nhớ. Từ bài này, mạch bắt đầu có quá khứ. Toàn bộ quá khứ đó được lưu trong một loại cell duy nhất.

## Flip-flop

Flip-flop có đầu vào dữ liệu `d`, đầu vào clock và đầu ra `q`. Ở cạnh lên của clock, flip-flop nhìn vào `d` rồi đưa giá trị đó ra `q`. Sau đó `d` có đổi thế nào cũng mặc kệ, cho đến cạnh lên tiếp theo.

![q nhận giá trị của d ở mỗi cạnh lên](../../02_time_and_state/images/sampling.svg)

*Hình 1. Các đường nét đứt là cạnh lên. `q` chỉ thay đổi ở những chỗ đó. Xung ngắn của `d` nằm giữa hai cạnh bị bỏ qua.*

Viết bằng SystemVerilog:

```systemverilog
always_ff @(posedge clk)
  q <= d;
```

Nếu `d` và `q` rộng tám bit thì bạn có tám flip-flop dùng chung một clock. Đó là một thanh ghi.

Ở bài 2 bạn cũng đã gặp latch. Khi tín hiệu cho phép bằng 1, latch để dữ liệu đi thẳng qua, nên đầu ra có thể thay đổi giữa chu kỳ. Điều đó làm việc kiểm tra timing rất khó, và trong khóa học này, cứ thấy latch là có lỗi.

## Thanh ghi dùng hằng ngày

`labs/06_flip_flops/register.sv` có thêm hai đầu vào:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)  q <= 0;
  else if (en) q <= d;
```

`rst_n` là reset. Khi vừa bật nguồn, mỗi flip-flop có một giá trị nào đó mà không ai biết trước. Reset đưa tất cả về một trạng thái đã biết. Đuôi `_n` nghĩa là tích cực mức thấp: 0 là reset, 1 là hoạt động bình thường. Vì `negedge rst_n` có mặt ở dòng đầu nên reset có tác dụng ngay lập tức, không cần chờ cạnh clock.

`en` là tín hiệu cho phép (enable). Khi `en` bằng 0, không dòng nào trong khối ghi vào `q`, nên `q` giữ nguyên giá trị. Trong khối tổ hợp, viết như vậy sẽ sinh ra latch. Ở đây thì không sao, vì flip-flop vốn giữ được giá trị.

![Thanh ghi có enable và reset](../../02_time_and_state/images/enable.svg)

*Hình 2. Enable trở thành một multiplexer đặt trước flip-flop: lấy giá trị mới, hoặc lấy lại chính đầu ra của mình.*

Testbench `tb_register.sv` thay đổi các đầu vào ở những thời điểm định sẵn. Bạn hãy che cột cuối của bảng bên dưới, tự tính `q` cho từng dòng, rồi chạy thử:

```bash
scripts/sim.sh labs/06_flip_flops/register.sv
```

```
time   rst_n en   d |   q
  0 ns   1   0    0 |   x
  2 ns   0   0    0 |   0
 12 ns   1   0   11 |   0
 22 ns   1   1   11 |   0
 25 ns   1   1   11 |  11
 32 ns   1   1   22 |  11
 35 ns   1   1   22 |  22
 42 ns   1   0   33 |  22
 58 ns   0   0   33 |   0
```

Các cạnh lên nằm ở 5, 15, 25 ns và cứ thế tiếp tục. Lúc 0 ns, `q` là `x`, cách chương trình mô phỏng nói "không biết". Reset ở 2 ns xóa về 0, dù quanh đó không có cạnh clock nào. Ở 45 và 55 ns còn hai cạnh lên nữa, nhưng `en` đang bằng 0 nên số 33 không bao giờ vào được.

Có phải thanh ghi nào cũng cần reset không? Những thanh ghi dùng để điều khiển thì cần, ví dụ trạng thái, bộ đếm và bit valid. Thanh ghi chỉ chứa dữ liệu có thể bỏ reset, miễn là có một bit valid cho biết khi nào dữ liệu dùng được. Bỏ đi thì mạch nhỏ hơn một chút. Khi chưa chắc, bạn cứ cho reset vào.

## <= và =

Đây là ba thanh ghi nối tiếp, viết theo hai cách:

```systemverilog
always_ff @(posedge clk) begin        always_ff @(posedge clk) begin
  a <= in;                              a = in;
  b <= a;                               b = a;
  c <= b;                               c = b;
end                                   end
```

Bên trái là `shift_good.sv`, bên phải là `shift_bad.sv`. Testbench dưới đây gửi các số từ 1 đến 5 vào cả hai. Trước khi chạy, bạn ghi ra dự đoán của mình: ở dòng cuối, `c` bên trái và `c` bên phải sẽ bằng bao nhiêu?

```bash
scripts/sim.sh labs/06_flip_flops/tb_shift.sv
```

```
         with <=        with =
in |   a   b   c  |   a   b   c
 1 |   1   0   x  |   1   1   1
 2 |   2   1   0  |   2   2   2
 3 |   3   2   1  |   3   3   3
 4 |   4   3   2  |   4   4   4
 5 |   5   4   3  |   5   5   5
```

Ở bên trái, mỗi chu kỳ con số tiến thêm một thanh ghi. Ở bên phải, nó xuất hiện ở cả ba thanh ghi cùng một lúc.

![Ba thanh ghi nối tiếp, và ba bản sao](../../02_time_and_state/images/shift_registers.svg)

*Hình 3. Hai mạch mà hai khối code trên mô tả.*

`=` hoạt động như trong C: `a` nhận giá trị mới, và dòng kế tiếp dùng luôn giá trị mới đó. `<=` hoạt động như phần cứng: ở cạnh clock, mọi vế phải được đọc trước, sau đó tất cả thanh ghi cùng thay đổi. Phép đổi chỗ ở bài 1 chạy được cũng nhờ vậy.

Quy tắc rất ngắn, nhớ rồi thì không bao giờ phải nghĩ lại nữa:

- Trong `always_ff`, viết `<=`.
- Trong `always_comb` và `assign`, viết `=`.
- Mỗi tín hiệu chỉ được ghi từ một khối duy nhất.

## Clock nhanh được đến đâu

Giữa hai cạnh clock, tín hiệu rời một flip-flop, đi qua phần logic, và phải đến flip-flop tiếp theo kịp giờ. Kịp giờ ở đây nghĩa là sớm hơn cạnh clock một chút:

![d phải đứng yên quanh cạnh clock](../../02_time_and_state/images/setup_hold.svg)

*Hình 4. `d` phải đứng yên trong thời gian setup trước cạnh clock và thời gian hold sau cạnh clock. Nếu `d` thay đổi trong khoảng này, flip-flop có thể lấy giá trị cũ, lấy giá trị mới, hoặc mất một lúc mới ngã về một bên.*

Vậy một chu kỳ clock phải đủ chỗ cho ba thứ: flip-flop gửi, phần logic, và thời gian setup của flip-flop nhận. `add_path.sv` gồm các thanh ghi, một bộ cộng 16 bit, rồi lại một thanh ghi. Bạn tổng hợp với ba giới hạn thời gian:

```bash
scripts/synth.sh labs/06_flip_flops/add_path.sv 20 3 2
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
add_path           -              20       1271      13.70      65     48
add_path           -               3       1503       2.99     152     48
add_path           -               2       2013       2.09     239     48
```

In báo cáo timing của dòng đầu tiên:

```bash
cat work/synth/add_path_20/timing.rpt
```

Trong bảng ở cuối báo cáo, mục đầu tiên có độ trễ là flip-flop (`dfxtp`, 544 ps), sau đó là 16 cell của bộ cộng. Thời gian setup nằm ở phần đầu báo cáo, dòng `Setup:- 294`. Ghép lại ta có:

![Ba phần của một chu kỳ clock](../../02_time_and_state/images/reg_path.svg)

*Hình 5. Đường tín hiệu ở dòng đầu. Sau cạnh clock 0.54 ns, flip-flop thứ nhất có đầu ra. Bộ cộng mất 12.86 ns. Kết quả phải có mặt ở flip-flop tiếp theo 0.29 ns trước cạnh clock.*

Chu kỳ ngắn nhất là 13.70 ns, tương ứng tần số 1 / 13.70 ns = 73 MHz. Với giới hạn 3 ns, Genus dựng bộ cộng nhanh hơn, và cũng đoạn code đó chạy được 334 MHz. Ở 2 ns thì mạch không đạt. Với thiết kế có thanh ghi, cột `delay` luôn gồm đủ cả ba phần, nên bạn có thể đọc nó như chu kỳ clock ngắn nhất.

Bạn nhìn lại dòng thứ ba. Mỗi chu kỳ có khoảng 0.8 ns dành cho flip-flop. Nếu cắt đường tín hiệu thành những đoạn ngày càng ngắn, bạn sẽ phải trả khoản này hết lần này đến lần khác. Ta sẽ quay lại chuyện này khi học pipeline ở bài 18.

Còn thời gian hold thì sao? Lỗi hold xảy ra khi dữ liệu đến quá sớm: giữa hai flip-flop không có logic nào, mà clock lại đến flip-flop thứ hai muộn hơn. Chuyện này phụ thuộc vào dây nối, nên công cụ place and route sẽ lo bằng cách chèn thêm những đoạn trễ nhỏ. Nếu đường tín hiệu quá chậm, bạn luôn cứu được bằng cách chạy clock chậm lại. Còn lỗi hold thì clock chậm đến mấy cũng không hết, và con chip coi như bỏ.

## Bài tập

### Bài tập 1: tần số cao nhất (trên giấy)

Phần logic giữa hai thanh ghi mất 4.2 ns. Như ở Hình 5, flip-flop cần 0.54 ns sau cạnh clock, và thời gian setup là 0.29 ns.

1. Chu kỳ clock ngắn nhất là bao nhiêu, và ứng với tần số nào? (Tần số tính bằng MHz = 1000 / chu kỳ tính bằng ns.)
2. Bạn đặt thêm một thanh ghi vào đúng giữa phần logic, để mỗi nửa mất 2.1 ns. Bây giờ tần số là bao nhiêu?
3. Vì sao tần số không tăng gấp đôi?

<details>
<summary>Lời giải</summary>

1. 4.2 + 0.54 + 0.29 = 5.03 ns, tức 199 MHz.
2. 2.1 + 0.83 = 2.93 ns, tức 341 MHz, nhanh hơn 1.7 lần.
3. Phần logic đã giảm một nửa, nhưng mỗi nửa vẫn phải chịu đủ 0.83 ns của flip-flop.

</details>

### Bài tập 2: nhận biết nút vừa được bấm

**Yêu cầu.** Đầu vào `button` bằng 1 suốt thời gian có người giữ nút, có thể kéo dài hàng nghìn chu kỳ clock. Đầu ra `rise` chỉ được bằng 1 trong đúng một chu kỳ, vào lúc `button` đi từ 0 lên 1.

| chu kỳ | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `button` | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| `rise` | 0 | 0 | 1 | 0 | 0 | 0 | 1 |

`rise` phải lên trong cùng chu kỳ với sự thay đổi, không trễ một chu kỳ. Reset `rst_n` hoạt động như trong `register.sv`.

**File:** `labs/06_flip_flops/ex/edge_detect.sv`

**Chạy:**

```bash
scripts/sim.sh labs/06_flip_flops/ex/edge_detect.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Muốn biết một thứ vừa thay đổi, bạn phải nhớ trước đó nó ra sao. Hãy dùng một flip-flop tên `old`, lấy giá trị `button` ở mỗi cạnh clock. Sau đó viết một dòng `assign`: nhìn vào `button` và `old`, khi nào thì `rise` bằng 1?

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/06_flip_flops/ex/edge_detect.sv
module edge_detect (
  input  logic clk,
  input  logic rst_n,
  input  logic button,
  output logic rise
);
  logic old;                       // the button one cycle ago

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) old <= 0;
    else        old <= button;

  assign rise = button & ~old;
endmodule
```

Mẫu này nên thuộc lòng. Hễ cần biết "vừa có gì đó thay đổi" thì bạn dùng một flip-flop giữ giá trị cũ và một phép so sánh. (Nút bấm thật không chạy theo nhịp clock của bạn, nên phía trước còn cần thêm hai flip-flop nữa. Đó là chuyện của bài 16.)

</details>

### Bài tập 3: làm sạch tín hiệu nhiễu

**Yêu cầu.** Đầu vào `noisy` thỉnh thoảng nhảy lung tung trong chốc lát. Đầu ra `clean` chỉ thay đổi khi đầu vào giống nhau ở ba cạnh clock liên tiếp:

- ba lần liền bằng 1: `clean` thành 1,
- ba lần liền bằng 0: `clean` thành 0,
- mọi trường hợp khác: `clean` giữ nguyên.

| cạnh clock | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| `noisy` ở cạnh đó | 1 | 0 | 1 | 1 | 1 | 0 | 0 | 0 |
| `clean` sau cạnh đó | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 0 |

`clean` thay đổi ngay ở cạnh lấy mẫu thứ ba. Sau reset, `clean` bằng 0, và các mẫu trước đó được coi là 0.

**File:** `labs/06_flip_flops/ex/three_ones.sv`

**Chạy:**

```bash
scripts/sim.sh labs/06_flip_flops/ex/three_ones.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Bạn đã dùng bao nhiêu flip-flop? Kiểm tra bằng lệnh:

```bash
scripts/synth.sh labs/06_flip_flops/ex/three_ones.sv
```

<details>
<summary>Gợi ý</summary>

Bạn nhớ hai mẫu gần nhất trong `logic [1:0] old;`. Mẫu thứ ba chính là giá trị đang có ở đầu vào. `{old, noisy}` ghép cả ba lại cạnh nhau để bạn so với `3'b111`. Muốn đẩy mẫu mới vào, bạn viết `old <= {old[0], noisy};`

</details>

<details>
<summary>Lời giải</summary>

Ba flip-flop: hai mẫu cũ và đầu ra.

```systemverilog
// labs/06_flip_flops/ex/three_ones.sv
module three_ones (
  input  logic clk,
  input  logic rst_n,
  input  logic noisy,
  output logic clean
);
  logic [1:0] old;                 // the two samples before

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      old   <= 0;
      clean <= 0;
    end else begin
      old <= {old[0], noisy};
      if ({old, noisy} == 3'b111)      clean <= 1;
      else if ({old, noisy} == 3'b000) clean <= 0;
    end
endmodule
```

Nếu bạn dùng ba flip-flop cho các mẫu và một cho `clean`, đầu ra sẽ thay đổi trễ một chu kỳ và testbench sẽ báo sai. Lệch một chu kỳ là loại lỗi hay gặp nhất. Vẽ các cạnh clock ra giấy sẽ giúp bạn tránh được.

</details>

Tiếp theo: [Bài 7, bộ đếm và thanh ghi dịch](02_counters.md)
