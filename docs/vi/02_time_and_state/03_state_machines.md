<!-- en: f80bd4f -->
# Bài 8: máy trạng thái

Học xong bài này, bạn biến được một đoạn mô tả bằng lời thành sơ đồ trạng thái, rồi biến sơ đồ đó thành code.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/08_state_machines/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Chương trình C biết phải làm gì tiếp theo vì luôn có một dòng lệnh đang chạy. Phần cứng không có dòng lệnh nào như thế. Nếu mạch phải làm việc theo thứ tự, nó phải tự nhớ mình đang ở đâu, và ta gọi đó là trạng thái. Một máy trạng thái hữu hạn (finite state machine) gồm một thanh ghi chứa trạng thái và phần logic quyết định sẽ đi đâu tiếp.

## Bắt đầu bằng hình vẽ

Đề bài thế này: một con đường nhỏ cắt một đại lộ. Đại lộ được đèn xanh cho đến khi có xe chờ ở đường nhỏ, nhưng ít nhất phải xanh 10 chu kỳ. Sau đó đại lộ có đèn vàng 3 chu kỳ, đường nhỏ được đèn xanh 6 chu kỳ, vàng 3 chu kỳ, rồi quay lại từ đầu.

Bạn khoan viết code. Hãy vẽ một hình tròn cho mỗi tình huống cần phân biệt, và một mũi tên cho mỗi cách chuyển từ tình huống này sang tình huống khác:

![Sơ đồ trạng thái của đèn giao thông](../../02_time_and_state/images/traffic_states.svg)

*Hình 1. Bốn trạng thái. Chữ trên mũi tên là điều kiện để đi theo mũi tên đó. Khi điều kiện chưa đúng, máy ở nguyên chỗ cũ.*

Bạn kiểm tra hình vẽ rồi mới làm tiếp. Trạng thái nào cũng phải có đường vào và đường ra. Với mỗi trạng thái, hãy hỏi chuyện gì xảy ra với từng đầu vào. Nếu chiếc xe bỏ đi khi đèn đang vàng thì sao? Theo sơ đồ thì không có gì đặc biệt, đường nhỏ vẫn được đèn xanh. Nếu bạn không thích như vậy, bây giờ là lúc sửa rẻ nhất.

## Ba đoạn code

![Logic trạng thái kế tiếp, thanh ghi, logic đầu ra](../../02_time_and_state/images/machine_structure.svg)

*Hình 2. Máy trạng thái nào cũng có dạng này. Chỉ thanh ghi ở giữa là có clock.*

`labs/08_state_machines/traffic.sv` có một khối code cho mỗi ô trong hình. Đầu tiên, ta đặt tên cho các trạng thái:

```systemverilog
typedef enum logic [1:0] {MAIN_GO, MAIN_STOP, SIDE_GO, SIDE_STOP} state_t;
state_t state, next;
```

Đoạn này tạo ra một kiểu có bốn giá trị. Bên trong, chúng là các số từ 0 đến 3, nhưng bạn viết bằng tên, và chương trình mô phỏng cũng hiện tên.

Tiếp theo là các mũi tên:

```systemverilog
always_comb begin
  next = state;                         // stay, unless something below says otherwise
  case (state)
    MAIN_GO:   if (timer >= MAIN_MIN - 1 && car) next = MAIN_STOP;
    MAIN_STOP: if (timer == YELLOW - 1)          next = SIDE_GO;
    SIDE_GO:   if (timer == SIDE - 1)            next = SIDE_STOP;
    SIDE_STOP: if (timer == YELLOW - 1)          next = MAIN_GO;
  endcase
end
```

Bạn đặt đoạn này cạnh Hình 1 mà xem, mỗi mũi tên ứng với một dòng. Dòng `next = state` ở đầu giúp máy đứng yên khi chưa có điều kiện nào đúng, đồng thời cũng ngăn không cho sinh ra latch.

