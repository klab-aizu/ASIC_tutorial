<!-- en: 998f108 -->
# Bài 13: FIFO

Học xong bài này, bạn làm được một hàng đợi giữa hai khối, tính được hàng đợi cần dài bao nhiêu, và biết kiểm tra nó cho đúng cách.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/13_fifo/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Với valid và ready, bên gửi nhanh phải chờ bên nhận chậm. Nhưng có những bên gửi không chờ được. Camera cứ gửi điểm ảnh, dù bạn đã sẵn sàng hay chưa. Nếu tính trung bình bên nhận vẫn đủ nhanh, một hàng đợi đặt ở giữa sẽ giải quyết được: nó đầy dần lên khi dữ liệu dồn đến, rồi vơi đi lúc nghỉ. Trong phần cứng, hàng đợi này gọi là FIFO, viết tắt của first in, first out, nghĩa là vào trước ra trước.

## Các ô xếp thành vòng

Cách dễ nghĩ ra là một hàng thanh ghi, mỗi khi phần tử đầu rời đi thì tất cả tiến lên một bước. Với 64 ô, mỗi phần tử sẽ phải dời 64 lần. Tốt hơn là để dữ liệu nằm yên tại chỗ và chỉ dời hai con trỏ.

![Vòng có tám ô](../../03_building_blocks/images/fifo_ring.svg)

*Hình 1. `wr` là ô dành cho phần tử vào tiếp theo, `rd` là phần tử sẽ ra tiếp theo. Cả hai chỉ đi về bên phải.*

Khi một phần tử đi vào, nó được ghi vào ô `wr`, rồi `wr` tăng thêm một. Khi một phần tử đi ra, chỉ có `rd` tăng. Với tám ô và con trỏ 3 bit, 7 + 1 bằng 0, nên vòng tự khép kín.

Còn một vấn đề. Khi `wr` và `rd` cùng chỉ vào một ô thì FIFO rỗng. Sau khi có tám phần tử vào, chúng lại cùng chỉ vào một ô, nhưng lần này là đầy. Mẹo ở đây là cho cả hai con trỏ dư thêm một bit. Với 8 ô, chúng rộng 4 bit và đếm từ 0 đến 15:

| | `wr` | `rd` | 3 bit thấp | bit cao nhất |
|---|---|---|---|---|
| rỗng | 0101 | 0101 | giống nhau | giống nhau |
| đầy | 1101 | 0101 | giống nhau | khác nhau |

Nếu bit cao nhất khác nhau thì `wr` đã đi nhiều hơn `rd` một vòng.

Bạn mở `labs/13_fifo/fifo.sv`. Cả hai phía đều dùng handshake của bài trước:

```systemverilog
localparam A = $clog2(DEPTH);
logic [W-1:0] mem [0:DEPTH-1];
logic [A:0]   wr, rd;                 // one bit more than an address needs

assign out_valid = (wr != rd);
assign in_ready  = !(wr[A] != rd[A] && wr[A-1:0] == rd[A-1:0]);
assign out_data  = mem[rd[A-1:0]];
```

`mem [0:DEPTH-1]`, có ngoặc vuông đứng sau tên, là một mảng gồm `DEPTH` ô, mỗi ô `W` bit, và `mem[3]` là một ô trong đó. `$clog2(DEPTH)` là số bit cần cho địa chỉ, với 8 ô là 3.

Phần còn lại là hai con trỏ, mỗi cái có tín hiệu cho phép riêng, và một dòng ghi vào bộ nhớ. Kích thước phải là lũy thừa của hai. Bài tập 2 sẽ bỏ giới hạn này.

## Kiểm tra ở các biên

FIFO nào cũng chạy đúng gần như mọi lúc. Lỗi nằm ở hai điểm: khi đầy và khi rỗng. Vì vậy testbench `tb_fifo.sv` chủ động đi đến đó. Nó làm đầy FIFO rồi thử ghi thêm hai phần tử, làm rỗng rồi thử đọc thêm hai phần tử, và cho cả hai bên làm việc cùng lúc. Sau đó nó chạy 15000 chu kỳ ngẫu nhiên, lúc thì bên gửi nhanh, lúc thì bên nhận nhanh, để FIFO thường xuyên đầy và thường xuyên rỗng. Mô hình là một danh sách dài nằm trong testbench.

Bạn chạy trong cửa sổ ModelSim:

