<!-- en: a773c41 -->
# Bài 2: từ RTL đến bitstream

Học xong bài này, bạn sẽ có một file biến FPGA trên board thành mạch của riêng bạn: một đèn LED nhấp nháy. Trên đường đi, bạn sẽ mô phỏng mạch, lấy clock từ bộ xử lý, và nối mạch ra một chân.

> **Trước khi bắt đầu:** bạn đã học [bài 1](01_inside_the_fpga.md) và biết cách tạo project. Các file nằm trong `labs/02_bitstream`. Bài này vẫn chưa cần board, đến bài 3 bạn mới nạp file.

## Clock lấy từ đâu?

Lần trước ta chỉ có các cổng. Đèn LED nhấp nháy thì cần clock. Trên nhiều board FPGA, clock vào từ một chân nối với bộ dao động. Trên KV260, clock thường đến từ **hệ thống xử lý** (processor system, viết tắt là PS), tức khối có các bộ xử lý ARM ở phía trái con chip. Khối này gửi được tối đa bốn clock sang phần FPGA, kèm theo một tín hiệu reset.

![Hệ thống xử lý cấp clock và reset cho mạch của ta](../../01_getting_started/images/system.svg)

*Hình 1. Thứ ta sẽ dựng. Khung lớn là con chip.*

Phần FPGA hay được gọi là **PL** (programmable logic). Từ giờ trở đi, bạn sẽ gặp hai tên PS và PL trong mọi cửa sổ.

Vậy ta cần ba thứ:

| File | Là gì | Ai viết |
|---|---|---|
| `blink.sv` | mạch của ta | ta viết |
| `ps_wrapper` | hệ thống xử lý | Vivado, sau vài lần bấm chuột |
| `top.sv` | ghép hai cái lại | ta viết |

## Mạch nhấp nháy

```systemverilog
// The LED changes every HALF cycles. With 100 MHz and HALF = 50 million, that is once in half a second.
module blink #(
  parameter HALF = 50_000_000
) (
  input  logic clk, rst_n,
  output logic led
);
  logic [$clog2(HALF)-1:0] count;

  always_ff @(posedge clk)
    if (!rst_n) begin
      count <= 0;
      led   <= 0;
    end else if (count == HALF - 1) begin
      count <= 0;
      led   <= ~led;
    end else
      count <= count + 1;
endmodule
```

Clock 100 MHz có 100 triệu chu kỳ mỗi giây. Đèn cần sáng nửa giây rồi tắt nửa giây, nên bộ đếm đếm đến 50 triệu.

**Đoán trước:** như vậy cần bao nhiêu flip-flop? Ghi con số của bạn ra giấy.

## Bước 1: tạo project

1. Ở trang đầu, bấm **Create Project** rồi **Next**.

   ![Trang đầu của Vivado](../../01_getting_started/images/start.png)

2. Đặt tên là `blink`, để trong thư mục `work`. Bấm **Next**, chọn **RTL Project**, rồi bấm **Next**.
3. Bấm **Add Files** và lấy `blink.sv` cùng `top.sv` trong `labs/02_bitstream`. Bạn có thể giữ **Ctrl** để chọn cả hai một lúc. Bấm **Next**.
4. Lần này ta có constraint. Bấm **Add Files**, lấy `top.xdc`, rồi bấm **Next**.

   ![Danh sách file constraint](../../01_getting_started/images/xdc_file.png)

5. Chọn board như ở bài 1: **Boards**, tìm `kv260`, bấm vào tên board. Sau đó **Next** và **Finish**.

## Bước 2: thêm testbench

Testbench không phải là một phần của chip, nên Vivado để nó trong một danh sách riêng.

1. Bấm **Add Sources** trong Flow Navigator, chọn **Add or create simulation sources**. Bấm **Next**.

   ![Thêm một file mô phỏng](../../01_getting_started/images/add_sim.png)

2. Bấm **Add Files**, lấy `tb_blink.sv`, rồi bấm **Finish**.
3. Trong *Sources*, bấm mũi tên nhỏ trước `top`, `Simulation Sources` và `sim_1` để mở ra.

![Các file của project](../../01_getting_started/images/missing_ps.png)

