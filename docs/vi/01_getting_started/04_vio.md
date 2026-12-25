<!-- en: a773c41 -->
# Bài 4: nút bấm và đèn LED trên màn hình

KV260 không có nút bấm hay đèn LED nào dành cho mạch của ta. Học xong bài này, bạn sẽ có cả hai, ngay trên màn hình máy tính. Bạn bấm một nút trong Vivado, và một mạch thật trong FPGA phản ứng lại.

> **Trước khi bắt đầu:** board đang chạy và bạn nạp được thiết kế bằng Jupyter ([bài 3](03_the_board.md)). Bạn cần project Vivado `blink` từ [bài 2](02_first_bitstream.md), và cáp micro-USB nối giữa J4 và máy tính. Các file nằm trong `labs/04_vio`.

## VIO là gì

Vivado có sẵn một khối tên là **VIO** (virtual input/output, đầu vào và đầu ra ảo). Bạn đặt nó vào thiết kế, bên cạnh mạch của mình. Nó nói chuyện với Vivado qua cáp USB.

![VIO đứng giữa Vivado và mạch của ta](../../01_getting_started/images/vio.svg)

*Hình 1. Tên các chân được đặt theo phía VIO. Cái mà mạch của ta gửi ra là đầu vào của VIO.*

Kết nối này dùng **JTAG**, một chuẩn cũ để nhìn vào bên trong chip. Nó chậm. Vivado đọc các giá trị khoảng hai lần mỗi giây, trong khi mạch của ta đi 100 triệu bước cũng trong một giây đó. Với nút bấm và đèn thì như vậy là đủ. Nếu muốn thấy từng chu kỳ clock, bạn cần ILA ở bài 12.

## Mạch

`press.sv` có một nút bấm và một tổng. Mỗi lần bấm, tổng tăng thêm `step`.

```systemverilog
// Each press of the button adds step to the total.
module press (
  input  logic       clk, rst_n,
  input  logic       btn,
  input  logic [3:0] step,
  output logic [7:0] total
);
  logic btn_old;                         // the button one cycle ago

  always_ff @(posedge clk)
    if (!rst_n) begin
      btn_old <= 0;
      total   <= 0;
    end else begin
      btn_old <= btn;
      if (btn && !btn_old) total <= total + step;
    end
endmodule
```

**Đoán trước:** chuyện gì xảy ra nếu bỏ `btn_old` và chỉ viết `if (btn)`? Hãy nghĩ xem ngón tay giữ nút bao lâu, và một chu kỳ clock dài bao nhiêu.

Một cú bấm nhanh kéo dài khoảng một phần mười giây. Đó là 10 triệu chu kỳ clock, và chu kỳ nào mạch cũng sẽ cộng thêm `step`. Vì vậy ta cần đúng thời điểm nút **chuyển** từ 0 lên 1. Mạch nhớ trạng thái của nút ở chu kỳ trước. Nếu trước đó là 0 và bây giờ là 1, tức là có người vừa bấm.

![Tìm thời điểm bắt đầu bấm](../../01_getting_started/images/edge.svg)

*Hình 2. Nút được giữ trong 5 chu kỳ, nhưng tổng chỉ đổi một lần.*

Cách làm này gọi là **phát hiện cạnh** (edge detection). Bạn sẽ cần nó mỗi khi có thứ gì đó chậm, như con người hay một chương trình, khởi động một việc trong mạch.

`top_vio.sv` nối mọi thứ lại như Hình 1. Hãy mở ra và so sánh. Trong đó vẫn còn `blink`, nên nếu bạn có đèn LED trên Pmod thì nó vẫn hoạt động.

## Bước 1: chép project

Bạn không phải vẽ lại hệ thống xử lý. Hãy lấy project của bài 2 và đặt cho nó tên mới.

1. Mở project `blink`.
2. Trong menu, chọn **File > Project > Save As**. Gõ tên `vio` rồi bấm **OK**.

   ![Tên mới cho project](../../01_getting_started/images/save_as.png)

