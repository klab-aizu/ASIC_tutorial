<!-- en: 998f108 -->
# Bài 14: bộ nhớ

Học xong bài này, bạn biết một bộ nhớ giá bao nhiêu, vì sao nó trả lời muộn một chu kỳ, và thiết kế thế nào để thích ứng với điều đó.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/14_memories/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Trong các accelerator, phần lớn diện tích và công suất dành cho việc cất và chuyển các con số. Một bức ảnh, trọng số của mạng nơ-ron, vài dòng gần nhất của ảnh: tất cả đều phải nằm ở đâu đó. Bạn có hai cách lưu trữ để chọn.

## Thanh ghi có địa chỉ

Bạn đã dùng cách thứ nhất trong FIFO: một mảng flip-flop. `labs/14_memories/regfile.sv` có một cổng ghi và hai cổng đọc, giống register file (tập thanh ghi) của bộ xử lý:

```systemverilog
logic [W-1:0] mem [0:N-1];

always_ff @(posedge clk)
  if (we) mem[waddr] <= wdata;

assign rdata1 = mem[raddr1];
assign rdata2 = mem[raddr2];
```

`mem[raddr1]` trông rất vô hại, nhưng đó là một multiplexer có N đầu vào, mỗi đầu vào rộng 16 bit. Bạn đoán xem trong diện tích này, bao nhiêu dành cho việc lưu trữ và bao nhiêu cho các cổng đọc ghi. Sau đó tổng hợp với 8 đến 64 từ, mỗi từ 16 bit:

```bash
scripts/synth.sh labs/14_memories/regfile.sv N=8 N=16 N=32 N=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
regfile            N=8            10       5074       2.99     463    128
regfile            N=16           10      10454       3.56     933    256
regfile            N=32           10      20507       3.14    1878    512
regfile            N=64           10      40833       3.48    3745   1024
```

Mỗi bit tốn khoảng 40 micromet vuông. Để biết chúng dùng vào đâu, bạn in danh sách các cổng của phiên bản 16 từ:

```bash
cat work/synth/regfile_N16_10/gates.rpt
```

Ở cuối danh sách có dòng `sequential` chiếm 49% diện tích. Đó là các flip-flop. Nửa còn lại là các multiplexer, nằm trước và sau flip-flop. Cứ thêm một cổng đọc là thêm một multiplexer lớn nữa.

Ưu điểm của loại này: bạn muốn bao nhiêu cổng cũng được, và dữ liệu có ngay trong cùng chu kỳ.

## SRAM

Khi cần nhiều hơn vài nghìn bit, chip dùng SRAM. Nó không được ghép từ cell chuẩn. Một công cụ hoặc nhà máy cung cấp SRAM thành một khối hoàn chỉnh có layout riêng, gọi là macro. Mỗi bit chỉ cần sáu transistor, và mọi bit dùng chung phần logic bao quanh.

Đổi lại, cách dùng bị giới hạn. Một SRAM đơn giản chỉ có một cổng, nên mỗi chu kỳ nó hoặc ghi, hoặc đọc một từ. Việc đọc còn cần một cạnh clock: bạn đưa địa chỉ trước cạnh clock, và dữ liệu có sau cạnh đó.

`ram.sv` hoạt động đúng như vậy:

```systemverilog
always_ff @(posedge clk)
  if (en) begin
    if (we) mem[addr] <= wdata;
    else    rdata     <= mem[addr];
  end
```

![Đọc từ SRAM](../../03_building_blocks/images/ram_wave.svg)

*Hình 1. Địa chỉ 3 đã có sẵn ở cạnh nét đứt đầu tiên. `mem[3]` đi ra sau cạnh đó, trong khi địa chỉ đã chuyển sang 4.*

Bạn chạy bài kiểm tra nhỏ này, nó ghi hai con số rồi đọc lại. Mỗi dòng cho thấy các dây trong một chu kỳ:

```bash
scripts/sim.sh labs/14_memories/ram.sv
```

```
 12 ns   en 1  we 1  addr  3  wdata  33 | rdata   x   write 33 to address 3
 22 ns   en 1  we 1  addr  4  wdata  44 | rdata   x   write 44 to address 4
 32 ns   en 1  we 0  addr  3  wdata   0 | rdata   x   ask for address 3
 42 ns   en 1  we 0  addr  4  wdata   0 | rdata  33   ask for address 4, the answer from 3 is here
 52 ns   en 0  we 0  addr  0  wdata   0 | rdata  44   ask for nothing, the answer from 4 is here
 62 ns   en 0  we 0  addr  0  wdata   0 | rdata  44   rdata keeps its value
```