*Hình 2. Dấu hỏi đỏ là module mà Vivado không tìm thấy.*

`top.sv` dùng module `ps_wrapper` mà chưa ai làm ra. Ta sẽ tạo nó ở bước 4. Mô phỏng `blink` thì không cần đến nó.

4. Bấm chuột phải vào `tb_blink` rồi chọn **Set as Top**. Nhớ chọn cái nằm dưới *Simulation Sources*.

## Bước 3: mô phỏng

Chẳng ai muốn mô phỏng 50 triệu chu kỳ chỉ để thấy đèn đổi một lần. Vì vậy `HALF` là một tham số, và testbench đặt nó bằng 5.

1. Trong Flow Navigator, bấm **Run Simulation** rồi **Run Behavioral Simulation**.
2. Tìm dòng `RESULT: PASS` trong Tcl Console.

   > Vivado dừng sau 1000 ns, còn bài kiểm tra này ngắn hơn thế. Nhiều bài sau sẽ dài hơn. Nếu không thấy dòng nào có `RESULT`, hãy bấm **Run All** (F3) trên thanh công cụ **một lần** rồi nhìn lại. Khi bài kiểm tra đã kết thúc bằng `$finish` thì đừng bấm nữa: clock sẽ chạy mãi, và bạn phải dừng nó bằng **Break**.

![Mô phỏng đã xong](../../01_getting_started/images/sim.png)

3. Mở tab *Untitled 1* phía trên phần code. Đây là dạng sóng. Bấm nút *Zoom Fit* để thấy toàn bộ.

![Dạng sóng của đèn LED nhấp nháy](../../01_getting_started/images/wave.png)

*Hình 3. Hãy đếm số chu kỳ clock giữa hai lần `led` thay đổi. Có 5 chu kỳ.*

4. Đóng mô phỏng bằng dấu chéo nhỏ ở đầu bên phải của vạch xanh **SIMULATION**, rồi bấm **OK**. Không cần lưu dạng sóng.

Nếu ở đây có gì sai, hãy sửa ngay. Về sau, mỗi lần sửa bạn phải chờ vài phút mới thấy kết quả, còn trong mô phỏng chỉ mất vài giây.

## Bước 4: thêm hệ thống xử lý

Hệ thống xử lý được vẽ trong một **block design**, tức là một sơ đồ mà bạn đặt các khối có sẵn vào rồi nối chúng lại.

1. Bấm **Create Block Design** trong Flow Navigator. Đặt tên là `ps`. Tên này quan trọng, vì `top.sv` tìm đúng `ps_wrapper`. Bấm **OK**.

   ![Đặt tên cho block design](../../01_getting_started/images/new_bd.png)

2. Bấm dấu cộng giữa sơ đồ trống.

   ![Sơ đồ trống](../../01_getting_started/images/bd_empty.png)

3. Gõ `zynq` rồi bấm đúp vào **Zynq UltraScale+ MPSoC**.

   ![Tìm hệ thống xử lý](../../01_getting_started/images/add_ip.png)

4. Một dòng màu xanh lá hiện ra. Bấm **Run Block Automation**.

   ![Hệ thống xử lý trong sơ đồ](../../01_getting_started/images/ps_added.png)

   Giữ dấu tích ở *Apply Board Preset* rồi bấm **OK**. Vivado đặt hàng trăm tùy chọn cho riêng board này, chẳng hạn loại chip nhớ. Đó là lý do ta chọn board chứ không chỉ chọn chip.

   ![Thiết lập sẵn cho board](../../01_getting_started/images/automation.png)

5. Bấm đúp vào khối để mở phần cài đặt. Mở trang **PS-PL Configuration**, rồi *PS-PL Interfaces* và *Master Interface*. Bỏ cả hai dấu tích. Đây là các đường truyền dữ liệu giữa bộ xử lý và FPGA, đến phần D ta mới dùng. Nếu để nguyên, chúng đòi phải có clock và Vivado sẽ báo lỗi.

   ![Tắt hai giao diện](../../01_getting_started/images/ps_axi.png)

