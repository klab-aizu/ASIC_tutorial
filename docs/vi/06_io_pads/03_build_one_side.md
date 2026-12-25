<!-- en: 717ed58 -->
# Thực hành: dựng một cạnh của vòng pad

Trong bài thực hành này, bạn tự tay đặt cạnh dưới của vòng pad. Làm xong, bạn hiểu vì sao từng micrometer đều đáng kể.

```bash
scripts/chip/open.sh empty
```

Innovus mở ra với netlist và một die trống 1064 x 984 µm. Bốn pad tín hiệu đang được nó đặt ở đâu đó. Terminal hiện hai lỗi `IMPLF-24` về chân `VSSIO`. Chúng đến từ PDK, bạn có thể bỏ qua (nói thêm ở [bài sau](04_close_the_ring.md)). Hãy gõ các lệnh dưới đây vào terminal nơi bạn đã mở nó.

Trước hết cho hiện các chân của cell. Nếu không, bạn chỉ thấy những cái hộp:

```tcl
setLayerPreference pinObj -isVisible 1
setLayerPreference pinText -isVisible 1
```

## Các pad tín hiệu

```tcl
placeInstance p_rst_n_u_pad 0 268 R90 -fixed
placeInstance p_clk_u_pad 0 412 R90 -fixed
placeInstance p_rxd_u_pad 0 640 R90 -fixed
placeInstance p_txd_u_pad 853.035 407 R270 -fixed
fit
```

![Die với bốn pad tín hiệu](../../06_io_pads/images/empty_die.png)

Các con số là góc dưới trái của pad, rồi đến góc xoay. Trong thư viện, pad đứng với bond pad ở phía trên. Bond pad luôn phải quay ra ngoài:

| Cạnh | Góc xoay |
|---|---|
| trên | `R0` |
| trái | `R90` |
| dưới | `R180` |
| phải | `R270` |

![Bốn góc xoay](../../06_io_pads/images/rotation.svg)

*Hình 1. Bốn góc xoay. Bond pad (tô xám) quay ra ngoài chip, các chân (màu đen) quay vào lõi.*

Lõi là hình chữ nhật lớn ở giữa.

`x` của `p_txd` không phải là số tròn, vì pad sâu 210.965 µm: 1064 - 210.965 = 853.035. Mép ngoài phải nằm đúng ở mép die.

## Các góc

```tcl
addInst -physical -cell sky130_ef_io__corner_pad -inst corner_bl
addInst -physical -cell sky130_ef_io__corner_pad -inst corner_br
placeInstance corner_bl 0 0 R180 -fixed
placeInstance corner_br 860 0 R270 -fixed
fit
```

`addInst -physical` thêm một cell không có trong netlist. Cell góc không có chức năng gì. Nó chỉ dẫn các rail nguồn đi vòng qua chỗ rẽ.

## Tính các vị trí

Giữa hai góc có chỗ từ x = 200 đến x = 860, tức là 660 µm. Chỗ này phải chứa ba pad nguồn 75 µm và một connection cell 20 µm. Còn lại bao nhiêu, và mỗi khoảng trống rộng bao nhiêu nếu cả năm khoảng bằng nhau?

![Cạnh dưới với các khoảng trống chưa biết](../../06_io_pads/images/side_math.svg)

*Hình 2. Cạnh dưới với năm khoảng trống bằng nhau, độ rộng `g` chưa biết. Mọi kích thước tính bằng micrometer.*

<details>
<summary>Trả lời</summary>

660 - 3 x 75 - 20 = 415 µm. Chia cho 5, mỗi khoảng là 83 µm. Các cell bắt đầu ở:

| Cell | Bắt đầu |
|---|---|
| `p_vccd1` | 200 + 83 = 283 |
| `conn_b` | 283 + 75 + 83 = 441 |
| `p_vssd1` | 441 + 20 + 83 = 544 |
| `p_vddio` | 544 + 75 + 83 = 702 |

Khoảng cuối kết thúc ở 702 + 75 + 83 = 860, đúng chỗ cell góc. Nếu con số cuối của bạn không khớp, hãy tìm chỗ sai ngay bây giờ.

</details>

```tcl
addInst -physical -cell sky130_ef_io__vccd_lvc_clamped_pad -inst p_vccd1
addInst -physical -cell sky130_ef_io__connect_vcchib_vccd_and_vswitch_vddio_slice_20um -inst conn_b
addInst -physical -cell sky130_ef_io__vssd_lvc_clamped_pad -inst p_vssd1
addInst -physical -cell sky130_ef_io__vddio_hvc_clamped_pad -inst p_vddio
placeInstance p_vccd1 283 0 R180 -fixed
placeInstance conn_b 441 0 R180 -fixed
placeInstance p_vssd1 544 0 R180 -fixed
placeInstance p_vddio 702 0 R180 -fixed
zoomBox 0 -20 1064 260
```

