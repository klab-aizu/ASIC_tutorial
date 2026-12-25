<!-- en: 8cae7b1 -->
# Bài 5: Kích thước, hàng và chân

Học xong bài này, bạn chọn được kích thước cho một khối và nói được lý do, và biết "quá nhỏ" trông thế nào trước khi công cụ báo cho bạn.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

*Floorplan* là phần của backend mà bạn quyết định nhiều nhất, còn công cụ quyết định ít nhất. Chạy nó chỉ mất một giây. Nhưng nếu nó dở thì không bước nào về sau cứu được.

## 1. Mạch của ta to bao nhiêu?

Hãy xem các con số của lần chạy đã xong:

```bash
grep "Total area" work/pnr/first/rpt/summary.rpt
```

| | Diện tích, um vuông |
|---|---|
| cổng và flip-flop | 18,075 |
| hai RAM | 381,425 |
| lõi | 518,525 |

(Lệnh trên còn in ra 105,411 um vuông cho mọi cell chuẩn. Số đó tính cả filler và tap cell.)

Vậy 95% mạch của ta là RAM. Riêng các cổng thì nằm vừa trong một hình vuông cạnh 135 um. Như vậy là bình thường: trong nhiều con chip, bộ nhớ chiếm nhiều chỗ hơn tất cả những thứ khác cộng lại.

Lõi phải to bao nhiêu? Có hai quy tắc giúp bạn:

- **Các cổng cần chỗ thở.** Giữa các cổng phải có chỗ cho dây, cho những buffer thêm vào về sau, và cho cây clock. Người ta thường bắt đầu với 60 đến 70% diện tích dành cho cổng. Con số này gọi là *utilization*.
- **RAM quyết định hình dáng.** RAM thì không uốn cong được. Lõi phải rộng hơn một RAM một chút, hoặc rộng hơn hai RAM một chút.

![Các kích thước của floorplan](../../02_floorplan/images/dims.svg)

*Hình 1. Floorplan của `first`. Vùng giữa hai RAM gọi là kênh (channel).*

> **Đoán trước:** lõi có 518,525 um vuông và các RAM chiếm 381,425. Các cổng có 18,075. Utilization của phần còn lại là bao nhiêu, và như vậy có thừa chỗ quá không?

<details>
<summary>Trả lời</summary>

18,075 / (518,525 - 381,425) = 13%. Trông rất lãng phí. Nhưng một phần diện tích trống nằm ở những dải hẹp sát mép, nơi không ai muốn đặt cổng. Trong kênh, trừ đi 8 um cạnh mỗi RAM, có 121 · 540 = 65,000 um vuông, tức là 28%. Dù vậy, vẫn làm khối nhỏ lại được. Nhỏ được bao nhiêu thì bạn sẽ tìm ra trong bài tập.

</details>

## 2. Hàng và site

Bên trong lõi, Innovus tạo ra các *hàng* (row). Mỗi hàng cao 2.72 um, đúng bằng chiều cao của cell, và gồm các *site* rộng 0.46 um. Cell nào cũng bắt đầu từ một site.

![Hàng và site](../../02_floorplan/images/rows_sites.svg)

*Hình 2. Cứ hai hàng thì một hàng lộn ngược, để hai hàng dùng chung một rail nguồn.*

Đây là lệnh:

```tcl
floorPlan -site unithd -s 540 960 16 16 16 16
```

Hai số đầu là chiều rộng và chiều cao của lõi. Bốn số còn lại là khoảng cách đến mép khối, ở bên trái, dưới, phải và trên. Ta cần 16 um ở đó cho vòng nguồn.

## 3. Xem thử

Chỉ chạy quy trình đến hết floorplan. Mất mười giây. Sau đó mở ra:

```bash
pnr.sh run size to=2
pnr.sh open size
```

![Floorplan](../../02_floorplan/images/floorplan.png)

*Hình 3. Floorplan sau bước 2. Những vân xám mịn trong kênh là các hàng cùng tap cell của chúng.*

1. Phóng to mép trái của kênh cho đến khi thấy từng hàng.
2. Nhấn `k` rồi bấm hai lần để đo chiều cao một hàng.
3. Tìm các chân của khối ở mép trái. Chúng là những tam giác nhỏ. Bấm vào một cái rồi nhấn `q` để xem tên và lớp của nó.

Bạn cũng có thể hỏi Innovus bằng lệnh. Gõ những dòng này vào terminal, ở dấu nhắc `innovus 1>`:

```tcl
dbGet top.fPlan.coreBox
llength [dbGet top.fPlan.rows]
dbGet [dbGet top.terms.name clk -p].pt
```

Chúng in ra các góc của lõi, số hàng, và vị trí của chân `clk`. `dbGet` đọc cơ sở dữ liệu của Innovus, và bạn sẽ dùng nó rất nhiều. Một đường dẫn như `top.fPlan.rows` đi từ thứ này sang thứ kế tiếp, còn `dbGet top.fPlan.?` liệt kê mọi thứ có ở đó. Đóng Innovus bằng `exit`.

## 4. Các chân

Một khối phải nối với hàng xóm của nó, nên trong dự án thật, bạn không được tự do chọn vị trí chân. Người phụ trách cả con chip sẽ cho bạn biết. Ở đây không có ai như vậy, nên ta chọn giữa cạnh trái:

```tcl
editPin -pin $pins -side Left -layer met3 -spreadType center -spacing 2.72 -fixedPin 1 -snap TRACK
```