Ở dòng 42 ns, `addr` và `rdata` thuộc về hai câu hỏi khác nhau. Đây là nguồn lỗi phổ biến nhất khi làm việc với bộ nhớ.

## Flip-flop hay SRAM

Nếu bạn đưa `ram.sv` cho Genus, nó sẽ dựng bộ nhớ bằng flip-flop, vì ngoài ra nó không có gì khác. Ta xem cách đó tốn bao nhiêu với các từ 8 bit (cái lớn nhất mất vài phút):

```bash
scripts/synth.sh labs/14_memories/ram.sv N=16 N=64 N=256 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
ram                N=16           10       4748       2.62     409    136
ram                N=64           10      18361       3.41    1616    520
ram                N=256          10      71684       4.03    6122   2056
```

Tức là 35 micromet vuông mỗi bit, chưa kể dây nối. PDK SKY130 có một macro SRAM gồm 1024 từ, mỗi từ 8 bit. Kích thước của nó là 455 × 446 micromet, tức 203000 micromet vuông, đã gồm mọi thứ bên trong. Tính ra 25 micromet vuông mỗi bit.

| bộ nhớ rộng 8 bit | flip-flop | macro SRAM |
|---|---|---|
| 16 từ | 4748 | 203000 |
| 256 từ | 71684 | 203000 |
| 1024 từ | khoảng 287000 (4 × 256 từ) | 203000 |

Macro có kích thước cố định, dù bạn dùng hết hay không. Ở đây hai bên bằng nhau ở khoảng 700 từ. Macro này do một công cụ mã nguồn mở tạo ra và khá lớn. Với bộ nhớ của nhà máy thương mại, bạn chuyển sang SRAM sớm hơn nhiều. Cách quyết định thì vẫn vậy: hỏi kích thước của macro rồi so sánh.

Macro còn tiết kiệm công suất. Mỗi chu kỳ nó chỉ động đến một từ, trong khi hàng nghìn flip-flop thì cái nào cũng nhận clock.

## Làm việc với câu trả lời đến muộn

Ta lấy một bài toán mẫu: cộng tất cả các số trong bộ nhớ. Trong phần mềm, đó là một vòng lặp. Trong phần cứng, bộ đếm địa chỉ cứ chạy, còn dữ liệu đi theo sau một chu kỳ.

![Bit điều khiển đi mất cùng thời gian với dữ liệu](../../03_building_blocks/images/ram_delay.svg)

*Hình 2. Khi dữ liệu đến muộn một chu kỳ, bit điều khiển đi kèm cũng phải muộn một chu kỳ.*

Tổng không được cộng ở chu kỳ địa chỉ đi ra, mà phải cộng ở chu kỳ tiếp theo. Vì vậy `sum_ram.sv` cho bit `reading` đi qua một flip-flop. Thứ đi ra là `valid`, bằng 1 đúng vào lúc `rdata` dùng được.

```systemverilog
valid <= reading;                    // the delay of the memory, copied for the control bits
last  <= reading && (raddr == N - 1);
done  <= last;
...
else if (valid) sum <= sum + rdata;
```

Trong mọi pipeline ở phần D, bạn sẽ dùng lại mẫu này: dữ liệu trễ bao nhiêu thì cho bit điều khiển trễ bấy nhiêu. Nhờ thế bạn không phải đếm chu kỳ trong đầu. Chạy bài kiểm tra:

```bash
scripts/sim.sh labs/14_memories/sum_ram.sv
```

```
16 numbers in 18 cycles, sum = 4080
RESULT: PASS
```

16 số mất 18 chu kỳ, hai chu kỳ dư là độ trễ ở đầu và ở cuối. Với 1000 số thì sẽ là 1002. Độ trễ chỉ tốn thời gian một lần, sau đó mỗi chu kỳ đều có một số. Muốn nhìn tận mắt, bạn thêm `gui` rồi xem `raddr`, `rdata`, `valid` và `sum`.

## Bài tập

