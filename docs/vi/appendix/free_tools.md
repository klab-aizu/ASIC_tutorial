<!-- en: f80bd4f -->
# Dùng công cụ miễn phí: Icarus Verilog và Yosys

Các bài thực hành vẫn làm được khi không có license thương mại. Icarus Verilog dùng để mô phỏng, GTKWave để xem dạng sóng, Yosys để tổng hợp. Khi không tìm thấy ModelSim hoặc Genus, `sim.sh` và `synth.sh` tự chuyển sang các công cụ này, nên lệnh trong bài học vẫn giữ nguyên.

## Cài trên Linux

Nếu bạn đã có [conda](https://docs.conda.io) thì không cần quyền admin. Cách này chạy được cả trên những hệ thống cũ như CentOS 7:

```bash
conda create -y -p ~/WORKSPACE/free_tools -c litex-hub -c conda-forge --override-channels yosys iverilog gtkwave
```

Thêm dòng sau vào `scripts/setup/site.sh`:

```bash
export PATH=~/WORKSPACE/free_tools/bin:$PATH
```

Trên Ubuntu hoặc Debian đời mới, lệnh `sudo apt install iverilog gtkwave yosys` có lẽ cũng đủ. Code SystemVerilog trong khóa học cần Icarus từ bản 12 trở lên, bạn kiểm tra bằng `iverilog -V`.

## Cài trên Windows

Bạn cài [Icarus Verilog cho Windows](https://bleyer.org/icarus/), trong đó đã kèm GTKWave, rồi cài Yosys qua Python:

```bash
pip install yowasp-yosys
```

Các script chạy trong Git Bash. Một cách khác là dùng WSL và làm theo hướng dẫn cho Linux.

## Kiểm tra

```bash
source scripts/setup/env.sh
scripts/setup/check.sh
scripts/sim.sh labs/01_space_and_time/swap.sv
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv
```

Nếu máy có cả hai loại công cụ, bạn chọn loại miễn phí bằng một biến:

```bash
SIM=iverilog scripts/sim.sh labs/02_combinational/alu.sv
SYN=yosys scripts/synth.sh labs/02_combinational/alu.sv
```

## Những gì không làm được

Các bài 17 đến 19 và bài 27 có đo công suất hoặc xem đường tín hiệu bằng PrimeTime, và khóa học không có công cụ miễn phí nào thay thế được. Hai script `power.sh` và `timing.sh` cần đủ Genus, ModelSim và PrimeTime. Bài 28 cũng cần cả ba. Với công cụ miễn phí, ở bài 28 bạn vẫn đọc được bài, mô phỏng RTL bằng `scripts/sim.sh labs/28_hand_off/tb_reader.sv`, tổng hợp chip bằng `scripts/synth.sh labs/28_hand_off/reader.sv` (30459 um<sup>2</sup> với Yosys), và làm bài tập 1 và 3. Mọi phần còn lại đều chạy được. Ngoài ra, bài học có in sẵn các con số chúng tôi đo được, nên bạn vẫn theo dõi được phần so sánh.

## Những gì khác đi

Khác ở các con số. Chúng tôi đã tổng hợp vài thiết kế của phần A bằng cả hai công cụ, đều với giới hạn 10 ns:

| Thiết kế | Diện tích Genus, um<sup>2</sup> | Độ trễ Genus, ns | Diện tích Yosys, um<sup>2</sup> | Độ trễ Yosys, ns |
|---|---|---|---|---|
| mux2 | 74 | 0.78 | 90 | 0.88 |
| fulladd4 | 73 | 3.29 | 98 | 2.35 |
| pick_then_add | 317 | 5.73 | 414 | 4.15 |
| alu | 995 | 7.41 | 1077 | 4.68 |
| sum4_time | 463 | 7.32 | 523 | 3.63 |
| gray (lời giải) | 1662 | 9.06 | 3221 | 8.00 |

Mạch do Yosys tạo ra lớn hơn. Lý do là Yosys không dùng các cell full adder có sẵn trong thư viện, và cũng không chịu làm mạch chậm lại nhiều như Genus để tiết kiệm diện tích. Phần lớn các so sánh trong khóa học vẫn cho kết luận như nhau, chỉ có khoảng cách giữa hai phiên bản là lớn hơn hoặc nhỏ hơn. Với những bài tập có budget, `synth.sh` nới thêm 70% cho cả diện tích và độ trễ khi dùng Yosys.

Độ trễ do ABC đo, đây là phần trong Yosys chuyên chọn cell. Với thiết kế có thanh ghi, con số này chưa tính thời gian mà bản thân flip-flop cần.

Đôi khi Icarus in ra `sorry: constant selects in always_* processes are not currently supported`. Script đã ẩn thông báo này, và kết quả vẫn đúng.
