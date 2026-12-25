<!-- en: 717ed58 -->
# Tự viết một testbench

Trong bài này, bạn viết một testbench cho `uart_tx` từ một file trống, theo ba bước. Cuối cùng nó tự tìm ra lỗi mà bạn không phải nhìn dạng sóng.

Một module nhỏ đáng có bài test riêng. Ở đây bạn có thể cho mỗi bit chỉ dài 10 chu kỳ clock, nên một byte chỉ mất vài micro giây và bạn thử được rất nhiều byte.

![Các phần của một testbench](../../01_rtl_simulation/images/testbench.svg)

*Hình 1. Cấu trúc của một testbench tự kiểm tra. Khung nét đứt là module `tb_uart_tx`, nó không có cổng nào.*

## Bước 1: cho nó chạy

Testbench là một module không có cổng. Nó tạo ra clock, nối vào thiết kế và điều khiển các đầu vào. Hãy lưu đoạn sau vào `work/sim_tx/tb_uart_tx.v`:

```verilog
`timescale 1ns/1ps
module tb_uart_tx;
  localparam CPB = 10;                    // clock cycles per bit
  reg        clk = 0, rst_n = 0, tx_start = 0;
  reg  [7:0] tx_data = 0;
  wire       txd, tx_busy;

  uart_tx #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .rst_n(rst_n), .tx_start(tx_start),
                                     .tx_data(tx_data), .txd(txd), .tx_busy(tx_busy));
  always #10 clk = ~clk;

  // Wait n clock cycles, then step past the edge so that all registers have settled
  task cycles(input integer n); begin repeat (n) @(posedge clk); #1; end endtask

  initial begin
    cycles(3); rst_n = 1; cycles(2);
    tx_data = 8'h55; tx_start = 1; cycles(1); tx_start = 0;
    cycles(12*CPB);
    $finish;
  end
endmodule
```

Các đầu vào của thiết kế là `reg`, vì testbench gán giá trị cho chúng. Các đầu ra là `wire`.

Số `#1` trong `cycles` rất quan trọng. Nếu testbench thay đổi `tx_start` đúng ở cạnh clock, nó sẽ chạy đua với các flip-flop đang đọc tín hiệu này, như ở [bài 2](02_how_simulation_works.md). Sau cạnh clock một nano giây thì không còn gì phải nghi ngờ.

```bash
mkdir -p $TUT_ROOT/work/sim_tx && cd $TUT_ROOT/work/sim_tx
vlib work
vlog -timescale 1ns/1ps $TUT_ROOT/design/rtl/uart_tx.v tb_uart_tx.v
vsim -gui -onfinish stop -voptargs=+acc tb_uart_tx -do "add wave -r /*; run -all; wave zoom full"
```

![Phiên bản đầu tiên của testbench](../../01_rtl_simulation/images/tx_first.png)

`55` là `01010101`, nên `txd` phải thay đổi ở mỗi bit. Đúng là vậy. Nhưng bài test này cần bạn ngồi nhìn, mà bạn thì sẽ không nhìn hết 200 byte.

## Bước 2: để nó tự kiểm tra

Trước hết, hãy viết ra đầu ra phải thế nào. Với một byte `c`: 0 trong một bit, rồi `c[0]` đến `c[7]`, rồi 1. Kiểm tra ở giữa mỗi bit:

```verilog
  integer errors = 0;

  task check(input value, input expected, input integer bit_no);
    if (value !== expected) begin
      errors = errors + 1;
      $display("[%0t] ERROR byte %h bit %0d: got %b, expected %b", $time, tx_data, bit_no, value, expected);
    end
  endtask

  task send_and_check(input [7:0] c); integer n; begin
    tx_data = c; tx_start = 1; cycles(1); tx_start = 0;
    cycles(CPB/2);                        // the middle of the start bit
    check(txd, 1'b0, -1);
    for (n = 0; n < 8; n = n + 1) begin cycles(CPB); check(txd, c[n], n); end
    cycles(CPB); check(txd, 1'b1, 8);     // stop bit
    check(tx_busy, 1'b1, 8);
    cycles(CPB); check(tx_busy, 1'b0, 9); // ready for the next byte
  end endtask
```

`!==` báo được cả `x`. Thông báo lỗi cho biết lúc nào, cái gì và bit nào. Hãy viết thông báo cho người sẽ đọc nó lúc nửa đêm. Người đó chính là bạn.

