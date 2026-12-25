<!-- en: a773c41 -->
# Bài 11: nhiều hơn một clock

Đến giờ, mọi thứ đều dùng chung một clock. Thiết kế thật thường có vài cái: một clock nhanh để tính toán, một cái khác cho camera, cái thứ ba cho bộ nhớ. Trong bài này, bạn tạo một clock mới, và học cách đưa tín hiệu từ clock này sang clock khác. Nếu làm sai, mô phỏng vẫn báo PASS, còn board thì cứ một giờ lại hỏng một lần.

> **Trước khi bắt đầu:** bạn đọc được báo cáo timing ([bài 9](09_timing_reports.md)). Bạn đã gặp bộ đồng bộ (synchronizer) ở khóa RTL. Không cần board. Các file nằm trong `labs/11_clocks`.

## Bước 1: tạo clock mới

ARM cho ta 100 MHz. Ở bài 10, bạn đã làm một thiết kế chạy 400 MHz. Vậy lấy clock đó ở đâu?

Đừng bao giờ tạo clock bằng logic, chẳng hạn bằng một bộ đếm. Các cạnh của nó sẽ đi trên dây thường và đến mỗi nơi một lúc khác nhau. Chip có các khối riêng cho clock, là **MMCM** và **PLL**. Chúng nhận một clock rồi tạo ra những clock khác, nhanh hơn hoặc chậm hơn.

1. Tạo project mới tên là `clocks`, loại RTL cho KV260, với `-mode out_of_context` như trước.
2. Bấm **IP Catalog**, gõ `clocking` vào ô tìm kiếm rồi bấm đúp vào **Clocking Wizard**.
3. Trong tab **Clocking Options**, nhìn xuống dưới. Clock đầu vào là 100 MHz, đúng cái ta cần. Nhưng hãy đổi **Source** thành *Global buffer*. Các lựa chọn khác có chữ *pin* dành cho clock từ bên ngoài đi vào chip. Clock của ta đến từ ARM, nằm ngay trong chip.

   ![Clock đầu vào](../../03_timing_and_debug/images/wiz_in.png)

4. Trong tab **Output Clocks**, gõ `400` cho `clk_out1`. Đánh dấu tích vào `clk_out2` rồi gõ `150`.

![Hai clock mới](../../03_timing_and_debug/images/wiz_out.png)

*Hình 1. Bạn yêu cầu một tần số (Requested), và thấy khối này làm được bao nhiêu (Actual).*

5. Bấm **OK**, rồi **Generate**.

Bạn dùng nó như mọi module khác:

```systemverilog
  clk_wiz_0 u_clocks (
    .clk_in1  (clk),
    .reset    (1'b0),
    .clk_out1 (clk_400),
    .clk_out2 (clk_150),
    .locked   (locked)
  );
```

`locked` lên 1 khi các clock mới đã ổn định. Trước lúc đó, hãy giữ mạch của bạn ở trạng thái reset.

Bạn không cần `create_clock` cho các clock mới. Vivado biết khối này và tự tính ra chúng.

Hai clock từ cùng một MMCM là hai clock **có liên hệ**: Vivado biết các cạnh của chúng nằm thế nào so với nhau, nên kiểm tra được các đường đi giữa chúng. Phần còn lại của bài nói về những clock **không liên hệ**, ví dụ đến từ hai thạch anh khác nhau.

## Bước 2: chuyện gì có thể sai

`count_bad.sv` có một bộ đếm chạy theo `clk_a`. Bên `clk_b`, có người muốn biết số đếm:

```systemverilog
  always_ff @(posedge clk_a) count_a <= count_a + 1;
  always_ff @(posedge clk_b) count_b <= arrived;
```

`arrived` chính là `count_a` ở đầu bên kia của các sợi dây. Trên chip, không có hai sợi dây nào dài bằng nhau, nên 8 bit không đến cùng lúc. Module nhỏ `wires.sv` đưa những chênh lệch này vào mô phỏng, từ 0.3 đến 1.4 ns.

**Đoán trước:** mỗi bước bộ đếm tăng 1. `count_b` có thể hiện ra những số nào?

