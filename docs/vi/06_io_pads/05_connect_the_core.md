<!-- en: 6813ce7 -->
# Nối với lõi

Học xong bài này, bạn lần theo được một đường nguồn từ bond pad đến một cell trong lõi, và biết những dây nào trong vòng pad mà bộ đi dây không được động đến.

Vòng pad đã đứng quanh lõi, nhưng chưa có gì nối hai bên. Hãy mở con chip ở thời điểm vừa xong bước nguồn:

```bash
scripts/chip/open.sh 1_power
```

## Đường đi của 1.8 V

Hãy lần theo một đường nguồn từ ngoài vào trong:

1. Bond pad của `p_vccd1` là một chân của chip, có tên riêng là `pad_vccd1`.
2. Bên trong pad cell, kim loại và phần bảo vệ nối nó với rail `VCCD`.
3. Hai hình màu vàng ở mép trong của pad, trên met3, đưa `VCCD` ra phía lõi.
4. Từ đó, hai dải kim loại rộng (strap) trên met3 dẫn đến ring quanh lõi.
5. Từ ring, các stripe và rail dẫn đến các cell, như ở [bài về nguồn](../03_place_and_route/03_power.md).

![Năm bước từ bond pad đến một cell](../../06_io_pads/images/supply_way.svg)

*Hình 1. Đường đi của 1.8 V: (1) bond pad, (2) rail trong pad cell, (3) chân ở mép trong, (4) strap trên `met3`, (5) ring của lõi, stripe và rail.*

Bước do chính ta làm ở đây là bước 4. Lúc đầu chúng tôi thử `sroute`, lệnh đã nối RAM, và nó để hở phần lớn các pad. Vì vậy `floorplan.tcl` tự vẽ các strap:

```tcl
add_shape -net $net -layer met3 -rect $r -shape STRIPE -status ROUTED
```

còn `editPowerVia` đặt các via ở chỗ một strap cắt ring của lõi. Hãy phóng to một trong số đó:

```tcl
zoomBox 270 180 370 265
```

![Hai strap từ pad ở dưới lên ring của lõi](../../06_io_pads/images/straps.png)

Ở đây met1, met2 và met5 đã được ẩn. Ở dưới cùng là hai chân màu vàng của pad. Các strap đi lên từ đó, và những ô vuông màu cam là các via nối với ring. Bản thân ring nằm trên met5. Mỗi strap rộng 24 µm. Toàn bộ dòng điện của lõi đi qua chúng, nên một sợi dây bình thường sẽ quá mảnh.

## Chân trên các bond pad

Con chip cần có chân, cũng như lõi trước đây. Chúng nằm trên các bond pad, ở met5. `pad_nets.tcl` tính vị trí của chúng bằng một thủ tục nhỏ, `chipRect`. Nó nhận một hình chữ nhật theo tọa độ của pad chưa xoay, rồi xoay hình đó y như chính cái pad.

Mỗi pad nguồn có một net riêng, ví dụ `pad_vccd1`, và chỉ có pad cell nối nó với `VCCD`. Nhờ vậy netlist phản ánh đúng sự thật: LVS kiểm tra được chân có nằm trên đúng pad không.

## Các tín hiệu

Bộ đi dây nối các tín hiệu như mọi dây khác. Đóng cửa sổ rồi mở con chip đã hoàn chỉnh:

```bash
scripts/chip/open.sh 4_route
```

![Các dây ở pad clock](../../06_io_pads/images/clk_pad.png)

Đây là pad clock, với các dây của nó ở phía lõi. Phần lớn là các chân điều khiển, được nối với 0 hoặc 1.

Một số trong đó là các vòng từ `TIE_HI_ESD` và `TIE_LO_ESD` đến các chân `_H`, và chúng mang 3.3 V. Innovus không biết gì về điện áp. Nếu một trong những dây này có cạnh chậm, nó sẽ thêm một buffer, mà một buffer 1.8 V nằm trong net 3.3 V sẽ bị phá hỏng. Vì vậy `pnr.tcl` khóa chúng lại trước khi làm bất cứ việc gì khác:

```tcl
set hv [concat [dbGet top.nets.name p_*_hi -p] [dbGet top.nets.name p_*_lo -p]]
foreach n $hv { dbSet $n.dontTouch true }
```

Hãy kiểm tra xem có tác dụng không. Lệnh này liệt kê cell của từng chân trên một net như vậy. Nó phải in ra cùng một pad bốn lần, và không có gì khác:

```tcl
dbGet [dbGet top.nets.name p_clk_hi -p].instTerms.inst.name
```

## Một thông báo về clock

Trong log có `ccopt_pro failed`, với lý do `6 routed out of 7 total`. Net clock thứ bảy là `clk`, nằm giữa chân chip và pad của nó. Chân nằm ngay trên pad, nên không có dây nào để đi. Vì vậy Innovus bỏ qua một bước tinh chỉnh không bắt buộc.

## Bài tập

1. Trong năm bước trên đường đi của 1.8 V, LVS kiểm tra những bước nào?
2. Strap rộng 24 µm và dài khoảng 50 µm. Met3 có điện trở khoảng 0.047 Ω mỗi ô vuông. Một strap có điện trở bao nhiêu, và ở 10 mA nó làm mất bao nhiêu điện áp?
3. Vì sao các pad `VDDIO` không có strap nào vào lõi?

<details>
<summary>Lời giải</summary>

1. Tất cả, về mặt kết nối. LVS không kiểm tra xem chúng có đủ rộng không. Muốn biết phải phân tích IR drop, điều mà ta không làm.
2. 50 / 24 là khoảng 2 ô vuông, vậy khoảng 0.1 Ω. Ở 10 mA, đó là 1 mV. Lõi của ta cần chưa đến 1 mA.
3. Trong lõi không có gì dùng 3.3 V. `VDDIO` chỉ chạy quanh trong vòng pad.

</details>

Tiếp theo: [kiểm tra con chip](06_check_the_chip.md)