3. Bấm **Add Sources**, chọn *Add or create design sources*, thêm `press.sv` và `top_vio.sv` trong `labs/04_vio`. Bấm **Finish**.
4. Hãy mô phỏng `press` trước khi dựng bất cứ thứ gì. Bấm **Add Sources** lần nữa, chọn *Add or create simulation sources* rồi thêm `tb_press.sv`. Đặt nó làm top dưới *Simulation Sources* và chạy mô phỏng như ở bài 2. Bài kiểm tra này cần 2070 ns, mà Vivado dừng sau 1000 ns, nên hãy bấm **Run All** (F3) một lần. Bây giờ bạn phải thấy `RESULT: PASS`. Đóng mô phỏng lại.

## Bước 2: tạo VIO

1. Bấm **IP Catalog** trong Flow Navigator. Đây là danh sách các khối có sẵn của Vivado. Gõ `vio` vào ô tìm kiếm rồi bấm đúp vào **VIO (Virtual Input/Output)**.

   ![VIO trong IP Catalog](../../01_getting_started/images/catalog.png)

2. Giữ nguyên tên `vio_0`, vì `top_vio.sv` dùng tên này. Gõ 2 cho số đầu dò vào (input probe) và 2 cho số đầu dò ra (output probe).

   ![Số lượng đầu dò](../../01_getting_started/images/vio_general.png)

3. Mở tab **PROBE_IN Ports**. `PROBE_IN0` có 8 bit, còn `PROBE_IN1` vẫn là 1.

   ![Độ rộng của các đầu vào](../../01_getting_started/images/vio_in.png)

4. Mở tab **PROBE_OUT Ports**. `PROBE_OUT1` có 4 bit và giá trị ban đầu là `0x1`.

   ![Độ rộng của các đầu ra](../../01_getting_started/images/vio_out.png)

5. Bấm **OK**, rồi bấm **Generate** ở cửa sổ tiếp theo.
6. Trong *Sources*, bấm chuột phải vào `top_vio` rồi chọn **Set as Top**. Nếu không thấy dòng này trong menu, hãy chờ chữ *Updating* biến mất rồi thử lại.

   ![Module top mới](../../01_getting_started/images/top.png)

7. Bấm **Generate Bitstream**, rồi **Yes** và **OK**. Khi xong, chọn **Open Hardware Manager**. Bạn sẽ cần nó ở bước 4.

   ![Bitstream đã xong](../../01_getting_started/images/open_hw.png)

## Bước 3: nạp thiết kế

> **Khoan! Đừng bấm *Open target* trong Vivado vội.** Khi Linux không có việc gì làm, nó cho các bộ xử lý ARM ngủ. Nếu Vivado mở kết nối JTAG đúng lúc đó, cả board có thể treo cứng. Board của chúng tôi từng bị như vậy, và chỉ còn cách rút điện. Vì thế, trước hết ta bảo Linux đừng ngủ.