1. Thêm `wires.sv`, `sync.sv`, `count_bad.sv`, `count_gray.sv` và `send.sv` làm file thiết kế, và `tb_count.sv` cùng `tb_send.sv` làm file mô phỏng.
2. Đặt `tb_count` làm top của mô phỏng, rồi bấm **Run Simulation** và **Run All**. Đọc *Tcl Console*:

```text
     119034: count_bad jumps from 11 to 10
     126036: count_bad jumps from 10 to 12
     259074: count_bad jumps from 25 to 24
     266076: count_bad jumps from 24 to 26
     399114: count_bad jumps from 39 to 34
wrong steps: count_bad 1746, count_gray 0
```

Bộ đếm trông như chạy lùi! Từ 11 sang 12, ba bit thay đổi: 1011 thành 1100. Nếu `clk_b` đến đúng giữa chừng, nó lấy được vài bit cũ và vài bit mới, ghép lại thành một số chưa từng tồn tại.

![Các bit đến lần lượt](../../03_timing_and_debug/images/skew.svg)

*Hình 2. Từ 3 sang 4, cả ba bit đều đổi. Ở giữa chừng, `clk_b` đọc được 0.*

Không có `wires.sv`, mô phỏng sẽ không thấy lỗi nào. Mô phỏng thông thường không có độ trễ của dây. Vì vậy những lỗi này rất nguy hiểm: **testbench của bạn không tìm ra chúng.**

Còn một mối nguy thứ hai. Nếu một flip-flop nhận giá trị mới đúng vào cạnh clock, nó có thể lơ lửng giữa 0 và 1 trong một thời gian ngắn. Trạng thái này gọi là **metastable**. Sau đó nó sẽ ngả về một bên, nhưng không ai biết là bên nào, và lúc nào.

## Bước 3: một bit

Với một bit đơn, hai flip-flop nối tiếp là đủ:

![Bộ đồng bộ](../../03_timing_and_debug/images/sync2.svg)

*Hình 3. Flip-flop đầu có thể rơi vào trạng thái metastable. Nó có cả một chu kỳ để ổn định lại trước khi flip-flop thứ hai nhìn vào.*

```systemverilog
  (* ASYNC_REG = "TRUE" *) logic meta, stable;

  always_ff @(posedge clk) begin
    meta   <= d;
    stable <= meta;
  end
```

`ASYNC_REG` cho Vivado biết hai cái này dùng để làm gì. Nhờ đó, nó đặt chúng sát nhau để có nhiều thời gian nhất, và không bao giờ biến chúng thành SRL như bạn thấy ở bài 5.

Ba quy tắc cho bộ đồng bộ:

- Tín hiệu phải đi thẳng ra từ một flip-flop, không được qua logic.
- Nó phải đứng yên lâu hơn một chu kỳ của clock mới. Nếu không, chẳng ai thấy nó.
- Dùng **một** bộ đồng bộ cho mỗi tín hiệu, đừng bao giờ dùng mỗi bit của một số một bộ. Sau hai flip-flop, các bit vẫn không đến cùng lúc.

## Bước 4: nhiều bit

Với một con số, bạn có ba cách:

| Cách | Khi nào | File |
|---|---|---|
| **Mã Gray** | bộ đếm chỉ tăng hoặc giảm 1 | `count_gray.sv` |
| **Giữ rồi báo** | thỉnh thoảng mới có một số | `send.sv` |
| **FIFO hai clock** | một dòng dữ liệu, mỗi chu kỳ một số | có trong IP Catalog: *FIFO Generator*, chọn *Independent Clocks* |

Vivado cũng có sẵn các module làm hết những việc này. Tên của chúng bắt đầu bằng `xpm_cdc`, bạn tìm thấy trong *Language Templates*. Trong dự án thật, hãy dùng những module đó. Ở đây ta tự làm để xem bên trong có gì.

Trong **mã Gray**, từ một số sang số kế tiếp chỉ có một bit thay đổi:

| Số | Nhị phân | Gray |
|---|---|---|
| 0 | 000 | 000 |
| 1 | 001 | 001 |
| 2 | 010 | 011 |
| 3 | 011 | 010 |
| 4 | 100 | 110 |

