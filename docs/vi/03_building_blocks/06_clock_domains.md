<!-- en: d351529 -->
# Bài 16: miền clock

Học xong bài này, bạn biết chuyện gì xảy ra khi tín hiệu đến từ một clock khác, và có ba cách an toàn để đưa nó sang: cho một bit, cho một từ, và cho cả dòng dữ liệu.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/16_clock_domains/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Từ đầu đến giờ, ta chỉ có một clock và mọi tín hiệu đều thay đổi ngay sau cạnh của nó. Chip thật có nhiều clock. Camera mang theo clock riêng, cổng USB có clock khác, còn bộ xử lý chạy nhanh hết mức có thể. Tất cả flip-flop dùng chung một clock tạo thành một miền clock (clock domain). Bài này nói về những sợi dây nối giữa hai miền. Rất nhiều lỗi sinh ra ở đó, mà mô phỏng thông thường không hề cho thấy.

## Flip-flop phân vân

Ở bài 6, bạn đã biết đầu vào của flip-flop phải đứng yên quanh cạnh clock. Khi chỉ có một clock, công cụ tổng hợp lo được chuyện đó. Khi tín hiệu đến từ một clock khác thì không ai lo nổi. Sớm muộn gì nó cũng thay đổi đúng vào cạnh clock.

![Flip-flop lấy mẫu một tín hiệu đang thay đổi](../../03_building_blocks/images/metastable.svg)

*Hình 1. Đầu vào thay đổi đúng lúc clock đi lên. Đầu ra có thể lơ lửng giữa 0 và 1 một lúc rồi mới ngã về một phía. Không ai đoán được là phía nào, hay mất bao lâu.*

Hiện tượng này gọi là metastability (trạng thái lơ lửng). Nhận được giá trị cũ hay giá trị mới thì đều ổn. Cái nguy hiểm là hai cổng đứng sau flip-flop đọc cùng một điện áp lưng chừng mà ra hai kết quả khác nhau. Khi đó máy trạng thái có thể nhảy vào một trạng thái không tồn tại.

Bạn không ngăn được hiện tượng này, nhưng bạn có thể chờ. Càng để lâu, khả năng đầu ra còn phân vân càng giảm rất nhanh. Giải pháp là dùng thêm flip-flop thứ hai, cho flip-flop thứ nhất trọn một chu kỳ clock để quyết định:

![Hai flip-flop nối tiếp](../../03_building_blocks/images/two_flops.svg)

*Hình 2. Bộ đồng bộ (synchronizer). Chỉ có flip-flop thứ hai nhìn vào đầu ra còn phân vân, và nhìn muộn hơn một chu kỳ.*

`labs/16_clock_domains/sync2.sv` rất ngắn:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) {out, first} <= 0;
  else        {out, first} <= {first, in};
