<!-- en: c61e530 -->
# Bài 12: handshake

Học xong bài này, bạn nối được hai khối không biết bên kia nhanh chậm ra sao mà không làm mất dữ liệu nào.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/12_handshake/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

`start` và `done` ở bài trước chỉ hợp với việc làm từng nhiệm vụ một. Khi dữ liệu chảy liên tục, ta cần thứ tốt hơn. Camera thỉnh thoảng mới gửi một điểm ảnh, bộ lọc thì gần như chu kỳ nào cũng nhận được nhưng không phải tất cả, còn bộ nhớ đôi khi lại bận. Khối nào cũng phải có cách nói "tôi có dữ liệu" và "tôi nhận được".

## Hai sợi dây và một quy tắc

![Bên gửi và bên nhận](../../03_building_blocks/images/link.svg)

*Hình 1. `valid` đi cùng chiều với dữ liệu. `ready` đi theo chiều ngược lại.*

- Bên gửi đặt `valid` bằng 1 khi `data` dùng được.
- Bên nhận đặt `ready` bằng 1 khi có thể nhận.
- **Dữ liệu được chuyển ở mỗi cạnh lên của clock mà cả hai cùng bằng 1.**

Chỉ có vậy. Cả hai bên cùng nhìn vào hai sợi dây đó ở cùng một cạnh clock, nên lúc nào cũng thống nhất với nhau là dữ liệu đã được chuyển hay chưa.

![valid và ready qua bảy cạnh clock](../../03_building_blocks/images/valid_ready.svg)

*Hình 2. A phải chờ một chu kỳ cho đến khi bên nhận sẵn sàng. A và B được chuyển ở cạnh 3 và 4, liền nhau. Ở cạnh 5, bên nhận sẵn sàng nhưng không có gì để lấy. C được chuyển ở cạnh 6.*

Thêm hai quy tắc nữa giúp thiết kế khỏi gặp rắc rối:

1. Khi `valid` đã bằng 1, bên gửi phải giữ nguyên `valid` và `data` cho đến khi dữ liệu được chuyển. Không được đổi ý giữa chừng.
2. Bên gửi không được chờ `ready` rồi mới đặt `valid`. Nếu bên nhận cũng chờ `valid` rồi mới đặt `ready`, cả hai sẽ chờ nhau mãi mãi.

Bạn sẽ gặp lại quy ước này dưới những cái tên khác. Bus AXI của ARM hoạt động đúng như vậy trên từng kênh của nó.

## Một thanh ghi ở giữa

Khối đơn giản nhất có hai giao tiếp kiểu này là một thanh ghi: dữ liệu vào bên trái và ra bên phải sau một chu kỳ. Khi nào nó nhận được dữ liệu mới? Khi đang trống, hoặc khi dữ liệu bên trong rời đi ngay ở cạnh clock này. Trong `labs/12_handshake/stage.sv`, điều đó chỉ là một dòng:

```systemverilog
assign in_ready = !out_valid || out_ready;   // empty, or getting empty at this edge

always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)        out_valid <= 0;
  else if (in_ready) out_valid <= in_valid;

always_ff @(posedge clk)
  if (in_ready && in_valid) out_data <= in_data;
```

Bạn nên học thuộc dòng này. Hầu như khối nào có thanh ghi ở đầu ra cũng cần đến nó.

File `deaf.sv` là thứ người ta hay viết khi chưa biết về handshake. Nó cũng có thanh ghi như vậy, nhưng `in_ready` lúc nào cũng bằng 1 và nó không bao giờ nhìn đến `out_ready`.

Testbench nối mỗi thiết kế với một bên gửi và một bên nhận. Bên gửi lần lượt gửi 1, 2, 3 và cứ thế tiếp tục, còn bên nhận kiểm tra xem các số có đến đúng thứ tự không. Lúc đầu không ai phải chờ ai. Sau đó cả hai bên nghỉ ngẫu nhiên. Bạn chạy thử:

```bash
scripts/sim.sh labs/12_handshake/stage.sv
```

```
nobody waits, 1000 cycles:   stage 1000 items, skid 1000, deaf 1000
random pauses, 4000 cycles:  stage 2515 items, skid 2631, deaf 2045
not the next number:         stage 0, skid 0, deaf 520
RESULT: PASS
```

(Lát nữa ta sẽ nói đến `skid`. Những con số ở phần nghỉ ngẫu nhiên trên máy bạn có thể hơi khác.)

Khi không ai phải chờ, thiết kế sai cũng tốt như thiết kế đúng. Vì thế những lỗi kiểu này thường lọt qua các bài kiểm tra đầu tiên. Khi kiểm tra handshake, lúc nào bạn cũng phải cho cả hai bên nghỉ ngẫu nhiên.

Ta xem dữ liệu bị mất như thế nào:

```bash
scripts/sim.sh labs/12_handshake/stage.sv gui
```

1. Bấm tab `Wave`.
2. Gõ `wave zoom range 10035ns 10165ns` vào `Transcript` rồi nhấn Enter. Đây là lúc các khoảng nghỉ bắt đầu.
3. Ở nửa dưới, tìm số 1002 tại `out_data` của `deaf`, rồi xem `out_ready` ở từng cạnh lên.

