<!-- en: 8cae7b1 -->
# Bài 18: Sửa nhỏ vào phút cuối

Học xong bài này, bạn sửa được một layout đã hoàn chỉnh mà không phải làm lại từ đầu.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Tuần cuối của một dự án. Layout đã xong và mọi phép kiểm tra đều sạch. Rồi có người phát hiện một đường chậm quá 30 ps, hoặc một lỗi trong phần logic. Nếu chạy lại cả quy trình, mọi thứ sẽ dời chỗ, và phải kiểm tra lại từ đầu. Vì vậy bạn chỉ sửa vài cell. Việc này gọi là *ECO* (engineering change order).

![Các bước của một ECO](../../04_routing/images/eco.svg)

*Hình 1. Chỉ những cell bị thay đổi mới nhận chỗ mới, và chỉ những dây bị hở mới được đi lại.*

## 1. Cách sửa hiển nhiên

Ở bài 11, ta đã tìm thấy một cổng chậm trên đường chậm nhất, cổng OR `g4798`. Sau khi đi dây, nó cần 1.43 ns. Hãy thay nó bằng một cổng khỏe hơn. Xem lại đường đó một lần nữa, và ghi lại slack cùng độ trễ của cổng này:

```bash
pnr.sh path first
```

Mở layout ở thời điểm vừa đi dây xong:

```bash
pnr.sh open first 6
```

Chọn cổng đó, nhìn xung quanh nó, và xem nó là loại gì:

```tcl
deselectAll
selectInst g4798
zoomSelected
zoomOut
dbGet [dbGet top.insts.name g4798 -p].cell.name
```

> **Đoán trước:** slack sẽ tốt lên bao nhiêu nếu bạn dùng `or4_2`, khỏe gấp đôi?

Bây giờ thay nó. Gõ lần lượt từng lệnh và đọc những gì mỗi lệnh in ra:

```tcl
setEcoMode -batchMode false -updateTiming false -refinePlace false
ecoChangeCell -inst g4798 -cell sky130_fd_sc_hd__or4_2
refinePlace -eco true
ecoRoute
```

`ecoChangeCell` thay cell và nối cell mới y như cũ. `refinePlace -eco true` dời những cell giờ bị chồng lên nhau, càng ít càng tốt. `ecoRoute` đi dây cho những net đang hở.

ECO thì nhỏ, nhưng bạn vẫn phải kiểm tra đủ những thứ như mọi khi:

```tcl
verify_drc
verifyConnectivity -type regular
timeDesign -postRoute -outDir eco -prefix eco
report_timing -through [get_pins g4798/X]
```

Slack nằm ở dòng `WNS`, cột `all`. (Ở đây ta chỉ kiểm tra các net thường, vì filler chưa có và phần nguồn đến bước 7 mới hoàn chỉnh.)

## 2. Chuyện gì đã xảy ra?

Slack setup lúc trước là 0.070 ns. Giờ nó là **-0.377 ns**. Cổng khỏe hơn làm đường này chậm đi 0.45 ns: ở đây `or4_1` cần 1.43 ns, còn `or4_2` cần 1.87 ns.

> **Đoán trước:** làm sao một cổng khỏe hơn lại chậm hơn được? Hãy nghĩ xem bên trong một cổng OR có gì.

<details>
<summary>Trả lời</summary>

CMOS không làm trực tiếp được phép OR. `or4` là một cổng NOR bốn đầu vào, theo sau là một cổng đảo. Phần NOR có bốn PMOS mắc nối tiếp, và đó là phần chậm. `or4_2` có cổng đảo lớn hơn ở cuối, nhưng phía trước vẫn là phần NOR nhỏ như cũ. Giờ phần NOR này phải kéo một cổng đảo lớn hơn, nên còn chậm hơn nữa. Cổng đảo lớn chỉ có ích với tải lớn. Mà tải của cổng này lại nhỏ, chỉ một đầu vào.

</details>

![Bốn cách làm một đường nhanh hơn](../../03_place_and_clock/images/ways_to_fix.svg)

*Hình 2. Bốn cách sửa ở bài 11. Cách đầu không được, vậy hãy nhìn cách cuối.*

Thứ thật sự có ích là một cách khác để tính cùng một điều. OR của bốn tín hiệu là NAND của hai NOR:

    a + b + c + d = not( not(a + b) and not(c + d) )

Hai `nor2` và một `nand2` có nhiều nhất hai transistor mắc nối tiếp. Hãy bỏ thay đổi vừa rồi và dựng cách này. Script đầy đủ nằm trong `labs/18_eco/or4.tcl`, vậy hãy đọc nó trước rồi chạy trên một bản mới mở:

```bash
pnr.sh open first 6
```

```tcl
source ../../../labs/18_eco/or4.tcl
```

Đường mới đi qua cũng chỗ đó:

