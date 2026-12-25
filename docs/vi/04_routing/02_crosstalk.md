<!-- en: 8cae7b1 -->
# Bài 16: Những sợi dây làm phiền nhau

Học xong bài này, bạn biết điện dung của một sợi dây từ đâu mà có, và vì sao một tín hiệu có thể đến muộn chỉ vì hàng xóm của nó.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Điện dung của một sợi dây

Hai mảnh kim loại có thứ gì đó ở giữa tạo thành một tụ điện. Bên dưới và bên trên sợi dây là tấm wafer và các lớp khác, còn trên cùng lớp thì nó có các hàng xóm.

![Điện dung với hàng xóm](../../04_routing/images/coupling.svg)

*Hình 1. Hai dây trên cùng một lớp, (a) sát nhau và (b) cách xa gấp ba.*

Hãy xem bảng mà Innovus dùng (bài 2):

```bash
grep -A9 "^M3$" scripts/flow/sky130.captbl
```

Đây là `met2`. `Ctot` là tổng điện dung của 1 um dây, `Cc` là phần với một hàng xóm, cả hai tính bằng fF:

| Khoảng cách | Tổng | Với một hàng xóm | Phần của cả hai hàng xóm |
|---|---|---|---|
| 0.14 um | 0.289 | 0.113 | 78% |
| 0.42 um | 0.170 | 0.033 | 39% |
| 0.70 um | 0.157 | 0.014 | 18% |
| 1.26 um | 0.154 | 0.003 | 3% |

Ở khoảng cách nhỏ nhất, hơn ba phần tư điện dung là giữa dây và các hàng xóm của nó. Đây là vấn đề của dây trong các công nghệ hiện đại. Chiều cao của chúng lớn hơn chiều rộng, nên chúng đứng cạnh nhau như hai bản cực của một tụ điện.

## 2. Nhiễu xuyên âm

Bây giờ giả sử cả hai dây chuyển mạch cùng một lúc.

![Một hàng xóm làm tín hiệu của ta chậm đi](../../04_routing/images/crosstalk.svg)

*Hình 2. Tín hiệu của ta muốn đi lên. Nếu hàng xóm đi xuống cùng lúc, nó kéo dây của ta xuống một chốc, và cạnh đến muộn hơn.*

- Nếu hàng xóm đi ngược chiều, tín hiệu của ta chậm đi. Điều đó hại setup.
- Nếu nó đi cùng chiều, tín hiệu của ta nhanh lên. Điều đó hại hold.
- Nếu dây của ta đang đứng yên, hàng xóm tạo ra trên đó một xung nhỏ, gọi là *glitch*. Nếu xung đủ lớn, một flip-flop có thể lưu nhầm nó.

Công cụ không biết chính xác lúc nào mỗi tín hiệu chuyển mạch. Nó tính thời điểm sớm nhất và muộn nhất của cả hai, và nếu hai khoảng đó giao nhau, nó giả định trường hợp xấu nhất.

> **Đoán trước:** làm gì để chống nhiễu xuyên âm? Hãy tìm ít nhất ba cách.

<details>
<summary>Trả lời</summary>

Tăng khoảng cách giữa các dây. Rút ngắn đoạn chạy cạnh nhau. Chuyển một dây sang lớp khác. Cho dây bị hại một cổng khỏe hơn. Đặt một dây đứng yên, ví dụ dây nguồn, vào giữa (cách này gọi là *shielding*). Với clock, cách đầu và cách cuối hay được dùng.

</details>

Các net clock của ta cách hàng xóm gấp đôi bình thường. Innovus tự làm điều này. Vì vậy trong log ghi rằng có 18 net được giãn thêm khoảng cách: `clk` và 17 net phía sau các buffer của nó.

## 3. Ở đây nó lớn cỡ nào?

Khi `-routeWithSiDriven` là true, bộ đi dây cố tránh để dây chạy song song quãng dài. *SI* là signal integrity (độ toàn vẹn tín hiệu). Phép tính timing có kể đến nhiễu xuyên âm là nhờ dòng này trong bước 6:

```tcl
setDelayCalMode -SIAware true
```

Bạn thấy được ảnh hưởng của nó trên đường chậm nhất. Trong Innovus, hãy tính timing khi có và khi không có nó:

```bash
pnr.sh open first
```