![Một số bị mất trong ModelSim](../../03_building_blocks/images/stage_wave.png)

*Hình 3. Phía trên: `stage` giữ dữ liệu trong lúc `out_ready` bằng 0. Phía dưới: `deaf` hiện 1002 một lúc, nhưng không có cạnh lên nào mà `out_valid` và `out_ready` cùng bằng 1.*

## Đường về quá dài

`stage` có một điểm yếu mà mô phỏng không cho thấy. `in_ready` của nó phụ thuộc vào `out_ready` ngay trong cùng chu kỳ. Nếu bạn nối 16 thanh ghi như vậy liền nhau, `out_ready` ở cuối phải đi qua 16 đoạn logic mới đến được bên gửi đầu tiên, tất cả trong một chu kỳ. Dữ liệu có thanh ghi ở mỗi bước, còn `ready` thì không có cái nào.

`skid.sv` giải quyết chuyện này. `in_ready` của nó lấy từ một flip-flop, nên lời báo "dừng lại" đến muộn một chu kỳ. Trong đúng chu kỳ đó, có thể một dữ liệu nữa đã đến, và mạch cần thêm một chỗ để chứa.

![Hai chỗ chứa](../../03_building_blocks/images/two_places.svg)

*Hình 4. Bình thường dữ liệu đi thẳng ra `out_data`. Khi bên nhận dừng, một dữ liệu nữa được hứng vào `extra`.*

```systemverilog
assign in_ready = !extra_valid;
```

Tên skid (trượt) lấy từ chiếc xe còn trượt thêm một đoạn sau khi bạn đạp phanh. Bạn đọc phần còn lại của file, đặt Hình 4 bên cạnh. Có ba trường hợp: đầu ra đang trống, đầu ra bị kẹt trong khi có dữ liệu đến, và đầu ra bị kẹt nhưng không có gì đến.

Bạn đoán xem một chuỗi 16 khối của mỗi loại sẽ lớn và nhanh thế nào so với một khối đơn. Sau đó tổng hợp các chuỗi có 1, 4 và 16 thanh ghi:

```bash
scripts/synth.sh labs/12_handshake/chain_stage.sv labs/12_handshake/chain_skid.sv N=1 N=4 N=16 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
chain_stage        N=1            10        275       2.37      21      9
chain_stage        N=4            10       1101       3.51      84     36
chain_stage        N=16           10       4404       8.06     336    144
chain_skid         N=1            10        589       3.09      49     18
chain_skid         N=4            10       2369       3.12     199     72
chain_skid         N=16           10       9485       3.12     799    288
```

Với `stage`, cứ thêm một thanh ghi là chuỗi chậm đi một chút. Với `skid`, độ trễ đứng yên ở 3.1 ns, đổi lại diện tích hơn gấp đôi. Nguyên nhân nằm trong báo cáo của đường chậm nhất. Bạn in ra xem:

```bash
cat work/synth/chain_stage_N16_10/timing.rpt
```

Đường này xuất phát từ thanh ghi cuối cùng `link[15]`, qua hết cổng này đến cổng khác, và kết thúc ở thanh ghi đầu tiên `link[0]`.

Trong thực tế, người ta trộn cả hai: hầu hết chỗ dùng `stage`, và cứ vài khối hoặc ở nơi đường quá dài thì đặt một `skid`. Quyết định này nên đưa ra sau khi bạn đã xem báo cáo timing.

## Bài tập

### Bài tập 1: đọc dạng sóng (trên giấy)

Đây là giá trị ở tám cạnh lên của clock:

| cạnh | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| `valid` | 0 | 1 | 1 | 1 | 0 | 1 | 1 | 0 |
| `ready` | 1 | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| `data` | - | A | A | A | - | B | C | - |

1. Dữ liệu được chuyển ở những cạnh nào, và là dữ liệu nào?
2. Bên gửi phạm một quy tắc. Ở đâu?
3. Một đồng nghiệp viết bên gửi với dòng `assign valid = have_data && ready;`. Nó chạy được với bên nhận kiểu nào, và bị treo với kiểu nào?

<details>
<summary>Lời giải</summary>

1. A ở cạnh 4 và B ở cạnh 6. Ở cạnh 1, 5 và 8, bên nhận sẵn sàng nhưng không có gì.
2. C được đưa ra ở cạnh 7 nhưng chưa được lấy, vì `ready` bằng 0. Đến cạnh 8, `valid` đã về 0. Bên gửi đã rút lại dữ liệu.
3. Nó chạy được với những bên nhận đặt `ready` mỗi khi còn chỗ, như `stage`, `skid` và `pack` ở dưới. Bên nhận nào chờ `valid` trước (`assign ready = valid && ...`) thì không bao giờ nhận được. Ngoài ra, hai sợi dây phụ thuộc lẫn nhau mà không qua thanh ghi nào, tạo thành một vòng lặp tổ hợp.

</details>

### Bài tập 2: hai bên gửi, một bên nhận

