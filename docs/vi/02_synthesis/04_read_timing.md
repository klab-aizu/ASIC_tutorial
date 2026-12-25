<!-- en: 717ed58 -->
# Đọc báo cáo timing

Học xong bài này, bạn lần theo được một đường đi qua mạch, kiểm tra các con số bằng tay, và quyết định được nên cải thiện chỗ nào.

Trong phiên Genus của bài trước, gõ:

```tcl
report_timing
```

Nếu bạn đã đóng Genus, hãy chạy `scripts/genus/run.sh` rồi mở `work/syn/rpt/timing.rpt`. Các con số giống nhau.

## Phần tóm tắt

```
Path 1: MET (7856 ps) Setup Check with Pin u_ctrl/out_reg[6]/CLK->D
     Startpoint: (F) u_ram/clk0
       Endpoint: (F) u_ctrl/out_reg[6]/D

                     Capture       Launch
        Clock Edge:+   20000        10000

             Setup:-     298
       Uncertainty:-     250
     Required Time:=   19452
      Launch Clock:-   10000
         Data Path:-    1596
             Slack:=    7856
```

Genus xếp các đường theo slack, nên đây là đường chậm nhất. Nó đi từ RAM đến thanh ghi giữ câu trả lời. Mọi thời gian đều tính bằng pico giây.

Hãy tự tính lại. Dữ liệu phải đến trước 20000 - 298 - 250 = 19452 ps. Nó đến lúc 10000 + 1596 = 11596 ps. Hiệu của hai số là 7856 ps.

Điểm xuất phát là 10000 chứ không phải 0, vì RAM đưa dữ liệu ra sau cạnh xuống, tức là ở giữa chu kỳ. Một đường như vậy chỉ có nửa chu kỳ.

![Đường này bên trong chu kỳ clock, và độ trễ của từng cell](../../02_synthesis/images/path_timeline.svg)

*Hình 1. (a) Đường chậm nhất bên trong chu kỳ clock. (b) Độ trễ của từng cell trên đường. Mọi thời gian đều tính bằng pico giây.*

## Đường đi

```
  Point                 Cell           Edge  Load  Trans  Delay  Arrival
                                             (fF)   (ps)   (ps)     (ps)
  u_ram/clk0                           F       -    150      0    10000
  u_ram/dout0[6]        RAM            F     2.7      3    344    10344
  u_ctrl/g3681__5526/X  or2_0          F     3.6    118    453    10798
  u_ctrl/g3661__7098/X  a22o_1         F     3.4     84    435    11232
  u_ctrl/g3506__1881/Y  mux2i_1        R     3.8    243    227    11459
  u_ctrl/g3477__6131/Y  nor2_1         F     3.1    173    137    11596
  u_ctrl/out_reg[6]/D   dfrtp_1        F                    0    11596
```

Mỗi dòng là một cell. `Delay` là thời gian đi qua cell đó, còn `Arrival` cộng dồn chúng lại. `Trans` là đầu ra mất bao lâu để thay đổi, `Load` là những gì nó phải kéo. `Edge` cho biết đầu ra đi lên hay đi xuống. Hãy để ý nó đổi chiều ở `mux2i` và `nor2`, vì các cell này đảo tín hiệu.

Hãy xem đường này nằm ở đâu trong mạch. Cả bốn cổng và thanh ghi đều nằm trong bộ điều khiển:

```tcl
gui_sv_load [get_db hinsts u_ctrl]
foreach g {g3681__5526 g3661__7098 g3506__1881 g3477__6131} {
  gui_highlight_sv -append -color red -zoomto [get_db insts *$g]
}
```

![Đoạn cuối của đường chậm nhất trong bộ điều khiển](../../02_synthesis/images/slowest_path.png)

Khung nhìn dừng ở cổng cuối cùng. Đường tín hiệu vào từ bên trái qua multiplexer màu đỏ, đi qua cổng NOR màu đỏ, và kết thúc ở thanh ghi. Thu nhỏ lại để tìm hai cổng đứng trước chúng.

Tên instance có những con số do Genus tự đặt. Nếu tên của bạn khác, hãy lấy tên trong báo cáo của chính bạn.

## Tính một độ trễ bằng tay

Lấy cổng cuối cùng, `nor2_1`, với 137 ps. Bạn cần hai con số từ báo cáo:

- transition ở đầu vào của nó. Cổng đứng trước, `mux2i_1`, có `Trans` là 243 ps, tức 0.243 ns.
- tải của chính nó, 3.1 fF, tức 0.0031 pF