```bash
scripts/sim.sh labs/13_fifo/fifo.sv gui
```

1. Bấm tab `Wave`.
2. Gõ `wave zoom range 0ns 250ns` vào `Transcript` rồi nhấn Enter.
3. Nhìn `wr` và `rd`. `in_ready` về 0 khi `wr` bằng bao nhiêu? Ba bit thấp nhất của số đó là gì?

![FIFO đầy lên rồi vơi đi](../../03_building_blocks/images/fifo_wave.png)

*Hình 2. Tám phần tử đi vào, rồi tám phần tử đi ra. `in_data` thay đổi suốt, nhưng từ khi `in_ready` về 0 thì không có gì được lưu nữa.*

Ở phần dưới, bạn thấy `out_data` hiện phần tử đầu tiên ngay khi nó vừa vào, chưa cần ai hỏi. Loại này gọi là "first word fall through". Cũng có những FIFO đưa dữ liệu ra một chu kỳ sau khi bạn yêu cầu. Khi dùng FIFO do người khác viết, việc đầu tiên là tìm hiểu xem nó thuộc loại nào.

## Cần sâu bao nhiêu

Sau này bạn sẽ phải tính con số này cho thiết kế thật, nên ta làm thử một lần. Camera gửi 16 điểm ảnh trong 16 chu kỳ rồi nghỉ 16 chu kỳ. Bên nhận cứ hai chu kỳ lấy một điểm ảnh. Tính trung bình, hai bên có tốc độ bằng nhau.

![Số phần tử theo thời gian](../../03_building_blocks/images/burst.svg)

*Hình 3. Trong đợt dồn, 16 điểm ảnh đi vào và 8 đi ra. Sau 16 chu kỳ còn 8 điểm ở bên trong. Khoảng nghỉ vừa đủ dài để đưa hết chúng ra.*

Phép tính có hai bước:

1. Độ sâu = số phần tử vào trong đợt dồn trừ đi số phần tử ra trong cùng thời gian: 16 - 16 / 2 = 8.
2. Kiểm tra khoảng nghỉ có đủ dài để làm rỗng FIFO không: 8 điểm ảnh, cứ hai chu kỳ ra một điểm, cần 16 chu kỳ. Vừa khít.

Vậy độ sâu 8 có đủ không? `tb_burst.sv` gửi 100 đợt qua các FIFO có độ sâu khác nhau rồi đếm số điểm ảnh bị mất. Bạn chạy thử:

```bash
scripts/sim.sh labs/13_fifo/tb_burst.sv
```

```
depth  2:  700 of 1600 pixels lost
depth  4:  500 of 1600 pixels lost
depth  8:  100 of 1600 pixels lost
depth 16:    0 of 1600 pixels lost
```

Với 8 ô, mỗi đợt mất một điểm ảnh. Khi điểm thứ 16 đến, cả tám ô đều đã có chủ. Ở đúng cạnh clock đó bên nhận lấy ra một điểm, nhưng `in_ready` không biết, vì nó bằng 0 mỗi khi FIFO đầy. Bạn có thể cho `in_ready` nhìn vào `out_ready` như `stage` đã làm, nhưng đổi lại sẽ có đường tín hiệu dài như ở bài 12. Phép tính đúng về trung bình, còn những chi tiết như thế này làm nó xê dịch một hai ô. Trong dự án thật, bạn tính trước, cộng thêm vài ô, rồi mô phỏng trường hợp xấu nhất.

Những ô này giá bao nhiêu? Bạn tổng hợp với bốn độ sâu:

```bash
scripts/synth.sh labs/13_fifo/fifo.sv DEPTH=4 DEPTH=8 DEPTH=16 DEPTH=32 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fifo               DEPTH=4        10       1424       3.65     119     38
fifo               DEPTH=8        10       2659       4.11     232     72
fifo               DEPTH=16       10       5074       4.48     441    138
fifo               DEPTH=32       10       9707       5.02     858    268
```

Mỗi ô 8 bit tốn khoảng 300 micromet vuông. Độ sâu gấp đôi thì diện tích cũng gần gấp đôi, còn hai con trỏ hầu như không đáng kể. Vậy câu "thôi cứ lấy 64 cho chắc" là một quyết định đắt bằng bốn bộ nhân 16 bit.

