<!-- en: 6813ce7 -->
# Nguồn

Trong bài này, bạn dựng phần kim loại đưa 1.8 V đến mọi cell, và tính xem dọc đường mất bao nhiêu điện áp.

## Nói cái gì thuộc về cái gì

Netlist từ bước tổng hợp không có chân nguồn. Innovus phải biết chân nào thuộc về net nguồn nào:

```tcl
foreach p {VPWR VPB vccd1} { globalNetConnect VPWR -type pgpin -pin $p -inst * }
foreach p {VGND VNB vssd1} { globalNetConnect VGND -type pgpin -pin $p -inst * }
globalNetConnect VPWR -type tiehi
globalNetConnect VGND -type tielo
```

Các cell chuẩn gọi chân nguồn của chúng là `VPWR` và `VGND`. `VPB` và `VNB` là các well. RAM do một nhóm khác làm và gọi chân của nó là `vccd1` và `vssd1`. Hãy kiểm tra xem nó đã có nguồn chưa:

```tcl
dbGet [dbGet top.insts.name u_ram -p].pgInstTerms.net.name
```

Lệnh này phải in ra `VGND VPWR`. Có lần chúng tôi bỏ `vccd1` và `vssd1` đi để xem chuyện gì xảy ra. Lệnh in ra hai cái tên trống, tức là RAM không có nguồn. DRC không báo lỗi nào, và báo cáo kết nối chẳng hề nhắc đến RAM. Hãy tự hỏi câu này cho mọi macro trong thiết kế của bạn.

## Ring, stripe và rail

```tcl
addRing -nets {VPWR VGND} -type core_rings -follow core -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef -allowJogging 1 -allowLayerChange 1 -layerChangeRange {met1 met5}
```

Hãy nhìn cửa sổ sau mỗi lệnh.

| Lệnh | Vẽ gì |
|---|---|
| `addRing` | một vòng quanh lõi cho mỗi net nguồn |
| `addStripe` (met4) | các stripe dọc. Bên trong RAM dùng met4, nên chúng dừng ở mép RAM |
| `addStripe` (met5) | các stripe ngang chạy khắp chip, băng qua cả RAM |
| `sroute` | các rail met1 mảnh dọc theo mỗi hàng, và phần nối với RAM |

![Ring nguồn, các stripe và rail của cell](../../03_place_and_route/images/power.png)

Dòng điện vào ở ring, tỏa ra các stripe, đi xuống qua các via đến rail met1, rồi đến các cell. Hãy phóng to chỗ một stripe cắt một rail và nhìn chồng via ở đó.

Những dấu chéo trắng ở hai bên RAM đánh dấu đầu mút của các rail met1, chúng dừng ở halo. Chúng vô hại.

## Tính sụt áp

Kim loại có điện trở, nên điện áp ở một cell thấp hơn ở mép chip. Điện áp thấp hơn thì cell chậm hơn. Lưới nguồn của ta đã đủ tốt chưa?

![Đường đi của dòng điện, và điện áp dọc đường](../../03_place_and_route/images/power_path.svg)

*Hình 1. (a) Đường đi của dòng điện nguồn từ ring đến một cell. (b) Điện áp nguồn giảm dần dọc theo đường này.*

Hãy bắt đầu với một trường hợp tệ hơn thực tế: toàn bộ dòng điện đi qua một stripe met5 duy nhất, từ đầu này đến đầu kia.

1. Dòng điện bằng công suất chia cho điện áp. Sau này PrimeTime sẽ cho 1.38 mW, vậy 1.38 mW / 1.8 V = 0.77 mA.
2. Stripe dài 560 um và rộng 1.6 um, nên có 560 / 1.6 = 350 ô vuông. Mỗi ô 0.0285 ohm, vậy điện trở là 10 ohm.
3. Sụt áp là 0.77 mA x 10 ohm = 7.7 mV.

Đó là 0.4% của 1.8 V. Giới hạn thường dùng là 5%, mà thực tế còn có nhiều stripe chia nhau dòng điện. Lưới nguồn của ta khỏe hơn mức cần thiết rất nhiều, và ở đây điều đó không tốn gì vì các lớp trên đằng nào cũng trống.

Đây chỉ là giá trị trung bình. Khi nhiều flip-flop chuyển mạch cùng một lúc, dòng điện cao hơn nhiều trong một thoáng. Chip lớn cần một công cụ riêng để phân tích chuyện này.

## Chân cho nguồn

Con chip cần một chân cho mỗi net nguồn, nếu không các phép kiểm tra cuối cùng không biết nguồn vào từ đâu. Đoạn sau đặt một chân lên dây met5 dài nhất của mỗi net:

```tcl
foreach net {VPWR VGND} {
  set best 0
  foreach w [dbGet [dbGet top.nets.name $net -p].sWires] {
    if {[dbGet $w.layer.name] ne "met5"} continue
    lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
    if {$x2 - $x1 > $best} { set best [expr {$x2 - $x1}]; set box [list $x1 $y1 $x2 $y2] }
  }
  createPGPin $net -net $net -geom met5 {*}$box
}
saveDesign db/2_power.enc
```

## Bài tập

1. Tính lại cho một con chip dùng 500 mW, vẫn với một stripe duy nhất đó. Bạn sẽ thay đổi gì?
2. Vì sao các stripe không nằm trên met1 và met2?
3. Các rail met1 rất mảnh, và trong thiết kế của ta chúng không băng qua RAM. Cái gì giới hạn sụt áp dọc theo một rail?

<details>
<summary>Lời giải</summary>

1. 500 mW / 1.8 V = 278 mA, và 278 mA x 10 ohm = 2.8 V. Con số này còn lớn hơn cả điện áp nguồn, nên không thể chạy được. Bạn cần nhiều stripe rộng mắc song song. 60 cặp, mỗi stripe rộng 3 um, sẽ đưa nó về mức hợp lý.
2. Met1 và met2 có điện trở cao hơn met5 hơn bốn lần, mà các dây tín hiệu lại cần chúng.
3. Khoảng cách đến stripe met4 gần nhất. Chúng cách nhau 40 um, nên trong vùng logic, không cell nào cách một stripe quá khoảng 20 um.

</details>

Tiếp theo: [đặt cell](04_placement.md)
