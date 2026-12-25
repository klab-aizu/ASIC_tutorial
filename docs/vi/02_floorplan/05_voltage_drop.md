<!-- en: e60cc9f -->
# Bài 9: Sụt áp

Học xong bài này, bạn tính được bao nhiêu điện áp bị mất trên đường đến một cổng, và biết chỉnh lưới nguồn cho đến khi phần mất đó đủ nhỏ.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Dây nào cũng có điện trở. Khi dòng điện chạy qua, điện áp ở cuối dây thấp hơn ở đầu dây. Cổng có điện áp thấp hơn thì chậm hơn. Nếu sụt quá nhiều, một mạch đã qua hết mọi phép kiểm tra timing vẫn hỏng trên chip thật.

![Đường đi của dòng điện](../../02_floorplan/images/power_path.svg)

*Hình 1. (a) Dòng điện chảy từ những dây rộng ở trên cùng xuống các cổng. (b) Qua mỗi chặng, mất đi một ít điện áp.*

Giới hạn thường dùng là 5% điện áp nguồn cho `VPWR` và `VGND` cộng lại. Với 1.8 V, đó là 90 mV.

## 1. Tính bằng tay

Bạn cần định luật Ohm và các ô vuông ở bài 2.

Khối của ta cần 6.3 mW ở corner chậm, tại 1.6 V (con số này nằm trong `work/pnr/first/rpt/power.rpt`, dòng `Total Power`). Đó là dòng điện 6.3 / 1.6 = 3.9 mA.

Giả sử tất cả chạy qua đúng một stripe trên `met5`, rộng 1.6 um và dài 540 um:

1. Số ô vuông: 540 / 1.6 = 338
2. Điện trở: 338 · 0.0285 = 9.6 ohm
3. Điện áp: 9.6 ohm · 3.9 mA = 37 mV

Tính vậy là quá bi quan, vì ta có nhiều stripe, và vì dòng điện giảm dần dọc đường khi các cổng lấy phần của mình. Nhưng nó cho thấy vấn đề lớn cỡ nào. Với dòng điện gấp 100 lần, nó sẽ là 3.7 V, hơn cả điện áp nguồn.

> **Đoán trước:** lưới của ta có một cặp stripe mỗi 40 um theo cả hai hướng. Mức sụt thật sẽ gần 10 mV, 1 mV, hay 0.1 mV?

## 2. Tính cho đàng hoàng

Một lưới thật có hàng nghìn điện trở. Script `ir_drop.sh` đọc mọi dây nguồn và công suất của từng cell từ một lần chạy, dựng thành một mạng, rồi giải nó:

```bash
ir_drop.sh first
```

```
VPWR: 8165 resistors, 7256 points, total current 3.91 mA
  worst on met5:   4.74 mV at (52, 947)
  worst on met4:   4.74 mV at (27, 947)
  worst on met1:   4.74 mV at (37, 946)
  u_ram_w:   4.74 mV
  u_ram_x:   2.33 mV
VGND: 8151 resistors, 7242 points, total current 3.91 mA
  worst on met5:   4.44 mV at (48, 952)
  worst on met4:   4.44 mV at (30, 952)
  worst on met1:   4.49 mV at (243, 459)
  u_ram_w:   4.44 mV
  u_ram_x:   1.79 mV
```

Mỗi lớp có một dòng cho biết chỗ xấu nhất trên lớp đó, và mỗi RAM cũng có một dòng. Tọa độ tính bằng um.

Trong các công ty, việc này làm bằng Voltus hoặc RedHawk. Script của chúng tôi đơn giản hơn nhiều. Nó dùng dòng điện trung bình, nên không thấy những đỉnh ngắn sau mỗi cạnh clock, và coi một chồng via là một điện trở duy nhất. Để so hai lưới với nhau thì như vậy là đủ.

Kết quả có gần dự đoán của bạn không? Phần lớn mức sụt không đến từ các stripe. Hãy thử lại phép tính với cách cấp nguồn khác:

```bash
ir_drop.sh first feed=ring
```

Bây giờ dòng điện đi vào từ mọi điểm trên ring, thay vì từ một chân. Mức sụt giảm từ 4.7 xuống 0.8 mV. Vậy điểm yếu của lưới này là cái chân, và quãng đường từ đó đến ring. RAM phía trên cần một phần ba toàn bộ dòng điện mà lại nằm xa chân đó. Trong chip thật, một khối nhận nguồn từ phía trên ở rất nhiều chỗ.