6. Vẫn trong cửa sổ này, hãy xem clock. Mở **Clock Configuration**, tab **Output Clocks**, rồi *Low Power Domain Clocks* và *PL Fabric Clocks*. PL0 là clock của ta, 100 MHz. Bạn không phải đổi gì cả. Bấm **OK**.

   ![Clock cho FPGA](../../01_getting_started/images/ps_clock.png)

   Cột cuối ghi 99.999 MHz. Clock này được tạo bằng cách chia một clock nhanh hơn, và đây là giá trị gần nhất có thể đạt được. Với đèn LED thì chẳng khác gì.

7. Bấm chuột phải vào chân `pl_clk0` rồi chọn **Make External**. Làm tương tự với `pl_resetn0`.

   ![Đưa một chân ra ngoài](../../01_getting_started/images/make_external.png)

   Bây giờ sơ đồ có hai đầu ra, `pl_clk0_0` và `pl_resetn0_0`. Phần `_0` ở cuối là do Vivado tự thêm, và `top.sv` dùng đúng hai tên này.

8. Bấm **Validate Design**. Vivado phải báo không có lỗi hay critical warning nào. Sau đó bấm **Save**.

   ![Sơ đồ hoàn chỉnh](../../01_getting_started/images/bd_done.png)

9. `top.sv` không dùng được sơ đồ, nhưng dùng được module. Mở tab **Sources**, bấm chuột phải vào `ps` rồi chọn **Create HDL Wrapper**.

   ![Menu của block design](../../01_getting_started/images/wrapper_menu.png)

   Giữ nguyên *Let Vivado manage wrapper and auto-update* rồi bấm **OK**.

   ![Câu hỏi về wrapper](../../01_getting_started/images/wrapper.png)

Nhìn lại `top` trong *Sources*. Dấu hỏi đã biến mất.

![Các module đã đủ](../../01_getting_started/images/hierarchy.png)

*Hình 4. Bây giờ `top` có hai phần: hệ thống xử lý và `blink`.*

## Bước 5: đọc constraint

Trong *Sources*, mở *Constraints* rồi bấm đúp vào `top.xdc`:

```tcl
# Pin 1 of the Pmod connector J2
set_property PACKAGE_PIN H12      [get_ports led]
set_property IOSTANDARD  LVCMOS33 [get_ports led]
```

File XDC nói những điều mà RTL không nói được. Dòng đầu chọn chân của chip. Dòng thứ hai chọn điện áp và kiểu tín hiệu: LVCMOS33 là logic thông thường với mức 3.3 V. Cả hai phải khớp với board. FPGA không biết đầu dây bên kia có gì, và một điện áp sai có thể làm hỏng thiết bị.

KV260 có một cổng cắm cho các module nhỏ, gọi là **Pmod** J2. Đây là các tín hiệu của nó:

| Chân Pmod | 1 | 2 | 3 | 4 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|
| Chân của chip | H12 | E10 | D10 | C11 | B10 | E12 | D11 | B11 |

(Chân 5 và 11 là đất, chân 6 và 12 là 3.3 V.)

Clock không có trong file XDC của ta. Hệ thống xử lý có constraint riêng, và trong đó đã ghi `pl_clk0` là 100 MHz.

## Bước 6: tạo bitstream

1. Bấm **Generate Bitstream**, gần cuối Flow Navigator. Vivado nhận ra rằng chưa có gì được dựng, nên đề nghị làm luôn mọi bước phía trước. Bấm **Yes** rồi **OK**.
2. Chờ. Lần đầu mất vài phút, vì Vivado phải tổng hợp cả hệ thống xử lý. Góc trên bên phải của cửa sổ cho biết nó đang ở bước nào.
3. Khi xong, chọn **Open Implemented Design** rồi bấm **OK**.

   ![Bitstream đã xong](../../01_getting_started/images/bit_done.png)

![Thiết kế hoàn chỉnh](../../01_getting_started/images/implemented.png)

*Hình 5. Thiết kế hoàn chỉnh, phần timing nằm phía dưới.*

Trước khi tin một thiết kế nào, hãy xem tab **Timing**. Dòng dưới cùng phải ghi *All user specified timing constraints are met*. Con số cạnh *Worst Negative Slack* là thời gian còn dư ở đường chậm nhất: clock cho ta 10 ns, và còn dư 7.589 ns. Nếu số này âm, mạch quá chậm so với clock và có thể chạy sai theo bất kỳ kiểu nào. Bài 9 sẽ nói kỹ về cửa sổ này.

