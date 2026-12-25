<!-- en: 6813ce7 -->
# Khép kín vòng pad

Học xong bài này, bạn có một vòng pad hoàn chỉnh, và đã thấy chuyện gì xảy ra với con chip khi thiếu một mảnh của vòng.

## Cả vòng pad bằng script

`scripts/chip/padring.tcl` làm những việc bạn đã làm bằng tay, cho cả bốn cạnh. Ở đầu file có một dòng cho mỗi cạnh:

```tcl
set ringSide(bottom) [list "p_vccd1 [pwr vccd_lvc]" "conn_b $CONN" "p_vssd1 [pwr vssd_lvc]" "p_vddio [pwr vddio_hvc]"]
```

Phần còn lại là tính các khoảng trống. Nếu một cạnh không kết thúc đúng ở cell góc, script dừng lại và báo lỗi. Hãy xem kết quả:

```bash
scripts/chip/open.sh ring
```

Nó in ra `PADRING_DONE, 130 spacers`. Vòng pad có 150 cell: 12 pad, 4 góc, 4 connection cell và các spacer. Đóng Innovus rồi dựng con chip:

```bash
scripts/chip/run_pnr.sh
```

```
setup slack (ns): 3.734
hold slack (ns): 0.145
No DRC violations were found
No Violations Found
Layout: work/chip_pnr/out/uart_sram_chip.gds
```

Việc này mất hơn ba phút một chút.

![Con chip trong Innovus](../../06_io_pads/images/pad_ring.png)

`scripts/chip/open.sh 4_route` mở nó trong cửa sổ.

## Làm đứt vòng pad

Nếu thiếu một spacer thì sao? Hãy thử với layout đã hoàn chỉnh. Script của bài thực hành lấy ra đúng một cell rộng 1 µm rồi chạy LVS:

```bash
scripts/chip/ring_lab.sh one
```

```
removed sky130_ef_io__com_bus_slice_1um at (286,786.035;287,984)
Final result: Top level cell failed pin matching.
```

![Một khe 1 um cắt đứt mọi rail](../../06_io_pads/images/ring_gap.png)

Mở layout bằng `scripts/verify/view.sh work/labs/ring_one.gds` rồi đi đến 286, 880. Khe hở cắt đứt mọi rail. Giờ hãy đọc các con số tổng:

```bash
grep "Number of" work/labs/ring_one/lvs.rpt | tail -2
```

```
Number of devices: 642 **Mismatch**        |Number of devices: 643 **Mismatch**
Number of nets: 631                        |Number of nets: 631
```

Thiếu một cell, nhưng số net thì đúng. Không rail nào bị hở mạch, dù tất cả đều đã bị cắt. Trong một vòng tròn, đến điểm nào cũng có hai lối, và dòng điện đi theo lối còn lại. Vậy LVS chỉ nhận ra cell bị thiếu. Nếu trong netlist cũng quên cell đó thì LVS đã sạch, còn con chip thì có một rail với điện trở gấp đôi.

## Làm đứt hai chỗ

```bash
scripts/chip/ring_lab.sh two
grep "Number of" work/labs/ring_two/lvs.rpt | tail -2
```

```
Number of devices: 641 **Mismatch**        |Number of devices: 643 **Mismatch**
Number of nets: 641 **Mismatch**           |Number of nets: 631 **Mismatch**
```

Trước khi đọc tiếp: một khe nằm ở phía trên bên trái, khe kia ở phía dưới bên trái. Những pad nào bị cắt rời, và vì sao lại thừa đúng 10 net?

<details>
<summary>Trả lời</summary>

Đoạn nằm giữa hai khe có góc trên trái và các pad `rxd`, `clk` và `rst_n`. Trong đoạn đó không có pad nguồn, nên ba pad này không có điện, và con chip không nhận được clock.

Có 12 rail chạy quanh vòng. Các connection cell nối `VCCHIB` với `VCCD` và `VSWITCH` với `VDDIO`, nên đó là 10 net. Giờ mỗi net bị tách thành hai mảnh.

![Vòng pad với một khe và với hai khe](../../06_io_pads/images/ring_break.svg)

*Hình 1. Một rail nguồn trong vòng pad. (a) Với một khe, mọi pad vẫn được nối. (b) Với hai khe, phần có `rxd`, `clk` và `rst_n` (nét đứt) không có nguồn.*

</details>

## Những vấn đề bạn có thể gặp trong chip của mình

Tất cả đều đã được giải quyết trong script của chúng tôi.

- Innovus không chịu xoay các pad (`IMPDB-2513`). File LEF không có các dòng `SYMMETRY`. `make_pad_lef.sh` thêm chúng vào một bản sao.
- Các pad thò ra ngoài die đến 0.04 µm. Innovus làm tròn die theo lưới cell của nó. `setFPlanMode -snapDieGrid manufacturing` giữ đúng kích thước của bạn.
- `IMPLF-24` nói rằng chân `VSSIO` được định nghĩa hai lần trong hai loại pad `vssa`. File của PDK được viết như vậy. LVS sẽ so mối nối này sau.

## Bài tập

1. Thêm một pad `VDDIO` thứ hai ở cạnh trái, giữa `clk` và connection cell. Bạn phải sửa gì trong `padring.tcl`, và khoảng trống mới là bao nhiêu?
2. Vì sao chính Innovus không phàn nàn gì về một khe hở trong vòng pad?

<details>
<summary>Lời giải</summary>

1. Thêm `"p_vddio2 [pwr vddio_hvc]"` vào danh sách `ringSide(left)`. Chiều dài còn trống là 320 - 75 = 245 µm cho 6 khoảng, nên có khoảng rộng 40 và có khoảng rộng 41 µm. Script tự lo việc đó. Để có một con chip hoàn chỉnh, bạn còn cần một chân trên bond pad mới, trong `pad_nets.tcl`.
2. Các rail nằm bên trong các cell, mà Innovus chỉ thấy các chân. Nó coi như đương nhiên rằng các chân của cùng một net đã được nối ở đâu đó. `verify_drc` cũng không giúp được, vì một khe 1 µm không vi phạm quy tắc nào.

</details>

Tiếp theo: [nối với lõi](05_connect_the_core.md)