Rồi đến thanh ghi, cùng một bộ đếm thời gian để đếm số chu kỳ đã ở trong trạng thái hiện tại:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) begin
    state <= MAIN_GO;
    timer <= 0;
  end else begin
    state <= next;
    if (next != state)    timer <= 0;
    else if (timer != 15) timer <= timer + 1;      // stop at 15 and don't wrap
  end
```

Cuối cùng là các đầu ra, chỉ phụ thuộc vào trạng thái:

```systemverilog
always_comb begin
  main_light = RED;
  side_light = RED;
  case (state)
    MAIN_GO:   main_light = GRN;
    MAIN_STOP: main_light = YEL;
    SIDE_GO:   side_light = GRN;
    SIDE_STOP: side_light = YEL;
  endcase
end
```

Vì sao bộ đếm thời gian dừng lại ở 15? Có thể cả tiếng đồng hồ không có xe nào đến. Nếu bộ đếm quay vòng, nó sẽ liên tục rơi xuống dưới 10, và thỉnh thoảng một chiếc xe phải chờ vô lý. Những gì có thể kéo dài mãi đều cần được để ý như vậy.

Bạn chạy thử. Mỗi khi có đèn đổi màu, testbench in ra một dòng:

```bash
scripts/sim.sh labs/08_state_machines/traffic.sv
```

```
cycle   0   main green    side red      car 0
cycle  25   main yellow   side red      car 1
cycle  28   main red      side green    car 1
cycle  34   main red      side yellow   car 1
cycle  37   main green    side red      car 1
cycle  47   main yellow   side red      car 1
...
RESULT: PASS
```

Bạn mở cả dạng sóng nữa. Chạy lệnh kèm `gui`, bấm tab `Wave`, rồi phóng to cho đến khi thấy hình giống Hình 3:

```bash
scripts/sim.sh labs/08_state_machines/traffic.sv gui
```

![Máy trạng thái trong ModelSim](../../02_time_and_state/images/traffic_wave.png)

*Hình 3. ModelSim hiện tên của các trạng thái. Với đèn, 1 là xanh, 2 là vàng và 4 là đỏ.*

Testbench này không so từng chu kỳ với một mô hình. Nó kiểm tra hai quy tắc luôn phải đúng trong mọi hoàn cảnh: lúc nào cũng có một đường đang đèn đỏ, và không xe nào phải chờ quá 20 chu kỳ. Với logic điều khiển, kiểm tra theo quy tắc thường tốt hơn. Quy tắc đầu tiên cũng chính là lý do người ta mua mạch này.

## Đầu ra phản ứng ngay

Đầu ra của ta chỉ phụ thuộc vào trạng thái, nên chúng đổi ngay sau cạnh clock rồi đứng yên suốt chu kỳ. Loại này gọi là máy Moore. Bạn cũng có thể cho đầu ra phụ thuộc trực tiếp vào đầu vào:

```systemverilog
assign accept = (state == IDLE) && request;     // Mealy
```

Loại này trả lời ngay trong cùng chu kỳ, sớm hơn một chu kỳ so với cách dùng trạng thái. Cái giá là có một đường đi từ chân đầu vào, qua logic của bạn, thẳng ra chân đầu ra. Nếu khối tiếp theo cũng làm vậy, rồi khối sau nữa cũng thế, ta sẽ có một đường rất dài chạy xuyên cả con chip mà không người thiết kế nào nhìn thấy. Bình thường bạn cứ dùng trạng thái, chỉ dùng đầu ra trực tiếp ở nơi thật sự cần sớm một chu kỳ.

## Đánh số trạng thái thế nào

Bốn trạng thái vừa đủ trong hai flip-flop. Bạn cũng có thể dùng bốn flip-flop, mỗi trạng thái một cái, và lúc nào cũng có đúng một cái bằng 1. Cách này gọi là one-hot. `traffic_onehot.sv` là cùng máy trạng thái đó nhưng có dòng `enum` khác. Bạn tổng hợp cả hai, với một giới hạn thời gian dài và một giới hạn rất ngắn:

```bash
scripts/synth.sh labs/08_state_machines/traffic.sv labs/08_state_machines/traffic_onehot.sv 10 1
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
traffic            -              10        307       2.39      31      6
traffic            -               1        526       1.90      81      6
traffic_onehot     -              10        444       3.34      47      8
traffic_onehot     -               1        767       2.11     128      8
```

Nhiều sách viết rằng one-hot nhanh hơn, vì chỉ cần nhìn một bit là biết trạng thái. Ở đây thì không. Code của ta so sánh cả bốn bit (`state == MAIN_GO` nghĩa là so với `4'b0001`), mà phần lớn độ trễ lại nằm ở bộ đếm thời gian. One-hot có thể thắng khi có nhiều trạng thái, và trên FPGA, nơi flip-flop gần như miễn phí. Với ASIC, bạn bắt đầu bằng cách đánh số thường, và chỉ đổi khi thanh ghi trạng thái nằm trên critical path.