Nếu tính trung bình bên nhận đã quá chậm thì FIFO không giúp gì được. Khi đó độ sâu nào cũng thiếu, chỉ khác ở chỗ lâu hơn một chút mới mất điểm ảnh đầu tiên.

## Bài tập

### Bài tập 1: tính độ sâu (trên giấy)

Bên gửi đưa ra 100 phần tử trong 100 chu kỳ rồi nghỉ. Bên nhận cứ 4 chu kỳ lấy 3 phần tử.

1. FIFO phải sâu bao nhiêu? `fifo.sv` cần lũy thừa của hai. Bạn chọn số nào?
2. Khoảng nghỉ phải dài bao nhiêu để FIFO rỗng trước đợt tiếp theo?
3. Nếu khoảng nghỉ chỉ có 20 chu kỳ thì FIFO phải sâu bao nhiêu?

<details>
<summary>Lời giải</summary>

1. Trong đợt dồn có 75 phần tử đi ra, còn lại 25. Bạn chọn 32, như vậy cũng có dư một ít.
2. 25 phần tử, cứ 4 chu kỳ ra 3 phần tử, cần 33.3 chu kỳ, vậy ít nhất là 34.
3. Không độ sâu nào đủ cả. Trong 20 chu kỳ chỉ có 15 phần tử ra, còn sót lại 10. Sau mỗi đợt lại dư thêm 10. Bạn cần bên nhận nhanh hơn hoặc bên gửi chậm hơn.

</details>

### Bài tập 2: độ sâu tùy ý, kèm mức chứa

**Yêu cầu.** Bạn làm một FIFO có độ sâu tùy ý, ví dụ 6, và cho biết đang chứa bao nhiêu phần tử. Có những khối cần điều này: một bên gửi muốn ghi trọn gói bốn phần tử thì phải xem trước có đủ chỗ cho cả bốn không.

| số phần tử bên trong | `level` | `in_ready` | `out_valid` | `almost_full` |
|---|---|---|---|---|
| 0 | 0 | 1 | 0 | 0 |
| 3 | 3 | 1 | 1 | 0 |
| 4 | 4 | 1 | 1 | 1 |
| 6 | 6 | 0 | 1 | 1 |

**Quy định.**

- Bảng trên ứng với `DEPTH` = 6. `almost_full` bằng 1 khi còn trống từ hai ô trở xuống.
- Các handshake hoạt động như trong `fifo.sv`.
- Nếu ở cùng một cạnh clock vừa có phần tử vào vừa có phần tử ra, `level` giữ nguyên.

**Trước khi viết**, bạn nghĩ về hai con trỏ. Với 6 ô, chúng chạy từ 0 đến 5. Nếu không làm gì thêm thì 5 + 1 sẽ ra sao? Và khi đã có `level`, bạn còn cần bit dư kia không?

**File:** `labs/13_fifo/ex/fifo_count.sv`

**Chạy:**

```bash
scripts/sim.sh labs/13_fifo/ex/fifo_count.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Trước tiên, bạn định nghĩa hai tín hiệu: `push = in_valid && in_ready` và `pop = out_valid && out_ready`. Khi đó `level` có ba trường hợp: chỉ có `push`, chỉ có `pop`, và còn lại. Hai con trỏ phải về 0 sau `DEPTH - 1`, giống bộ đếm ở bài 7.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/13_fifo/ex/fifo_count.sv
module fifo_count #(parameter W = 8, DEPTH = 6) (
  input  logic                   clk, rst_n,
  input  logic                   in_valid,
  output logic                   in_ready,
  input  logic [W-1:0]           in_data,
  output logic                   out_valid,
  input  logic                   out_ready,
  output logic [W-1:0]           out_data,
  output logic [$clog2(DEPTH+1)-1:0] level,
  output logic                   almost_full
);
  logic [W-1:0]             mem [0:DEPTH-1];
  logic [$clog2(DEPTH)-1:0] wr, rd;
  logic                     push, pop;

  assign in_ready    = (level != DEPTH);
  assign out_valid   = (level != 0);
  assign almost_full = (level >= DEPTH - 2);
  assign out_data    = mem[rd];
  assign push        = in_valid && in_ready;
  assign pop         = out_valid && out_ready;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      wr    <= 0;
      rd    <= 0;
      level <= 0;
    end else begin
      if (push) wr <= (wr == DEPTH - 1) ? 0 : wr + 1;     // go back to 0 yourself
      if (pop)  rd <= (rd == DEPTH - 1) ? 0 : rd + 1;
      if (push && !pop)      level <= level + 1;
      else if (pop && !push) level <= level - 1;          // both: no change
    end

  always_ff @(posedge clk)
    if (push) mem[wr] <= in_data;
endmodule
```