Còn số flip-flop bạn đoán thì sao? Mở tab **Design Runs** và đọc cột *FF* ở dòng `impl_1`. Đáp số là 27: bộ đếm cần 26 bit, vì 2^26 khoảng 67 triệu còn 2^25 chỉ có 33 triệu, và `led` cần thêm một cái nữa.

## File nằm ở đâu?

| File | Thư mục trong `work/blink` | Để làm gì |
|---|---|---|
| `top.bit` | `blink.runs/impl_1` | bitstream, khoảng 7.8 MB |
| `ps.hwh` | `blink.gen/sources_1/bd/ps/hw_handoff` | mô tả block design cho phần mềm trên board |

Mọi thiết kế trên chip này đều cho bitstream cùng kích thước, dù chỉ có một đèn LED hay dùng kín cả chip. File luôn chứa đủ các bit của mọi LUT và mọi công tắc. Ở đây phần lớn các bit bằng 0.

Đến bài 3, bạn sẽ mang cả hai file này lên board.

## Chuẩn bị một đèn LED

KV260 có vài đèn LED, nhưng không cái nào nối với phần FPGA. DS35 và DS36 thuộc về bộ xử lý, còn DS34 chỉ cho biết đã có thiết kế được nạp. Vì vậy bạn cần một đèn LED riêng cắm vào Pmod. Đây là việc nhỏ bạn tự làm trước bài 3.

Bạn có thể mua một module Pmod có sẵn đèn LED rồi cắm vào J2. Hoặc bạn tự nối một đèn LED với một điện trở và ba sợi dây:

![Đèn LED và điện trở nối giữa chân 1 và chân 5 của Pmod](../../01_getting_started/images/led.svg)

*Hình 6. Từ chân 1, qua điện trở và đèn LED, xuống đất ở chân 5.*

1. Tìm chân 1 của J2. Cổng Pmod có đánh dấu chân này trên board. Theo chuẩn, khi nhìn thẳng vào cổng, chân 1 ở góc trên bên phải, còn chân 5 và 6 ở bên trái.
2. Dùng đồng hồ đo kiểm tra lại trước khi nối bất cứ thứ gì. Bật board lên và đo giữa chân 6 và chân 5. Bạn phải thấy 3.3 V. Nếu không, bạn đang ở nhầm đầu.
3. Tắt board và rút dây nguồn.
4. Nối chân 1 với điện trở, điện trở với chân dài của đèn LED, và chân ngắn với chân 5 (đất).
5. Nhìn lại một lần nữa. Chân 6 có 3.3 V nằm ngay cạnh chân 5, và hai chân này không bao giờ được chạm nhau.

> **Vì sao cần điện trở?** Đèn LED lấy được bao nhiêu dòng điện thì lấy bấy nhiêu, có thể làm hỏng chính nó và cả chân của chip. Với 330 ohm và một đèn LED đỏ (khoảng 2 V), dòng điện là (3.3 - 2) / 330, tức khoảng 4 mA. Chừng đó đủ để thấy sáng. Đừng dùng điện trở nhỏ hơn 330 ohm.

Với đèn chạy ở bài tập 3, bạn cần bốn bộ như vậy ở các chân 1 đến 4. Cả bốn có thể dùng chung chân đất.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `ps_wrapper` vẫn có dấu hỏi | block design mang tên khác | tạo lại với tên `ps`, hoặc sửa tên trong `top.sv` |
| lỗi về cổng `pl_clk0_0` | chân chưa đưa ra ngoài, hoặc mang tên khác | so với hình ở bước 4 |
| lỗi về `maxihpm0_fpd_aclk` | một trong hai giao diện AXI vẫn đang bật | bước 4, mục 5 |
| mô phỏng chạy với `top` | nhầm module làm top | bước 2, mục 4 |

Với những lỗi khác, hãy mở tab **Messages** và đọc lỗi đầu tiên, đừng đọc lỗi cuối. Các lỗi sau thường chỉ là hệ quả của lỗi đầu.

## Bài tập

### Bài tập 1: tính toán (trên giấy)

**Yêu cầu.** Trả lời mà không dùng Vivado.