Nếu chỉ một bit đang trên đường đi, `clk_b` sẽ nhận được số cũ hoặc số mới, và cả hai đều ổn. Đó là lý do `count_gray` không có bước nhảy sai nào.

**Giữ rồi báo** dùng được cho mọi loại dữ liệu. Con số nằm chờ trong một thanh ghi và đứng yên. Chỉ một bit, `req`, đi qua bộ đồng bộ. Khi `clk_b` thấy nó thì con số đã nằm đó từ lâu. Một bit thứ hai đi ngược về để báo rằng số tiếp theo có thể đến. Hãy xem `send.sv`, rồi chạy testbench `tb_send` của nó.

## Bước 5: để Vivado đi tìm

Vivado biết hết các clock của bạn, nên nó tìm được mọi tín hiệu đi từ clock này sang clock khác.

1. Thêm `clk.xdc` làm constraint. File này khai báo hai clock, `clk_a` 10 ns và `clk_b` 7 ns.
2. Đặt `count_bad` làm top, tổng hợp, rồi mở thiết kế sau tổng hợp.
3. Chọn **Reports > Timing > Report CDC** trong menu, rồi bấm **OK**.

![Báo cáo cho count_bad](../../03_timing_and_debug/images/cdc_bad.png)

*Hình 4. Vivado tìm ra 8 bit không có bộ đồng bộ.*

4. Bấm **Summary (by type)** ở bên trái để xem đó là loại vấn đề gì.
5. Làm tương tự với `count_gray` và `send`.

| Thiết kế | Vivado nói | Ý nghĩa |
|---|---|---|
| `count_bad` | **Critical**, *Multi-bit unknown CDC circuitry* | 8 bit không được bảo vệ gì cả |
| `count_gray` | **Warning**, *Multi-bit synchronized with ASYNC_REG property* | bit nào cũng có bộ đồng bộ. Vivado không biết đây là mã Gray, nên nó nhờ bạn kiểm tra |
| `send`, các bit `req` và `req_old` | **Info**, *1-bit synchronized with ASYNC_REG property* | ổn |
| `send`, 16 bit của `hold` | **Warning**, *Clock enable controlled CDC structure detected* | con số chỉ được lấy khi `req` đã đến. Đúng như ta muốn |

Vậy một cảnh báo là một câu hỏi dành cho bạn: bạn có giải thích được vì sao chỗ này an toàn không?

Với mọi thiết kế có hơn một clock, hãy xem báo cáo này. **Critical** nghĩa là: ở đây có một chỗ băng qua không được bảo vệ.

Còn một điều nữa phải nói với Vivado. Nó cố kiểm tra timing giữa `clk_a` và `clk_b`, dù các cạnh của chúng có thể nằm ở bất cứ đâu. Việc đó vô nghĩa, và có thể tốn nhiều thời gian. Vì vậy, thiết kế hoàn chỉnh có thêm một dòng trong file XDC (các bài tập ở đây không cần):

```tcl
set_clock_groups -asynchronous -group clk_a -group clk_b
```

Dòng này nghĩa là: đừng kiểm tra các đường đi giữa hai clock này. Nó không làm cho chúng an toàn! Bạn chỉ được viết nó khi mọi chỗ băng qua đều có bộ đồng bộ, báo cáo CDC không có dòng *Critical* nào, và bạn giải thích được từng cảnh báo.

(Thêm một chi tiết cho dự án thật: mã Gray chỉ an toàn khi các bit của nó đến cách nhau không quá khoảng một chu kỳ. `set_clock_groups` tắt luôn cả việc kiểm tra này. Các module `xpm_cdc` có sẵn thì mang theo đúng những constraint cần thiết.)

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| thiết kế chạy được vài phút, rồi một số bị sai | có chỗ băng qua không được bảo vệ | tạo báo cáo CDC |
| slack rất âm giữa hai clock, với thời gian cho phép từ 1 ns trở xuống | hai clock không liên hệ nhưng Vivado vẫn kiểm tra | làm chỗ băng qua cho đúng, rồi dùng `set_clock_groups` |
| mạch không làm gì sau khi khởi động | `locked` vẫn bằng 0, hoặc reset có giá trị sai | xem `locked` trước |
| mất một xung | nó ngắn hơn một chu kỳ của clock mới | bài tập 2 |