Vì sao ở đó? Vì kênh nằm ở đó. Mọi cổng nói chuyện với các chân đều ở gần.

Lớp phải hợp với cạnh. `met3` chạy từ trái sang phải, nên dây trên lớp này rời khỏi một chân ở cạnh trái mà không phải rẽ. Ở cạnh trên hay cạnh dưới thì ta sẽ dùng `met2`. `-snap TRACK` đặt các chân đúng lên những track của bộ đi dây. Bỏ nó đi thì chân nào cũng cần thêm một khúc gập nhỏ.

## Bài tập 1: nhỏ được đến đâu?

**Yêu cầu.** Hạ dần chiều cao của lõi, từng bước một, và tìm chiều cao nhỏ nhất vẫn cho layout sạch.

**Quy tắc.** Chỉ đổi `CORE_H`. Một lần chạy được coi là sạch khi slack setup và slack hold không âm, và không có lỗi DRC nào.

**Trước khi chạy:** các RAM cần 2 · 397.5 um, cộng 14 um ở trên và ở dưới. Halo chừa trống 8 um cạnh mỗi RAM. Ở chiều cao nào thì trong kênh không còn chỗ cho dù chỉ một hàng?

**Chạy.** Mỗi lần chạy mất 4 phút. Nếu phòng lab có hơn một license, hãy chạy hai lần cùng lúc trong hai terminal.

```bash
pnr.sh run h890 CORE_H=890
pnr.sh run h870 CORE_H=870
pnr.sh table first h890 h870
```

**Hoàn thành khi** bạn biết chiều cao sạch nhỏ nhất, sai số trong 10 um, và nói được điều gì đã xấu đi trên đường đến đó.

<details>
<summary>Gợi ý</summary>

Đừng chỉ xem sạch hay không sạch. Hãy để ý tổng chiều dài dây, và dòng `6_route_before`, là timing trước lần sửa cuối cùng.

</details>

<details>
<summary>Lời giải</summary>

Ở 2 · 397.5 + 2 · 14 + 2 · 8 = 839 um, trong kênh không còn chỗ nào.

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
h890                 0.117     0.136    83.094  59695.0750    1606      0
h870                 0.030     0.150    85.084  77201.1100    1658      0
h855                -0.141     0.145    86.951 182515.0050    1943      0
h845                -0.258     0.155    88.701 305383.9800    2325     48
```

Chiều cao sạch nhỏ nhất là khoảng 870 um. Ở 855 um, có 5 đường quá chậm. Ở 845 um, bộ đi dây không tìm được lời giải nữa, và còn lại 48 lỗi. Lần chạy đó còn mất 25 phút thay vì 4, vì bộ đi dây cứ thử đi thử lại.

Hãy nhìn chiều dài dây: 53, 60, 77, 183, 305 mm. Rất lâu trước khi có lỗi đầu tiên, dây đã dài ra, vì chúng phải vòng qua những chỗ đã đầy. Và hãy nhìn dòng `6_route_before` của `h870`: nó ghi -1.127 ns với 11 đường chậm. Lần sửa cuối cùng đã cứu được lần chạy này, nhưng rất sát. Với một sản phẩm thật, bạn sẽ lấy 890 um và ngủ ngon hơn.

</details>

## Bài tập 2: chân đặt sai chỗ

**Yêu cầu.** Có người bảo bạn các chân phải nằm ở cạnh dưới. Hãy tìm xem điều này tốn bao nhiêu.

**Trước khi chạy, hãy đoán:** dây đi từ cạnh dưới đến kênh bằng đường nào?

**Chạy.**

```bash
pnr.sh run pinb PIN_SIDE=Bottom
pnr.sh table first pinb
pnr.sh open pinb
```

Trong cửa sổ, gõ `selectNet done` hoặc tên một chân khác, rồi xem đường đi của dây.

**Hoàn thành khi** bạn biết dây dài thêm bao nhiêu, và có một câu gửi được cho người đã chọn các chân.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
pinb                 0.133     0.105    77.071  88867.5000    1658      0
```

Cả hai đều sạch, nhưng dây dài thêm 66%, 89 mm thay vì 53. Mọi tín hiệu đều phải vượt qua RAM phía dưới để đi từ mép đến kênh.

Câu gửi cho người kia có thể là: "Đặt chân ở cạnh dưới thì vẫn chạy, nhưng tốn thêm 35 mm dây, và tín hiệu mất nhiều thời gian hơn để đến phần logic của chúng tôi. Cạnh trái, ngang tầm kênh, sẽ tốt hơn nhiều. Chúng tôi dùng chỗ đó được không?" Có con số thì bạn sẽ nhận được câu trả lời tốt hơn là chỉ nói "chúng tôi không thích".

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| `There is no setting ...` | Thiết lập phải viết bằng chữ in hoa, không có dấu cách quanh `=`. |
| lần chạy dừng ở bước 4 với một thông báo về mật độ | Lõi quá nhỏ so với các cell. Đó cũng là một câu trả lời. |

## Cần nhớ

- Utilization = diện tích các cổng / diện tích mà cổng có thể đứng.
- Khi có RAM, diện tích trống trên giấy lớn hơn diện tích bạn thật sự dùng được.
- Một khối hơi nhỏ quá thì không hỏng hẳn. Dây của nó dài ra và timing xấu đi.
- Chân nên ở gần các cổng dùng nó, trên một lớp chạy đúng hướng.

Tiếp theo: [Bài 6, chỗ cho các RAM](02_placing_the_rams.md)
