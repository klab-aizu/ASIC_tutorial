<!-- en: 6813ce7 -->
# Kiểm tra kết quả

Trong bài này, bạn kiểm tra layout, rồi làm hỏng nó hai lần để xem mỗi phép kiểm tra tìm ra gì.

## Bốn phép kiểm tra

```tcl
verify_drc -limit 1000 -report rpt/drc.rpt
verifyProcessAntenna -report rpt/antenna.rpt
timeDesign -postRoute -outDir rpt -prefix final_setup
timeDesign -postRoute -hold -outDir rpt -prefix final_hold
verifyConnectivity -type all -error 100000 -report rpt/connectivity.rpt
```

Hai phép đầu không được tìm thấy lỗi nào. Timing phải gần với các giá trị sau:

| Bước | Slack setup (ns) | Slack hold (ns) |
|---|---|---|
| tổng hợp | 7.856 | |
| đặt cell | 7.801 | |
| cây clock | 7.814 | 0.169 |
| đi dây | 7.800 | 0.158 |

Hãy giữ một bảng như vậy cho các thiết kế của bạn. Nếu một bước đột nhiên mất nhiều slack, bạn biết phải xem ở đâu.

## Báo cáo kết nối

Báo cáo này kết thúc với hơn 7000 thông báo. Hãy xem chúng nói về những net nào:

```bash
grep "^Net" rpt/connectivity.rpt | cut -d: -f1 | sort | uniq -c
```

Chỉ có `VGND` và `VPWR`. Không có net tín hiệu nào bị hở.

Các thông báo về `VGND` đến từ `VNB`, chân đế của mỗi cell. Trên con chip, tất cả các chân này được nối với nhau qua silicon. Innovus chỉ lần theo kim loại nên thấy chúng là những mảnh rời. Các thông báo `dangling Wire` là những stripe kết thúc ngay sau chỗ nối cuối cùng của chúng.

Giữa ngần ấy thông báo, một chỗ đứt thật trong lưới nguồn sẽ rất khó thấy. Sau này [LVS](../04_verification/05_lvs.md) sẽ cho một câu trả lời rõ ràng.

## Làm hỏng: một dây bị đứt

Xóa một đoạn của sợi dây ở bài trước:

```tcl
editDelete -net {ram_dout[6]} -layer met2
verifyConnectivity -net {ram_dout[6]} -report rpt/open.rpt
verify_drc -report rpt/open_drc.rpt
```

Giờ `rpt/open.rpt` nói rằng net này `has an unconnected terminal` và `has regular routing with opens`, kèm tọa độ. DRC không phàn nàn gì. Nó chỉ kiểm tra các hình, mà thiếu một sợi dây thì không vi phạm quy tắc nào về hình.

## Làm hỏng: một chỗ chập

Vẽ một mảnh kim loại thuộc về `ram_dout[5]` đè lên dây của `ram_dout[6]`:

```tcl
set w [lindex [dbGet [dbGet top.nets.name {ram_dout[6]} -p].wires] 0]
lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
add_shape -net {ram_dout[5]} -layer [dbGet $w.layer.name] -rect [list $x1 $y1 [expr {$x2+0.3}] [expr {$y2+0.3}]]
verify_drc -report rpt/short.rpt
zoomBox [expr {$x1-3}] [expr {$y1-3}] [expr {$x2+3}] [expr {$y2+3}]
```

![Dấu của chỗ chập mạch](../../03_place_and_route/images/short.png)

`rpt/short.rpt` nêu một lỗi `Metal Short` giữa hai net. Dấu trắng chỉ ra chỗ đó. Mở Verify > Violation Browser trong menu, bấm vào một mục, và cửa sổ nhảy đến đó. Có một danh sách dài thì bạn cũng xử lý theo cách này.

Vậy lúc nào bạn cũng cần cả hai: DRC tìm ra những thứ chạm nhau mà không được phép, còn kiểm tra kết nối tìm ra những thứ phải chạm nhau mà lại không chạm.

![Hở mạch và chập mạch, và phép kiểm tra nào tìm ra chúng](../../03_place_and_route/images/open_short.svg)

*Hình 1. (a) Hở mạch: thiếu một đoạn dây. Không quy tắc khoảng cách nào bị vi phạm, nên DRC không thấy gì, còn kiểm tra kết nối thì thấy. (b) Chập mạch: một hình thừa nối hai net với nhau. DRC tìm ra.*

Thoát Innovus mà không lưu:

```tcl
exit
```

## Những gì các phép kiểm tra này không thấy

Innovus chỉ biết cái hộp và các chân của mỗi cell. Lỗi giữa một sợi dây và một thứ gì đó bên trong cell thì nó không thấy, và mọi thứ bên trong RAM cũng vậy. [Chương kiểm chứng](../04_verification/03_drc.md) sẽ kiểm tra bản vẽ đầy đủ.

Timing cũng chưa phải là cuối cùng. Dữ liệu về dây của ta khá sơ sài, và RAM ở corner nào cũng là điển hình.

## Giờ hãy chạy script

`scripts/innovus/pnr.tcl` chứa mọi thứ bạn đã gõ, và ghi ra các file cho những chương sau:

```bash
cd $TUT_ROOT
scripts/innovus/run.sh
```

```
setup slack (ns): 7.800
hold slack (ns): 0.158
No DRC violations were found
No Violations Found
Layout: work/pnr/out/uart_sram.gds
```

| File trong `work/pnr/out` | Dùng cho |
|---|---|
| `uart_sram.gds` | layout, để làm DRC và LVS |
| `uart_sram.v` | mô phỏng ở mức cổng |
| `uart_sram.sdf` | các độ trễ cho mô phỏng đó |
| `uart_sram_pg.v` | netlist có chân nguồn, cho LVS |
| `uart_sram.spef` | dữ liệu về dây cho PrimeTime |
| `uart_sram.def` | layout cho những công cụ place and route khác |

`scripts/innovus/open.sh 3_cts` mở một bước đã lưu của lần chạy này. Các bước là `1_power`, `2_place`, `3_cts` và `4_route`.

## Bài tập

1. Phép kiểm tra nào tìm ra từng lỗi sau: một dây quá hẹp, một flip-flop không có dây clock, hai dây quá gần nhau, một RAM không có nguồn?
2. Một đồng nghiệp nói "DRC sạch rồi, vậy layout đúng." Bạn trả lời thế nào?

<details>
<summary>Lời giải</summary>

1. DRC, kiểm tra kết nối, DRC. Còn RAM không có nguồn thì không phép nào tìm ra. Bạn phải tự hỏi xem RAM nối với net nguồn nào như ở [bài 3](03_power.md), hoặc chờ đến LVS.
2. Một con chip trống không cũng có DRC sạch. DRC nói rằng các hình vẽ sản xuất được. Kiểm tra kết nối và LVS nói nó có đúng là mạch cần làm không, còn timing nói nó có đủ nhanh không.

</details>

Tiếp theo: [các thí nghiệm](08_experiments.md)
