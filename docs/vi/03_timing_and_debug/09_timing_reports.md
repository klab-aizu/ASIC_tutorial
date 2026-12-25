<!-- en: 9e70062 -->
# Bài 9: clock trong Vivado và báo cáo timing

Mạch của bạn cho kết quả đúng trong mô phỏng. Vậy ở 100 MHz trên chip nó có chạy không? Mô phỏng không biết, nhưng Vivado thì biết. Trong bài này, bạn cho Vivado biết clock nhanh bao nhiêu, rồi học cách đọc câu trả lời của nó theo từng dòng.

> **Trước khi bắt đầu:** từ khóa RTL, bạn đã biết flip-flop, chu kỳ clock và slack là gì. Bạn đã dùng `-mode out_of_context` ở [bài 6](../02_rtl_for_fpgas/06_dsp.md). Không cần board. Các file nằm trong `labs/09_timing`.

## Câu hỏi

Một tín hiệu xuất phát từ một flip-flop, đi qua vài LUT, và phải đến flip-flop kế tiếp trước cạnh clock sau.

![Đường đi giữa hai flip-flop](../../03_timing_and_debug/images/path.svg)

*Hình 1. Một đường. Mỗi thiết kế có hàng nghìn đường như vậy, và đường chậm nhất quyết định clock nhanh được đến đâu.*

Trên đường đi, nó mất thời gian ở hai chỗ. **Logic** là thời gian trong các LUT. **Net** là thời gian trên các dây nối giữa chúng. Trên FPGA, dây thường tốn nhiều thời gian hơn logic, vì tín hiệu phải qua rất nhiều công tắc nhỏ.

![Thời gian đi đâu hết](../../03_timing_and_debug/images/slack.svg)

*Hình 2. Phần còn dư ở cuối là slack. Nếu nó âm, tín hiệu đến quá muộn.*

## Bước 1: thiết kế không khai báo clock

`find_max.sv` tìm số lớn nhất trong 16 số, cùng vị trí của nó. Vòng lặp trông rất hiền lành:

```systemverilog
  always_comb begin
    b = x1[0];
    p = 0;
    for (int i = 1; i < 16; i++)
      if (x1[i] > b) begin
        b = x1[i];
        p = i;
      end
  end
```

`x1`, `best` và `place` là các thanh ghi. Mọi thứ nằm giữa chúng phải xong trong một chu kỳ.

1. Tạo project mới tên là `timing` trong thư mục `work`, loại RTL, cho KV260. Thêm `find_max.sv`, nhưng chưa thêm constraint.
2. Trong **Settings**, **Synthesis**, đặt *More Options* thành `-mode out_of_context` như ở bài 6.
3. Bấm **Run Implementation**. Khi xong, chọn **Open Implemented Design**.
4. Bấm **Report Timing Summary** trong Flow Navigator, bên dưới *Open Implemented Design*, rồi bấm **OK**.

![Báo cáo khi không có clock](../../03_timing_and_debug/images/no_clock.png)

*Hình 3. Không có con số nào, vì Vivado không biết bạn muốn gì.*

Mọi thứ trông như đã xong, không có lỗi nào. Nhưng thật ra Vivado **chưa kiểm tra gì cả**. Nó không biết clock của bạn, nên cũng không cố làm cho nhanh. Nếu thấy `NA` hoặc `inf` trong cửa sổ này, tức là bạn chưa khai báo clock.

## Bước 2: cho Vivado biết clock

File `clk.xdc` chỉ có một dòng:

```tcl
create_clock -name clk -period 10.000 [get_ports clk]
```

`-period` là độ dài một chu kỳ tính bằng ns: 10 ns là 100 MHz. `get_ports clk` là đầu vào mà clock đi vào.

1. Bấm **Add Sources**, **Add or create constraints**, rồi thêm `clk.xdc`.
2. Chạy lại implementation, mở thiết kế ra, rồi tạo lại bản tóm tắt timing.