```
eco_nor_ab    nor2_1     0.135
eco_nand      nand2_1    0.138
```

0.27 ns thay vì 1.43 ns. Slack setup của khối tăng từ 0.070 lên 0.141 ns. Nó không tăng 1.2 ns, vì giờ một đường khác là đường chậm nhất. Slack hold vẫn là 0.118 ns, còn DRC và kiểm tra kết nối đều sạch.

| Phiên bản | Độ trễ ở chỗ này | Slack setup |
|---|---|---|
| `or4_1`, ban đầu | 1.429 ns | 0.070 ns |
| `or4_2` | 1.867 ns | -0.377 ns |
| `or4_4` | 1.457 ns | 0.049 ns |
| hai `nor2_1` và một `nand2_1` | 0.273 ns | 0.141 ns |

Hãy nhớ bài học chứ đừng nhớ các con số: đừng bao giờ cho rằng một cách sửa đã có tác dụng. Hãy đo.

## 3. Sửa phần logic

Cũng những lệnh đó dùng được khi mạch có lỗi. Đây là các lệnh cơ bản:

| Lệnh | Làm gì |
|---|---|
| `addInst -cell CELL -inst NAME` | thêm một cell |
| `detachTerm INST PIN` | tháo một chân ra |
| `attachTerm INST PIN NET` | nối một chân với một net |
| `ecoPlace` | tìm chỗ cho những cell chưa có chỗ |

Với chip thật còn một mẹo nữa. Trước khi sản xuất, người ta rải một ít cổng không dùng đến khắp khối, gọi là *spare cell*. Nếu tìm ra lỗi khi các transistor đã làm xong, bạn có thể nối các spare cell bằng dây mới. Khi đó chỉ phải làm lại các mask cho những lớp kim loại, và tiết kiệm được rất nhiều tiền.

## Bài tập: thừa một cổng đảo

**Yêu cầu.** Nhóm dùng khối của bạn muốn đầu ra `done` có giá trị ngược lại: 0 thay vì 1. Hãy sửa layout đã hoàn chỉnh.

**Quy tắc.** Bắt đầu từ bước 6 của `first`. Không sửa code Verilog của thiết kế. Cuối cùng, DRC và kiểm tra kết nối phải sạch.

**Trước khi viết:** hãy vẽ đoạn cuối của net `done`, trước và sau khi sửa. Cổng ra phải giữ nguyên tên. Vậy cổng đảo kéo net nào?

**File:** `work/eco_done.tcl`. Viết các lệnh của bạn vào đó rồi chạy trong Innovus bằng `source ../../eco_done.tcl`.

**Chạy.**

```bash
pnr.sh open first 6
```

**Hoàn thành khi** cả hai phép kiểm tra đều sạch, và netlist đã lưu có một cổng đảo trước `done`.

<details>
<summary>Gợi ý</summary>

Cổng đang kéo `done` cần một net mới. Trước hết hãy tìm nó:

```tcl
dbGet [dbGet top.nets.name done -p].instTerms.name
```

</details>

<details>
<summary>Lời giải</summary>

Đầu ra được kéo thẳng bởi flip-flop `done_reg`. Nó nhận một net mới là `done_n`, còn cổng đảo kéo net cũ `done`, net đang nối với cổng ra:

```tcl
setEcoMode -batchMode false -updateTiming false -refinePlace false
addNet done_n
detachTerm done_reg Q
attachTerm done_reg Q done_n
addInst -cell sky130_fd_sc_hd__inv_2 -inst eco_inv -loc [lindex [dbGet [dbGet top.insts.name done_reg -p].pt] 0]
attachTerm eco_inv A done_n
attachTerm eco_inv Y done
globalNetConnect VPWR -type pgpin -pin VPWR -inst *
globalNetConnect VGND -type pgpin -pin VGND -inst *
refinePlace -eco true
ecoRoute
verify_drc
verifyConnectivity -type regular
timeDesign -postRoute -outDir eco -prefix done
saveNetlist eco_done.v
```

Cả hai phép kiểm tra đều sạch, và slack setup vẫn là 0.070 ns. Trong `eco_done.v` bạn thấy

```
sky130_fd_sc_hd__inv_2 eco_inv (.A(done_n), .Y(done));
```

(kèm các chân nguồn và có xuống dòng ở giữa). Giờ hãy báo cho những người giữ code Verilog. Nếu họ không sửa y như vậy, phiên bản chip tiếp theo lại hoạt động như cũ.

</details>

## Cần nhớ

- Sửa, đặt cell, đi dây, rồi kiểm tra lại tất cả.
- `refinePlace -eco true` và `ecoRoute` động chạm ít nhất có thể.
- Spare cell giúp sửa được cả khi transistor đã làm xong.

Tiếp theo: [Bài 19, tự tay vẽ một cổng đảo](../05_drc/01_draw_a_cell.md)
