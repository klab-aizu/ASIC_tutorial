<!-- en: 8cae7b1 -->
# Bài 12: Cây clock

Học xong bài này, bạn biết vì sao clock cần cả một cây buffer, đọc được báo cáo của nó, và đã thấy một layout không có cây.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Đến giờ, clock vẫn hoàn hảo. Cạnh của nó đến mọi flip-flop cùng một lúc. Ở bước 5, nó trở thành một tín hiệu thật với những sợi dây thật.

## 1. Vì sao phải là một cây?

Clock của ta đi đến 299 flip-flop và hai RAM, cộng lại là 301 *sink*. Mỗi cái là một tụ điện nhỏ, và mỗi um dây cũng vậy. Một cổng không kéo nổi chừng đó. Cạnh clock sẽ cần vài ns để lên, và đến đầu xa muộn hơn đầu gần rất nhiều.

Vì vậy clock đi qua nhiều tầng buffer. Mỗi buffer chỉ kéo một phần số sink.

![Một cây clock](../../03_place_and_clock/images/clock_tree.svg)

*Hình 1. Clock đi từ một buffer đến vài buffer, rồi từ đó đến các flip-flop.*

Hai con số mô tả một cây:

![Insertion delay và skew](../../03_place_and_clock/images/skew.svg)

*Hình 2. Mỗi vạch là cạnh clock tại một flip-flop.*

- *Insertion delay* là thời gian từ chân `clk` đến một flip-flop.
- *Skew* là chênh lệch giữa flip-flop đầu tiên và flip-flop cuối cùng.

Với timing, skew quan trọng nhất. Bản thân insertion delay dài thì không sao, nhưng buffer nào trên đường cũng tốn công suất, và nó chuyển mạch trong mọi chu kỳ.

> **Đoán trước:** có 301 sink, và một buffer của ta kéo được 20 đến 40 cái. Bạn nghĩ sẽ có bao nhiêu buffer? Bao nhiêu tầng?

## 2. Dựng cây

Các lệnh nằm trong `scripts/flow/5_clock.tcl`:

```tcl
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
clock_opt_design -cts
```

Hai dòng đầu cho biết được dùng những cell nào. Thư viện có những cell riêng cho clock (`clkbuf`, `clkinv`). Chúng lên và xuống nhanh như nhau, nên xung clock giữ được độ rộng. `clkbuf_16` không có trong danh sách, vì một cell khỏe như vậy cần nhiều dòng điện ở cùng một chỗ. `target_max_trans` quy định không cạnh clock nào được kéo dài quá 0.5 ns.

Hãy xem báo cáo:

```bash
grep -A12 "Clock DAG stats" work/pnr/first/rpt/clock_tree.rpt
grep -A12 "Skew Group Summary" work/pnr/first/rpt/skew.rpt
```

Có 17 buffer chiếm 209 um vuông, và 2936 um dây. Báo cáo thứ hai có một dòng cho mỗi corner:

| Corner | Sink đầu tiên | Sink cuối cùng | Skew |
|---|---|---|---|
| chậm, nóng | 0.262 ns | 0.342 ns | 0.080 ns |
| chậm, lạnh | 0.272 ns | 0.368 ns | 0.096 ns |
| nhanh | 0.110 ns | 0.151 ns | 0.041 ns |

Cây của ta chỉ có một tầng: `clk` kéo cả 17 buffer, và mỗi buffer kéo khoảng 18 sink. Làm được vậy là vì khối nhỏ. Một con chip có một triệu flip-flop thì có 10 tầng trở lên.

## 3. Xem thử

```bash
pnr.sh open first 5
```

Ẩn mọi thứ và chỉ hiện các net clock. Gõ vào terminal:

```tcl
deselectAll
foreach n [concat clk [dbGet top.nets.name CTS_*]] { selectNet $n }
```

![Cây clock trong layout](../../03_place_and_clock/images/clock.png)

*Hình 3. Các net clock của `first`. Mọi flip-flop đều nằm trong kênh, còn các RAM nhận clock ở mép của chúng.*

Bây giờ dùng công cụ mà Innovus dành riêng cho việc này:

1. Trong menu, chọn `Clock > CCOpt Clock Tree Debugger`.
2. Một cửa sổ mở ra với cái cây. Thời gian đi từ trên xuống dưới.
3. Bấm vào một trong các tam giác màu xanh lá. Buffer đó cũng sáng lên trên layout.

![Clock tree debugger](../../03_place_and_clock/images/ctd.png)

*Hình 4. Cái cây trong debugger. Mỗi vạch đỏ là một nhóm flip-flop phía sau một buffer. Chênh lệch độ cao chính là skew.*

## Bài tập 1: không có cây

**Yêu cầu.** Chạy quy trình không có buffer clock nào. Khi đó chân `clk` kéo thẳng cả 301 sink.

**Trước khi chạy, hãy đoán:** cái nào xấu đi, setup hay hold?

**Chạy.**

```bash
pnr.sh run notree from=first:4 CLOCK_TREE=no
pnr.sh table first notree
```

