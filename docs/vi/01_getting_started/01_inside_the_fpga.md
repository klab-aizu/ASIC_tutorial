<!-- en: a773c41 -->
# Bài 1: bên trong FPGA

Học xong bài này, bạn sẽ biết LUT là gì. Bạn cũng sẽ theo chân năm cổng logic, từ lúc còn là code cho đến một vị trí cụ thể trên chip.

> **Trước khi bắt đầu:** bạn cần Vivado 2022.1 và các file của khóa học (xem [README](../../../README.vi.md)). Bài này chưa cần board. Trong hình, khóa học nằm ở `D:/fpga_kv260`. Nếu bạn để ở chỗ khác, hãy thay bằng thư mục của mình.

Ở khóa RTL, bước tổng hợp biến code thành các cổng, và nhà máy sẽ làm ra một con chip có đúng những cổng đó. Còn FPGA là con chip đã làm xong từ trước, không ai thêm được cổng nào vào nữa. Vậy làm sao nó trở thành mạch của bạn được?

## Cổng logic là một bảng nhỏ

Lấy một mạch logic bất kỳ có 6 đầu vào và 1 đầu ra. Chỉ có 64 tổ hợp đầu vào khác nhau, nên bạn có thể ghi đáp án cho từng tổ hợp vào một bảng 64 dòng. Đem bảng này cất vào một bộ nhớ 64 bit, nối 6 đầu vào với địa chỉ, và bộ nhớ sẽ trả lời giống hệt như các cổng.

![Mạch logic sáu đầu vào, và bộ nhớ 64 bit làm cùng một việc](../../01_getting_started/images/lut.svg)

*Hình 1. Cùng một hàm, hai cách làm. Ở bên phải, các đầu vào chọn một trong 64 bit.*

Bộ nhớ này gọi là **LUT** (look-up table, bảng tra). Muốn đổi hàm, bạn chỉ cần đổi 64 bit. Dây và transistor vẫn giữ nguyên.

Trong FPGA có rất nhiều LUT, cạnh mỗi đầu ra là một flip-flop, và giữa chúng là dây nối. Chỗ các dây gặp nhau có công tắc, mỗi công tắc cũng có một chút bộ nhớ để bật hoặc tắt. File chứa tất cả những bit này là **bitstream**. Bạn nạp nó vào chip, và từ đó chip là mạch của bạn, cho đến khi bạn nạp file khác hoặc tắt điện.

![LUT, flip-flop, DSP và bộ nhớ, với dây và công tắc ở giữa](../../01_getting_started/images/fabric.svg)

*Hình 2. Một mảnh nhỏ của FPGA. Đường đậm là một kết nối: nó đi từ một flip-flop, qua hai công tắc, đến một LUT.*

Có những thứ nếu làm bằng LUT thì quá tốn, nên chip có sẵn các khối chuyên dụng. Đây là những gì có trên KV260:

| Khối | Số lượng | Dùng để làm gì |
|---|---|---|
| LUT | 117,120 | logic, mỗi cái tối đa 6 đầu vào |
| Flip-flop | 234,240 | thanh ghi, hai cái cho mỗi LUT |
| DSP | 1,248 | nhân rồi cộng, 27 × 18 bit |
| Block RAM (BRAM) | 144 | bộ nhớ, mỗi khối 36 Kbit |
| UltraRAM (URAM) | 64 | bộ nhớ, mỗi khối 288 Kbit |

## Đoán trước

Mở file `labs/01_inside/majority.sv`:

```systemverilog
// 1 if at least two of the three inputs are 1
module majority (
  input  logic a, b, c,
  output logic y
);
  assign y = (a & b) | (a & c) | (b & c);
endmodule
```

Trong code có ba cổng AND và hai cổng OR. Theo bạn, Vivado sẽ cần bao nhiêu LUT? Hãy ghi con số của mình ra giấy rồi mới đọc tiếp.

## Bước 1: tạo project

1. Khởi động Vivado. Ở trang đầu, bấm **Create Project**, rồi bấm **Next**.

   ![Trang đầu của Vivado](../../01_getting_started/images/start.png)

2. Đặt tên là `first`. Ở ô vị trí, chọn thư mục `work` trong thư mục khóa học (chưa có thì tạo mới). Giữ nguyên dấu tích ở *Create project subdirectory*. Bấm **Next**.

   ![Tên và vị trí của project](../../01_getting_started/images/new_name.png)

