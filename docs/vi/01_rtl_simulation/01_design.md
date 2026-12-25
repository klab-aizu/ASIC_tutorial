<!-- en: 6813ce7 -->
# Thiết kế

Học xong bài này, bạn biết con chip làm gì, và đoán trước được các tín hiệu của nó phải trông thế nào. Có như vậy bạn mới đánh giá được một kết quả mô phỏng.

![Bộ nhận và bộ phát ở bên trái, bộ điều khiển ở giữa, RAM ở bên phải](../../01_rtl_simulation/images/block_diagram.svg)

*Hình 1. Sơ đồ khối của con chip.*

Để lưu một từ, PC gửi chữ `W`, một địa chỉ và bốn byte dữ liệu, rồi con chip trả lời `K`. Để đọc lại, PC gửi `R` và địa chỉ, và con chip trả về bốn byte đó. Nếu lệnh lạ hoặc byte bị hỏng, câu trả lời là `?`.

![Các byte của một lần ghi và một lần đọc, theo cả hai chiều](../../01_rtl_simulation/images/protocol.svg)

*Hình 2. Các byte trên đường nối tiếp: (a) ghi `DEADBEEF` vào địa chỉ `00`, (b) đọc lại.*

Có 256 từ, nên địa chỉ chỉ cần một byte. Dữ liệu đi từ byte thấp nhất: `DEADBEEF` được gửi là `EF BE AD DE`.

Code nằm trong `design/rtl`. `uart_rx.v` và `uart_tx.v` lo phần đường nối tiếp, `mem_ctrl.v` giải mã các lệnh. Module trên cùng là `uart_sram.v`.

## Một byte trên dây

Lúc nghỉ, đường dây ở mức 1. Một byte bắt đầu bằng số 0 (start bit), tiếp theo là tám bit dữ liệu với bit thấp nhất đi trước, và cuối cùng là số 1 (stop bit). Đây là chữ `W`, tức `57` ở hệ mười sáu hay `01010111` ở hệ hai:

![Chữ W trên đường nối tiếp](../../01_rtl_simulation/images/uart_byte.svg)

*Hình 3. Chữ `W` (57 hệ mười sáu, 01010111 hệ hai) trên đường nối tiếp. Start bit bằng 0, rồi đến bit dữ liệu thấp nhất, và stop bit bằng 1. Một bit kéo dài 434 chu kỳ clock.*

Đọc các bit dữ liệu từ phải sang trái, bạn lại có `01010111`.

## Timing của đường nối tiếp

Clock là 50 MHz và đường dây chạy ở 115200 baud, nên một bit kéo dài 434 chu kỳ clock. Khi bộ nhận thấy đường dây xuống 0, nó chờ nửa bit để đến giữa start bit, rồi cứ 434 chu kỳ lấy mẫu một lần. Clock của PC không bao giờ giống hệt clock của ta. Lấy mẫu ở giữa mỗi bit thì còn một khoảng dự phòng cho sự khác biệt đó.

![Bộ nhận lấy mẫu ở giữa mỗi bit](../../01_rtl_simulation/images/sampling.svg)

*Hình 4. Bộ nhận chờ nửa bit sau cạnh xuống, rồi cứ 434 chu kỳ clock lấy mẫu một lần, lần nào cũng ở giữa một bit.*

`rxd` đến từ bên ngoài chip và có thể thay đổi đúng vào cạnh clock của ta, nên trước hết nó đi qua hai flip-flop, `s1` và `s2`.

## RAM

Trên FPGA, bạn có thể viết `reg [31:0] mem [0:255]` và công cụ tự chọn một block RAM. Còn Genus sẽ dựng 8192 bit đó bằng flip-flop, nên ở đây bạn phải gọi khối RAM bằng tên:

```verilog
sky130_sram_1kbyte_1rw1r_32x256_8 u_ram (
  .clk0(clk), .csb0(ram_csb), .web0(ram_web), .wmask0(4'b1111),
  .addr0(ram_addr), .din0(ram_din), .dout0(ram_dout),
  .clk1(1'b0), .csb1(1'b1), .addr1(8'h00), .dout1());
```

Nó có hai cổng. Cổng thứ hai chỉ đọc được, và ta tắt nó bằng cách nối chip select của nó lên mức cao.

Ở cổng 0, `csb0` là chip select và `web0` là write enable, cả hai đều tích cực ở mức thấp. Khi `csb0` ở mức thấp trong một chu kỳ, RAM ghi nếu `web0` thấp và đọc nếu nó cao.

RAM nhận địa chỉ ở cạnh lên của clock nhưng đưa dữ liệu ra sau cạnh xuống. Vậy dữ liệu chỉ còn nửa chu kỳ, 10 ns ở 50 MHz, để đến các flip-flop trong bộ điều khiển. Chương timing sẽ quay lại đường này.

Trong `mem_ctrl.v`, một lần truy cập đi qua ba trạng thái. `ACCESS` kéo chip select xuống. RAM thấy điều đó ở cạnh clock cuối trạng thái `WAIT`, và `CAPTURE` lưu dữ liệu lại.

![Một lần đọc RAM, từng cạnh một](../../01_rtl_simulation/images/ram_timing.svg)

*Hình 5. Một lần đọc RAM. (1) Bộ điều khiển kéo `ram_csb` xuống. (2) RAM nhận địa chỉ. (3) Sau cạnh xuống, nó đưa dữ liệu ra. (4) Bộ điều khiển lưu dữ liệu. Phần gạch chéo là lúc đầu ra chưa xác định.*

## Bài tập

1. Vẽ chữ `K` (`4b`) trên dây, kèm start bit và stop bit.
2. Ở 115200 baud, một byte mất bao lâu? Một lần ghi trọn vẹn mất bao lâu, từ bit đầu của `W` đến hết `K`?
3. PC gửi những byte nào để lưu `12345678` vào địa chỉ `FF`?

<details>
<summary>Lời giải</summary>

1. `4b` là `01001011`. Trên dây: 0 (start), 1 1 0 1 0 0 1 0, 1 (stop).
2. Mười bit, mỗi bit 8.68 us, vậy là 86.8 us. Một lần ghi có sáu byte gửi đến chip và một byte trả về, khoảng 608 us.
3. `57 FF 78 56 34 12`. Byte thấp nhất đi trước.

</details>

Tiếp theo: [chương trình mô phỏng hoạt động thế nào](02_how_simulation_works.md)