```

Nó tốt đến đâu? Thời gian trung bình giữa hai lần hỏng là

e<sup>t / τ</sup> / (T × f<sub>clock</sub> × f<sub>data</sub>)

trong đó t là khoảng thời gian flip-flop có để quyết định, còn τ và T là đặc tính của flip-flop do nhà máy cung cấp. Ta lấy ví dụ τ = T = 0.1 ns, clock 100 MHz, và một tín hiệu thay đổi 10 triệu lần mỗi giây:

| thời gian để quyết định | cứ bao lâu hỏng một lần |
|---|---|
| 1 ns | 0.2 giây |
| 3 ns | 3 năm |
| 9 ns, gần trọn một chu kỳ | 10<sup>26</sup> năm |

Nếu chỉ có một flip-flop và phía sau là logic, có thể chỉ còn lại 1 ns. Có flip-flop thứ hai, bạn được gần trọn chu kỳ. Với clock rất nhanh, người ta dùng ba cái.

Có ba quy tắc cho bộ đồng bộ:

1. `in` phải lấy thẳng từ một flip-flop của miền bên kia. Mạch logic có thể nhấp nháy một lúc trước khi ổn định, và bộ đồng bộ có thể chộp trúng đúng lúc đó.
2. Không ai được dùng `first`, chỉ dùng `out`.
3. Mỗi tín hiệu chỉ được đồng bộ ở một nơi. Hai bộ đồng bộ cho cùng một sợi dây có thể lệch nhau một chu kỳ.

## Vì sao không làm vậy được với một con số

Nếu một bit an toàn với hai flip-flop, thì bộ đếm 4 bit có lẽ cũng an toàn với tám flip-flop. Không phải thế. Các bit của một số đi trên những sợi dây khác nhau và không đến nơi đúng cùng một lúc.

![Các bit của bộ đếm thay đổi lần lượt](../../03_building_blocks/images/skewed_bits.svg)

*Hình 3. Bộ đếm đi từ 13 (1101) sang 14 (1110). Có hai bit thay đổi. Nếu clock bên kia lấy mẫu vào giữa hai lần đổi, nó đọc được 12, một giá trị mà bộ đếm chưa bao giờ có.*

Bây giờ bạn hình dung con số đó là con trỏ ghi của một FIFO. Bên đọc sẽ thấy những phần tử không hề tồn tại.

Mẹo là đếm theo một cách khác, trong đó đi từ số này sang số kế tiếp chỉ có đúng một bit thay đổi. Cách này gọi là mã Gray. Nếu lấy mẫu giữa lúc đang đổi, bạn nhận được số cũ hoặc số mới. Trong code, nó chỉ là một dòng: `gray = bin ^ (bin >> 1)`.

Testbench `tb_gray_count.sv` chạy một bộ đếm bằng một clock và đọc nó bằng clock khác. Các dây trong đó có độ trễ từ 0.1 đến 0.8 ns. Testbench đếm xem con số nhảy sai bao nhiêu lần. Bạn chạy thử:

```bash
scripts/sim.sh labs/16_clock_domains/gray_count.sv
```

```
 0   binary 0000   Gray 0000
 1   binary 0001   Gray 0001
 2   binary 0010   Gray 0011
 3   binary 0011   Gray 0010
 4   binary 0100   Gray 0110
 5   binary 0101   Gray 0111
 6   binary 0110   Gray 0101
 7   binary 0111   Gray 0100
 8   binary 1000   Gray 1100
625.3 ns: binary counter read as 13, then 12
632.7 ns: binary counter read as 12, then 14
825.1 ns: binary counter read as 1, then 0
20000 samples: 1000 wrong jumps in binary, 0 in Gray code
RESULT: PASS
```

Bạn so các dòng liền nhau ở cột bên phải: lúc nào cũng chỉ có đúng một bit thay đổi, kể cả từ 7 sang 8.

Muốn thấy được điều này, chúng tôi phải tự tay thêm độ trễ vào testbench. Trong mô phỏng RTL bình thường, mọi bit thay đổi cùng một thời điểm, và bộ đếm nhị phân trông hoàn hảo. Vì vậy các công ty dùng những công cụ chuyên dò trong code các tín hiệu đi giữa hai clock, và bạn cũng nên đánh dấu mọi chỗ băng qua trong sơ đồ của mình.

## FIFO nằm giữa hai clock

Với một dòng dữ liệu, bạn lấy FIFO của bài 13 và cho mỗi phía một clock riêng. Bản thân dữ liệu không cần bộ đồng bộ: nó được ghi vào bộ nhớ rồi nằm yên ở đó. Chỉ có hai con trỏ phải băng qua, và chúng đi bằng mã Gray.

![FIFO có hai clock](../../03_building_blocks/images/async_fifo.svg)

*Hình 4. Đường nét đứt là ranh giới giữa hai clock. Mỗi phía so con trỏ của mình với một bản sao đã cũ hai chu kỳ của con trỏ bên kia.*

Bạn mở `async_fifo.sv` và tìm ba phần: phía ghi, phía đọc, và chỗ băng qua. Ở chỗ băng qua, mỗi bit của mỗi con trỏ chỉ cần một bộ đồng bộ:

```systemverilog
for (genvar i = 0; i <= A; i++) begin : pointer
  sync2 to_w (.clk(wclk), .rst_n(wrst_n), .in(rgray[i]), .out(rgray_w[i]));
  sync2 to_r (.clk(rclk), .rst_n(rrst_n), .in(wgray[i]), .out(wgray_r[i]));