1. Trong Jupyter, tạo thư mục `vio` rồi đưa hai file lên, như ở bài 3:

   | Từ `work/vio` | Tên mới |
   |---|---|
   | `vio.runs/impl_1/top_vio.bit` | `vio.bit` |
   | `vio.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `vio.hwh` |

2. Tạo một notebook mới trong thư mục này, và chạy ô sau trước tiên:

   ```python
   from glob import glob
   for name in glob('/sys/devices/system/cpu/cpu*/cpuidle/state*/disable'):
       open(name, 'w').write('1')
   ```

   Linux trình bày nhiều thiết lập của nó dưới dạng các file nhỏ. Ô này ghi số 1 vào file `disable` cho từng kiểu ngủ của từng bộ xử lý. Hiệu lực kéo dài đến lần khởi động tiếp theo của board, nên **sau mỗi lần khởi động, hãy chạy lại ô này**.

3. Nạp thiết kế ở ô tiếp theo:

   ```python
   from pynq import Overlay
   ol = Overlay('vio.bit')
   ol.is_loaded()
   ```

   ![Không ngủ nữa, và thiết kế đã nạp](../../01_getting_started/images/sleep.png)

## Bước 4: kết nối Vivado

1. Trong Hardware Manager, bấm **Open target** ở dòng màu xanh lá rồi chọn **Auto Connect**.

   ![Kết nối Vivado với board](../../01_getting_started/images/open_target.png)

   Vivado tìm thấy chip và VIO bên trong. Cửa sổ `hw_vio_1` mở ra ở bên phải.

2. Bấm dấu cộng trong cửa sổ này. Bấm vào dòng `hw_vio_1`, nghĩa là chọn mọi tín hiệu bên dưới nó, rồi bấm **OK**.

   ![Các tín hiệu của VIO](../../01_getting_started/images/add_probes.png)

   Vivado hiện đúng tên trong code của bạn. Nó biết những tên này nhờ file `top_vio.ltx`, được tạo ra cùng với bitstream. `led_OBUF` chính là `led`: bước tổng hợp đã đặt một bộ đệm đầu ra phía sau, và tín hiệu lấy tên theo đó.

3. Nhìn vào `led_OBUF`. Giá trị của nó đổi qua đổi lại giữa 0 và 1. Đây là `blink`, trên con chip thật.

Bây giờ ta làm cho nó trông giống một board thật:

4. Bấm chuột phải vào `btn` rồi chọn **Active-High Button**.

   ![Biến tín hiệu thành nút bấm](../../01_getting_started/images/btn_menu.png)

5. Bấm chuột phải vào `led_OBUF` rồi chọn **LED**. Lấy màu xám cho mức thấp và màu xanh lá cho mức cao.

   ![Màu của đèn LED](../../01_getting_started/images/led.png)

6. Bấm chuột phải vào `total` rồi chọn **Radix > Unsigned Decimal**.

## Bước 5: chơi thử

1. Bấm nút ở `btn` ba lần. `total` đếm 1, 2, 3.
2. Bấm mũi tên nhỏ ở dòng `step`, gõ `5` rồi bấm **OK**.
3. Bấm nút lần nữa.

![Tổng sau bốn lần bấm](../../01_getting_started/images/total.png)

*Hình 3. Ba lần cộng 1 và một lần cộng 5. Mũi tên trong cột Activity cho biết giá trị vừa thay đổi.*

4. Giữ nút vài giây. **Đoán trước:** `total` sẽ thế nào?

Nó chỉ đổi một lần, lúc bạn vừa bấm xuống. Đó là nhờ mạch phát hiện cạnh.

5. Khi chơi xong, bấm dấu chéo ở đầu bên phải của vạch xanh **HARDWARE MANAGER** để đóng kết nối.

## Tốn bao nhiêu?

Mở thiết kế sau implementation và xem mức sử dụng, hoặc đọc trong tab *Design Runs*:

| Thiết kế | LUT | Flip-flop | Slack xấu nhất |
|---|---|---|---|
| `blink` (bài 2) | 20 | 27 | 7.589 ns |
| `blink`, `press` và VIO | 593 | 1087 | 6.994 ns |

Gần như toàn bộ là do VIO và phần kết nối với JTAG. Trên chip này nó chỉ chiếm nửa phần trăm. Dù vậy, khi thiết kế đã xong thì hãy bỏ nó ra. Nó là dụng cụ, không phải một phần của mạch.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| board không trả lời nữa, kể cả trong terminal | bộ xử lý đang ngủ khi Vivado kết nối | rút điện, khởi động lại, và chạy ô đầu tiên trước khi kết nối |
| *Auto Connect* không tìm thấy gì | chưa cắm cáp USB vào J4, hoặc cáp chỉ sạc được | thử cáp khác |
| Vivado thấy chip nhưng không thấy VIO | trong FPGA đang là thiết kế khác | nạp lại `vio.bit`, rồi bấm chuột phải vào chip và chọn **Refresh Device** |
| bấm mà `total` không đổi | `step` bằng 0 | gõ số khác |
| lỗi về các chân của `led` | `top.xdc` vẫn còn bốn đèn LED của bài tập 3 ở bài 2 | trả lại file cũ, như đã hướng dẫn ở đó |
| lỗi về `vio_0` khi tổng hợp | VIO mang tên khác, hoặc sai độ rộng | so với các hình ở bước 2 |
| critical warning về *reference checkpoint* | Vivado định dùng lại kết quả của `blink` cho nhanh, nhưng không khớp | không cần làm gì, nó sẽ tổng hợp lại toàn bộ |

## Bài tập

### Bài tập 1: tính toán (trên giấy)

**Yêu cầu.** Trả lời mà không dùng board.

1. Bạn quên mạch phát hiện cạnh. `step` bằng 1, và bạn giữ nút đúng 1 ms. Bộ đếm tăng thêm bao nhiêu? Nếu ban đầu bằng 0 thì cuối cùng `total` 8 bit hiện số nào?
2. `step` bằng 15 và `total` bằng 0. Phải bấm bao nhiêu lần thì `total` nhỏ hơn giá trị ngay trước đó?
3. Đèn của `blink` đổi hai lần mỗi giây, và Vivado cũng đọc khoảng hai lần mỗi giây. Nếu đèn đổi 1000 lần mỗi giây, bạn sẽ thấy gì trên màn hình?
4. Vì sao mạch không cần bộ đồng bộ (synchronizer) cho `btn`, dù nút bấm đến từ một máy tính khác? (Hãy xem các cổng của `vio_0`.)

**Hoàn thành khi** mỗi câu đều có đáp án.

<details>
<summary>Lời giải</summary>

1. 1 ms có 100,000 chu kỳ, nên bộ đếm tăng thêm 100,000. Tổng hiện phần dư khi chia cho 256: 100,000 = 390 x 256 + 160, vậy bạn thấy 160.
2. 18 lần. Sau 17 lần bấm, tổng là 255, số lớn nhất của 8 bit. Lần tiếp theo được 270, và 270 - 256 = 14.
3. Vài giá trị trông như ngẫu nhiên. Vivado chỉ thỉnh thoảng lấy một mẫu. Dù vậy, mũi tên trong cột *Activity* vẫn cho biết tín hiệu có thay đổi giữa hai lần lấy mẫu.
4. VIO có đầu vào `clk`, và các đầu ra của nó đi ra từ flip-flop dùng chính clock này. Việc chuyển từ clock này sang clock kia đã được làm bên trong VIO. Với một nút bấm thật nối vào chân chip, bạn sẽ cần bộ đồng bộ.

</details>

### Bài tập 2: xúc xắc

**Yêu cầu.** Khi nút đang được giữ, `value` chạy lần lượt qua 1, 2, 3, 4, 5, 6 rồi quay lại 1. Khi thả nút, nó đứng yên.

| Chu kỳ | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| `btn` | 0 | 1 | 1 | 1 | 1 | 1 | 1 | 0 | 0 |
| `value` | 1 | 1 | 2 | 3 | 4 | 5 | 6 | 1 | 1 |

**Quy tắc.**

- Sau khi reset, `value` bằng 1.
- Nó không bao giờ hiện 0 hay 7.

**Trước khi viết**, hãy quyết định: ở đây có cần phát hiện cạnh không? Và vì sao không ai phải thêm số ngẫu nhiên vào?

**File:** `labs/04_vio/ex/dice.sv`. Testbench `tb_dice.sv` nằm trong cùng thư mục.

**Chạy:** thêm cả hai file vào project, `dice.sv` là file thiết kế còn `tb_dice.sv` là file mô phỏng. Đặt `tb_dice` làm top dưới *Simulation Sources*, rồi bấm **Run Simulation**, **Run Behavioral Simulation** và **Run All**.

**Hoàn thành khi** Tcl Console báo `RESULT: PASS`.

<details>
<summary>Gợi ý</summary>

Đây là một bộ đếm có tín hiệu cho phép (enable). Trường hợp đặc biệt là số 6.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module dice (
  input  logic       clk, rst_n,
  input  logic       btn,
  output logic [2:0] value
);
  always_ff @(posedge clk)
    if (!rst_n)
      value <= 1;
    else if (btn)
      value <= (value == 6) ? 1 : value + 1;
endmodule
```

