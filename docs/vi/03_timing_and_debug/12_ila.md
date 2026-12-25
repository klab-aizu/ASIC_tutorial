<!-- en: a773c41 -->
# Bài 12: tìm lỗi trên chip đang chạy

Mô phỏng báo PASS. Timing cũng ổn. Vậy mà trên board vẫn sai, khoảng 150 triệu chu kỳ một lần. Ở 100 MHz, tức là cứ một hai giây lại sai. Trong bài này, bạn bắt một lỗi như vậy bằng ILA, một khối ghi lại các tín hiệu bên trong FPGA.

> **Trước khi bắt đầu:** bạn cần board, cáp USB ở J4, và project `blink` từ [bài 2](../01_getting_started/02_first_bitstream.md). Bạn đã dùng VIO ở [bài 4](../01_getting_started/04_vio.md), nên đã biết cách kết nối Vivado, và biết **vì sao trước hết phải giữ cho Linux thức**. Các file nằm trong `labs/12_ila`.

## ILA là gì

Với VIO, bạn thấy một giá trị khoảng hai lần mỗi giây. Còn **ILA** (integrated logic analyzer) thấy từng chu kỳ clock. Nó ghi các tín hiệu của bạn vào một block RAM, ghi mãi không nghỉ, và luôn giữ lại những chu kỳ mới nhất. Khi xảy ra điều mà bạn đã mô tả từ trước, gọi là **trigger**, nó dừng lại. Lúc đó Vivado đọc bộ nhớ qua JTAG rồi vẽ dạng sóng.

![ILA nằm cạnh mạch của bạn](../../03_timing_and_debug/images/ila.svg)

*Hình 1. Việc ghi chạy ở tốc độ đầy đủ. Chỉ việc đọc qua JTAG là chậm, và điều đó không ảnh hưởng gì.*

Nó giống như camera hành trình trên ô tô. Camera lúc nào cũng ghi, và sau một vụ va chạm, bạn xem lại được những phút **trước đó**.

## Mạch có lỗi

`traffic.sv` gửi các số 0, 1, 2, 3 và cứ thế qua một FIFO. Bên gửi và bên nhận đều nghỉ một cách ngẫu nhiên. Ở cuối, mạch so từng số với số đáng lẽ phải đến. Nếu sai, `error` bằng 1 trong một chu kỳ, và `errors` đếm số lần sai.

Đèn LED bật sáng sau lỗi đầu tiên và sáng luôn từ đó.

1. Xem `fifo.sv` khoảng một phút. Bạn có thấy lỗi không? Nếu thấy, đừng nói với ai và cứ làm tiếp. Trong thiết kế thật, nó nằm lẫn giữa hàng nghìn dòng.
2. Mở project `blink`, chọn **File > Project > Save As** và đặt tên là `ila`.
3. Thêm `random.sv`, `fifo.sv`, `traffic.sv` và `top_ila.sv` làm file thiết kế, và `tb_traffic.sv` làm file mô phỏng.
4. Đặt `tb_traffic` làm top của mô phỏng rồi chạy với **Run All**. Nó mô phỏng một triệu chu kỳ, mất vài giây:

```text
RESULT: PASS
```

Một triệu chu kỳ chỉ là một phần trăm giây trên chip. FIFO có 16 chỗ, và bên nhận nhanh hơn bên gửi, nên FIFO hầu như không bao giờ đầy. Mô phỏng của ta chưa từng đi đến chỗ đó.

## Bước 1: chọn tín hiệu

Bạn phải nói mình muốn xem tín hiệu nào trước khi chạy implementation. Trong `traffic.sv`, việc này đã làm sẵn:

```systemverilog
  (* mark_debug = "true" *) logic        in_valid, in_ready, out_valid, out_ready;
  (* mark_debug = "true" *) logic [15:0] in_data, out_data;
```

`mark_debug` làm hai việc: bước tổng hợp giữ lại tín hiệu cùng tên của nó, và Vivado đưa nó vào danh sách cho ILA.

1. Đặt `top_ila` làm top rồi bấm **Run Synthesis**. Khi xong, chọn **Open Synthesized Design**.
2. Bấm **Set Up Debug** trong Flow Navigator, bên dưới *Open Synthesized Design*. Bấm **Next**.
3. Bạn thấy các tín hiệu đã đánh dấu, cạnh đó là clock mà Vivado tìm được cho chúng. Bấm **Next**.

   ![Các tín hiệu cho ILA](../../03_timing_and_debug/images/debug_nets.png)