Một lỗi hay gặp là viết `if (push) level <= level + 1; if (pop) level <= level - 1;`. Khi cả hai cùng xảy ra, dòng cuối thắng và mức chứa bị thiếu một.

</details>

### Bài tập 3: tìm lỗi trong FIFO

**Yêu cầu.** Bạn viết một testbench. `queue4.sv` là một FIFO đúng có 4 ô, phần chú thích ở đầu file nói rõ những gì nó cam kết. Ngoài ra có tám phiên bản hỏng. Testbench của bạn phải chấp nhận thiết kế đúng và tìm ra cả tám lỗi. Bạn đã làm việc tương tự với một bộ đếm ở bài 9.

**Quy định.**

- Chỉ sửa `tb_queue4.sv`.
- Đừng xem `bugs_queue4.sv` trước khi làm xong.
- Testbench in `RESULT: PASS` nếu không thấy sai, và in `RESULT: FAIL` trong trường hợp ngược lại.

**Trước khi viết**, bạn đọc năm điều cam kết trong `queue4.sv`. Với mỗi điều, hãy ghi ra một tình huống mà thiết kế hỏng sẽ vi phạm. Chuyện gì xảy ra ở hai biên, lúc đầy và lúc rỗng? Nếu cả hai bên cùng hoạt động thì sao?

**File:** `labs/13_fifo/ex/tb_queue4.sv`

**Chạy:** trước hết với thiết kế đúng, sau đó với các thiết kế hỏng:

```bash
scripts/sim.sh labs/13_fifo/ex/tb_queue4.sv
scripts/grade_tb.sh labs/13_fifo/ex/tb_queue4.sv
```

**Hoàn thành khi** lệnh thứ hai kết thúc bằng `GRADE: 8 of 8 bugs found`.

<details>
<summary>Gợi ý 1</summary>

Bạn viết một task `cycle(iv, ordy, x)` để đặt đầu vào, chờ một chút, kiểm tra cả ba đầu ra, rồi đi đến cạnh xuống kế tiếp. Sau đó bài kiểm tra chỉ là một danh sách các lần gọi task này. Về mô hình, bạn dùng một mảng và hai con số: đã có bao nhiêu phần tử vào, và bao nhiêu phần tử ra.

</details>

<details>
<summary>Gợi ý 2</summary>

Nếu còn sót một hai lỗi: Bạn có ghi trong lúc FIFO đầy mà bên nhận sẵn sàng không? Bạn có đọc trong lúc rỗng không? Có lần nào bên trong chỉ có đúng một phần tử mà cả hai bên cùng hoạt động không? Bạn đã gửi mỗi giá trị có thể có ít nhất một lần chưa?

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/13_fifo/ex/tb_queue4.sv
module tb_queue4;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0, out_data;
  int errors = 0;
  queue4 dut (.*);
  always #5 clk = ~clk;

  // The model: everything that went in, and how many went in and out
  logic [7:0] list [0:9999];
  int in_count = 0, out_count = 0, n;

  task cycle(input logic iv, input logic ordy, input logic [7:0] x);
    in_valid = iv;  out_ready = ordy;  in_data = x;
    n = in_count - out_count;                    // items inside before the edge
    #1;
    if (in_ready  !== (n < 4)) errors++;
    if (out_valid !== (n > 0)) errors++;
    if (n > 0 && out_data !== list[out_count]) errors++;
    if (iv && n < 4) begin list[in_count] = x;  in_count++; end
    if (ordy && n > 0) out_count++;
    @(negedge clk);
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (3) cycle(0, 1, 0);                   // take from the empty FIFO
    for (int i = 0; i < 6; i++) cycle(1, 0, i);  // fill it, and try to go on
    cycle(1, 1, 99);                             // full, and both sides want to
    repeat (6) cycle(0, 1, 0);                   // empty it, and try to go on
    for (int i = 0; i < 256; i++) cycle(1, 1, i);           // every value, both at once
    repeat (3000) cycle($urandom, $urandom, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
```

</details>

Tiếp theo: [Bài 14, bộ nhớ](04_memories.md)