end
```

Các bản sao thì cũ hơn bản thật. Có sao không? Phía ghi nhìn thấy con trỏ đọc trong quá khứ, nên có thể tưởng FIFO còn đầy trong khi một phần tử vừa rời đi. Khi đó nó chờ thừa hai chu kỳ. Nhưng nó không bao giờ tưởng là còn chỗ khi thật ra đã hết. Phía đọc cũng vậy với trạng thái "rỗng". Cả hai kiểu nhầm đều nghiêng về phía an toàn.

Phép so sánh để biết "đầy" hơi khác bài 13. Trong mã Gray, "đi nhiều hơn một vòng" nghĩa là hai bit cao nhất khác nhau và phần còn lại giống nhau.

Bạn xem trong ModelSim:

```bash
scripts/sim.sh labs/16_clock_domains/async_fifo.sv gui
```

1. Bấm tab `Wave`.
2. Gõ `wave zoom range 30ns 170ns` vào `Transcript` rồi nhấn Enter.
3. Tìm một chỗ `wgray` thay đổi, rồi tìm cùng giá trị đó trong `wgray_r`, bản sao ở phía đọc. Đếm xem ở giữa có bao nhiêu cạnh lên của `rclk`.

![Con trỏ băng sang clock bên kia](../../03_building_blocks/images/async_fifo_wave.png)

*Hình 5. `out_valid` chỉ lên 1 sau khi con trỏ mới đã đi qua bộ đồng bộ.*

Bạn đóng cửa sổ rồi chạy toàn bộ bài kiểm tra. Nó có một phần với bên đọc nhanh và một phần với bên đọc chậm:

```bash
scripts/sim.sh labs/16_clock_domains/async_fifo.sv
```

```
write clock 100 MHz, read clock 152 MHz: 7503 items, 0 errors
write clock 100 MHz, read clock  43 MHz: 10684 items, 0 errors
RESULT: PASS
```

(Con số thứ hai đã gồm cả các phần tử của phần đầu.)

Có thêm một clock thì tốn bao nhiêu? Bạn tổng hợp FIFO một clock và FIFO hai clock:

```bash
scripts/synth.sh labs/13_fifo/fifo.sv labs/16_clock_domains/async_fifo.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fifo               -              10       2659       4.11     232     72
async_fifo         -              10       3289       4.09     268     94
```

Thêm 22 flip-flop và 24% diện tích, dành cho mã Gray và các bộ đồng bộ. Script của chúng tôi báo cho Genus biết hai clock không liên quan gì đến nhau, nên Genus không đo các đường nối giữa chúng. Ở phần G, bạn sẽ tự viết những constraint như vậy.

## Bài tập

### Bài tập 1: an toàn hay không? (trên giấy)

Một đồng nghiệp cho bạn xem năm chỗ băng từ clock a sang clock b. Chỗ nào an toàn? Với những chỗ còn lại, bạn sẽ sửa gì?

1. Đầu ra của một bộ đếm nhị phân 8 bit đi qua tám `sync2`.
2. Một nút bấm đi qua một `sync2`.
3. `a_full && a_enable`, do một cổng trong miền a tạo ra, đi qua một `sync2`.
4. Một từ 32 bit nằm yên trong thanh ghi của miền a. Một bit `ready_to_read` đi qua `sync2`. Khi thấy bit đó, miền b đọc thẳng từ này mà không qua bộ đồng bộ nào.
5. Bit `go` đi qua một `sync2` đến máy trạng thái, và qua một `sync2` khác đến bộ đếm. Cả hai phải bắt đầu trong cùng một chu kỳ.

<details>
<summary>Lời giải</summary>

1. Không an toàn. Nhiều bit có thể thay đổi cùng lúc. Hãy dùng mã Gray hoặc cách ở bài tập 3.
2. An toàn. (Nút vẫn bị nảy, xem bài 7.)
3. Không an toàn. Cổng có thể nhấp nháy trong lúc các đầu vào của nó thay đổi. Bạn đặt một flip-flop dùng clock a sau cổng đó, rồi đồng bộ đầu ra của flip-flop.
4. An toàn, miễn là miền a thật sự không đụng đến từ này cho đến khi b đọc xong. Lúc b nhìn vào, từ đó đã đứng yên từ lâu. Bạn sẽ dựng mạch này ở bài tập 3.
5. Không an toàn. Một bên có thể thấy `go` sớm hơn bên kia một chu kỳ. Hãy dùng một `sync2` rồi nối cả hai vào đầu ra của nó.

</details>

### Bài tập 2: một xung ngắn

**Yêu cầu.** Miền nhanh gửi một xung dài đúng một chu kỳ `clk_a`. Miền chậm b phải thấy được nó. File có sẵn chỉ dùng một `sync2` nên bỏ lỡ phần lớn các xung, vì chúng đã hết trước khi đến cạnh `clk_b` kế tiếp. Bạn cứ chạy nguyên như vậy để xem.

![Xung biến thành một lần thay đổi](../../03_building_blocks/images/toggle.svg)

*Hình 6. Ý tưởng: dùng một mức tín hiệu, mỗi xung thì đảo một lần, nhờ vậy nó đứng yên đủ lâu cho clock chậm. Ở phía bên kia, ta tìm xem khi nào có thay đổi.*

**Quy định.**

- Với mỗi xung ở `in`, `out` bằng 1 trong đúng một chu kỳ `clk_b`.
- Hai xung cách nhau ít nhất 4 chu kỳ `clk_b`.
- Chỉ đầu ra của flip-flop mới được đi vào `sync2`.

**File:** `labs/16_clock_domains/ex/pulse_cross.sv`

**Chạy:**

```bash
scripts/sim.sh labs/16_clock_domains/ex/pulse_cross.sv
```

Testbench gửi 500 xung từ clock 250 MHz sang clock 68 MHz.

**Hoàn thành khi** màn hình hiện `500 pulses sent, 500 cycles with out = 1` và dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Miền a: một flip-flop đảo giá trị khi `in` bằng 1. Miền b: bộ đồng bộ, thêm một flip-flop nhớ giá trị cũ, và một cổng XOR. "Vừa có gì đó thay đổi" chính là mẫu bạn đã học trong bài tập của bài 6.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/16_clock_domains/ex/pulse_cross.sv
// needs: sync2.sv
module pulse_cross (
  input  logic clk_a, rst_a_n,
  input  logic in,
  input  logic clk_b, rst_b_n,
  output logic out
);
  logic level;                           // changes once for every pulse
  logic level_b, old;

  always_ff @(posedge clk_a or negedge rst_a_n)
    if (!rst_a_n) level <= 0;
    else if (in)  level <= ~level;

  sync2 s (.clk(clk_b), .rst_n(rst_b_n), .in(level), .out(level_b));

  always_ff @(posedge clk_b or negedge rst_b_n)
    if (!rst_b_n) old <= 0;
    else          old <= level_b;

  assign out = level_b ^ old;            // a change in either direction
endmodule
```