## Bài tập 1: một lưới thưa hơn

**Yêu cầu.** Dây nguồn chiếm chỗ mà tín hiệu có thể dùng. Hãy tìm xem bỏ bớt được bao nhiêu. Làm các lưới với khoảng cách 100 và 200 um, rồi so mức sụt áp và chiều dài dây tín hiệu.

**Trước khi chạy, hãy đoán:** khoảng cách tăng từ 40 lên 200 um, tức là chỉ còn một phần năm số stripe. Mức sụt có tăng gấp năm không?

**Chạy.**

```bash
pnr.sh run wide100 from=first:2 STRIPE_M4=100 STRIPE_M5=100
pnr.sh run wide200 from=first:2 STRIPE_M4=200 STRIPE_M5=200
pnr.sh table first wide100 wide200
for n in first wide100 wide200; do ir_drop.sh $n; ir_drop.sh $n feed=ring; done
```

**Hoàn thành khi** bạn có một bảng ghi mức sụt cho cả hai cách cấp nguồn, và một lời khuyên.

<details>
<summary>Lời giải</summary>

Mức sụt xấu nhất trên `met1`, tính bằng mV:

| Khoảng cách stripe | cấp ở chân, VPWR / VGND | cấp ở ring, VPWR / VGND | Dây tín hiệu |
|---|---|---|---|
| 40 um | 4.74 / 4.49 | 0.78 / 0.81 | 53.5 mm |
| 100 um | 7.04 / 6.11 | 1.40 / 1.41 | 51.6 mm |
| 200 um | 10.43 / 8.89 | 1.83 / 1.94 | 52.0 mm |

Với một phần năm số stripe, mức sụt chỉ lớn hơn gấp đôi một chút. Một phần quãng đường, là cái chân và ring, giống nhau ở cả ba lưới, và dòng điện còn tìm được những lối khác qua các rail `met1`.

Dây tín hiệu không ngắn đi đáng kể. Khối này nhiều chỗ đến mức không ai cần những track đó. Ngay cả 10 mV cũng còn thấp hơn nhiều so với giới hạn 45 mV, nên cả ba lưới đều đủ tốt. Dù vậy cứ giữ 40 um: ở đây nó chẳng tốn gì, mà phép tính của ta lại không tính đến những đỉnh ngắn của dòng điện.

</details>

## Bài tập 2: nếu cần nhiều hơn thì sao?

**Yêu cầu.** Một nhóm khác muốn dùng lưới của bạn cho một mạch cùng kích thước nhưng cần 200 mW. Hãy quyết định xem nó có đủ tốt không, mà không chạy công cụ nào.

**Quy tắc.** Mức sụt trên `VPWR` tối đa là 45 mV, tức một nửa của 5%.

**Trước khi tính:** các điện trở không thay đổi. Vậy mức sụt phụ thuộc vào cái gì?

**Hoàn thành khi** bạn có một con số cho cách cấp ở một chân, một con số cho cách cấp ở ring, và một quyết định cho mỗi cách.

<details>
<summary>Gợi ý</summary>

Nếu dòng điện tăng gấp đôi, mọi điện áp trong mạng cũng tăng gấp đôi.

</details>

<details>
<summary>Lời giải</summary>

200 mW gấp 32 lần 6.3 mW của ta. Khi cấp ở một chân, mức sụt là 4.7 · 32 = 150 mV, quá nhiều. Khi cấp ở ring thì là 0.8 · 32 = 26 mV, và như vậy là ổn. Vậy lưới đủ tốt, nhưng một chân thì không đủ. Nhóm kia cần thêm chân nguồn.

Cách tính này chỉ đúng khi dòng điện phân bố giống như trong mạch của ta. Nếu cả 200 mW dồn vào một góc, họ phải tính lại.

</details>

## Cần nhớ

- Mức sụt = dòng điện · điện trở. Điện trở = số ô vuông · ohm mỗi ô.
- Chỗ yếu nhất thường là nơi dòng điện đi vào.
- Điện áp thấp làm cổng chậm đi. Phép kiểm tra timing không biết chuyện đó, trừ khi bạn nói cho nó.

Tiếp theo: [Bài 10, đặt cell](../03_place_and_clock/01_placement.md)