Bạn không cần phát hiện cạnh, vì ở đây mạch phải làm việc trong mọi chu kỳ mà nút còn được giữ. Nó quay khoảng 17 triệu vòng mỗi giây. Không ai thả nút chính xác đến mức đó được, nên kết quả trông như ngẫu nhiên.

</details>

### Bài tập 3: đem ra chơi

**Yêu cầu.** Đưa xúc xắc lên board.

1. Trong `top_vio.sv`, thay `press` bằng `dice`. VIO vẫn đòi 8 bit ở `probe_in0`, mà `value` chỉ có 3 bit. Hãy điền thêm các số 0: `{5'b0, value}`.
2. Tạo bitstream, chép hai file lên board với tên `dice.bit` và `dice.hwh`, rồi nạp chúng từ một notebook trong thư mục mới `dice`. Từ lần trước đến giờ board có bị tắt không? Nếu có, đừng quên chạy ô chống ngủ.
3. Kết nối Vivado và tung xúc xắc 12 lần. Nếu kết nối từ lần trước vẫn còn, bấm chuột phải vào chip và chọn **Refresh Device**. Ghi lại các số.

Trong danh sách tín hiệu, bạn còn thấy năm tín hiệu tên là `<const0>`. Đó là năm số 0 đứng trước `value`. Hãy bấm chọn chúng rồi xóa bằng dấu trừ.