Ở đây hai flip-flop không thể có giá trị sai, vì cả bốn giá trị đều được dùng. Với one-hot, 12 trong 16 tổ hợp không ứng với trạng thái nào, và khi có năm trạng thái trong ba bit thì cũng dư ra ba tổ hợp. Bạn nên thêm một nhánh `default` để quay về trạng thái an toàn. Nó tốn rất ít, mà sau một lần bị nhiễu, máy vẫn tự tìm được đường về.

## Máy trạng thái hay bộ đếm

Không phải cái gì cũng là máy trạng thái. Nếu thấy mình đang đặt tên trạng thái là `BIT0`, `BIT1`, cho đến `BIT7`, thứ bạn cần là một bộ đếm. Hãy dùng trạng thái cho những kiểu hoạt động khác nhau, và dùng bộ đếm cho "cùng một việc lặp lại N lần". Đèn giao thông có bốn trạng thái và một bộ đếm thời gian. Nếu không có bộ đếm, mỗi chu kỳ sẽ phải là một trạng thái.

## Bài tập

### Bài tập 1: máy bán nước (trên giấy)

Bạn vẽ một sơ đồ trạng thái giống Hình 1. Máy bán một loại nước giá 30 xu.

- Máy nhận đồng 10 xu và 20 xu, mỗi lần một đồng.
- Khi trong máy có từ 30 xu trở lên, máy đưa nước ra rồi bắt đầu lại.
- Nếu khách đã trả 40 xu, máy thối lại 10 xu.

Mỗi trạng thái là một hình tròn có tên. Từ mỗi trạng thái, bạn vẽ một mũi tên cho đồng 10 và một mũi tên cho đồng 20. Bên cạnh mũi tên, ghi những gì máy đưa ra.

**Hoàn thành khi** trạng thái nào cũng có mũi tên cho cả hai loại đồng xu. Bạn cần bao nhiêu trạng thái, và mỗi trạng thái có ý nghĩa gì?

<details>
<summary>Gợi ý</summary>

Giữa hai lần bỏ xu, máy phải nhớ điều gì? Chỉ cần nhớ trong máy đang có bao nhiêu tiền.

</details>

<details>
<summary>Lời giải</summary>

Ba trạng thái: 0, 10 và 20 xu.

| Trạng thái | đồng 10 | đồng 20 |
|---|---|---|
| 0 xu | sang 10 | sang 20 |
| 10 xu | sang 20 | đưa nước, về 0 |
| 20 xu | đưa nước, về 0 | đưa nước và thối 10, về 0 |

Nếu muốn đầu ra chỉ phụ thuộc vào trạng thái, bạn thêm hai trạng thái nữa: "đưa nước" và "đưa nước kèm 10 xu".

</details>

### Bài tập 2: tìm một mẫu bit

**Yêu cầu.** Mỗi chu kỳ clock có một bit đến ở `bit_in`. Khi bốn bit gần nhất lần lượt là 1, 0, 1, 1, đầu ra `found` bằng 1 trong một chu kỳ, ngay sau cạnh clock đã lấy bit cuối. Các mẫu có thể chồng lên nhau: số 1 cuối của mẫu này có thể là số 1 đầu của mẫu tiếp theo.