3. Chọn **RTL Project** rồi bấm **Next**.
4. Bấm **Add Files**, vào `labs/01_inside`, bấm `majority.sv` rồi bấm **Open**.

   ![Cửa sổ chọn file](../../01_getting_started/images/add_file.png)

   File đã có trong danh sách. Hãy để trống ô *Copy sources into project*. Như vậy Vivado làm việc với chính file trong `labs`, chứ không phải với một bản sao mà bạn sẽ quên mất. Bấm **Next**.

   ![Danh sách file](../../01_getting_started/images/new_sources.png)

5. Trang tiếp theo hỏi về constraint. Hôm nay ta chưa có, nên bấm **Next**.
6. Bây giờ Vivado muốn biết bạn dùng chip nào. Bấm **Boards**, gõ `kv260` vào ô tìm kiếm, rồi bấm vào **Kria KV260 Vision AI Starter Kit**. Nếu danh sách trống, bấm **Refresh** và chờ Vivado tải thông tin board từ internet. Sau đó bấm **Next**.

   ![Chọn board](../../01_getting_started/images/new_board.png)

7. So trang tóm tắt của bạn với hình này rồi bấm **Finish**.

   ![Tóm tắt của project mới](../../01_getting_started/images/new_summary.png)

## Bước 2: nhìn quanh một vòng

![Cửa sổ chính của Vivado](../../01_getting_started/images/window.png)

*Hình 3. Cửa sổ chính.*

Hãy để ý **Flow Navigator** ở bên trái. Nó bày ra cả con đường từ code đến chip, và bạn sẽ đi lần lượt từ trên xuống dưới. Các phần khác của cửa sổ thay đổi theo bước bạn đang làm.

Nếu lỡ tay đóng mất phần nào, chọn **Layout > Reset Layout** trong menu.

## Bước 3: xem code dưới dạng cổng

Trong Flow Navigator, ở mục *RTL Analysis*, bấm **Open Elaborated Design**. Nếu có thông báo hiện ra, bấm **OK**.

![Thiết kế sau khi Vivado đọc code, có năm cổng](../../01_getting_started/images/elaborated.png)

*Hình 4. Vivado mới chỉ đọc code, chưa làm gì hơn.*

Bạn thấy ba cổng AND và hai cổng OR, đúng như trong code. Hình này chưa phụ thuộc vào chip. Đây là chỗ tốt để kiểm tra xem Vivado có hiểu đúng ý bạn không.

## Bước 4: tổng hợp

Bấm **Run Synthesis** trong Flow Navigator, rồi bấm **OK**.

![Cửa sổ trước khi chạy](../../01_getting_started/images/launch.png)

Góc trên bên phải của cửa sổ chính cho biết Vivado đang làm việc. Khi xong, chọn **Open Synthesized Design** rồi bấm **OK**. Nếu Vivado hỏi có đóng thiết kế đang mở (elaborated design) không, bấm **Yes**.

![Cửa sổ sau khi tổng hợp](../../01_getting_started/images/synth_done.png)

Bây giờ mở sơ đồ mạch bằng nút nhỏ phía trên netlist.

![Sơ đồ mạch sau khi tổng hợp: một LUT](../../01_getting_started/images/lut_schematic.png)

*Hình 5. Vẫn là mạch đó, sau khi tổng hợp.*

Năm cổng đã biến mất. Chỉ còn một khối tên là `LUT3`, vì nó dùng ba đầu vào. Các khối IBUF và OBUF là bộ khuếch đại ở chân chip. Bạn đoán có đúng không?

LUT không quan tâm hàm phức tạp đến đâu. Miễn là không quá 6 đầu vào, một cổng AND và năm mươi cổng đều tốn như nhau. Trên ASIC, bạn trả tiền cho cổng. Ở đây, bạn trả tiền cho **đầu vào**.

## Bước 5: đọc bảng

Bấm vào LUT trong sơ đồ. Thuộc tính của nó hiện ra ở bên trái. Mở tab **Truth Table**. Có thể bạn phải kéo phần cửa sổ này rộng ra, hoặc bấm nút *Maximize* của nó.

![LUT và các thuộc tính](../../01_getting_started/images/lut_clicked.png)

![Bảng chân trị của LUT](../../01_getting_started/images/truth_table.png)

*Hình 6. Nội dung của LUT.*