1. Đèn LED cần đổi 5 lần mỗi giây. `HALF` bằng bao nhiêu?
2. Khi đó bộ đếm có bao nhiêu bit?
3. Có người quên đặt tham số trong testbench. `led` phải đổi một lần. Thời gian mô phỏng dài bao nhiêu, và vì sao sau *Run Behavioral Simulation* không có gì xảy ra? (Vivado dừng sau 1000 ns.)
4. Clock là 99.999 MHz chứ không phải 100 MHz. Sau bao nhiêu giờ thì đèn chậm một giây so với clock hoàn hảo?

**Hoàn thành khi** mỗi câu có một con số.

<details>
<summary>Lời giải</summary>

1. 100 triệu / 5 = 20 triệu.
2. 25 bit, vì 2^24 khoảng 16.8 triệu là quá nhỏ, còn 2^25 khoảng 33.6 triệu.
3. 50 triệu chu kỳ, mỗi chu kỳ 10 ns, là nửa giây. Trong 1000 ns chỉ có 100 chu kỳ, nên bộ đếm mới đến khoảng 100 và `led` không hề đổi.
4. Sai số là 0.001 trên 100, tức 1 trên 100,000. Vậy phải mất 100,000 giây, gần 28 giờ.

</details>

### Bài tập 2: đèn chạy

**Yêu cầu.** Bốn đèn LED, mỗi lúc chỉ một đèn sáng. Đèn sáng chạy từ `led[0]` đến `led[3]` rồi quay lại, mỗi bước kéo dài `STEP` chu kỳ.

| Bước | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| `led` | 0001 | 0010 | 0100 | 1000 | 0100 | 0010 | 0001 | 0010 |

**Quy tắc.**

- Trong lúc reset, `led` là 0001.
- Đèn ở hai đầu chỉ sáng một bước, như trong bảng.
- `STEP` là tham số. Testbench dùng giá trị 4.

**Trước khi viết**, hãy nghĩ xem mạch phải nhớ những gì. Nếu `led` đang là 0010 thì bước sau đi đâu? Chỉ nhìn `led` có biết được không?

**File:** `labs/02_bitstream/ex/walk.sv`. Testbench `tb_walk.sv` nằm trong cùng thư mục.

**Chạy:**

1. Bấm **Add Sources**, chọn *Add or create design sources*, rồi thêm `ex/walk.sv`.
2. Làm lại lần nữa với *Add or create simulation sources* và `ex/tb_walk.sv`.
3. Dưới *Simulation Sources*, đặt `tb_walk` làm top.
4. Bấm **Run Simulation** rồi **Run Behavioral Simulation**.

Nếu bạn sửa `walk.sv` khi mô phỏng đang mở, hãy lưu file rồi chọn **Run > Relaunch Simulation** trong menu.

**Hoàn thành khi** Tcl Console báo `RESULT: PASS`.

<details>
<summary>Gợi ý 1</summary>

Ở 0010, đèn có thể đi sang trái hoặc sang phải, nên bạn cần thêm một flip-flop để nhớ hướng.

</details>

<details>
<summary>Gợi ý 2</summary>

Nếu đèn đứng ở đầu mút hai bước, bạn đã đổi hướng chậm một bước. Hãy đổi hướng khi đèn **đang đi đến** đèn cuối, đừng đợi đến khi nó đã ở đó.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module walk #(
  parameter STEP = 25_000_000
) (
  input  logic       clk, rst_n,
  output logic [3:0] led
);
  logic [$clog2(STEP)-1:0] count;
  logic                    back;      // 1: on the way back to led[0]

  always_ff @(posedge clk)
    if (!rst_n) begin
      count <= 0;
      led   <= 4'b0001;
      back  <= 0;
    end else if (count == STEP - 1) begin
      count <= 0;
      led   <= back ? led >> 1 : led << 1;
      if (led[2] && !back) back <= 1;    // the next step reaches led[3]
      if (led[1] &&  back) back <= 0;    // the next step reaches led[0]
    end else
      count <= count + 1;