| cạnh clock | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `bit_in` ở cạnh đó | 1 | 0 | 1 | 1 | 0 | 1 | 1 |
| `found` sau cạnh đó | 0 | 0 | 0 | 1 | 0 | 0 | 1 |

**Quy định:** viết thành máy trạng thái có `enum`, tối đa năm trạng thái. `found` chỉ phụ thuộc vào trạng thái.

**Trước khi viết**, bạn vẽ sơ đồ. Đặt tên mỗi trạng thái theo phần của mẫu đã thấy: chưa có gì, `1`, `10`, `101`, `1011`. Từ mỗi trạng thái có hai mũi tên, một cho bit 0 và một cho bit 1. Mũi tên cho bit đúng thì dễ. Với bit sai, hãy tự hỏi: các bit cuối vừa thấy có tạo thành một phần đầu mới của mẫu không?

**File:** `labs/08_state_machines/ex/find_1011.sv`

**Chạy:**

```bash
scripts/sim.sh labs/08_state_machines/ex/find_1011.sv
```

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Ví dụ về một bit sai: bạn đã thấy `101`, và bây giờ bit 0 đến. Các bit cuối là `1010`. Phần đuôi của nó là `10`, mà đó lại là phần đầu của mẫu. Vậy bạn chuyển sang trạng thái `10`, không quay về đầu.

Về code, bạn lấy `traffic.sv` làm mẫu. Ở đây không cần bộ đếm thời gian.

</details>

<details>
<summary>Lời giải</summary>

![Sơ đồ trạng thái cho 1011](../../02_time_and_state/images/find_states.svg)

*Hình 4. Gặp bit sai không phải lúc nào cũng phải quay về đầu.*

```systemverilog
// labs/08_state_machines/ex/find_1011.sv
module find_1011 (
  input  logic clk, rst_n,
  input  logic bit_in,
  output logic found
);
  // The name says how much of the pattern we have seen
  typedef enum logic [2:0] {NOTHING, S1, S10, S101, S1011} state_t;
  state_t state;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) state <= NOTHING;
    else
      case (state)
        NOTHING: state <= bit_in ? S1    : NOTHING;
        S1:      state <= bit_in ? S1    : S10;
        S10:     state <= bit_in ? S101  : NOTHING;
        S101:    state <= bit_in ? S1011 : S10;
        S1011:   state <= bit_in ? S1    : S10;
        default: state <= NOTHING;
      endcase

  assign found = (state == S1011);
endmodule
```

Với máy nhỏ, bạn có thể viết thẳng trạng thái kế tiếp trong `always_ff` như ở đây. Còn một lời giải khác không cần trạng thái nào: một thanh ghi dịch giữ bốn bit gần nhất, rồi so với `4'b1011`. Cách đó ngắn hơn. Máy trạng thái có lợi hơn khi mẫu dài hoặc có kèm điều kiện.

</details>

### Bài tập 3: gửi một byte qua một sợi dây

**Yêu cầu.** Cổng nối tiếp (UART) gửi một byte theo từng bit qua một sợi dây duy nhất là `tx`:

![Một khung trên đường nối tiếp](../../02_time_and_state/images/uart_frame.svg)

*Hình 5. Khi nghỉ, đường dây bằng 1. Một khung gồm start bit bằng 0, tám bit dữ liệu với bit thấp nhất đi trước, rồi stop bit bằng 1.*

Các quy tắc:

1. Khi không gửi gì, `tx` bằng 1 và `busy` bằng 0.
2. Nếu ở một cạnh clock mà `start` bằng 1 và `busy` bằng 0, mạch lấy byte từ `data`. Ngay sau cạnh đó, `busy` lên 1 và start bit bắt đầu (`tx` = 0).
3. Mỗi bit kéo dài `CLKS` chu kỳ clock. Testbench dùng giá trị 8.
4. Tiếp theo là `data[0]`, `data[1]`, cho đến `data[7]`, rồi stop bit bằng 1.
5. Sau stop bit, `busy` về 0.
6. Trong lúc `busy` bằng 1, mạch bỏ qua `start` và `data`. Chúng có thể thay đổi bất cứ lúc nào.

