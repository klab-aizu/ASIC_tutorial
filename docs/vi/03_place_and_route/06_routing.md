<!-- en: 6813ce7 -->
# Đi dây

Trong bài này, dây được vẽ ra. Bạn lần theo một sợi dây qua các lớp và tính xem nó ảnh hưởng thế nào đến timing.

```tcl
setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true
setNanoRouteMode -routeAntennaCellName ${CELL}diode_2 -routeInsertAntennaDiode true
routeDesign
```

Bộ đi dây làm việc theo hai lượt. Đi dây tổng thể quyết định mỗi dây đi đại khái theo lối nào, từng ô một. Sau đó đi dây chi tiết vẽ các hình chính xác lên các track và sửa lỗi cho đến khi không còn lỗi nào. Trong terminal, bạn thấy số lỗi sau mỗi lượt giảm dần về 0.

![Đi dây tổng thể và đi dây chi tiết](../../03_place_and_route/images/routing_steps.svg)

*Hình 1. (a) Đi dây tổng thể chọn các ô cho một net. (b) Đi dây chi tiết vẽ các dây lên track: ngang trên `met1`, dọc trên `met2`, ô vuông đen là via.*

![Layout đã hoàn chỉnh](../../03_place_and_route/images/routed.png)

![Các cell đã được đi dây bên dưới RAM](../../03_place_and_route/images/routed_zoom.png)

## Lần theo một sợi dây

Đường chậm nhất bắt đầu ở đầu ra `dout0[6]` của RAM. Hãy nhìn sợi dây đi ra từ đó:

```tcl
deselectAll
selectNet {ram_dout[6]}
zoomSelected
```

![Một net từ RAM đến cổng đầu tiên](../../03_place_and_route/images/one_net.png)

Trên mỗi lớp nó dài bao nhiêu?

```tcl
set n [dbGet top.nets.name {ram_dout[6]} -p]
foreach l {met1 met2 met3 met4 met5} {
  set s 0
  foreach w [dbGet [dbGet $n.wires.layer.name $l -p2] -e] { set s [expr {$s + [dbGet $w.length]}] }
  puts "$l $s um"
}
```

Ta được 20.46 um trên met4, 1.61 um trên met3 và 13.71 um trên met2, tổng cộng khoảng 36 um. Dây rời RAM trên met4, đi xuống, dịch ngang một chút trên met3, rồi tiếp tục đi xuống trên met2 đến cổng.

## Dây ảnh hưởng thế nào đến timing

Một sợi dây có điện trở và điện dung. Hãy tính cả hai cho sợi dây này:

| Lớp | Chiều dài / độ rộng | Điện trở |
|---|---|---|
| met4 | 20.46 / 0.30 = 68 ô vuông | x 0.047 = 3.2 ohm |
| met3 | 1.61 / 0.30 = 5 ô vuông | x 0.047 = 0.3 ohm |
| met2 | 13.71 / 0.14 = 98 ô vuông | x 0.125 = 12.2 ohm |

Tính cả các via thì khoảng 30 ohm. Innovus trích xuất được điện dung 5.7 fF cho net này. Điện trở nhân điện dung là 30 ohm x 5.7 fF = 0.17 ps, tức 0.00017 ns. Nhỏ hơn rất nhiều so với độ trễ của chỉ một cổng.

![Dây của ram_dout[6], cùng điện trở và tụ điện thay cho nó](../../03_place_and_route/images/wire_rc.svg)

*Hình 2. Dây của `ram_dout[6]`: (a) các đoạn của nó, (b) mô hình dùng để phân tích timing.*

Vậy dây có quan trọng không? Có, qua điện dung của nó. Cell kéo dây phải nạp cho điện dung này, và từ [bảng độ trễ](../02_synthesis/04_read_timing.md) bạn biết tải lớn hơn thì trễ nhiều hơn. Trong một khối nhỏ, dây làm chậm những cell kéo nó. Chỉ ở những dây dài cỡ một milimet trở lên, điện trở mới trở nên quan trọng, và khi đó bạn thêm buffer dọc đường.

## Antenna

Trong lúc sản xuất, một sợi dây được khắc khi các lớp phía trên nó chưa tồn tại. Nó có thể thu điện tích như một cái ăng ten. Nếu nó chỉ nối với gate của một transistor mà không nối với gì khác, điện tích có thể đánh thủng lớp oxide mỏng của gate.

Bộ đi dây tránh chuyện này bằng cách chuyển lên một lớp cao hơn ở gần gate, hoặc thêm một diode để điện tích thoát đi. Ta đã cho phép nó thêm diode. Thiết kế này không cần cái nào.

![Điện tích đến gate thế nào, và hai cách ngăn lại](../../03_place_and_route/images/antenna.svg)

*Hình 3. (a) Trong lúc khắc `met2`, điện tích từ sợi dây dài chảy qua lớp oxide mỏng của gate. (b) Nhờ một cây cầu trên `met3`, lớp được làm sau, đoạn dài chưa nối với gate. (c) Một diode dẫn điện tích xuống silicon.*

## Hoàn tất

```tcl
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -setup -hold
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
saveDesign db/5_route.enc
```

Với dây thật, timing thay đổi một chút, nên `optDesign` chạy thêm một lần. `addFiller` lấp các khe giữa các cell, để well và rail nguồn chạy liền suốt mỗi hàng. `ecoRoute` sửa những gì mà các thay đổi cuối có thể đã làm hỏng.

## Bài tập

1. So dây của `ram_dout[6]` với `rst_n`. Dây dài dùng những lớp nào, và vì sao?
2. Tính điện dung của 20.46 um trên met4. LEF công nghệ cho 8.4e-6 pF mỗi micron vuông diện tích và 36.7e-6 pF mỗi micron của từng cạnh.
3. Không dây tín hiệu nào dùng met5, dù ta đã cho phép. Vì sao?

<details>
<summary>Lời giải</summary>

1. Trong layout hoàn chỉnh của chúng tôi, `rst_n` có 96 um trên met1, 223 um trên met2 và 59 um trên met3. Nó chạy từ chân ở mép trái xuống chỗ các cell, mà met2 là lớp dọc. Dây từ RAM bắt đầu trên met4 vì chân của RAM nằm ở đó.
2. Diện tích: 20.46 x 0.30 x 8.4e-6 = 0.00005 pF. Các cạnh: 2 x (20.46 + 0.30) x 36.7e-6 = 0.0015 pF. Cộng lại khoảng 1.6 fF. Phần còn lại của 5.7 fF đến từ các lớp khác và từ những dây bên cạnh. Các cạnh quan trọng hơn diện tích rất nhiều, vì sợi dây rất hẹp.
3. Dây trên lớp này rộng 1.6 um với pitch 3.4 um, nên chỉ đủ chỗ cho rất ít dây, mà dây của ta thì quá ngắn để được lợi gì từ nó. Ta dùng lớp này cho nguồn.

</details>

Tiếp theo: [kiểm tra kết quả](07_check.md)
