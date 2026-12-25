<!-- en: 6813ce7 -->
# Làm việc với dạng sóng

Học xong bài này, bạn tìm được một thời điểm trong một mô phỏng dài, đo được thời gian, và lần theo được một giao dịch đi qua con chip.

Hãy làm tiếp trong phiên của [bài trước](03_first_run.md), hoặc nạp lại thiết kế.

## Đặt tên cho các trạng thái

`mem_ctrl` có tám trạng thái. Trên dạng sóng chúng chỉ là những con số, vậy hãy đặt tên cho chúng:

```tcl
radix define CtrlState { 3'd0 "IDLE", 3'd1 "ADDR", 3'd2 "WDATA", 3'd3 "ACCESS", 3'd4 "WAIT", 3'd5 "CAPTURE", 3'd6 "SEND", 3'd7 "SENDING", -default unsigned }
add wave -radix CtrlState /tb_uart_sram/dut/u_ctrl/state
add wave /tb_uart_sram/dut/ram_csb /tb_uart_sram/dut/ram_web
add wave -radix hexadecimal /tb_uart_sram/dut/ram_addr /tb_uart_sram/dut/ram_din /tb_uart_sram/dut/ram_dout
restart -force
run 1160 us
view wave
wave zoom full
```

![Tám trạng thái của mem_ctrl](../../01_rtl_simulation/images/fsm.svg)

*Hình 1. Các trạng thái của bộ điều khiển. Những trạng thái tô xám chỉ kéo dài một chu kỳ clock và truy cập RAM. Từ trạng thái nào, một byte bị hỏng cũng dẫn đến `SEND`, điều này không được vẽ ra.*

Hãy để hình này bên cạnh dạng sóng.

![Một lần ghi và một lần đọc](../../01_rtl_simulation/images/write_read.png)

Đây là một lần ghi rồi một lần đọc. Hãy theo dõi từ trái sang phải:

1. `57` (`W`) đến, và trạng thái đi từ `IDLE` sang `ADDR`.
2. `00` là địa chỉ. Ở `WDATA`, bốn byte dữ liệu đến, và `ram_din` đầy dần thành `deadbeef`.
3. Trạng thái chuyển sang `SEND` và `SENDING`, còn `txd` gửi câu trả lời `K`. Bạn không thấy được `ACCESS`, vì nó chỉ kéo dài một chu kỳ clock.
4. `52` (`R`) và địa chỉ đến, rồi `txd` trả về bốn byte.

`ram_dout` có màu đỏ, nghĩa là `x`. Model của RAM chỉ cho đầu ra hợp lệ trong một khoảng ngắn sau mỗi lần đọc.

## Tìm một thời điểm

Lần ghi vào RAM kéo dài 20 ns trong một mô phỏng dài hơn một triệu ns. Hãy để ModelSim tìm nó:

```tcl
searchlog -expr {/tb_uart_sram/dut/ram_csb == 0} 0ns
```

Nó trả lời `{516750 ns} 1`. Tìm lại từ một thời điểm muộn hơn để ra lần đọc:

```tcl
searchlog -expr {/tb_uart_sram/dut/ram_csb == 0} 600us
wave zoom range 777126ns 777226ns
```

![Một lần đọc từ RAM](../../01_rtl_simulation/images/ram_read.png)

Bạn cũng có thể chọn `ram_csb` trong cửa sổ Wave rồi nhấn Tab để nhảy đến lần thay đổi kế tiếp, hoặc Shift+Tab để quay lại.

## Đọc từng cạnh một

| Thời điểm (ns) | Chuyện gì xảy ra |
|---|---|
| 777150 | cạnh lên. Bộ điều khiển rời `ACCESS` và kéo `ram_csb` xuống |
| 777170 | cạnh lên. RAM thấy `ram_csb` thấp và nhận địa chỉ |
| 777180 | cạnh xuống. RAM bắt đầu đưa dữ liệu ra |
| 777183 | `ram_dout` hiện `deadbeef` |
| 777190 | cạnh lên. Bộ điều khiển lưu dữ liệu (`CAPTURE`) |