Bảng trông vẫn ổn. Khoan hãy tin. Mở khối ra và hỏi xem clock được tính thế nào:

```bash
pnr.sh open notree
```

```tcl
report_clock_timing -type skew
```

Mọi thời điểm đến đều bằng 0. Lệnh dựng cây cũng là lệnh bảo Innovus từ đó trở đi phải tính clock thật. Ta đã bỏ lệnh này, nên trong mọi báo cáo clock vẫn hoàn hảo. Hãy bật clock thật rồi tính lại:

```tcl
set_interactive_constraint_modes func
set_propagated_clock [all_clocks]
timeDesign -postRoute -outDir real -prefix real
timeDesign -postRoute -hold -outDir real -prefix real
report_clock_timing -type skew
exit
```

`timeDesign` in ra rất nhiều. Hãy tìm bảng có dòng `WNS`: con số ở cột `all` là slack xấu nhất. `TNS` là tổng mọi slack âm, `Violating Paths` đếm số đường bị lỗi. `reg2reg` là các đường giữa hai flip-flop, `default` là mọi đường còn lại.

**Hoàn thành khi** bạn giải thích được chỗ khác nhau cho một người chưa từng nghe nói đến cây clock.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
notree               0.070     0.143    76.997  50388.0150    1596      0
```

Với clock thật, bức tranh khác hẳn:

| | có cây | không có cây |
|---|---|---|
| skew (corner lạnh) | 0.096 ns | 0.294 ns |
| slack setup | 0.070 ns | -0.357 ns, 16 đường lỗi |
| slack hold | 0.118 ns | -0.016 ns, 1 đường lỗi |

Cả hai đều xấu đi. Các flip-flop gần chân nhận clock sau 6 ps, những cái ở đầu xa nhận sau 300 ps. Đường đi từ xa đến gần mất khoảng thời gian này ở setup, còn đường đi từ gần đến xa thì mất ở hold.

Mà như vậy vẫn còn quá lạc quan. Constraint của ta không nói cái gì kéo chân `clk`, nên phép tính dùng một nguồn kéo hoàn hảo. Một cái thật sẽ cần vài ns để nạp cho 2.6 mm dây và 301 đầu vào.

Ở đây còn một bài học thứ hai. Một báo cáo sạch chỉ đáng tin bằng những giả định của nó. "Không có lỗi" với một clock hoàn hảo thì chẳng có mấy ý nghĩa.

</details>

## Bài tập 2: đòi ít skew hơn

**Yêu cầu.** Skew đang là 0.080 ns. Hãy yêu cầu tối đa 0.05 ns, rồi thử cho phép đến 0.5 ns.

**Trước khi chạy, hãy đoán:** Innovus làm gì để giảm skew?

**Chạy.**

```bash
pnr.sh run again4 from=first:4
pnr.sh run skew50 from=first:4 TARGET_SKEW=0.05
pnr.sh run skew500 from=first:4 TARGET_SKEW=0.5
for n in again4 skew50 skew500; do echo "== $n"; grep "setup.late .*func" work/pnr/$n/rpt/skew.rpt | head -1; grep "^Buffers" work/pnr/$n/rpt/clock_tree.rpt; done
pnr.sh table again4 skew50 skew500
```

**Hoàn thành khi** bạn nói được việc này có đáng không.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
again4               0.052     0.109    77.033  53192.3750    1604      0
skew50               0.052     0.109    77.033  53192.3750    1604      0
skew500              0.040     0.109    77.032  53164.9900    1605      0
```

| | again4 | skew50 | skew500 |
|---|---|---|---|
| số buffer | 14 | 14 | 14 |
| skew, corner chậm | 0.087 ns | 0.087 ns | 0.088 ns |

Thiết lập này gần như không thay đổi gì. Với 0.05 ns, cái cây giống hệt khi không có thiết lập, và trong báo cáo có một dấu sao cạnh con số: `*0.050`. Dòng bên dưới bảng giải thích: `* - indicates that target was not met`. Innovus đã thử, không tìm được cây nào tốt hơn với các cell được phép dùng, và cứ thế đi tiếp. Đó không phải là lỗi, và không ai báo cho bạn nếu bạn không tự xem.

Với 0.5 ns cũng tương tự. Cái cây vốn đã có skew nhỏ hơn thế nhiều, đơn giản vì nó chỉ có một tầng.

Vậy một thiết lập chỉ là một mong muốn. Hãy xem trong báo cáo nó có thành sự thật không. (Còn `again4` có 14 buffer trong khi `first` có 17. Đó lại là nhiễu như ở bài 10, nên hãy so với `again4` chứ đừng so với `first`.)

</details>

## Cần nhớ

- Insertion delay: từ chân clock đến một sink. Skew: chênh lệch giữa các sink.
- Dùng các cell clock của thư viện, và giới hạn thời gian của cạnh.
- Sau bước này clock là thật, và mọi con số timing đều thay đổi.

Tiếp theo: [Bài 13, skew có ích](04_useful_skew.md)