```tcl
setDelayCalMode -SIAware true
timeDesign -postRoute -outDir work_si -prefix with
timeDesign -postRoute -hold -outDir work_si -prefix with
setDelayCalMode -SIAware false
timeDesign -postRoute -outDir work_si -prefix without
timeDesign -postRoute -hold -outDir work_si -prefix without
exit
```

Slack nằm ở dòng `WNS` của mỗi bảng, cột `all`. Chúng tôi được 0.070 ns khi có nhiễu xuyên âm và 0.091 ns khi không có. Vậy trên đường này, các hàng xóm lấy mất 21 ps. Slack hold thì hai trường hợp như nhau, 0.118 ns, vì đường hold nguy cấp là một sợi dây rất ngắn.

Trên một đường 10 ns, 21 ps chẳng là gì. Ở một công nghệ nhỏ hơn với dây sát nhau hơn, nó có thể chiếm 10% chu kỳ.

## Bài tập 1: một bộ đi dây không quan tâm

**Yêu cầu.** Đi dây lại cho khối, và bảo bộ đi dây bỏ qua nhiễu xuyên âm.

**Trước khi chạy, hãy đoán:** dây sẽ dài hơn hay ngắn hơn?

**Chạy.** Lần này bắt đầu từ sau bước 5, nên hai lần chạy có cùng cách đặt cell và cùng cây clock.

```bash
pnr.sh run nosi from=first:5 SI=no
pnr.sh table first nosi
```

**Hoàn thành khi** bạn giải thích được hướng thay đổi, hoặc vì sao gần như không có thay đổi nào.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
nosi                 0.079     0.130    77.045  53303.7200    1619      0
```

Dây ngắn hơn 0.3%, và slack thậm chí còn tốt hơn một chút. Vậy ở đây tránh nhiễu xuyên âm chẳng được lợi gì. Chỗ thì nhiều, nên dây hiếm khi chạy sát nhau quãng dài, mà đường vòng nào cũng phải trả giá. Trong một khối đông đúc thì sẽ khác.

Dù vậy hãy cứ bật tùy chọn này. Nó bảo vệ bạn khỏi những trường hợp xấu mà bạn không thấy trước được.

</details>

## Bài tập 2: tính thử

**Yêu cầu.** Hai dây chạy cạnh nhau 200 um trên `met2`, cách nhau 0.14 um. Không có hàng xóm nào khác. Dây bị hại được kéo bởi một `nand2_1`, đầu vào của cổng này cần 0.079 ns.

1. Dây bị hại có bao nhiêu điện dung với tấm wafer và với hàng xóm?
2. Nếu cùng lúc đó hàng xóm chuyển mạch ngược chiều, điện dung giữa hai dây được tính gấp đôi. Khi đó cổng thấy bao nhiêu?
3. Dùng bảng độ trễ ở bài 2. Cạnh đến muộn hơn bao nhiêu? (Cột 0.0958 pF có giá trị 0.863 ns.)

**Hoàn thành khi** bạn có phần trễ thêm, tính bằng ns.

<details>
<summary>Gợi ý</summary>

Khi chỉ có một hàng xóm, điện dung của dây là `Ctot` trừ đi một `Cc`.

</details>

<details>
<summary>Lời giải</summary>

1. Bảng tính cho hai hàng xóm: 0.289 - 2 · 0.113 = 0.063 fF mỗi um là phần với tấm wafer và các lớp khác. Khi chỉ có một hàng xóm, phía bên kia nhiều hơn một chút, nhưng ta bỏ qua. Vậy 200 um có 12.6 fF với đất và 22.6 fF với hàng xóm, cộng lại 35.2 fF.
2. 12.6 + 2 · 22.6 = 57.8 fF.
3. Từ 0.0335 pF (0.342 ns) đến 0.0958 pF (0.863 ns), độ trễ tăng 0.521 ns cho 0.0623 pF. Với 35.2 fF, nó là 0.342 + 0.521 · 0.0017 / 0.0623 = 0.356 ns. Với 57.8 fF, nó là 0.342 + 0.521 · 0.0243 / 0.0623 = 0.545 ns. Vậy cạnh đến muộn hơn 0.19 ns, tức lâu hơn khoảng một nửa.

</details>

## Cần nhớ

- Ở khoảng cách nhỏ nhất, phần lớn điện dung là giữa các hàng xóm.
- Hàng xóm chuyển mạch ngược chiều làm tín hiệu chậm đi, cùng chiều thì nhanh lên.
- Khoảng cách là phương thuốc đơn giản nhất.

Tiếp theo: [Bài 17, hiệu ứng antenna](03_antenna.md)