`ram_csb` xuống ở một cạnh, nhưng RAM phản ứng muộn hơn một cạnh. Đó là quy tắc ở [bài 2](02_how_simulation_works.md): mọi thứ nghe theo clock đều thấy các giá trị từ trước cạnh clock.

Khoảng 3 ns giữa 777180 và 777183 không có ý nghĩa gì. Một chú thích trong model của RAM nói rằng độ trễ này được chọn tùy tiện. Độ trễ thật nằm trong file `.lib`, và bước tổng hợp dùng giá trị đó.

Lúc 777191, model đặt `ram_dout` trở lại `x`. Điều này có ích. Nếu bộ điều khiển đọc muộn một chu kỳ, nó sẽ lưu `x` và bài test sẽ thất bại.

## Đo thời gian

Đặt một con trỏ ở mỗi đầu của khoảng bạn muốn đo:

```tcl
wave zoom range 0ns 30us
wave cursor time -time 8883ns 1
wave cursor add -time 34923ns
```

ModelSim hiện khoảng cách giữa hai con trỏ ở dưới cùng cửa sổ Wave. Ở đây là 26040 ns. Giữa hai con trỏ, đường dây ở mức cao suốt ba bit 1 của `57`, và 3 x 8680 = 26040.

Bằng chuột, bấm vào dạng sóng để dời con trỏ đang chọn, và kéo nó để bám vào một cạnh.

## Nhìn vào trong RAM

```tcl
examine -radix hexadecimal /tb_uart_sram/dut/u_ram/mem(0)
view memory list
add memory /tb_uart_sram/dut/u_ram/mem
```

![Nội dung của RAM](../../01_rtl_simulation/images/memory.png)

Từ 0 là `deadbeef`. Mọi từ khác là `x` vì chưa ai ghi vào. Trong cửa sổ Memory, bạn kiểm tra được một lần ghi ngay mà không cần đọc lại.

## Lưu cách hiển thị của bạn

```tcl
write format wave my_view.do
```

Lần sau, gõ `do my_view.do` sau khi nạp thiết kế, thế là các tín hiệu, màu sắc và tên gọi trở lại như cũ.

## Bài tập

1. Từ xung `rx_valid` của byte dữ liệu cuối đến khi `txd` bắt đầu gửi `K` là bao lâu? Trước hết đếm số chu kỳ clock trong `mem_ctrl.v`, rồi hãy đo.
2. Trong `mem_ctrl.v`, chuyện gì sẽ sai nếu `CAPTURE` đến sớm một chu kỳ?
3. Dùng `searchlog` tìm lần ghi đầu tiên vào địa chỉ `FF`. (Bạn có thể ghép các điều kiện bằng `&&`, và trước đó phải cho mô phỏng chạy xa hơn.)

<details>
<summary>Lời giải</summary>

1. 120 ns, từ 516710 đến 516830 ns. Đó là sáu chu kỳ clock: vào `ACCESS`, `WAIT`, `CAPTURE` và `SEND`, rồi `tx_start` lên, rồi `txd` xuống. `txd` bắt đầu trước khi PC gửi xong stop bit, vì bộ nhận chấp nhận byte ngay ở giữa stop bit.
2. Ở cạnh lúc 777170, RAM mới chỉ nhận địa chỉ. Đầu ra của nó vẫn là giá trị cũ hoặc `x`, nên bộ điều khiển sẽ lưu rác.
3. `run 2 ms`, rồi `searchlog -expr {/tb_uart_sram/dut/ram_csb == 0 && /tb_uart_sram/dut/ram_web == 0 && /tb_uart_sram/dut/ram_addr == 8'hFF} 0ns`.

</details>

Tiếp theo: [tìm một lỗi](05_debugging.md)