Tín hiệu đi vào ở chân `B` và đầu ra đi xuống, nên bạn cần bảng `cell_fall` có `related_pin : "B"`. Hai con số trên nằm giữa những mục sau:

| Transition đầu vào | Tải 0.00133 pF | Tải 0.00353 pF |
|---|---|---|
| 0.2236 ns | 0.1119 | 0.1373 |
| 0.6300 ns | 0.1944 | 0.2435 |

Trước hết, đi dọc theo mỗi hàng đến tải 0.0031. Đó là (0.0031 - 0.00133) / (0.00353 - 0.00133) = 0.81 quãng đường:

- hàng trên: 0.1119 + 0.81 x 0.0254 = 0.1325
- hàng dưới: 0.1944 + 0.81 x 0.0491 = 0.2342

Rồi đi từ hàng trên xuống hàng dưới đến 0.243. Đó là (0.243 - 0.2236) / (0.6300 - 0.2236) = 0.048 quãng đường:

- 0.1325 + 0.048 x 0.1017 = 0.1374 ns

![Bốn giá trị trong bảng và hai bước đi giữa chúng](../../02_synthesis/images/interpolate.svg)

*Hình 2. Nội suy trong bảng độ trễ: trước hết đi dọc theo cả hai hàng đến tải 0.0031 pF, rồi đi giữa hai hàng. Khoảng cách ở bước thứ hai được vẽ lớn hơn thực tế.*

Genus nói 137 ps. Các cổng khác trên đường cũng tính như vậy. Innovus và PrimeTime đọc cũng những bảng đó, nhưng chúng dùng dây thật.

## Diện tích

```tcl
report_gates
```

```
     Type      Instances    Area    Area %
-------------------------------------------
timing_model           1 190712.550   96.9
sequential           140   3525.882    1.8
inverter               6     22.522    0.0
logic                301   2479.878    1.3
```

`timing_model` là RAM. Nó chiếm 0.19 mm², còn toàn bộ logic của ta chỉ 0.006 mm². Các flip-flop chiếm nhiều diện tích hơn tất cả các cổng cộng lại, điều thường gặp ở những mạch điều khiển nhỏ.

Nếu bạn thấy hàng nghìn flip-flop thì có lẽ Genus đã dựng một bộ nhớ bằng flip-flop.

## Quy tắc điện và công suất

`report_design_rules` kiểm tra để không có cạnh nào quá chậm và không đầu ra nào phải kéo quá nhiều. Cả ba dòng phải ghi `no violations`.

`report_power` cho 1.33 mW, trong đó 73% ở RAM. Genus chỉ đoán các tín hiệu chuyển mạch thường xuyên đến đâu, nên hãy chỉ dùng số này để so hai phiên bản của thiết kế. [Bài về công suất](../05_timing_power/05_power.md) dùng hoạt động thật lấy từ mô phỏng.

## Bài tập

1. Trên đường ở trên, nếu phải bớt đi 200 ps thì bạn nhìn vào cell nào trước?
2. Chiều của cạnh đổi ở hai cell. Vì sao không đổi ở `or2` và `a22o`?
3. Với clock 10 ns và cùng những cổng đó, slack của đường này sẽ là bao nhiêu? Hãy tính ra trước khi chạy bất cứ thứ gì.
4. Tìm đường chậm nhất bắt đầu từ một flip-flop: `report_timing -from [get_db insts -if {.is_flop}]`. Nó có bao nhiêu cổng, và vì sao nó chậm nhất trong số đó?

<details>
<summary>Lời giải</summary>

1. `or2_0` hoặc `a22o_1`, mất 453 và 435 ps. `or2_0` có độ khỏe nhỏ nhất, nên đáng thử một phiên bản lớn hơn. 344 ps của RAM thì không thay đổi được.
2. Cổng OR và cổng AND-OR không đảo. Chữ `i` trong `mux2i` và chữ `n` trong `nor2` cho biết đầu ra bị đảo.
3. Đường này có nửa chu kỳ, nên nó xuất phát lúc 5000 ps. Slack là 10000 - 298 - 250 - 5000 - 1596 = 2856 ps. Bài sau sẽ kiểm chứng.
4. Không có cổng nào. Nó đi thẳng từ thanh ghi `u_tx/txd_reg` ra chân `txd`, với slack 14292 ps. Nó đứng đầu vì output delay lấy mất 4000 ps thời gian của nó.

</details>

Tiếp theo: [chạy nhanh được đến đâu](05_clock_speed.md)