![Bản tóm tắt timing](../../03_timing_and_debug/images/summary.png)

*Hình 4. Ba câu hỏi của bản tóm tắt timing.*

| | Câu hỏi | Câu trả lời của ta |
|---|---|---|
| **Setup** | Tín hiệu có đến trước cạnh clock kế tiếp không? | có, sớm hơn 0.057 ns |
| **Hold** | Sau cạnh clock, nó có đứng yên đủ lâu không? | có |
| **Pulse Width** | Các flip-flop và khối chức năng có chạy nổi với clock này không? | có |

- **WNS** (worst negative slack) là slack của đường chậm nhất. Nó phải từ 0 trở lên.
- **TNS** (total negative slack) cộng dồn mọi khoảng thời gian bị trễ. Nó cho bạn biết chỉ một đường bị lỗi hay cả nghìn đường.
- **WHS** giống WNS nhưng dành cho hold. Vivado tự sửa hold bằng cách kéo dài dây. Bạn chỉ cần xem nó có âm không.

Trong thiết kế có ARM như ở bài 2, bạn không phải viết dòng này. Block design biết tốc độ của `pl_clk0` và báo cho Vivado.

## Bước 3: đọc đường chậm nhất

1. Bấm vào con số màu xanh cạnh *Worst Negative Slack*. Bạn thấy mười đường chậm nhất.

![Danh sách các đường chậm nhất](../../03_timing_and_debug/images/paths.png)

*Hình 5. Mỗi dòng là một đường. Đường chậm nhất nằm trên cùng.*

Trước hết, hãy xem các cột này:

| Cột | Đường của ta | Nó cho biết điều gì |
|---|---|---|
| Slack | 0.057 | vừa khít |
| Levels | 27 | tín hiệu đi qua 27 LUT và khối nhớ |
| From, To | `x1_reg` đến `place_reg` | từ thanh ghi nào đến thanh ghi nào, để bạn tìm được chỗ đó trong code |
| Logic Delay, Net Delay | 4.5 ns và 5.4 ns | do quá nhiều logic, hay do dây quá dài? |

2. Bấm đúp vào đường đầu tiên. Báo cáo đầy đủ mở ra.

![Chi tiết của một đường](../../03_timing_and_debug/images/detail.png)

*Hình 6. Mỗi dòng là một LUT, một khối nhớ hoặc một đoạn dây. Hai cột trong khung là Incr và Path.*

Hãy đọc từ trên xuống dưới như theo dõi một chuyến đi. Mỗi dòng cho biết thời gian của riêng đoạn này (*Incr*) và thời gian tính từ lúc xuất phát (*Path*). Bạn thấy tín hiệu đi qua hết phép so sánh này đến phép so sánh khác. Đó chính là vòng lặp!

3. Nhìn sang cửa sổ *Device*. Đường màu trắng là chính đường đó trên chip.

![Đường đi trên chip](../../03_timing_and_debug/images/device.png)

*Hình 7. Tín hiệu chạy lên chạy xuống giữa các slice. Đoạn nào cũng tốn thời gian.*

4. Bấm lại vào đường đầu tiên trong danh sách rồi nhấn **F4**. Vivado vẽ sơ đồ mạch của đường này. Các LUT xếp thành một chuỗi dài.

![Đường đi dưới dạng một chuỗi](../../03_timing_and_debug/images/chain.png)

*Hình 8. Đường chậm nhất trong sơ đồ mạch.*

## Bước 4: nhanh được đến đâu?

Từ chu kỳ và slack, bạn tính được tần số cao nhất:

```text
shortest period  = period - WNS
highest frequency = 1000 / shortest period        (ns and MHz)
```

**Đoán trước:** hãy tính cho thiết kế của ta. Sau đó yêu cầu Vivado chạy ở 200 MHz. WNS sẽ là bao nhiêu?

1. Trong `clk.xdc`, sửa chu kỳ thành `5.000`. Lưu file rồi chạy lại implementation.

