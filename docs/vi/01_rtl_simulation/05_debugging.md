<!-- en: 6813ce7 -->
# Tìm một lỗi

Trong bài thực hành này, bạn nhận một con chip có lỗi và đi tìm lỗi đó. Với thiết kế nào thì cách làm cũng vậy: tái hiện lỗi, tìm điều sai đầu tiên, rồi lần ngược về nguyên nhân.

## Lời phàn nàn

Bộ nhận trong `design/labs/uart_rx_bug.v` thay cho bộ nhận của ta. Hãy chạy bài test thường dùng:

```bash
scripts/sim/lab_debug.sh
```

```
# RESULT: PASS (173 reply bytes checked)
```

Nó đạt. Nhưng thử tưởng tượng một người dùng nói với bạn: "Với PC của tôi, lệnh nào cũng trả về `?`. Với PC của đồng nghiệp thì chạy tốt."

Khoan hãy mở file Verilog. Bài thực hành này dạy bạn biết phải nhìn vào đâu.

## Tái hiện lỗi

Hai chiếc PC khác nhau ở chỗ nào? Một khả năng là clock. PC có bộ dao động riêng, nên các bit của nó không bao giờ dài đúng 8680 ns. Mặc định, testbench của ta dùng đúng 8680, điều mà không chiếc PC thật nào làm được. Bạn thay đổi được giá trị này:

```bash
scripts/sim/lab_debug.sh +tbit=8800
```

```
# [528203000] ERROR: wrong reply
#    got 3f, expected 4b
...
# RESULT: FAIL (172 errors)
```

Giờ các bit dài thêm 1.4% và bài test thất bại. `3f` là `?`, vậy đây chính là thứ người dùng thấy. Bộ nhận gốc của ta có bị như vậy không?

```bash
scripts/sim/run_rtl.sh +tbit=8800 | grep RESULT
```

Nó đạt, vậy lỗi nằm trong bộ nhận mới. Chúng tôi đã thử thêm vài giá trị:

| Bộ nhận | Chạy được với bit từ | đến |
|---|---|---|
| bản gốc | 8250 ns (ngắn hơn 5%) | 9100 ns (dài hơn 4.8%) |
| bản có lỗi | ngắn hơn ít nhất 4% | 8675 ns đạt, 8685 ns thất bại |

## Đi đến lỗi đầu tiên

Chỉ bắt đầu từ lỗi đầu tiên. Những lỗi sau thường chỉ là hệ quả của nó.

```bash
scripts/sim/lab_debug.sh gui +tbit=8800
```

```tcl
radix define UartState { 2'd0 "IDLE", 2'd1 "START", 2'd2 "DATA", 2'd3 "STOP", -default unsigned }
view wave
add wave /tb_uart_sram/rxd /tb_uart_sram/dut/u_rx/s2
add wave -radix UartState /tb_uart_sram/dut/u_rx/state
add wave -radix unsigned /tb_uart_sram/dut/u_rx/idx
add wave /tb_uart_sram/dut/u_rx/last
add wave -radix hexadecimal /tb_uart_sram/dut/u_rx/sh /tb_uart_sram/dut/rx_data /tb_uart_sram/dut/rx_valid /tb_uart_sram/dut/rx_err
configure wave -signalnamewidth 1 -timelineunits us
when -label first {/tb_uart_sram/errors == 1} {stop}
run -all
```

Lệnh `when` dừng mô phỏng ngay khi testbench đếm được một lỗi, lúc 528 us. Đó là lúc lỗi được phát hiện. Nguyên nhân nằm trước đó. Con chip đã trả lời `?`, và một lý do cho câu trả lời đó là `rx_err`. Lần đầu tiên nó lên là lúc nào?

```tcl
searchlog -expr {/tb_uart_sram/dut/rx_err == 1} 0ns
wave zoom range 0ns 95us
```

![Byte đầu tiên với bộ nhận có lỗi](../../01_rtl_simulation/images/bug_byte.png)

Nó đến lúc khoảng 78 us, ngay trong byte đầu tiên. PC đã gửi `57`. Hãy nhìn `sh`, nơi bộ nhận gom các bit. Cuối cùng nó chứa gì, và giá trị đó liên quan thế nào đến `57`?

Rồi nhìn `last`. Ở mỗi xung này, bộ nhận lấy mẫu đường dây. Chúng rơi vào chỗ nào trong bit, và đáng lẽ phải rơi vào đâu?

## Dừng ngay trong code

Dòng 33 của bộ nhận lưu một bit dữ liệu. Đặt một breakpoint ở đó rồi chạy lại:

```tcl
nowhen first
restart -force
bp $env(TUT_ROOT)/design/labs/uart_rx_bug.v 33
run -all
```