</details>

### Bài tập 3: chuyển một từ mà không cần FIFO

**Yêu cầu.** Thỉnh thoảng có một từ 16 bit phải đi từ miền a sang miền b, ví dụ một giá trị cài đặt. Dùng cả FIFO thì quá thừa. Bạn hãy dùng một handshake băng qua ranh giới theo cả hai chiều:

1. Miền a cất từ vào một thanh ghi rồi đảo bit `req`.
2. Miền b thấy sự thay đổi sau bộ đồng bộ của mình. Lúc này từ đã đứng yên được một lúc, nên b chép thẳng được.
3. Miền b đảo bit `ack` để trả lời.
4. Miền a thấy câu trả lời sau bộ đồng bộ của mình và sẵn sàng cho từ kế tiếp.

**Quy định.**

- Phía a có `in_valid` và `in_ready` như ở bài 12.
- Phía b đặt `out_valid` bằng 1 trong một chu kỳ cho mỗi từ, cùng lúc với `out_data`.
- Chỉ những bit đơn lẻ mới đi qua `sync2`.
- Mạch phải chạy đúng cả khi `clk_b` nhanh hơn lẫn khi chậm hơn.

**Trước khi viết**, bạn vẽ hai miền với đủ các thanh ghi và ranh giới ở giữa, giống Hình 6. Bên cạnh mỗi thanh ghi, ghi tên clock của nó.

**File:** `labs/16_clock_domains/ex/word_cross.sv`

**Chạy:**

