<!-- en: 6813ce7 -->
# Cây clock

Học xong bài này, bạn đọc được một báo cáo skew, và giải thích được vì sao có những đường hỏng ở mọi tốc độ clock.

## Vì sao phải là một cây

Clock đi đến 141 chân: 140 flip-flop và RAM. Một buffer không kéo nổi tất cả với một cạnh dốc, và các dây lại dài ngắn khác nhau. Vì vậy ta dựng một cái cây. Một dây nuôi vài buffer, và mỗi buffer nuôi một nhóm flip-flop.

Hai con số mô tả kết quả:

- insertion delay, thời gian từ chân clock đến một flip-flop
- skew, chênh lệch giữa flip-flop sớm nhất và flip-flop muộn nhất

Insertion delay dài tự nó không phải là vấn đề, vì nó dời cạnh launch và cạnh capture đi cùng một khoảng. Skew thì quan trọng, vì nó làm chu kỳ dài ra với một số đường và ngắn lại với những đường khác.

![Cây clock, và lúc clock đến các flip-flop](../../03_place_and_route/images/clock_skew.svg)

*Hình 1. (a) Nguyên lý của cây clock. Thiết kế của ta có mười buffer cho 140 flip-flop và RAM. (b) Thời điểm clock đến nơi ở corner chậm.*

## Dựng cây

```tcl
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
set_ccopt_property update_io_latency false
clock_opt_design
```

Thư viện có những buffer riêng cho clock. Cạnh lên và cạnh xuống đi qua chúng mất thời gian như nhau, nên clock giữ được hình dạng. `target_max_trans` đòi các cạnh không chậm hơn 0.5 ns.

Dòng có `update_io_latency` ngăn Innovus dời điểm bắt đầu của clock. Thiếu nó, slack của đường từ RAM sẽ đẹp hơn sự thật.

```tcl
deselectAll
foreach n [concat clk [dbGet top.nets.name CTS_*]] { selectNet $n }
```

![Các net clock được tô trắng bên dưới RAM](../../03_place_and_route/images/clock_tree.png)

Clock vào từ bên trái và chạy xuống chỗ các cell. Innovus cũng vẽ được cái cây dưới dạng sơ đồ:

```tcl
deselectAll
ctd_win
```

![Clock tree debugger](../../03_place_and_route/images/ctd.png)

Trục dọc là thời gian, số 0 ở trên cùng. Dấu màu xanh lá ở trên cùng là chân clock, các tam giác nhỏ bên dưới là mười buffer. Mỗi nhóm màu đỏ ở dưới cùng là các flip-flop của một buffer. Đường dưới cùng này càng phẳng thì skew càng nhỏ. Có một dấu đỏ ở bên trái thấp hơn tất cả những dấu khác. Bấm vào đó để xem tên.

## Đọc báo cáo

```tcl
report_ccopt_skew_groups > rpt/skew.rpt
```

| View | Sớm nhất | Muộn nhất | Skew |
|---|---|---|---|
| slow | 0.254 ns | 0.292 ns | 0.038 ns |
| fast | 0.110 ns | 0.124 ns | 0.014 ns |

Tất cả chỉ nhờ mười buffer. Skew 0.038 ns là rất nhỏ so với chu kỳ 20 ns của ta. Dấu đỏ nằm thấp trong sơ đồ là RAM. Ở corner chậm nó muộn nhất, vì chân clock của nó xa buffer của nó nhất, khoảng 127 um.

## Setup với clock thật

Công thức slack ở [bài về constraint](../02_synthesis/02_constraints.md) giờ có thêm hai số hạng, là lúc clock đến ở điểm đầu và ở điểm cuối:

```
setup slack = period + capture clock - setup time - uncertainty - (launch clock + path delay)
```

```tcl
timeDesign -postCTS -outDir rpt -prefix cts
```

Với đường từ RAM, cạnh launch đến muộn hơn 0.274 ns và cạnh capture muộn hơn 0.267 ns. Chúng gần như triệt tiêu nhau, và slack hầu như không đổi: 7.814 ns.

## Hold

Giờ mới kiểm tra được hold lần đầu tiên:

```tcl
optDesign -postCTS
optDesign -postCTS -hold
timeDesign -postCTS -hold -outDir rpt -prefix cts
```

```
hold slack = launch clock + path delay - capture clock - hold time - uncertainty
```

Chu kỳ không có trong công thức này. Nếu một đường bị lỗi hold thì clock chậm lại cũng không giúp gì, và con chip làm xong sẽ không chạy được ở bất cứ tốc độ nào. Vì vậy hold luôn được kiểm tra ở corner nhanh, nơi các độ trễ ngắn nhất.

Đường nguy cấp nhất trong thiết kế của ta là chỗ quen thuộc, từ `s1` đến `s2` trong bộ nhận. Đó là hai flip-flop bắt lấy `rxd`, và giữa chúng không có cổng nào. Với các con số từ layout đã hoàn chỉnh:

| | ns |
|---|---|
| clock đến `s1` | 0.115 |
| độ trễ của `s1` và dây | + 0.250 |
| clock đến `s2` | - 0.118 |
| thời gian hold của `s2` | + 0.010 |
| uncertainty | - 0.100 |
| slack | 0.158 |

Ở đây thời gian hold là số âm. Với một số flip-flop thì điều này bình thường, và nó có lợi cho ta. Cộng lại được 0.157, phần còn lại là do làm tròn.

![Cuộc đua giữa dữ liệu mới và clock](../../03_place_and_route/images/hold_race.svg)

*Hình 2. Kiểm tra hold từ `s1` đến `s2` với các con số của layout đã hoàn chỉnh, tính bằng nano giây. Dữ liệu cũ phải ở yên đến hết khoảng gạch chéo, gồm thời gian hold và uncertainty.*

Nếu slack âm, `optDesign -hold` sẽ đặt các cell trễ vào đường. Ở [bài 8](08_experiments.md), bạn sẽ ép nó làm vậy.

```tcl
saveDesign db/4_cts.enc
```

## Bài tập

1. Một đường từ flip-flop A đến B có độ trễ 0.3 ns. Clock đến A lúc 0.2 ns và đến B lúc 0.5 ns. Thời gian hold là 0.05 ns và uncertainty là 0.1 ns. Có chạy được không?
2. Cũng trường hợp đó, clock đến B muộn thì tốt hay xấu cho setup?
3. Tìm `u_ram/clk0` trong `skew.rpt`. Trên đường đến đó, clock đi qua bao nhiêu buffer?

<details>
<summary>Lời giải</summary>

1. 0.2 + 0.3 - 0.5 - 0.05 - 0.1 = -0.15 ns. Không đạt, và cần thêm ít nhất 0.15 ns độ trễ.
2. Tốt. B capture muộn hơn A launch 0.3 ns, nên đường này có thêm 0.3 ns. Đôi khi các công cụ cố tình làm vậy và gọi đó là useful skew.
3. Một. Mỗi đường trong báo cáo liệt kê các cell mà nó đi qua. Clock đi thẳng đến các buffer, và mỗi buffer kéo nhóm của nó.

</details>

Tiếp theo: [đi dây](06_routing.md)