![Cạnh dưới với các khoảng trống](../../06_io_pads/images/side_pads.png)

## Lấp các khoảng trống

Các dải màu cam ở mép mỗi cell là các rail nguồn. Chúng phải chạy quanh cả con chip mà không bị đứt, và không bộ đi dây nào vẽ chúng. Các spacer cell `com_bus_slice` chứa một đoạn của từng rail. Có bốn độ rộng: 20, 10, 5 và 1 µm.

83 µm là bốn cái 20 và ba cái 1. Vòng lặp này lấp cả năm khoảng trống:

```tcl
set n 0
foreach start {200 358 461 619 777} {
  foreach {offset width} {0 20  20 20  40 20  60 20  80 1  81 1  82 1} {
    set name fill_b[incr n]
    addInst -physical -cell sky130_ef_io__com_bus_slice_${width}um -inst $name
    placeInstance $name [expr {$start + $offset}] 0 R180 -fixed
  }
}
zoomBox 0 -20 1064 260
```

![Cạnh dưới không còn khoảng trống](../../06_io_pads/images/side_full.png)

## Nhìn các rail

```tcl
zoomBox 340 0 480 215
```

![Các rail, kèm tên](../../06_io_pads/images/rails.png)

Giờ bạn đọc được các tên. `VCCHIB` và `VCCD` ở sát lõi, rồi đến `VDDIO`, `VSSIO`, `VSSD` và `VSSA`. Tiếp theo là một rail `VDDIO` rộng, và `VSSIO` nằm ở mép ngoài cùng. Trong spacer nào chúng cũng ở cùng độ cao, nên chúng nối liền với nhau.

Các pad nguồn chỉ hiện những đoạn ngắn ở mép. Bên trong, các rail vẫn chạy tiếp, chỉ là file LEF không cho thấy.

Ở mép trên của `p_vccd1` có hai hình màu vàng tên là `VCCD`. Đây là chỗ dòng điện đi vào lõi. Các bài sau sẽ nối chúng.

Cell ở giữa là `conn_b`. Nó có hai chỗ nối mà các cell khác không có: `VCCHIB` với `VCCD`, và `VSWITCH` với `VDDIO`. Không có nó, hai rail đó sẽ không có nguồn chút nào, vì chúng không có pad riêng.

## Cái bẫy 13 µm

Hãy so độ sâu của các cell:

```tcl
dbGet [dbGet head.libCells.name sky130_ef_io__gpiov2_pad_wrapped -p].size_y
dbGet [dbGet head.libCells.name sky130_ef_io__vccd_lvc_clamped_pad -p].size_y
```

Pad tín hiệu sâu 210.965 µm còn pad nguồn sâu 197.965 µm. 13 µm chênh lệch là phần dây thêm ở phía lõi. Nếu bạn căn các cell theo phía lõi, mọi rail của pad tín hiệu sẽ lệch 13 µm so với rail của cell bên cạnh, và một rail thậm chí có thể chạm vào một rail khác. Hãy căn theo mép ngoài.

![Pad tín hiệu và pad nguồn, căn theo mép ngoài và theo mép trong](../../06_io_pads/images/align.svg)

*Hình 3. Các rail của một pad tín hiệu và cell bên cạnh: (a) căn theo mép chip, các rail gặp nhau, (b) căn theo phía lõi thì không. Thứ tự các rail đã được đơn giản hóa.*

Thoát Innovus bằng `exit`. Bài sau dùng một script cho cả vòng pad.

## Bài tập

1. Tính cạnh trái. Nó đi từ y = 204 đến y = 784 và có ba pad tín hiệu (80 µm) và một connection cell (20 µm), theo thứ tự `rst_n`, `clk`, connection cell, `rxd`. So các số của bạn với những số ở đầu bài này.
2. Bạn cần những spacer nào cho một khoảng 64 µm?
3. Vì sao vòng pad có connection cell ở cả bốn cạnh, trong khi một cái là đủ để nối các rail?

<details>
<summary>Lời giải</summary>

1. 580 - 3 x 80 - 20 = 320 µm, nên mỗi khoảng trong 5 khoảng là 64 µm. Các cell bắt đầu ở 268, 412, 556 và 640.
2. Ba cái 20 và bốn cái 1.
3. Vì điện trở. Với bốn chỗ nối, dòng điện cho `VCCHIB` và `VSWITCH` từ pad nào cũng có đường ngắn.

</details>

Tiếp theo: [khép kín vòng pad](04_close_the_ring.md)