Các giá trị mong đợi lấy từ quy tắc của UART chứ không lấy từ code của `uart_tx.v`. Nếu bạn chép logic của thiết kế vào bài test, bạn chép luôn cả lỗi của nó.

## Bước 3: chọn các giá trị

Khối này thay cho khối `initial begin` của bước 1:

```verilog
  integer i;
  initial begin
    cycles(3); rst_n = 1; cycles(2);
    check(txd, 1'b1, -2);                 // the line rests at 1
    send_and_check(8'h55);
    send_and_check(8'h00);
    send_and_check(8'hFF);
    for (i = 0; i < 20; i = i + 1) send_and_check($random);
    if (errors == 0) $display("RESULT: PASS");
    else             $display("RESULT: FAIL (%0d errors)", errors);
    $finish;
  end
```

Biên dịch lại bằng dòng `vlog` của bước 1, rồi chạy mà không cần cửa sổ:

```bash
vsim -c tb_uart_tx -do "run -all; quit"
```

Hãy bắt đầu với những giá trị bạn chọn có lý do. `55` thay đổi ở mỗi bit, `00` và `FF` thì không bao giờ. Sau đó các giá trị ngẫu nhiên sẽ phủ những trường hợp bạn chưa nghĩ đến. `$random` cho cùng một dãy số ở mọi lần chạy, nên lỗi sẽ xuất hiện lại khi bạn muốn xem nó.

File đầy đủ là `design/labs/tb_uart_tx.v`. Hãy cố làm xong bản của bạn rồi mới so.

## Nó có tìm ra lỗi không

Một bài test lúc nào cũng in `PASS` thì vô giá trị, vậy hãy làm hỏng thiết kế rồi xem sao. Tạo một bản sao của `uart_tx.v`, dùng trình soạn thảo cài vào đó một trong các lỗi ở bảng bên dưới, rồi biên dịch bản sao thay cho bản gốc:

```bash
cp $TUT_ROOT/design/rtl/uart_tx.v bug.v
gedit bug.v
vlog -timescale 1ns/1ps bug.v tb_uart_tx.v
vsim -c tb_uart_tx -do "run -all; quit"
```


| Lỗi | Thay đổi | Bài test của ta báo |
|---|---|---|
| dịch sai chiều | `{1'b0, sh[7:1]}` thành `{sh[6:0], 1'b0}` | 58 lỗi |
| chỉ gửi 7 bit | `idx == 3'd7` thành `idx == 3'd6` | 36 lỗi |
| bit quá dài | `CLKS_PER_BIT-1` thành `CLKS_PER_BIT+1` | 125 lỗi |

## Bài tập

1. Trong ba lỗi trên, chỉ riêng byte `55` tìm ra được những lỗi nào? Hãy nghĩ trước rồi thử.
2. Chuyện gì phải xảy ra nếu `tx_start` đến trong lúc đang gửi một byte? Đọc code Verilog, rồi thêm một bài test cho trường hợp này.
3. Viết một testbench cho `uart_rx` theo cách tương tự. Phần nào trong code của bạn dùng lại được?

<details>
<summary>Lời giải</summary>

1. Cả ba, với 2, 2 và 7 lỗi. Các bit cạnh nhau của `55` khác nhau, nên một bit nằm sai chỗ là lộ ra ngay. Chỉ dùng `00` hoặc `FF` thì sẽ bỏ sót nhiều. Dù vậy, nói chung một giá trị là không đủ: một lỗi có thể chỉ hiện ra ở một bit mà tình cờ lại có giá trị đúng.
2. Bộ phát chỉ nhìn `tx_start` ở trạng thái `IDLE`, nên byte thứ hai bị bỏ qua. Hãy kiểm tra rằng byte đầu tiên vẫn ra nguyên vẹn.
3. Clock, `cycles` và `check` giữ nguyên. Thay vì kiểm tra `txd`, giờ bạn điều khiển `rxd`, như task `send` trong `design/tb/tb_uart_sram.v`, và so `rx_data` khi `rx_valid` bằng 1. Nhớ gửi một byte có stop bit hỏng, và thay đổi độ dài bit một chút.

</details>

Tiếp theo: [bài test đã đủ tốt chưa](07_is_the_test_good_enough.md)