**Yêu cầu.** Một khối cộng các số đến từ hai bên gửi. Mỗi kết quả cần một số từ mỗi bên, mà hai bên lại không đến cùng lúc.

![Các giao tiếp của join2](../../03_building_blocks/images/join.svg)

*Hình 5. Ba handshake. Không có clock, vì khối này không có thanh ghi nào.*

**Quy định.**

- `out_valid` bằng 1 khi cả hai bên gửi đều có dữ liệu.
- Dữ liệu được chuyển ở cả ba phía tại cùng một cạnh clock, hoặc không phía nào chuyển cả. Nếu chỉ có `a` thì `a` phải chờ.
- Bạn chỉ sửa ba dòng có ghi TODO.

**Trước khi viết**, bạn điền bảng này. Testbench thử hết tám trường hợp.

| `a_valid` | `b_valid` | `out_ready` | `out_valid` | `a` có được chuyển? | `b` có được chuyển? |
|---|---|---|---|---|---|
| 1 | 0 | 1 | | | |
| 1 | 1 | 0 | | | |
| 1 | 1 | 1 | | | |

**File:** `labs/12_handshake/ex/join2.sv`

**Chạy:**

```bash
scripts/sim.sh labs/12_handshake/ex/join2.sv
```

Nếu có gì sai, testbench cho biết sai ở trường hợp nào, và dữ liệu bị mất hay bị kẹt.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

`a` được chuyển khi `a_valid` và `a_ready` cùng bằng 1. Nó chỉ được phép chuyển khi bên nhận sẵn sàng và `b` cũng được chuyển. Vậy `a_ready` phải nhìn vào những gì?

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/12_handshake/ex/join2.sv
module join2 (
  input  logic       a_valid,
  output logic       a_ready,
  input  logic [7:0] a_data,
  input  logic       b_valid,
  output logic       b_ready,
  input  logic [7:0] b_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [8:0] out_data
);
  assign out_data  = a_data + b_data;
  assign out_valid = a_valid && b_valid;
  assign a_ready   = out_ready && b_valid;    // a may go only if b goes too
  assign b_ready   = out_ready && a_valid;
endmodule
```

Ở đây `a_ready` phụ thuộc vào `b_valid`. Như vậy là được phép: bên nhận có thể chờ `valid`. Chỉ bên gửi mới không được chờ `ready`.

</details>

### Bài tập 3: ghép bốn byte thành một từ

**Yêu cầu.** Các byte đi vào một phía, các từ 32 bit đi ra phía kia. Bạn cần khối này mỗi khi một đầu vào hẹp, ví dụ cổng nối tiếp, phải cấp dữ liệu cho một bộ nhớ rộng.

| các byte đi vào | từ đi ra |
|---|---|
| 11, 22, 33, 44 (hex) | 44332211 |

**Quy định.**

- Byte đầu tiên vào `out_data[7:0]`, byte thứ tư vào `out_data[31:24]`.
- Cả hai phía đều dùng `valid` và `ready`.
- `out_valid` và `out_data` không được thay đổi trong lúc `out_valid` bằng 1 và `out_ready` bằng 0.
- Nếu không ai phải chờ, mỗi cạnh clock có một byte đi vào. Giữa hai từ không được có khoảng nghỉ.

**File:** `labs/12_handshake/ex/pack.sv`

**Chạy:**

```bash
scripts/sim.sh labs/12_handshake/ex/pack.sv
```

Testbench chạy ở tốc độ tối đa trước, sau đó cho cả hai bên nghỉ ngẫu nhiên.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý 1</summary>

Bạn cần một thanh ghi 32 bit, một bộ đếm từ 0 đến 3, và `out_valid`. Nếu mỗi byte mới được đẩy vào ở phía cao như ở bài 7, byte đầu tiên sẽ nằm ở vị trí thấp nhất.

</details>

<details>
<summary>Gợi ý 2</summary>

Từ đã ghép xong nằm ngay trong thanh ghi mà các byte tiếp theo phải vào. Vì vậy trong lúc nó còn chờ, không byte nào được vào. Khi nó rời đi ở một cạnh clock, một byte mới có thể vào ở chính cạnh đó. Bạn đã biết dòng code cho việc này từ `stage.sv`.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/12_handshake/ex/pack.sv
module pack (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  in_data,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [31:0] out_data
);
  logic [1:0] count;                            // bytes of the current word that we have

  assign in_ready = !out_valid || out_ready;    // the same line as in stage.sv

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      count     <= 0;
      out_valid <= 0;
    end else if (in_ready) begin
      out_valid <= in_valid && (count == 3);    // the fourth byte completes the word
      if (in_valid) count <= count + 1;         // 3 + 1 is 0 again
    end

  always_ff @(posedge clk)
    if (in_ready && in_valid) out_data <= {in_data, out_data[31:8]};
endmodule
```

Nếu testbench báo mạch quá chậm ở tốc độ tối đa, có lẽ `in_ready` của bạn là `!out_valid`. Viết như vậy thì sau mỗi từ bạn mất một chu kỳ.

</details>

Tiếp theo: [Bài 13, FIFO](03_fifo.md)