endmodule
```

</details>

### Bài tập 3: bốn chân

**Yêu cầu.** Đưa đèn chạy ra các chân 1, 2, 3 và 4 của Pmod, rồi tạo bitstream.

1. Chọn **File > Project > Save As** và đặt tên là `walk`. Bitstream của `blink` vẫn ở chỗ cũ, bạn sẽ cần nó ở bài 3.
2. Sửa `top.sv`: `led` có 4 bit, và `walk` thay chỗ của `blink`.
3. Sửa `top.xdc`. Mỗi bit cần một chân riêng. Trong file XDC, một bit được viết là `[get_ports {led[0]}]`, có dấu ngoặc nhọn.
4. Bấm **Generate Bitstream**. Vivado thấy các file mới hơn nên chạy lại từ bước tổng hợp.

**Hoàn thành khi** bitstream đã xong và mọi ràng buộc timing đều đạt. Các file nằm trong `work/walk`, và ở bài 3 bạn có thể nạp chúng giống như `blink`.

**Trả file về như cũ.** Hai project dùng chung `top.sv` và `top.xdc`, mà các bài sau cần phiên bản có một đèn LED. Hãy đóng project, mở terminal trong thư mục khóa học (trên Windows là *Git Bash*) rồi gõ:

```bash
git checkout labs/02_bitstream/top.sv labs/02_bitstream/top.xdc
```

Lệnh này bỏ hết những gì bạn sửa trong hai file đó. Nếu muốn giữ lại, hãy chép chúng vào `work` trước.

<details>
<summary>Lời giải</summary>

```systemverilog
module top (
  output logic [3:0] led
);
  logic clk, rst_n;

  ps_wrapper ps (
    .pl_clk0_0    (clk),
    .pl_resetn0_0 (rst_n)
  );

  walk walk (.clk, .rst_n, .led);
endmodule
```

```tcl
set_property PACKAGE_PIN H12      [get_ports {led[0]}]
set_property PACKAGE_PIN E10      [get_ports {led[1]}]
set_property PACKAGE_PIN D10      [get_ports {led[2]}]
set_property PACKAGE_PIN C11      [get_ports {led[3]}]
set_property IOSTANDARD  LVCMOS33 [get_ports led]
```

</details>

### Bài tập 4: quên một dòng

**Yêu cầu.** Tìm hiểu xem Vivado làm gì khi thiếu một ràng buộc. Sau này bạn sẽ còn gặp lỗi này, nên cố ý gây ra một lần cho quen mặt cũng tốt.

1. Mở project `blink`. Thêm dấu `#` vào đầu dòng `IOSTANDARD` trong `top.xdc` rồi lưu lại.
2. Đoán xem: Vivado dừng ở bước nào? Tổng hợp, implementation, hay tạo bitstream?
3. Bấm **Generate Bitstream**. Khi nó báo hỏng, mở tab **Messages** và đọc lỗi.
4. Bỏ dấu `#` đi rồi tạo lại bitstream. Bạn cần nó ở bài 3.

**Hoàn thành khi** bạn biết đó là bước nào, và nói lại được bằng lời của mình thông báo kia muốn gì.

<details>
<summary>Lời giải</summary>

Tổng hợp và implementation vẫn chạy đến cuối, timing giống như trước. Vivado chỉ dừng lại ở bước tạo bitstream:

```
[DRC NSTD-1] Unspecified I/O Standard: 1 out of 1 logical ports use I/O standard (IOSTANDARD)
value 'DEFAULT', instead of a user assigned specific value. (...) Problem ports: led.
```

Mấy chữ cuối mới là quan trọng: chúng chỉ đích danh cổng nào. Vivado không biết ở chân này board dùng điện áp bao nhiêu. Đoán sai có thể làm hỏng thiết bị, nên nó không đoán.

Thông báo còn cho một lệnh để biến lỗi này thành cảnh báo. Đừng dùng. Hãy viết dòng còn thiếu.

</details>

## Cần nhớ

- Trên KV260, clock cho mạch của bạn đến từ hệ thống xử lý.
- Hãy mô phỏng trước, với các tham số nhỏ.
- File XDC cho biết chân nào và điện áp nào. Cổng nào cũng cần đủ cả hai.
- Sau mỗi lần implementation, hãy kiểm tra xem timing có đạt không.

Tiếp theo là [bài 3](03_the_board.md): làm việc với board.