```bash
scripts/sim.sh labs/16_clock_domains/ex/word_cross.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn cần hai bản `sync2`: một bản dùng `clk_b` cho `req`, và một bản dùng `clk_a` cho `ack`. Mỗi từ thì `req` đổi một lần, giống mức tín hiệu ở bài tập 2. `ack` chỉ việc đi theo nó ở phía bên kia.

</details>

<details>
<summary>Gợi ý 2</summary>

Phía a sẵn sàng khi `req` bằng với `ack` đã đồng bộ, nghĩa là từ trước đó đã đến nơi. Phía b có từ mới khi `req` đã đồng bộ khác với `ack` của chính mình.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/16_clock_domains/ex/word_cross.sv
// needs: sync2.sv
module word_cross (
  input  logic        clk_a, rst_a_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] in_data,
  input  logic        clk_b, rst_b_n,
  output logic        out_valid,
  output logic [15:0] out_data
);
  logic [15:0] hold;                     // the word waits here and doesn't move
  logic req,   ack_a;                    // req changes: there is a new word
  logic req_b, ack;                      // ack follows req: side b has it

  assign in_ready = (req == ack_a);      // both equal: the last word has arrived

  always_ff @(posedge clk_a or negedge rst_a_n)
    if (!rst_a_n)                  req <= 0;
    else if (in_valid && in_ready) req <= ~req;

  always_ff @(posedge clk_a)
    if (in_valid && in_ready) hold <= in_data;

  sync2 to_b (.clk(clk_b), .rst_n(rst_b_n), .in(req), .out(req_b));
  sync2 to_a (.clk(clk_a), .rst_n(rst_a_n), .in(ack), .out(ack_a));

  always_ff @(posedge clk_b or negedge rst_b_n)
    if (!rst_b_n) begin
      ack       <= 0;
      out_valid <= 0;
    end else begin
      ack       <= req_b;
      out_valid <= (req_b != ack);       // a change: take the word
    end

  always_ff @(posedge clk_b)
    if (req_b != ack) out_data <= hold;
endmodule
```

Mỗi từ phải đi rồi về nên cách này chậm: trong bài kiểm tra của chúng tôi, khi `clk_b` nhanh hơn thì khoảng bốn chu kỳ `clk_a` được một từ, khi chậm hơn thì mười một chu kỳ. FIFO chuyển được tới một từ mỗi chu kỳ. Bù lại, khối này chỉ chiếm 1137 micromet vuông, bằng một phần ba FIFO, dù từ rộng gấp đôi.

</details>

## Ôn tập thiết kế: phần C

1. Có người đề nghị dùng một khối có `start` và `done` cho dòng dữ liệu video. Bạn hỏi gì? (11, 12)
2. Một thiết kế qua hết mọi bài kiểm tra, nhưng trong phòng lab cứ khoảng một giờ lại mất một phần tử. Bạn xem hai chỗ nào trước tiên? (12, 13, 16)
3. Đồng nghiệp muốn một FIFO 1000 ô, vì bên nhận thỉnh thoảng chậm. Bạn muốn biết thêm điều gì? (13, 14)
4. Một khối đọc dữ liệu từ bộ nhớ, và kết quả nào cũng lệch một vị trí. Bạn nghi ngờ điều gì? (14)
5. Báo cáo timing cho thấy một đường dài 20 cổng đi ngược qua toàn bộ pipeline. Đó là gì, và bạn làm được gì? (12)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Khối này mất bao lâu, và có thể có dữ liệu mới đến trước `done` không. Với `start` và `done`, dữ liệu kế tiếp phải chờ cái trước xong. Với một dòng dữ liệu, dùng valid và ready ở cả hai phía sẽ hợp hơn.
2. Thứ nhất là các handshake: có gì thay đổi trong lúc `valid` bằng 1 mà `ready` bằng 0 không, hay có ghi vào FIFO đang đầy không? Thứ hai là mọi tín hiệu đi giữa hai clock. Cả hai loại lỗi chỉ lộ ra khi gặp những tổ hợp thời gian hiếm có.
3. Tốc độ trung bình của hai bên, độ dài của đợt dồn dài nhất, và độ dài khoảng nghỉ sau nó. Nếu tính trung bình bên nhận đã quá chậm thì 1000 ô cũng vô ích. Nếu thật sự cần 1000 ô thì nên dùng SRAM thay cho flip-flop.
4. Dữ liệu đến sau địa chỉ một chu kỳ, và có một bit điều khiển hoặc bộ đếm đi kèm chưa được làm trễ theo.
5. Đó là tín hiệu `ready`, đi từ khối cuối về khối đầu mà không qua thanh ghi nào. Bạn đặt một `skid` vào khoảng giữa.

</details>

Tiếp theo: [Bài 17, throughput, latency, diện tích và công suất](../../04_trade_offs/01_trade_offs.md), bài đầu tiên của phần D
