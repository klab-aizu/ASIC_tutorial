<!-- en: 717ed58 -->
# Đọc thiết kế vào

Học xong bài này, bạn biết công cụ layout bắt đầu từ cái gì, và đọc được những quy tắc quyết định cell và dây được phép nằm ở đâu.

Bước tổng hợp cho ta một danh sách các cell và dây nối giữa chúng. Place and route quyết định mỗi cell nằm ở đâu trên con chip và vẽ kim loại cho từng sợi dây. Các bài tiếp theo dựng layout từng bước một trong Innovus:

![Sáu bước của place and route](../../03_place_and_route/images/steps.svg)

*Hình 1. Layout sau mỗi bước: (a) đọc vào, khi các cell chưa có chỗ, (b) floorplan với RAM, (c) lưới nguồn, (d) các cell đã được đặt, (e) cây clock, (f) toàn bộ dây.*

1. đọc thiết kế vào (bài này)
2. [floorplan](02_floorplan.md): kích thước con chip và chỗ của RAM
3. [nguồn](03_power.md): kim loại đưa nguồn đến mọi cell
4. [đặt cell](04_placement.md): mỗi cell một vị trí
5. [cây clock](05_clock_tree.md): cùng một clock cho mọi flip-flop
6. [đi dây](06_routing.md): các dây tín hiệu
7. [kiểm tra](07_check.md): xem kết quả có đúng không
8. [thí nghiệm](08_experiments.md): chuyện gì xảy ra khi quyết định khác đi