### Bài tập 1: lên kế hoạch cho bộ nhớ (trên giấy)

Một accelerator cần chứa bức ảnh 64 × 64 điểm, mỗi điểm 8 bit. Bạn dùng các con số trong bài này: flip-flop tốn 35 micromet vuông mỗi bit, macro có 1024 từ 8 bit và chiếm 203000 micromet vuông.

1. Bức ảnh có bao nhiêu bit, và bộ nhớ làm bằng flip-flop lớn bao nhiêu?
2. Cần bao nhiêu macro, và tổng cộng chúng lớn bao nhiêu?
3. Nếu mỗi chu kỳ đọc một từ thì đọc hết các điểm ảnh mất bao nhiêu chu kỳ? Bộ lọc có thể xử lý bốn điểm cùng lúc. Bạn nối các macro thế nào để nó có đủ bốn điểm?
4. Trong câu 3, nếu lúc nào cũng cần bốn điểm liền nhau trên một dòng thì những điểm nào phải nằm ở các macro khác nhau?

<details>
<summary>Lời giải</summary>

1. 4096 × 8 = 32768 bit, khoảng 1.15 triệu micromet vuông. Như vậy là hơn một milimet vuông.
2. Bốn macro, khoảng 812000 micromet vuông.
3. 4096 chu kỳ, cộng thêm một cho độ trễ. Bạn đặt bốn macro cạnh nhau và đưa cho tất cả cùng một địa chỉ. Mỗi macro cho ra một điểm, vậy chỉ còn 1024 chu kỳ. Diện tích không đổi. Người thiết kế gọi cách này là banking (chia ngăn).
4. Các điểm 0, 1, 2, 3 phải nằm ở macro 0, 1, 2, 3, điểm 4 lại ở macro 0, và cứ thế tiếp tục. Hai bit thấp nhất của số thứ tự điểm ảnh chọn macro, phần còn lại là địa chỉ. Nếu bạn đặt các điểm từ 0 đến 1023 vào macro đầu tiên thì bốn điểm liền nhau đều nằm chung một macro, và bạn lại quay về một điểm mỗi chu kỳ.

</details>

### Bài tập 2: register file cho bộ xử lý

**Yêu cầu.** Tám thanh ghi 16 bit, một cổng ghi và hai cổng đọc. File có sẵn là một register file bình thường, còn thiếu hai điều mà bộ xử lý thật cần:

- Thanh ghi 0 luôn đọc ra 0, và ghi vào đó không có tác dụng gì. Các chương trình dùng đến nó rất thường xuyên.
- Khi một thanh ghi vừa được ghi vừa được đọc trong cùng chu kỳ, cổng đọc phải cho ra giá trị mới `wdata`, không phải giá trị cũ.

Ví dụ, khi thanh ghi 5 đang chứa 100:

| `we` | `waddr` | `wdata` | `raddr1` | `rdata1` trong cùng chu kỳ |
|---|---|---|---|---|
| 0 | 5 | 777 | 5 | 100 |
| 1 | 5 | 777 | 5 | 777 |
| 1 | 0 | 777 | 0 | 0 |

**Quy định.** Hai cổng đọc hoạt động giống nhau. Việc đọc không cần cạnh clock.

**File:** `labs/14_memories/ex/regfile_bypass.sv`

**Chạy:**

```bash
scripts/sim.sh labs/14_memories/ex/regfile_bypass.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Mỗi cổng đọc có ba trường hợp: địa chỉ bằng 0, địa chỉ trùng với ô đang được ghi, hoặc địa chỉ khác. Trường hợp nào phải xét trước? Bạn xem lại dòng cuối của bảng.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/14_memories/ex/regfile_bypass.sv
module regfile_bypass (
  input  logic        clk,
  input  logic        we,
  input  logic [2:0]  waddr,
  input  logic [15:0] wdata,
  input  logic [2:0]  raddr1, raddr2,
  output logic [15:0] rdata1, rdata2
);
  logic [15:0] mem [0:7];

  always_ff @(posedge clk)
    if (we) mem[waddr] <= wdata;

  always_comb begin
    if (raddr1 == 0)                  rdata1 = 0;          // this one first
    else if (we && waddr == raddr1)   rdata1 = wdata;      // the new value isn't in mem yet
    else                              rdata1 = mem[raddr1];

    if (raddr2 == 0)                  rdata2 = 0;
    else if (we && waddr == raddr2)   rdata2 = wdata;
    else                              rdata2 = mem[raddr2];
  end
endmodule
```

