<!-- en: e60cc9f -->
# Bài 10: Đặt cell

Học xong bài này, bạn biết Innovus tìm chỗ cho từng cổng ra sao, đọc được bản đồ những vùng đông đúc, và biết phải làm gì khi không đủ chỗ cho dây.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Thế nào là một chỗ tốt?

Có khoảng 1500 cổng, và 50,000 site trong vùng trống. Cổng nào đi đâu? Mục tiêu chính là dây ngắn. Một cổng nên đứng gần những cổng nối với nó. Dây ngắn có ít điện dung hơn, nên mạch nhanh hơn, tốn ít công suất hơn, và bộ đi dây đỡ việc hơn.

![Ba giai đoạn của việc đặt cell](../../03_place_and_clock/images/place_steps.svg)

*Hình 1. (a) Các cổng được rải ra khắp vùng, và được phép chồng lên nhau. (b) Mỗi cổng dời vào một hàng, đến site trống gần nhất. (c) Các hàng xóm đổi chỗ cho nhau chừng nào dây còn ngắn lại được.*

Một lệnh làm hết những việc này:

```tcl
place_opt_design
```

Nửa sau của cái tên, `opt`, cho biết nó còn sửa cả timing. Nó làm theo từng vòng: đặt cell, tính timing, cho cổng khỏe hơn hoặc thêm buffer, rồi đặt lại. Vậy bước 4 không chỉ dời các cổng, nó còn thay đổi cả netlist. Chức năng thì vẫn giữ nguyên.

## 2. Xem kết quả

```bash
pnr.sh open first 4
```

Con số ở cuối là số bước. Bạn thấy khối ở thời điểm chưa có cây clock và chưa có dây thật.

![Các cell đã được đặt](../../03_place_and_clock/images/placed.png)

*Hình 2. Sau bước 4, mọi cổng đang được chọn. Chúng tụ lại ở phần bên trái của kênh, giữa các chân của khối và các chân của RAM.*

1. Ẩn dây nguồn đi để nhìn các cổng rõ hơn. Gõ vào terminal:

   ```tcl
   foreach l {met1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 0 }
   ```

2. Các flip-flop lưu số đọc từ RAM nằm ở đâu?

   ```tcl
   deselectAll
   selectInst qx_reg*
   selectInst qw_reg*
   ```

   Giờ chúng đã được tô sáng. Chúng có gần các RAM không?
3. Làm tương tự với bộ cộng ở cuối phép tính: `deselectAll`, rồi `selectInst s_reg*`.

> **Đoán trước:** không ai nói với Innovus rằng các flip-flop này đi cùng nhau. Làm sao nó biết?

<details>
<summary>Trả lời</summary>

Nó không biết. Nó chỉ thấy cổng nào nối với cổng nào. Nhưng các flip-flop của cùng một thanh ghi nối với những thứ giống nhau, nên cuối cùng chúng nằm gần nhau. Cấu trúc trong code Verilog của bạn hiện ra trên layout.

</details>

## 3. Có đủ chỗ cho dây không?

Innovus chia diện tích thành những ô vuông nhỏ, và biết bao nhiêu dây đi lọt qua mỗi cạnh của ô. Sau đó nó phác một đường đi cho từng net rồi đếm.

![Bản đồ dây](../../03_place_and_clock/images/congestion.svg)

*Hình 3. Số track đã dùng và số track có sẵn. Ở một ô, 12 dây muốn đi qua 10 track. Hiện tượng này gọi là overflow (tràn).*

Hỏi kết quả trong terminal:

```tcl
reportCongestion -overflow -hotSpot
```

```
Usage: (3.9%H 4.0%V) = (3.217e+04um 2.396e+04um) = (11826 8807)
Overflow: 0 = 0 (0.00% H) + 0 (0.00% V)
...
[hotspot] +------------+---------------+---------------+
[hotspot] |            |   max hotspot | total hotspot |
[hotspot] +------------+---------------+---------------+
[hotspot] | normalized |          0.00 |          0.00 |
[hotspot] +------------+---------------+---------------+
```

Overflow là tỉ lệ số ô có quá nhiều dây, tính riêng cho dây ngang và dây dọc. Tràn một chút thì không sao, vì bộ đi dây chi tiết sẽ tìm được lối vòng. Theo kinh nghiệm, trên 1% là có chuyện. *Hot spot* là nơi có nhiều ô đầy nằm sát nhau.

Có ba cách để gỡ một hot spot:

1. **Giãn các cổng ra.** `MAX_DENSITY` giới hạn mỗi chỗ được đầy đến đâu.
2. **Để công cụ cố hơn cho việc này.** `CONGESTION=high` cho dây nhiều trọng số hơn so với timing.
3. **Đổi floorplan.** Nếu kênh quá hẹp thì cách 1 và 2 chỉ đẩy vấn đề sang chỗ khác.