![Vẫn thiết kế đó ở 200 MHz](../../03_timing_and_debug/images/summary5.png)

*Hình 9. Số màu đỏ: thiết kế này không chạy được ở 200 MHz.*

| Chu kỳ bạn yêu cầu | WNS | Chu kỳ ngắn nhất |
|---|---|---|
| 10 ns | 0.057 ns | 9.94 ns |
| 5 ns | -4.211 ns | 9.21 ns |
| 2.5 ns | -7.110 ns | 9.61 ns |

Bảng còn có lần chạy thứ ba, với 2.5 ns. Thiết kế vẫn là một, nhưng chu kỳ ngắn nhất thì không giống nhau. Vivado chỉ cố đúng đến mức phải cố. Khi mọi đường đã đạt, nó dừng. Vì vậy, muốn biết một thiết kế nhanh được đến đâu, hãy đòi nhiều hơn khả năng của nó một chút. Nhưng đừng đòi quá xa: với 2.5 ns, kết quả lại kém đi.

Dù slack âm, Vivado vẫn tạo bitstream. Nó chỉ đưa ra một critical warning. Mạch thậm chí có thể trông như vẫn chạy, rồi hỏng khi chip nóng lên. **Trước khi dùng một bitstream, lần nào cũng hãy xem WNS.**

## Bước 5: những gì Vivado không kiểm tra

Trong cửa sổ timing, mở **Check Timing**. Ở đó có danh sách những thứ Vivado không kiểm tra được, chẳng hạn `no_input_delay`: chưa ai nói tín hiệu đến các đầu vào lúc nào.

- Với một module nhỏ không có chân như ở đây thì không sao. Trong thiết kế lớn, chúng là những đường bình thường giữa các thanh ghi.
- Với tín hiệu chậm như đèn LED hay nút bấm, thời gian không quan trọng. Hãy nói ra điều đó để báo cáo được gọn:

```tcl
set_false_path -to [get_ports led]
```

`set_false_path` nghĩa là: đừng kiểm tra đường này. Lệnh này nguy hiểm, vì Vivado tin bạn. Chỉ dùng khi bạn chắc chắn thời gian thật sự không quan trọng.

- Với kết nối nhanh sang một chip khác, bạn cần `set_input_delay` và `set_output_delay`, số liệu lấy từ tài liệu của chip đó. Khóa học này không cần đến chúng.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| WNS trống hoặc là `NA` | chưa có clock | thêm `create_clock` |
| `No ports matched 'clk'` | cổng mang tên khác | viết đúng tên như trong module top |
| hai clock khác nhau trên cùng một dây | bạn viết `create_clock` cho `pl_clk0`, nhưng block design cũng làm việc đó | xóa dòng của bạn |
| sửa file XDC mà con số không đổi | kết quả đã cũ | chạy lại implementation |
| số của bạn hơi khác số trong bài | khác phiên bản Vivado, hoặc code có thay đổi nhỏ | không cần làm gì, bức tranh chung vẫn vậy |

## Bài tập

### Bài tập 1: tính toán (trên giấy)

**Yêu cầu.** Điền các ô trống.

| | Chu kỳ | WNS | Chu kỳ ngắn nhất | Tần số cao nhất |
|---|---|---|---|---|
| a | 10 ns | 4 ns | | |
| b | 4 ns | -1 ns | | |
| c | | 0.5 ns | | 400 MHz |
| d | 3.333 ns | -0.2 ns, TNS = -0.2 ns | | |

Riêng **d**, hãy trả lời thêm: có bao nhiêu đường quá chậm? Bạn sẽ sửa code hay để Vivado cố thêm?

**Hoàn thành khi** mọi ô đã đầy.

<details>
<summary>Lời giải</summary>