## Bài tập

### Bài tập 1: dùng cách nào? (trên giấy)

**Yêu cầu.** Bạn sẽ dùng cách nào để đưa các tín hiệu này sang một clock khác?

| | Tín hiệu |
|---|---|
| a | một nút bấm |
| b | 24 bit của một điểm ảnh, mỗi chu kỳ một điểm mới |
| c | một thiết lập 32 bit mà ARM thỉnh thoảng mới ghi |
| d | con trỏ ghi của một FIFO |
| e | `a & b`, trong đó cả hai đi ra từ flip-flop của clock cũ |

**Hoàn thành khi** câu trả lời nào cũng có lý do.

<details>
<summary>Lời giải</summary>

- **a:** bộ đồng bộ hai flip-flop. (Sau đó phải xử lý thêm chuyện nút bấm bị rung.)
- **b:** FIFO hai clock.
- **c:** giữ rồi báo, như trong `send.sv`.
- **d:** mã Gray. Bên trong FIFO hai clock cũng làm như vậy.
- **e:** trước hết là một thanh ghi ở clock cũ cho `a & b`, rồi mới đến bộ đồng bộ. Phía sau logic có thể có những xung sai rất ngắn, và bộ đồng bộ có thể bắt trúng một xung như thế.

</details>

### Bài tập 2: một xung

**Yêu cầu.** `in_a` bằng 1 trong đúng một chu kỳ của `clk_a`. Khi đó `out_b` phải bằng 1 trong đúng một chu kỳ của `clk_b`. `clk_b` có thể nhanh hơn `clk_a` rất nhiều, hoặc chậm hơn rất nhiều.

**Quy tắc.**

- Một xung vào, một xung ra. Không được mất xung nào, cũng không xung nào được ra hai lần.
- Bạn được dùng module `sync`. Giữa hai xung có ít nhất 20 chu kỳ của `clk_a`.

**Trước khi viết**, hãy nghĩ vì sao chỉ một bộ đồng bộ là chưa đủ. Một xung dài 10 ns sẽ ra sao nếu cứ 46 ns `clk_b` mới có một cạnh?

**File:** `labs/11_clocks/ex/pulse.sv`

**Chạy:** mô phỏng với `labs/11_clocks/ex/tb_pulse.sv` (cần cả `sync.sv`). Sau đó đặt `pulse` làm top, tổng hợp, rồi tạo báo cáo CDC.

**Hoàn thành khi** testbench báo `RESULT: PASS`, và báo cáo CDC không có dòng *Critical* nào.

<details>
<summary>Gợi ý 1</summary>

Một xung qua đi rất nhanh. Một mức thì ở lại. Hãy đổi mức mỗi khi có xung.

</details>

<details>
<summary>Gợi ý 2</summary>

`send.sv` làm đúng như vậy với `req`. Bên `clk_b`, bạn so mức hiện tại với giá trị của nó ở chu kỳ trước.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module pulse (
  input  logic clk_a, clk_b,
  input  logic in_a,
  output logic out_b
);
  logic level = 0, level_b, level_old = 0;

  always_ff @(posedge clk_a)
    if (in_a) level <= ~level;            // a pulse becomes a change

  sync u_sync (.clk(clk_b), .d(level), .q(level_b));

  always_ff @(posedge clk_b) begin
    level_old <= level_b;
    out_b     <= (level_b != level_old);  // a change becomes a pulse
  end
endmodule
```

</details>

## Cần nhớ

- Clock mới lấy từ MMCM, không bao giờ lấy từ logic.
- Một bit cần hai flip-flop có `ASYNC_REG`. Một con số cần mã Gray, cách giữ rồi báo, hoặc FIFO.
- Mô phỏng không cho thấy những lỗi này. Hãy dùng **Report CDC**.
- `set_clock_groups` tắt đi một phép kiểm tra. Nó không bảo vệ gì cả.

Ở [bài 12](12_ila.md), bạn sẽ đi tìm một lỗi chỉ xảy ra trên board thật.