Bảng có tám dòng, bốn dòng trong đó bằng 1. Đọc cột đầu ra từ dưới lên trên, bạn được 1110 1000, viết theo hệ mười sáu là E8. Bây giờ mở tab **Properties** và tìm `INIT`: ở đó ghi `8'hE8`. Đây chính là những bit sẽ được nạp vào chip.

## Bước 6: tìm nó trên chip

Đến lúc này, Vivado biết mình cần một LUT, nhưng chưa biết là cái nào trong số 117,120 cái. Bước tiếp theo sẽ chọn một cái và nối dây cho nó. Bước này gọi là **implementation**, cũng là công việc place and route bên ASIC.

1. Bấm **Run Implementation** rồi bấm **OK**.
2. Khi chạy xong, chọn **Open Implemented Design** rồi bấm **OK**. Nếu Vivado hỏi thì cho đóng thiết kế sau tổng hợp.
3. Trong netlist, mở **Leaf Cells** và bấm vào `y_OBUF_inst_i_1 (LUT3)`. Nhấn **F9**, hoặc chọn **View > Fit Selection**.

![LUT trong hình vẽ chip](../../01_getting_started/images/find_lut.png)

Giữ **Ctrl** và lăn chuột để phóng to, đến khi thấy hình tương tự thế này:

![Một slice có 8 LUT và 16 flip-flop](../../01_getting_started/images/slice.png)

*Hình 7. Một slice. Của bạn có thể nằm ở chỗ khác.*

**Slice** là một nhóm gồm 8 LUT và 16 flip-flop. Các multiplexer ở giữa ghép LUT lại với nhau để làm những hàm có hơn 6 đầu vào. Khối dài là chuỗi nhớ (carry chain), một đường đi nhanh dành cho bộ cộng. Bạn sẽ dùng cả hai ở bài 5. Chip này có 14,640 slice, và 14,640 × 8 = 117,120 LUT.

Bây giờ nhấn **Ctrl+0** để xem toàn cảnh.

![Toàn bộ con chip](../../01_getting_started/images/chip.png)

*Hình 8. Toàn bộ con chip. Mạch của ta là chấm trắng nhỏ.*

Khối lớn bên trái là một máy tính với các bộ xử lý ARM. Nó nằm trên cùng con chip, và ở phần D, mạch của bạn sẽ làm việc cùng nó. Các màu bên phải là những cột LUT, DSP và bộ nhớ.

> **Nạp cái này vào board được chưa?** Chưa. Ta chưa nói a, b, c và y dùng chân nào, nên Vivado sẽ từ chối tạo bitstream. Đó là nội dung của bài 2.

## Bài tập

### Bài tập 1: đếm LUT (trên giấy)

**Yêu cầu.** Cho biết mỗi hàm sau cần bao nhiêu LUT. Một LUT có tối đa 6 đầu vào.

1. `y = a & b`
2. `y = (a & b & c) | (d ^ e ^ f)`
3. `y = s ? a : b`, tất cả đều 1 bit
4. `y = s ? a : b`, trong đó a, b và y có 8 bit
5. một cổng AND 7 đầu vào

**Hoàn thành khi** bạn có năm con số, kèm lý do cho từng số.

<details>
<summary>Lời giải</summary>

1. Một.
2. Một. Hàm có 6 đầu vào, còn nội dung hàm là gì không quan trọng.
3. Một, dùng 3 đầu vào.
4. Tối đa 8, mỗi bit của y một cái. (Thật ra 4 cái có thể đã đủ: LUT có đầu ra thứ hai, nên chứa được hai hàm nếu cả hai dùng chung không quá 5 đầu vào khác nhau. Hai bit cần a0, b0, a1, b1 và s, vừa đúng 5.)
5. Hai. Cái đầu nhận 6 đầu vào. Cái sau nhận kết quả của nó cùng đầu vào thứ bảy.

</details>

### Bài tập 2: LUT này làm gì?

Ai đó đã tự tay viết 16 bit của một LUT trong file `labs/01_inside/ex/mystery.sv`:

```systemverilog
LUT4 #(.INIT(16'h8421)) lut (.I0(a), .I1(b), .I2(c), .I3(d), .O(y));
```

**Yêu cầu.** Tìm hiểu xem nó làm gì, rồi mô tả bằng một câu ngắn.