4. *Sample of data depth* là số chu kỳ mà ILA ghi lại. Để nguyên 1024. Bấm **Next** rồi **Finish**.

   ![Độ sâu của bản ghi](../../03_timing_and_debug/images/debug_depth.png)

   Vivado vẽ khối mới vào sơ đồ mạch:

   ![ILA trong sơ đồ mạch](../../03_timing_and_debug/images/ila_sch.png)

5. Lưu bằng **Ctrl+S**, rồi bấm **OK** ở thông báo về bước tổng hợp. Vivado muốn ghi lựa chọn của bạn vào một file XDC. Chọn **Create a new file** và đặt tên `debug`. Đừng dùng `top.xdc`: project `blink` cũng dùng file đó, mà nó không có tín hiệu nào mang những tên này.

   ![File mới cho ILA](../../03_timing_and_debug/images/save_debug.png)

6. Bấm **Generate Bitstream**. Khi xong, chọn **Open Hardware Manager**.

## Bước 2: nạp thiết kế

1. Trong Jupyter, tạo thư mục `ila` rồi đưa hai file lên:

   | Từ `work/ila` | Tên mới |
   |---|---|
   | `ila.runs/impl_1/top_ila.bit` | `ila.bit` |
   | `ila.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `ila.hwh` |

2. Tạo một notebook rồi chạy ô giữ cho Linux thức. Sau mỗi lần board khởi động, bạn đều cần nó. Không có nó, board có thể treo ở bước tiếp theo.

   ```python
   from glob import glob
   for name in glob('/sys/devices/system/cpu/cpu*/cpuidle/state*/disable'):
       open(name, 'w').write('1')
   ```

3. Nạp thiết kế:

   ```python
   from pynq import Overlay
   ol = Overlay('ila.bit')
   ol.is_loaded()
   ```

4. Trong Vivado, bấm **Open target** rồi **Auto Connect**. Một cửa sổ cho ILA mở ra.

   ![Cửa sổ của ILA](../../03_timing_and_debug/images/ila_window.png)

## Bước 3: xem khi chưa đặt trigger

Bấm nút có hai mũi tên, **Run trigger immediate**. ILA không chờ gì cả mà ghi luôn 1024 chu kỳ tiếp theo.

![1024 chu kỳ làm việc bình thường](../../03_timing_and_debug/images/ila_now.png)

*Hình 2. Một đoạn của bản ghi. Ở đây mọi thứ đều ổn.*

Đây là bản ghi thật từ con chip, đủ từng chu kỳ clock. Các số viết theo hệ mười sáu. Lúc đầu bạn chỉ thấy toàn màu xanh lá, vì 1024 chu kỳ là quá nhiều cho một màn hình. Hãy bấm vào một chỗ trên dạng sóng, rồi bấm vài lần vào kính lúp có dấu cộng. Vivado phóng to quanh chỗ bạn bấm.

Hãy theo dõi một con số: `4b21` ở `in_data` tại chu kỳ 424, và một chu kỳ sau nó ra ở `out_data`. Nhưng nếu chỉ bấm nút này thì bạn phải rất may mới gặp đúng lúc có lỗi.

## Bước 4: đặt bẫy

1. Trong cửa sổ **Trigger Setup**, bấm dấu cộng rồi thêm tín hiệu `error` (tên đầy đủ là `traffic/error`). Đặt *Value* là `1`.

   ![Trigger](../../03_timing_and_debug/images/ila_trigger.png)

2. Trong **Settings**, đặt *Trigger position in window* là `900`. Như vậy bạn có 900 chu kỳ trước lỗi và 124 chu kỳ sau lỗi.

   **Đoán trước:** vì sao ta muốn xem nhiều chu kỳ trước lỗi đến vậy?

3. Bấm **Run trigger** (nút một mũi tên). Trạng thái chuyển thành *Waiting for Trigger*. Vài giây sau, ILA bắt được một lỗi và dạng sóng hiện ra.

![Đã bắt được lỗi](../../03_timing_and_debug/images/ila_error.png)

*Hình 3. Vạch đỏ là trigger.*

## Bước 5: lần ngược về nguyên nhân

Lỗi hiện ra ở chỗ con số sai **đi ra** khỏi FIFO. Nguyên nhân thì nằm ở phía trước đó.

1. Bấm vào vạch đỏ rồi phóng to. Xem `out_data`: trong Hình 3, sau `4c10` là `4c12`. Số `4c11` bị mất. Bạn sẽ thấy số khác, vì bạn bắt được một lỗi khác.
2. Đi sang trái và tìm con số đó trong `in_data`. Ở đó, bạn sẽ thấy thời điểm nó đi vào, hoặc đáng lẽ phải đi vào.

![Thời điểm một con số bị mất](../../03_timing_and_debug/images/ila_reason.png)

*Hình 4. Lỗi thật sự, xảy ra 22 chu kỳ trước khi bị phát hiện.*

Ở chu kỳ 878, `4c11` đang nằm ở `in_data`. `in_valid` và `in_ready` đều bằng 1, nên bên gửi được phép đi tiếp, và ngay chu kỳ sau nó đã gửi `4c12`. Nhưng hãy nhìn `count`. Nó là `10`, mà theo hệ mười sáu thì đó là 16. FIFO đang đầy! Cũng trong chu kỳ đó, `out_ready` bằng 1 và một số rời đi. Sau đó `count` giảm xuống `0f`. Nếu `4c11` đã vào được thì nó vẫn phải là `10`.

Vì sao lỗi hiện ra muộn vậy? Trong FIFO còn 16 số cũ, chúng phải ra trước.

Bây giờ xem lại code:

```systemverilog
  assign in_ready  = !full || out_ready;      // if one number leaves, there is a place for a new one
  assign write     = in_valid && !full;
