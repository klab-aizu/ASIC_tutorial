<!-- en: 717ed58 -->
# Lần chạy đầu tiên trong ModelSim

Trong bài này, bạn tự tay biên dịch và chạy con chip, và biết mỗi cửa sổ dùng để làm gì.

Bạn cần một màn hình desktop, nên hãy làm trong VNC nếu server ở xa.

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
mkdir -p work/sim_manual && cd work/sim_manual
vsim -gui
```

Transcript ở dưới cùng là dòng lệnh. Hãy gõ các lệnh của bài này vào đó. Phần lớn chúng cũng có trong menu, và khi bạn dùng menu, Transcript hiện ra lệnh vừa được chạy. Đó là một cách hay để học lệnh.

## Biên dịch và nạp

```tcl
vlib work
vlog -timescale 1ns/1ps {*}[glob $env(TUT_ROOT)/design/rtl/*.v]
vlog -timescale 1ns/1ps $env(SRAM)/verilog/$env(RAM_NAME).v $env(TUT_ROOT)/design/tb/tb_uart_sram.v
vsim -onfinish stop -voptargs=+acc work.tb_uart_sram
view structure
view objects
view wave
```

`-voptargs=+acc` giữ cho mọi tín hiệu đều xem được. Bình thường ModelSim bỏ bớt một số tín hiệu để chạy nhanh hơn. `-onfinish stop` giữ cửa sổ mở khi bài test kết thúc.

![ModelSim sau khi nạp thiết kế](../../01_rtl_simulation/images/modelsim_loaded.png)

| Cửa sổ | Hiện gì |
|---|---|
| sim (bên trái) | các module, dưới dạng cây. `dut` là con chip của ta, viết tắt của design under test. |
| Objects (ở giữa) | các tín hiệu của module bạn chọn, kèm giá trị |
| Processes (bên dưới) | các khối đang chờ chạy |
| Wave (bên phải) | tín hiệu theo thời gian, lúc này còn trống |
| Transcript (dưới cùng) | lệnh và thông báo |

Mở `dut` trong cửa sổ sim rồi bấm vào `u_rx`. Giờ cửa sổ Objects hiện các tín hiệu của bộ nhận. Tất cả đều là `x`, vì thời gian chưa trôi chút nào.

## Thêm tín hiệu rồi chạy

```tcl
add wave /tb_uart_sram/clk /tb_uart_sram/rst_n /tb_uart_sram/rxd /tb_uart_sram/txd
add wave -radix hexadecimal /tb_uart_sram/dut/rx_data /tb_uart_sram/dut/rx_valid
configure wave -signalnamewidth 1 -timelineunits us
run 100 us
wave zoom full
```

Bạn cũng có thể kéo tín hiệu từ cửa sổ Objects sang cửa sổ Wave.

![100 us đầu tiên](../../01_rtl_simulation/images/first_byte.png)

Bạn đang nhìn một byte trên `rxd`. Hãy so nó với hình vẽ chữ `W` ở [bài 1](01_design.md). Vào khoảng 83 us, `rx_data` chuyển thành `57`, tức là `W`. Lúc đó stop bit chưa hết, vì bộ nhận lấy mẫu nó ở giữa.

## Chạy cả bài test

```tcl
run -all
```

Transcript đầy lên với các thông báo từ model của RAM, mỗi lần truy cập một thông báo. Ở cuối bạn phải thấy:

```
# RESULT: PASS (173 reply bytes checked)
```

ModelSim mở testbench ở dòng có `$finish`, nơi mô phỏng dừng lại, và file này che mất dạng sóng. Bấm vào tab Wave bên dưới, hoặc gõ `view wave`, để quay lại.

Mô phỏng đã chạy đến dòng này, tức là khoảng 32 ms thời gian của con chip.

## Sửa gì đó rồi chạy lại

Sau khi sửa một file, hãy biên dịch lại nó rồi khởi động lại. Các tín hiệu trong cửa sổ Wave vẫn còn đó:

```tcl
vlog -timescale 1ns/1ps $env(TUT_ROOT)/design/rtl/uart_rx.v
restart -force
run 100 us
```

## Làm như vậy mà không cần cửa sổ

```bash
cd $TUT_ROOT
scripts/sim/run_rtl.sh
```

Script này chạy cùng những lệnh đó với `vsim -c` và in kết quả sau vài giây. Hãy dùng nó khi bạn chỉ muốn biết bài test còn đạt không. `scripts/sim/run_rtl.sh gui` mở cửa sổ với một bộ tín hiệu đã chuẩn bị sẵn.

## Bài tập

1. Bấm vào `u_ctrl` trong cửa sổ sim rồi tìm `state` trong cửa sổ Objects. Thêm nó vào cửa sổ Wave bằng chuột phải.
2. Cố tình gõ sai một chỗ trong một bản sao của `uart_rx.v` rồi biên dịch. Thông báo cho bạn biết gì?
3. Gõ `restart -force`, rồi `run 100 ns` vài lần. `rst_n` xuống lúc nào, và lên lại lúc nào? Tìm dòng trong testbench làm việc này.

<details>
<summary>Lời giải</summary>

1. Bấm chuột phải vào tín hiệu rồi chọn Add Wave. Transcript hiện lệnh `add wave`.
2. Tên file, số dòng, và thứ mà `vlog` mong đợi. Lỗi thật thường nằm trước đó một dòng, ví dụ thiếu một dấu chấm phẩy.
3. Xuống lúc 3 ns và lên lúc 103 ns: `#3 rst_n = 0; #(5*TCK) rst_n = 1;` với chu kỳ clock 20 ns.

</details>

Tiếp theo: [làm việc với dạng sóng](04_waveforms.md)