**Hoàn thành khi** bạn có 12 số, tất cả đều từ 1 đến 6.

**Nghĩ thêm:** làm sao kiểm tra xem xúc xắc có công bằng không? Bấm tay như vậy đã đủ chưa?

<details>
<summary>Lời giải</summary>

```systemverilog
  logic [2:0] value;

  dice dice (.clk, .rst_n, .btn, .value);

  vio_0 vio (
    .clk        (clk),
    .probe_in0  ({5'b0, value}),
    .probe_in1  (led),
    .probe_out0 (btn),
    .probe_out1 (step)
  );
```

Bây giờ `step` không đi đến đâu cả. Cứ để dây `logic [3:0] step;` trong file, nhờ vậy bạn không phải tạo VIO mới.

Chúng tôi dùng một script nhỏ để tung 60 lần. Mọi số đều từ 1 đến 6. Số 3 ra 14 lần còn số 4 chỉ ra 5 lần, nhưng ngay cả chuyện này cũng có thể hoàn toàn do may rủi.

Chỉ với 12 lần tung thì chưa nói được gì nhiều về xúc xắc. Bạn cần hàng trăm lần, mà chẳng ai muốn bấm nhiều như vậy. Ở phần D, một chương trình Python trên board có thể làm thay bạn.

</details>

## Cần nhớ

- VIO cho bạn nút bấm và đèn trên màn hình, dùng được với mọi thiết kế.
- Một cú bấm kéo dài hàng triệu chu kỳ clock. Nếu việc gì chỉ được xảy ra một lần, hãy tìm cạnh.
- Tắt chế độ ngủ của bộ xử lý trước khi nối Vivado với board đang chạy.
- VIO chậm. Nó cho thấy các mẫu, không phải từng chu kỳ.

Phần A kết thúc ở đây. Bạn đã đưa được một thiết kế từ code lên board, và nhìn được vào bên trong nó. Sang phần B, bạn sẽ học cách code trở thành LUT, DSP và bộ nhớ, và cách viết code hợp với con chip này. Phần đó bắt đầu từ [bài 5](../02_rtl_for_fpgas/05_code_to_luts.md), và không cần đến board.