Đường đi thẳng từ `wdata` ra đầu ra được gọi là bypass hoặc forwarding. Nó làm register file chậm đi một chút, vì giờ đây `wdata` chạy xuyên qua luôn.

</details>

### Bài tập 3: một độ trễ dài

**Yêu cầu.** Bạn làm một khối giữ chậm các mẫu lại N vị trí, ở đây là 64. Bộ lọc và hiệu ứng tiếng vang cần khối này. Cách dễ là một chuỗi 64 thanh ghi như trong `delay_ff.sv`. Khi đó cứ mỗi mẫu là cả 512 bit đều phải dời. Bạn hãy dùng bộ nhớ thay vào: các mẫu nằm yên tại chỗ, chỉ có địa chỉ là chạy.

![Bộ đệm vòng](../../03_building_blocks/images/circle_buffer.svg)

*Hình 3. Bộ nhớ là một vòng tròn. Ô mà mẫu mới sắp vào đang chứa mẫu cũ nhất.*

**Quy định.**

- Dùng module `ram2` trong `ex/ram2.sv`. Module này có một cổng đọc và một cổng ghi. Nếu cả hai dùng cùng địa chỉ trong một chu kỳ, cổng đọc cho ra giá trị cũ.
- Một mẫu chỉ được tính khi `en` bằng 1. Khi `en` bằng 0 thì không có gì thay đổi.
- Sau một cạnh clock có `en` = 1, `out` là mẫu đã đến trước mẫu mới nhất 64 mẫu.
- Trong 64 mẫu đầu tiên, `out` là gì cũng được.

**Trước khi viết**, bạn chạy thử trên giấy với N = 4 và các mẫu 10, 20, 30, 40, 50, 60. Ghi ra nội dung bốn ô sau mỗi mẫu. Khi số 50 đến, bạn phải đọc ô nào?

**File:** `labs/14_memories/ex/delay_ram.sv`

**Chạy:**

```bash
scripts/sim.sh labs/14_memories/ex/delay_ram.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Một bộ đếm là đủ, dùng làm địa chỉ cho cả đọc lẫn ghi. Nếu đầu ra sớm hoặc muộn một mẫu, bạn hãy nghĩ xem `rdata` chứa gì sau cạnh clock: đó là giá trị nằm trong bộ nhớ trước cạnh clock ấy.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/14_memories/ex/delay_ram.sv
// needs: ram2.sv
module delay_ram #(parameter W = 8, N = 64) (
  input  logic         clk, rst_n,
  input  logic         en,
  input  logic [W-1:0] in,
  output logic [W-1:0] out
);
  logic [$clog2(N)-1:0] place;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  place <= 0;
    else if (en) place <= (place == N - 1) ? 0 : place + 1;

  // Read the old sample from the place where the new one goes
  ram2 #(W, N) mem (.clk, .we(en), .waddr(place), .wdata(in), .re(en), .raddr(place), .rdata(out));
endmodule
```

Làm vậy có đáng không? Bạn tổng hợp cả hai phiên bản bằng `scripts/synth.sh labs/14_memories/delay_ff.sv labs/14_memories/ex/delay_ram.sv 10`:

```
design             param    limit ns   area um2   delay ns   cells    FFs
delay_ff           -              10      14804       2.17    1040    512
delay_ram          -              10      18444       3.84    1601    526
```

Khi bộ nhớ làm bằng flip-flop, phiên bản khéo léo lại lớn hơn, vì nó cần multiplexer còn chuỗi thanh ghi thì không. Vậy với 64 mẫu, chuỗi thanh ghi nhỏ hơn. Bù lại, phiên bản dùng bộ nhớ chỉ động đến 8 bit cho mỗi mẫu thay vì 512 bit, nên tiết kiệm công suất. Và khi cần giữ chậm 1000 mẫu, nó nằm gọn trong một macro SRAM. Lúc đó chuỗi thanh ghi sẽ lớn gấp 16 lần, khoảng 237000 micromet vuông, so với 203000 của macro.

</details>

Tiếp theo: [Bài 15, bộ phân xử](05_arbiters.md)
