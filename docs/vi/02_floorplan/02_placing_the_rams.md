<!-- en: 8cae7b1 -->
# Bài 6: Chỗ cho các RAM

Học xong bài này, bạn quyết định được các RAM trong một khối nằm ở đâu và quay về hướng nào, và đã thấy một quyết định sai tốn kém ra sao.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Innovus đặt một trăm nghìn cổng giỏi hơn bất kỳ ai. Với RAM thì khác. Chúng to, chỉ có vài cái, và một cái đứng sai chỗ là làm hỏng mọi thứ xung quanh. Vì vậy người ta thường tự tay đặt chúng.

## 1. Các chân nằm ở đâu?

Trước hết, hãy tìm xem các chân của RAM nằm ở cạnh nào. Xem trong file LEF của nó:

```bash
grep -A6 "PIN dout0\[0\]" $SRAM/lef/$RAM_NAME.lef
grep -A6 "PIN addr0\[4\]" $SRAM/lef/$RAM_NAME.lef
```

Chân đầu có tọa độ y gần bằng 0, vậy nó nằm ở cạnh dưới, trên `met4`. Chân thứ hai có tọa độ x gần bằng 0, nó nằm ở cạnh trái, trên `met3`. Trong 79 chân tín hiệu của cổng 0, 70 chân ở cạnh dưới và 9 chân ở bên trái. Cổng còn lại ta không dùng. Vậy cạnh dưới phải quay về phía các cổng logic.

> **Đoán trước:** ta có hai RAM, và mọi cổng nên nằm trong một vùng. Bạn sẽ đặt các RAM thế nào?

<details>
<summary>Trả lời</summary>

Có hai cách tốt. Một cái trên, một cái dưới, cái dưới lộn ngược, để cả hai cạnh có chân cùng nhìn vào kênh ở giữa. Hoặc đặt cạnh nhau, chừa một vùng trống bên dưới cả hai.

</details>

![Ba cách đặt RAM](../../02_floorplan/images/ram_ways.svg)

*Hình 1. Các vạch đen là chân. (a) và (c) đều hợp lý. Ở (b), các chân nhìn ra ngoài, và dây nào cũng phải vòng qua RAM.*

## 2. Hướng

Một cell có thể xoay và lật theo tám kiểu. Với RAM, ta chỉ cần những kiểu này:

| Tên | Ý nghĩa | Chân của RAM ta dùng |
|---|---|---|
| `R0` | như trong LEF | ở dưới |
| `MX` | lật lên lật xuống | ở trên |
| `MY` | lật trái phải | ở dưới |
| `R180` | xoay nửa vòng | ở trên |

Xoay 90 độ (`R90`) thường bị cấm. Trong các công nghệ hiện đại, mọi gate trên chip phải nằm cùng một hướng, vì ánh sáng khi chiếu tạo hình cho kết quả khác nhau ở hai hướng.

Đây là điều quy trình làm ở bước 2:

```tcl
placeInstance u_ram_w 46 564.5 R0 -fixed
placeInstance u_ram_x 46 30 MX -fixed
```

Các con số là góc dưới bên trái. `-fixed` nghĩa là không bước nào về sau được di chuyển nó.

## 3. Thử bằng chuột

1. Nạp thiết kế sau bước floorplan:

   ```bash
   pnr.sh run size to=2
   pnr.sh open size
   ```

2. Trong terminal, đặt RAM phía trên sang chỗ khác, lộn ngược:

   ```tcl
   placeInstance u_ram_w 46 500 MX
   ```

3. Chọn RAM rồi xem các kết nối của nó. Những đường nối hiện ra, từ RAM đến mọi thứ nó nối với. Lúc này chỉ các chân của khối là có chỗ, nên chỉ có vài đường.
4. Thử đặt nó đè lên RAM kia, ở `46 100`. Innovus vẫn để bạn làm. Sau đó chạy một phép kiểm tra:

   ```tcl
   checkPlace
   ```

   Terminal in ra `Overlapping with other instance:` và một con số. `Tools > Violation Browser` cho biết đó là những cell nào.
5. Đóng Innovus bằng `exit`. Không có gì được lưu, trừ khi bạn dùng `saveDesign`.

## Bài tập: ba floorplan

**Yêu cầu.** Chạy cả quy trình với ba cách ở Hình 1 rồi so sánh chúng.

**Quy tắc.** Lần nào lõi cũng phải có diện tích xấp xỉ nhau. Với `side`, ta cần hình dáng khác: rộng 1050 um và cao 540 um.

**Trước khi chạy, hãy đoán:** xếp ba cách theo thứ tự, từ dây ngắn nhất đến dài nhất. Cách dài nhất gấp mấy lần cách ngắn nhất?

**Chạy.** Mỗi lần chạy mất 4 đến 5 phút.

```bash
pnr.sh run side MACROS=side CORE_W=1050 CORE_H=540
pnr.sh run wrong MACROS=wrong
pnr.sh table first side wrong
```

Sau đó mở `wrong` rồi xem các dây:

```bash
pnr.sh open wrong
```

**Hoàn thành khi** bạn nói được mỗi floorplan tốn những gì, và `wrong` sẽ ra sao với một thiết kế có cả trăm RAM.

<details>
<summary>Gợi ý</summary>

Hãy xem cả cột `cells`. Số cell dôi ra từ đâu mà có? Bạn đếm được các buffer theo tên. Những cái Innovus thêm vào cho dây dài có tên `FE_OFC...`.

</details>

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
side                 0.130     0.140    70.516  99831.6800    1728      0
wrong                0.019     0.140    77.217 163982.6700    1768      0
```

![Dây vòng quanh RAM](../../02_floorplan/images/wrong_routes.png)

*Hình 2. Lần chạy `wrong`. Từng bó dây màu xanh lá vòng quanh các RAM để đến những chân quay lưng lại với các cổng.*

`wrong` có nhiều dây gấp ba lần `first`, và nhiều hơn 149 cell. Tất cả số đó là buffer cho dây dài. Timing vẫn ổn, vì Innovus đã sửa, nhưng gần như không còn dư gì. Lần chạy này còn kết thúc với một lỗi antenna, vấn đề của những dây rất dài (bài 17).

`side` có lượng dây gần gấp đôi `first`, dù các chân của nó nhìn đúng hướng. Các cổng của một bộ nhân cần dữ liệu từ cả hai RAM, mà giờ hai RAM nằm cạnh nhau thay vì đối mặt nhau. Vùng trống cũng rộng 1050 um thay vì 540.

Cả ba đều qua được phép kiểm tra timing. Nếu chỉ xem "slack dương", bạn sẽ không thấy có một cái rất dở. Trong một thiết kế lớn hơn, lượng dây dôi ra này sẽ lấp đầy các kênh, và rồi bộ đi dây chịu thua.

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| RAM không nằm ở chỗ bạn muốn | Tọa độ là góc dưới bên trái sau khi đã xoay. |

## Cần nhớ

- Tìm các chân trước, rồi xoay RAM để chúng nhìn về phía các cổng.
- Các RAM làm việc cùng nhau thì đứng đối mặt nhau.
- Hãy so các floorplan theo chiều dài dây và số cell, đừng chỉ theo slack.

Tiếp theo: [Bài 7, khoảng trống quanh các RAM](03_halo_and_taps.md)