| | Chu kỳ | WNS | Chu kỳ ngắn nhất | Tần số cao nhất |
|---|---|---|---|---|
| a | 10 ns | 4 ns | 6 ns | 167 MHz |
| b | 4 ns | -1 ns | 5 ns | 200 MHz |
| c | 3 ns | 0.5 ns | 2.5 ns | 400 MHz |
| d | 3.333 ns | -0.2 ns | 3.533 ns | 283 MHz |

Ở câu **d**, TNS bằng WNS, vậy chỉ có một thanh ghi nhận tín hiệu quá muộn. Thiếu có chừng đó thì đổi chiến lược implementation có khi đã đủ. Nếu TNS là -500 ns thì chỉ có sửa code mới giải quyết được.

</details>

### Bài tập 2: làm thám tử

**Yêu cầu.** Đây là ba đường chậm nhất của ba thiết kế khác nhau. Vấn đề của mỗi đường là gì, và bạn sẽ làm gì?

| | Slack | Levels | Logic delay | Net delay | High fanout |
|---|---|---|---|---|---|
| a | -3.1 ns | 22 | 4.9 ns | 3.0 ns | 12 |
| b | -0.9 ns | 1 | 0.3 ns | 3.4 ns | 5210 |
| c | -0.6 ns | 1 | 0.4 ns | 3.0 ns | 3 |

*High fanout* là số nơi mà sợi dây bận nhất trên đường phải đi đến.

**Hoàn thành khi** bạn nêu được nguyên nhân cho từng thiết kế.

<details>
<summary>Lời giải</summary>

- **a:** quá nhiều logic giữa hai thanh ghi. Hãy chen thanh ghi vào giữa, hoặc viết phép tính theo cách khác.
- **b:** gần như không có logic, nhưng một tín hiệu phải đến 5210 nơi. Chúng không thể ở gần hết được. Hãy nhân bản thanh ghi để mỗi bản lo ít nơi hơn.
- **c:** gần như không có logic và chỉ đi đến vài nơi, vậy điểm đầu và điểm cuối phải ở xa nhau, chẳng hạn một bên là DSP, một bên là bộ nhớ ở phía kia của chip. Hãy đặt thêm một thanh ghi dọc đường.

Bạn sẽ sửa cả ba kiểu này ở bài 10.

</details>

### Bài tập 3: lối thoát dễ dãi

**Yêu cầu.** Một người bạn có thiết kế ở bước 4 với WNS là -4.211 ns. Bạn ấy thêm dòng này, và mọi con số đỏ biến mất:

```tcl
set_false_path -from [get_cells x1_reg*]
```

1. Hãy thử xem. Bản tóm tắt timing nói gì?
2. Bây giờ mạch có chạy được ở 200 MHz không?

**Hoàn thành khi** bạn giải thích được cho người bạn đó dòng này làm gì.

<details>
<summary>Lời giải</summary>

![Không còn gì được kiểm tra](../../03_timing_and_debug/images/false_path.png)

*Hình 10. Báo cáo sau khi thêm dòng của người bạn.*

Vivado nói *All user specified timing constraints are met*. Nhưng ở chỗ của slack chỉ còn `NA`. Mọi đường trong thiết kế này đều bắt đầu từ `x1_reg`, nên chẳng còn gì để kiểm tra. Nó trông gần giống báo cáo không có clock ở bước 1.

Dòng này chỉ thay đổi báo cáo, không thay đổi mạch. Tín hiệu vẫn đến quá muộn, chỉ là giờ không ai báo cho bạn nữa. Hãy xóa dòng đó đi.

</details>

## Cần nhớ

- Không có `create_clock`, Vivado không kiểm tra gì cả.
- Xem WNS trước tiên. Nó không được âm. Chu kỳ ngắn nhất bằng chu kỳ trừ đi WNS.
- Trong một đường, hãy xem số tầng, rồi so logic với net. Chúng cho biết bạn đang gặp loại vấn đề nào.
- `set_false_path` chỉ giấu một đường đi, không làm nó nhanh hơn.

Ở [bài 10](10_faster.md), bạn sẽ làm thiết kế này nhanh lên hơn năm lần.