```

Hai dòng này mâu thuẫn nhau. Khi FIFO đầy mà trong cùng chu kỳ có một số rời đi, `in_ready` nói "đưa đây cho tôi", còn `write` lại nói không. Bên gửi tưởng số của mình đã đến nơi nên chuyển sang số tiếp theo. Con số thế là mất.

Ý tưởng trong dòng ghi chú là tốt. Chỉ cần `write` làm theo nó:

```systemverilog
  assign write     = in_valid && in_ready;
```

3. Sửa dòng đó, tạo lại bitstream, nạp vào, rồi đặt bẫy lần nữa. Bây giờ ILA cứ đứng ở *Waiting for Trigger*. Hãy chờ một phút: trước đây chưa lần nào nó mất quá vài giây.

## Tốn bao nhiêu?

| Phần của `top_ila` | LUT | Flip-flop | BRAM | Slack xấu nhất |
|---|---|---|---|---|
| mạch của ta | 93 | 126 | 0 | |
| ILA | 944 | 1521 | 1.5 | |
| đường ra JTAG (`dbg_hub`) | 426 | 741 | 0 | |
| tất cả gộp lại | 1466 | 2388 | 1.5 | 6.598 ns |

ILA to gấp mười lần cái mạch mà nó theo dõi. Trên chip này, chừng đó vẫn chỉ hơn 1 % một chút. Bộ nhớ tăng theo số tín hiệu và độ sâu: 42 tín hiệu x 1024 chu kỳ cần 1.5 BRAM.

Khi thiết kế đã xong, hãy bỏ ILA ra. Mở thiết kế sau tổng hợp, vào cửa sổ *Debug*, xóa `u_ila_0` rồi lưu lại. Hoặc xóa các dòng của nó trong file XDC.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| board treo khi bạn kết nối | các bộ xử lý đang ngủ | rút điện, khởi động lại, và chạy ô đầu tiên trước khi kết nối |
| Vivado thấy chip nhưng không thấy ILA | trong FPGA là thiết kế khác, hoặc clock của ILA không chạy | nạp `ila.bit`, rồi bấm chuột phải vào chip và chọn **Refresh Device** |
| một tín hiệu không có trong danh sách của *Set Up Debug* | bước tổng hợp đã xóa nó hoặc đổi tên | đặt `mark_debug` trước nó trong code |
| trigger không bao giờ đến | điều kiện sai, hoặc thật sự không có lỗi | thử trigger trước với một điều hay xảy ra, ví dụ `out_valid` |
| timing xấu đi khi có ILA | nhiều dây cùng đi vào một khối | dùng ít tín hiệu hơn, hoặc đặt *Input pipe stages* là 1 hoặc 2 |
| cửa sổ ILA hiện tên tín hiệu cũ | file chứa tên (`top_ila.ltx`) thuộc về một bitstream cũ hơn | bấm chuột phải vào chip, **Refresh Device**, rồi chọn đúng file `.ltx` |

## Bài tập

### Bài tập 1: trigger nào? (trên giấy)

**Yêu cầu.** ILA có 1024 chu kỳ. Hãy cho biết bạn sẽ chọn trigger nào, và đặt nó ở vị trí nào trong cửa sổ.

1. Một máy trạng thái đôi khi kẹt ở trạng thái `WAIT` và không ra được.
2. Có ai đó ghi vào địa chỉ 0x40, và bạn muốn xem chuyện gì xảy ra sau đó.
3. Lỗi xuất hiện 5000 chu kỳ sau nguyên nhân của nó.

**Hoàn thành khi** cả ba câu đều có đáp án.

<details>
<summary>Lời giải</summary>

1. Nếu chỉ dùng "trạng thái là `WAIT`" thì nó dừng cả ở những lần ghé qua bình thường. Hãy thêm vào thiết kế một bộ đếm số chu kỳ đã ở trong trạng thái này. Nếu một lần ghé bình thường mất tối đa 50 chu kỳ, hãy trigger khi bộ đếm đạt 500, và đặt vị trí gần cuối cửa sổ. Như vậy bạn vẫn thấy được máy trạng thái đã đi vào `WAIT` thế nào.
2. Trigger theo `write == 1 && address == 0x40`, đặt vị trí gần đầu cửa sổ, ví dụ 50.
3. Cửa sổ quá ngắn. Hãy dùng bộ nhớ sâu hơn (8192), hoặc thêm vào mạch một phép kiểm tra phát hiện vấn đề sớm hơn, gần nguyên nhân hơn.

</details>

### Bài tập 2: một testbench tìm ra lỗi

**Yêu cầu.** ILA là chỗ dựa cuối cùng. Mô phỏng tìm ra được lỗi thì vẫn hơn. `labs/12_ila/ex/tb_fifo.sv` kiểm tra FIFO trong 10,000 chu kỳ và báo PASS, dù FIFO bị lỗi. Hãy sửa testbench để nó tìm ra lỗi này.

**Quy tắc.**

- Chỉ sửa testbench, và không mô phỏng quá 10,000 chu kỳ.
- Đừng chỉ nhắm vào riêng lỗi này. Hãy đưa FIFO qua mọi trạng thái: trống, đầy, và ở giữa.

**Trước khi viết**, hãy chạy nó như hiện tại rồi đọc dòng nói về đầy và trống. Điều gì chưa từng được kiểm tra?

**File:** `labs/12_ila/ex/tb_fifo.sv`

**Chạy:** mô phỏng cùng `labs/12_ila/fifo.sv`, lần đầu với code còn lỗi, lần sau với dòng đã sửa. Ở bước 5 bạn đã sửa `fifo.sv` rồi, nên ở lần chạy đầu hãy viết lại `!full` vào dòng đó.

**Hoàn thành khi** bạn thấy `RESULT: FAIL` với bản có lỗi và `RESULT: PASS` với FIFO đã sửa.

<details>
<summary>Gợi ý</summary>

Bên nhận lúc nào cũng nhanh hơn bên gửi. Hãy cho nó chậm lại một thời gian.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
      // 1000 cycles with a slow receiver, then 1000 cycles with a fast one
      in_valid  = ($urandom_range(99) < 50);
      out_ready = ($urandom_range(99) < ((n / 1000) % 2 ? 75 : 25));
```

Lần chạy của chúng tôi có 2436 chu kỳ FIFO đầy và tìm ra 294 lỗi. Với FIFO đã sửa thì đạt.

Kiểm tra ngẫu nhiên là tốt, nhưng hãy xem nó đi đến được những đâu. Với FIFO nào cũng vậy, hãy đếm số lần nó đầy. Nếu câu trả lời là 0 thì bạn chưa kiểm tra nó.

</details>

## Cần nhớ

- ILA ghi lại từng chu kỳ clock bên trong con chip đang chạy. Bạn cần `mark_debug` trong code và một bitstream mới.
- Trigger ở chỗ bạn nhìn thấy được, rồi lần ngược thời gian về nguyên nhân.
- Một phép kiểm tra nằm ngay trong mạch, như `error` ở đây, là một trigger tốt.
- Sửa xong, hãy tự hỏi vì sao mô phỏng không tìm ra lỗi, và sửa cả testbench.

Phần C kết thúc ở đây. Mạch của bạn đã nhanh, và bạn nhìn được vào bên trong chúng. Sang [phần D](../04_with_the_arm/13_axi_lite.md), chúng bắt đầu làm việc cùng bộ xử lý ARM.