1. Trên giấy: đầu vào {d, c, b, a} là một số từ 0 đến 15. Số này chọn bit tương ứng của `16'h8421`. Với những số nào thì y = 1?
2. Viết các số đó ở hệ nhị phân, rồi so hai bit bên trái với hai bit bên phải.
3. Kiểm tra trong Vivado:
   - Bấm **Add Sources** trong Flow Navigator, chọn **Add or create design sources** rồi bấm **Next**. Bấm **Add Files**, lấy `mystery.sv` trong thư mục `ex` rồi bấm **Finish**.
   - Bấm **PROJECT MANAGER** ở đầu Flow Navigator để thấy lại phần *Sources*. Bấm chuột phải vào `mystery` và chọn **Set as Top**. Top là module mà Vivado sẽ dựng.
   - Bấm **Run Synthesis**. Kết quả cũ thuộc về `majority`, nên Vivado hỏi trước xem có được chạy lại không. Bấm **OK**, rồi **OK** lần nữa. Nếu có critical warning nói một *reference checkpoint* không phù hợp thì cũng không sao: Vivado định dùng lại kết quả cũ, nhưng rồi làm lại từ đầu.
   - Mở thiết kế sau tổng hợp. Trong netlist, mở **Leaf Cells**, bấm `lut (LUT4)`, rồi mở bảng chân trị như ở bước 5.

**Hoàn thành khi** các số 1 trong bảng của Vivado nằm đúng những dòng bạn đã tìm ra trên giấy.

<details>
<summary>Gợi ý</summary>

8421 viết ở hệ nhị phân là 1000 0100 0010 0001. Bit 0 nằm ngoài cùng bên phải.

</details>

<details>
<summary>Lời giải</summary>

y bằng 1 với các số 0, 5, 10 và 15, tức là 0000, 0101, 1010 và 1111 ở hệ nhị phân. Trong cả bốn số, nửa trái giống hệt nửa phải. Vậy y bằng 1 khi {d, c} bằng {b, a}: LUT này so sánh hai số 2 bit.

</details>

### Bài tập 3: đóng vai công cụ tổng hợp

`labs/01_inside/ex/parity.sv` tính XOR của N bit:

```systemverilog
assign y = ^a;
```

**Yêu cầu.** Dự đoán số LUT cho sáu kích thước, rồi đo lại.

| N | bạn đoán | Vivado |
|---|---|---|
| 6 | | |
| 7 | | |
| 12 | | |
| 36 | | |
| 37 | | |
| 64 | | |

**Trước khi chạy**, hãy vẽ trường hợp N = 12 bằng LUT. Mỗi LUT nhận tối đa 6 tín hiệu và trả lại một tín hiệu.

**Chạy:** thêm `parity.sv` vào project và đặt làm top, như ở bài tập 2. Với mỗi kích thước:

1. Bấm đúp vào file trong *Sources*, sửa `N = 6`, rồi lưu bằng **Ctrl+S**.
2. Bấm **Run Synthesis**. Ở cửa sổ cuối cùng, bấm **Cancel**.
3. Mở tab **Design Runs** ở phía dưới và đọc cột *LUT* ở dòng `synth_1`.

**Hoàn thành khi** bảng đã đầy và bạn có công thức cho N đầu vào.

<details>
<summary>Gợi ý</summary>

Ban đầu có N tín hiệu. Mỗi LUT lấy đi 6 tín hiệu và trả lại một. Như vậy số tín hiệu giảm bao nhiêu? Cuối cùng phải còn đúng một tín hiệu.

</details>

<details>
<summary>Lời giải</summary>

| N | 6 | 7 | 12 | 36 | 37 | 64 |
|---|---|---|---|---|---|---|
| LUT | 1 | 2 | 3 | 7 | 8 | 13 |

Mỗi LUT làm số tín hiệu giảm đi 5, và bạn phải đi từ N xuống 1. Vậy cần (N - 1) / 5 LUT, làm tròn lên. Với 36 đầu vào, mọi LUT đều đầy. Thêm một đầu vào nữa là mất nguyên một LUT.

Làm xong, nhớ sửa lại thành `N = 6`.

</details>

## Cần nhớ

- LUT là bộ nhớ 64 bit. Nó có thể là bất kỳ hàm nào của 6 đầu vào.
- Trên FPGA, ta đếm đầu vào chứ không đếm cổng.
- Bước tổng hợp quyết định cần những LUT nào. Bước implementation quyết định chúng nằm ở đâu.
- Một slice có 8 LUT và 16 flip-flop.

Tiếp theo là [bài 2](02_first_bitstream.md): một thiết kế có clock và có chân, đi trọn con đường đến bitstream.