## Bài tập 1: dày hay thưa

**Yêu cầu.** Để Innovus lấp mỗi chỗ nhiều nhất 50%, rồi so kết quả với `first`.

**Trước khi chạy, hãy đoán:** các cổng đứng xa nhau hơn. Dây có dài hơn không?

**Chạy.** Chạy thêm một lần nữa, `again3`, không thay đổi gì cả:

```bash
pnr.sh run again3 from=first:3
pnr.sh run dens50 from=first:3 MAX_DENSITY=0.5
pnr.sh table first again3 dens50
```

**Hoàn thành khi** bạn giải thích được vì sao chiều dài dây thay đổi.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
again3               0.077     0.145    77.025  52452.3100    1606      0
dens50               0.044     0.132    77.036  54879.8200    1620      0
```

So với `again3`, dây của `dens50` dài hơn 5%, vì các cổng đứng xa nhau hơn. Đúng như mong đợi. Nó chẳng được lợi gì, vì ngay từ đầu đã không có chỗ nào đông.

Nhưng hãy nhìn hai dòng đầu. `again3` có cùng thiết lập với `first`, vậy mà kết quả vẫn khác: 7 ps ở slack setup, 27 ps ở slack hold, 2% ở chiều dài dây. Nó bắt đầu từ một file đã lưu thay vì chạy một mạch, và chừng đó đủ để việc đặt cell rẽ sang hướng khác.

Vậy kết quả nào cũng có một ít nhiễu. Nếu một thiết lập làm slack đổi 20 ps, bạn chưa học được gì cả. Hãy nhớ điều này cho mọi thí nghiệm khác trong khóa học, và cả khi đi làm: hãy chạy phiên bản không thay đổi hai lần trước khi tin vào một cải tiến nhỏ.

</details>

## Bài tập 2: tìm chỗ nguy cấp

**Yêu cầu.** Ở bài 5, bạn đã hạ dần chiều cao của khối. Lần chạy `h870` sạch, `h845` thì không. Hãy tìm xem nó đông ở đâu.

**Trước khi xem, hãy đoán:** những chỗ đông nằm giữa kênh, hay ở nơi khác?

**Chạy.** Bộ đi dây ghi tọa độ của những chỗ xấu nhất vào log. Hãy xem danh sách đầu tiên của mỗi lần chạy:

```bash
for n in first h870 h845; do
  echo "== $n"
  grep "Overflow after GR" work/pnr/$n/run.out | sed -n 2p
  grep -A9 -m1 "top .* congestion hotspot bounding" work/pnr/$n/run.out | cut -c1-75
done
```

`hotspot bbox` là cạnh trái, dưới, phải và trên của một chỗ đông, còn điểm số cho biết nó tệ đến mức nào. Hãy so các chỗ đó với floorplan. Các RAM nằm từ x = 46 đến x = 526 um.

**Hoàn thành khi** bạn nói được dây nào đi qua những chỗ đó, và vì sao chúng lại ở đó.

<details>
<summary>Gợi ý</summary>

Mở `h845` rồi gõ `zoomBox x1 y1 x2 y2` với các số trong danh sách. Nếu bạn chưa chạy `h845` thì `h870` cũng được.

</details>

<details>
<summary>Lời giải</summary>

| Lần chạy | Overflow, ngang và dọc | Chỗ xấu nhất |
|---|---|---|
| `first` | 0.02% và 0.02% | chỉ một chỗ nhỏ |
| `h870` | 0.03% và 0.04% | (394, 416) đến (438, 459), trong kênh, điểm 0.26 |
| `h845` | 0.97% và 1.83% | (525, 416) đến (568, 459), điểm 12.59 |

Chỗ xấu nhất của `h845` không nằm trong kênh. Nó ở bên phải, giữa RAM và mép khối, những chỗ tiếp theo cũng ở đó, hoặc ở bên trái. Không có cổng nào đứng đó cả. Đó là những dây không còn chen vừa trong kênh. Chúng rời khỏi kênh rồi vòng qua các RAM.

Điều này cũng giải thích chiều dài dây ở bài 5: nó nhảy từ 77 lên 305 mm. Dưới 1% thì bộ đi dây còn xoay xở được. `h845` vượt quá mức đó, và nó thất bại.

</details>

## Cần nhớ

- Việc đặt cell làm cho dây ngắn. Mọi thứ khác theo đó mà ra.
- `place_opt_design` còn thay cổng và thêm buffer.
- Overflow báo cho bạn từ sớm xem bộ đi dây có gặp khó không.
- Một hot spot cạnh RAM thường là chuyện của floorplan.

Tiếp theo: [Bài 11, timing](02_timing.md)