Có một script làm hết những việc này trong ba phút. Bạn sẽ dùng nó ở cuối chương. Còn từ giờ đến đó, hãy tự gõ các lệnh trong một phiên làm việc dài. Nếu bạn chưa chạy script tổng hợp thì chạy nó trước:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
[ -f work/syn/out/uart_sram.v ] || scripts/genus/run.sh
mkdir -p work/pnr_manual/db work/pnr_manual/rpt && cd work/pnr_manual
innovus
```

Innovus mở một cửa sổ. Hãy gõ các lệnh vào dấu nhắc trong terminal.

## Các file đầu vào

| File | Chứa gì |
|---|---|
| netlist (`.v`) | các cell và cách chúng nối với nhau |
| LEF công nghệ | các lớp kim loại và quy tắc của chúng |
| LEF của cell | đường viền của mỗi cell và vị trí các chân |
| `.lib` | timing của các cell |
| `.sdc` | các constraint |

Bản vẽ đầy đủ của một cell, với từng transistor, nằm trong file GDS. Innovus không cần đến nó. Nó làm việc với bản LEF, chỉ là một cái hộp có chân, và cuối cùng mới đưa bản vẽ đầy đủ vào.

```tcl
set SC $env(SC); set RAM $env(RAM_NAME); set CELL sky130_fd_sc_hd__
set init_verilog $env(TUT_ROOT)/work/syn/out/uart_sram.v
set init_top_cell uart_sram
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$RAM.lef]
set init_mmmc_file $env(TUT_ROOT)/scripts/innovus/view.tcl
set init_pwr_net VPWR
set init_gnd_net VGND
init_design
setDesignMode -process 130 -bottomRoutingLayer met1 -topRoutingLayer met5
setMultiCpuUsage -localCpu 4
```

Hãy tìm những dòng bắt đầu bằng `**ERROR`. Không được có dòng nào. Các cảnh báo về điện trở via và về thiếu cap table là bình thường. Chúng ta không có file trích xuất của Cadence cho SKY130, nên dữ liệu về dây lấy từ file LEF.

## Hai corner

Mở `scripts/innovus/view.tcl`. Nó định nghĩa hai tình huống, mà Innovus gọi là analysis view:

| View | Cell | Dùng cho |
|---|---|---|
| `setup_slow` | chậm, 100 °C, 1.60 V | setup, khi tín hiệu có thể đến quá muộn |
| `hold_fast` | nhanh, -40 °C, 1.95 V | hold, khi tín hiệu có thể đến quá sớm |

Con chip phải chạy được ở cả hai.

## Các lớp kim loại

Hãy xem LEF công nghệ:

```bash
less $SC/techlef/sky130_fd_sc_hd__nom.tlef
```

| Lớp | Hướng | Pitch (um) | Độ rộng nhỏ nhất (um) | Điện trở (ohm mỗi ô vuông) | Dùng cho |
|---|---|---|---|---|---|
| li1 | dọc | 0.46 | 0.17 | 12.8 | bên trong các cell |
| met1 | ngang | 0.34 | 0.14 | 0.125 | dây ngắn, nguồn cho cell |
| met2 | dọc | 0.46 | 0.14 | 0.125 | dây ngắn |
| met3 | ngang | 0.68 | 0.30 | 0.047 | dây dài hơn |
| met4 | dọc | 0.92 | 0.30 | 0.047 | dây dài hơn, nguồn |
| met5 | ngang | 3.40 | 1.60 | 0.0285 | nguồn |

Các hướng xen kẽ nhau. Dây muốn rẽ thì đi qua một via để chuyển sang lớp kế tiếp, nên các dây trên cùng một lớp hiếm khi cản đường nhau.

![Các lớp kim loại nhìn từ bên cạnh và từ trên xuống](../../03_place_and_route/images/metal_stack.svg)

*Hình 2. (a) Mặt cắt của phần dây, không theo tỉ lệ. (b) Hướng ưu tiên: `met1`, `met3` và `met5` chạy ngang, `met2` và `met4` chạy dọc.*

Pitch là khoảng cách giữa hai dây cạnh nhau. Các lớp dưới mảnh và chứa được nhiều dây. Các lớp trên dày và rộng, nên điện trở thấp và hợp để dẫn nguồn.

## Hàng và site

Cell không được đứng ở đâu tùy thích. Phần lõi được lấp đầy bằng các hàng cao 2.72 um, và mỗi hàng được chia thành các site rộng 0.46 um. Cell chuẩn nào cũng cao đúng một hàng và rộng một số nguyên lần site. Nhờ vậy mà rail nguồn của các cell cạnh nhau nối liền với nhau.

![Ba hàng với các cell có độ rộng khác nhau](../../03_place_and_route/images/rows_sites.svg)

*Hình 3. Một phần của lõi. Cell nào cũng cao một hàng và rộng một số nguyên lần site. Cứ hai hàng thì một hàng lộn ngược, nên hai hàng dùng chung một rail nguồn.*

Hãy kiểm tra với cổng NOR ở chương tổng hợp:

```tcl
dbGet [dbGet head.libCells.name sky130_fd_sc_hd__nor2_1 -p].size
```

Nó rộng 1.38 um và cao 2.72 um, tức là chiếm 3 site. Diện tích là 1.38 x 2.72 = 3.75 micron vuông, đúng bằng con số trong file `.lib`.

## Bài tập

1. Flip-flop `dfrtp_1` rộng bao nhiêu site, và chỗ đó chứa được bao nhiêu cổng NOR?
2. Một dây trên met2 dài 100 um và rộng 0.14 um. Điện trở của nó là bao nhiêu? Nếu nằm trên met4 với độ rộng 0.30 um thì sao?
3. Vì sao clock được kiểm tra ở hai corner, trong khi RAM chỉ có một file `.lib`? Điều này có nghĩa gì với những đường đi qua RAM?

<details>
<summary>Lời giải</summary>

1. Hỏi bằng cùng lệnh `dbGet` rồi chia chiều rộng cho 0.46. Nó rộng 9.2 um, tức 20 site, hay 6 cổng NOR.
2. Điện trở bằng chiều dài chia cho độ rộng, nhân với điện trở mỗi ô vuông. Trên met2: 100 / 0.14 x 0.125 = 89 ohm. Trên met4: 100 / 0.30 x 0.047 = 16 ohm.
3. Các cell khác nhau giữa hai corner, và clock phải chạy được với cả hai. RAM dùng độ trễ điển hình của nó trong cả hai view, nên với những đường đi qua RAM, giới hạn thật tệ hơn báo cáo một chút.

</details>

Tiếp theo: [floorplan](02_floorplan.md)