![Breakpoint trong cửa sổ code](../../01_rtl_simulation/images/breakpoint.png)

ModelSim dừng lúc 8930 ns, trước khi dòng đó được thực hiện, và mở file ra. Để chuột lên một tín hiệu để xem giá trị của nó, hoặc gõ:

```tcl
examine /tb_uart_sram/rxd /tb_uart_sram/dut/u_rx/cnt
```

Reset kết thúc lúc 103 ns, và start bit bắt đầu lúc 203 ns. Với bit dài 8800 ns, hãy tính xem bit dữ liệu đầu tiên bắt đầu lúc nào. 8930 ns có nằm trong bit đó không?

`step` chạy từng dòng một, còn `run -all` chạy tiếp đến lần dừng sau. Bỏ breakpoint bằng `bd` kèm đúng file và dòng đó.

Giờ hãy so `design/labs/uart_rx_bug.v` với những gì bạn nghĩ bộ nhận phải làm, và tìm ra dòng sai.

<details>
<summary>Lời giải</summary>

Cuối cùng `sh` là `ae`, tức là `57` dịch trái một bit. Bộ nhận đã lấy start bit làm bit dữ liệu đầu tiên, và lấy bit 7 làm stop bit. Bit 7 của `57` là 0, nên nó báo stop bit bị hỏng.

Bit dữ liệu đầu tiên bắt đầu lúc 203 + 8800 = 9003 ns, nhưng mẫu được lấy lúc 8930 ns, sớm 73 ns. Thời điểm đúng là giữa bit, muộn hơn nửa bit, khoảng 13300 ns.

Lỗi nằm ở trạng thái `START`:

```verilog
START: if (half) begin cnt <= cnt + 1'b1; state <= s2 ? IDLE : DATA; end
```

Ở giữa start bit, bộ đếm phải trở về 0, để mẫu tiếp theo đến sau đúng một bit, vào giữa bit 0. Ở đây nó cứ đếm tiếp và đến hết chỉ sau nửa bit. Khi đó mọi mẫu đều rơi vào ranh giới giữa hai bit:

```verilog
START: if (half) begin cnt <= 0; state <= s2 ? IDLE : DATA; end
```

![Chỗ bộ nhận lấy mẫu, khi có và không có lỗi](../../01_rtl_simulation/images/sampling_bug.svg)

*Hình 1. Các điểm lấy mẫu của (a) bộ nhận đúng và (b) bộ nhận có lỗi. Các điểm trong (b) nằm ở ranh giới, nên chỉ cần bit dài hơn một chút là lấy phải giá trị của bit trước.*

Với đúng 8680 ns, lỗi này bị che đi. `s1` và `s2` làm bộ đếm bắt đầu muộn vài chu kỳ clock, nên các mẫu đến ngay sau mỗi ranh giới và vẫn lấy đúng bit. Khoảng dự phòng chỉ khoảng 0.06% của một bit.

</details>

## Điều này nói gì về bài test của ta

Testbench có lỗ hổng này ngay từ đầu. Một bài test với timing hoàn hảo không phân biệt được mẫu lấy ở giữa bit với mẫu lấy ở mép bit. Học xong bài này, hãy chạy cả thiết kế thật với một PC nhanh và một PC chậm:

```bash
scripts/sim/run_rtl.sh +tbit=8500 | grep RESULT
scripts/sim/run_rtl.sh +tbit=8860 | grep RESULT
```

Mạch thật còn có một hiện tượng nữa mà bạn sẽ không thấy ở đây. Nếu `rxd` thay đổi đúng vào một cạnh clock, flip-flop đầu tiên có thể chần chừ giữa 0 và 1 (metastability). Chương trình mô phỏng thì chọn một giá trị rồi đi tiếp. Hai flip-flop `s1` và `s2` có mặt là vì điều này, và không mô phỏng RTL nào báo cho bạn nếu bạn quên chúng.

## Bài tập

1. Sửa lỗi trong một bản sao của file, rồi tìm PC chậm nhất và nhanh nhất mà nó vẫn chạy được.
2. Vì sao giới hạn lại gần 5%? Hãy nghĩ đến mẫu cuối cùng của một byte.
3. Tự cài một lỗi vào `uart_tx.v` rồi đưa cho một bạn khác tìm.

<details>
<summary>Lời giải</summary>

1. Bạn phải nhận được các con số của bộ nhận gốc, 8250 đến 9100 ns.
2. Stop bit được lấy mẫu sau cạnh của start bit 9.5 bit. Sai lệch cộng dồn qua các bit này và không được vượt quá nửa bit, vậy 0.5 / 9.5 = 5.3%. Bộ phát và hai flip-flop đồng bộ dùng mất một ít trong số đó.

</details>

Tiếp theo: [tự viết một testbench](06_write_a_testbench.md)