Đây là thiết kế đầu tiên có đủ mọi thứ: trạng thái, hai bộ đếm và một thanh ghi dịch. Bạn cứ từ từ, lên kế hoạch cho các thanh ghi rồi hãy viết.

**File:** `labs/08_state_machines/ex/uart_tx.sv`

**Chạy:**

```bash
scripts/sim.sh labs/08_state_machines/ex/uart_tx.sv
```

Nếu chưa đúng, bạn xem dạng sóng: thêm `gui` vào lệnh, bấm tab `Wave`, nhấn `f`, rồi phóng to khung đầu tiên và so với Hình 5.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`. Testbench gửi 50 byte.

<details>
<summary>Gợi ý 1: cần những thanh ghi nào</summary>

- `busy`: có đang gửi không?
- `tx`: chính là đầu ra
- `count`: đang ở chu kỳ clock thứ mấy của bit hiện tại, từ 0 đến `CLKS - 1`
- `bits`: đang gửi bit thứ mấy, từ 0 (start bit) đến 9 (stop bit)
- `frame`: phần còn phải gửi. Sau mỗi bit, dịch sang phải.

</details>

<details>
<summary>Gợi ý 2: có những trường hợp nào</summary>

Trong một khối `always_ff`, sau phần reset:

1. Không bận: nếu `start` bằng 1 thì nạp mọi thứ và cho `tx` về 0. Nếu không thì không làm gì.
2. Đang bận, và `count` chưa đến `CLKS - 1`: đếm thêm một.
3. Đang bận, và `count` đã đến cuối: đưa về 0. Nếu đây là bit 9 thì đã xong. Nếu không, chuyển sang bit tiếp theo và đưa nó ra `tx`.

</details>

<details>
<summary>Lời giải</summary>

Trạng thái chỉ cần một bit là `busy`. Phần còn lại là đếm. (`'1` là cách viết ngắn của "mọi bit đều bằng 1", bất kể độ rộng.)

```systemverilog
// labs/08_state_machines/ex/uart_tx.sv
module uart_tx #(parameter CLKS = 8) (
  input  logic       clk, rst_n,
  input  logic       start,
  input  logic [7:0] data,
  output logic       tx,
  output logic       busy
);
  logic [8:0]              frame;     // what is still to send, the next bit on the right
  logic [3:0]              bits;      // number of the current bit, 0 to 9
  logic [$clog2(CLKS)-1:0] count;     // clock cycles in the current bit

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy  <= 0;
      tx    <= 1;
      frame <= '1;
      bits  <= 0;
      count <= 0;
    end else if (!busy) begin
      if (start) begin
        busy  <= 1;
        tx    <= 0;                   // the start bit
        frame <= {1'b1, data};        // data and the stop bit wait
        bits  <= 0;
        count <= 0;
      end
    end else if (count != CLKS - 1) begin
      count <= count + 1;
    end else begin
      count <= 0;
      if (bits == 9) busy <= 0;
      else begin
        bits  <= bits + 1;
        tx    <= frame[0];
        frame <= {1'b1, frame[8:1]};
      end
    end
endmodule
```

Một phiên bản với các trạng thái IDLE, START, DATA và STOP cũng tốt không kém, có khi còn dễ đọc hơn. Phiên bản này tận dụng việc start bit và stop bit được gửi y hệt như dữ liệu.

Nếu bài của bạn lệch một chu kỳ, hãy nhớ đếm từ 0 đến `CLKS - 1`, và nhớ rằng `tx` là một thanh ghi nên nó thay đổi muộn hơn một cạnh so với lúc bạn quyết định.

</details>

Tiếp theo: [Bài 9, testbench](04_testbenches.md)
