<!-- en: 8cae7b1 -->
# Bài 8: Lưới nguồn

Học xong bài này, bạn dựng được những sợi dây đưa điện áp nguồn đến từng cổng, và đã tìm ra rồi sửa một lỗi có thật giữa dây nguồn và RAM.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Cổng nào cũng cần `VPWR` và `VGND`. Dòng điện của cả khối chạy qua hai net này, nên dây của chúng rộng và có rất nhiều. Chúng được làm trước mọi dây khác, vì chúng lấy những chỗ tốt nhất.

## 1. Các phần của lưới

![Các phần của lưới nguồn](../../02_floorplan/images/grid.svg)

*Hình 1. Một vòng quanh lõi, các dải theo cả hai hướng, và những rail mảnh trong từng hàng.*

Từ ngoài vào trong:

1. *Ring* chạy vòng quanh lõi. Nó chia dòng điện ra mọi phía.
2. *Stripe* băng qua lõi, dải dọc trên `met4` và dải ngang trên `met5`. Đây là hai lớp trên cùng, có điện trở thấp nhất (xem lại bảng của bạn ở bài 2).
3. *Rail* chạy trên `met1` dọc theo từng hàng. Các cổng chạm thẳng vào chúng.
4. *Via* nối các lớp ở mọi chỗ mà hai dây cùng net bắt chéo nhau.

Các lệnh nằm trong `scripts/flow/3_power.tcl`:

```tcl
addRing -nets {VPWR VGND} -type core_rings -follow core \
  -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef ...
```

`sroute` (special route) làm các rail và nối các RAM. `-set_to_set_distance 40` nghĩa là cứ 40 um lại có một cặp stripe mới.

> **Đoán trước:** vì sao khoảng cách giữa hai stripe trên `met5` là 3.4 um, còn trên `met4` chỉ 1.6 um?

<details>
<summary>Trả lời</summary>

Các quy tắc của `met5` lớn hơn nhiều. Độ rộng nhỏ nhất và khoảng cách nhỏ nhất đều là 1.6 um, còn pitch là 3.4 um. Các lớp bên dưới mịn hơn.

</details>

## 2. Xem thử

```bash
pnr.sh run power to=3
pnr.sh open power
```

![Lưới nguồn](../../02_floorplan/images/power.png)

*Hình 2. Lưới nguồn sau bước 3.*

1. Phóng to góc dưới bên trái của ring cho đến khi bạn thấy các via là những ô vuông nhỏ.
2. Trong terminal, ẩn mọi thứ trừ dây nguồn trên `met1`:

   ```tcl
   foreach l {li1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 0 }
   ```

   Bây giờ bạn chỉ thấy các rail. Chúng dừng lại ở RAM.
3. Hiện lại các lớp:

   ```tcl
   foreach l {li1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 1 }
   ```

4. Phóng to một chỗ trong kênh, nơi một stripe trên `met4` bắt chéo một rail. Bấm vào via ở giữa rồi nhấn `q`. Đó không phải một via, mà là một chồng via đi từ `met4` xuống đến `met1`.

![Từ stripe xuống rail](../../02_floorplan/images/power_zoom.png)

*Hình 3. Một phần của kênh, bên dưới RAM phía trên. Các stripe `met5` gặp stripe `met4` ở những via màu cam, còn các stripe `met4` đi xuống các rail `met1`.*

## 3. Mọi thứ đã được nối chưa?

Một lưới trông hoàn chỉnh vẫn có thể có một đầu treo lơ lửng. Dòng cuối của bước 3 kiểm tra điều này:

```bash
tail -5 work/pnr/power/rpt/power_connect.rpt
```

Nó phải nói là không tìm thấy vấn đề nào. Bản thân một đầu dây hở không phải là lỗi, nhưng một RAM không có nguồn thì đúng là lỗi. Hãy chạy phép kiểm tra này trước khi đặt cổng đầu tiên. Về sau, dây sẽ cản đường khi bạn muốn sửa.

## 4. Làm hỏng nó: stripe đè lên chân RAM

Script của ta có một dòng mà ta chưa giải thích:

```tcl
createRouteBlk -box $x1 $y1 $x2 $y2 -layer met4 -pgnetonly -name keep_pins
```

Hãy xem không có nó thì sao. Thiết lập `KEEP_PINS=no` tắt nó đi:

```bash
pnr.sh run pins from=first:2 KEEP_PINS=no
```

Xem dòng cuối của kết quả:

```
  DRC:   Total Violations : 6 Viols.   antenna: No Violations Found
```

Giờ hãy tìm nguyên nhân. Mở lần chạy đó rồi đi đến các lỗi:

```bash
pnr.sh open pins
```

1. Chọn `Tools > Violation Browser` trong menu.
2. Bấm vào dòng đầu tiên. Cửa sổ nhảy đến chỗ đó.
3. Thu nhỏ lại một chút để thấy mép của RAM.

![Một stripe vắt qua chân RAM](../../02_floorplan/images/pins_error.png)

*Hình 4. Stripe và dây đến chân RAM nằm trên cùng một lớp, và chúng chạm nhau.*

> **Đoán trước:** cái gì đè lên cái gì? Trong hai thứ, thứ nào không dời đi được?

<details>
<summary>Trả lời</summary>

Một stripe trên `met4` kết thúc ngay ở mép RAM, và đúng chỗ đó có một chân tín hiệu của RAM, cũng trên `met4`. Dây đi đến chân này phải băng qua đầu của stripe. Browser gọi đó là một `Metal Short` giữa hai net `LTIE_HINET` và `VPWR`. Net đầu là một chân luôn bằng 1, nên ở đây có chập cũng vô hại. Đó là may mắn. Ở chân tiếp theo, nó sẽ là một bit dữ liệu. RAM không dời được, các chân của nó cũng không. Vậy stripe phải nhường chỗ.

</details>

![Một stripe và các chân của RAM](../../02_floorplan/images/stripe_pin.svg)

*Hình 5. (a) Không có blockage, stripe có thể gặp phải một chân. (b) Có blockage, mọi stripe nguồn trên `met4` dừng cách RAM 5 um.*

`addStripe` dừng lại ở RAM, nhưng nó coi đường viền của RAM là điểm cuối. Mà các chân thì nằm đúng trên đường viền. Dòng lệnh của ta cấm mọi dây nguồn (`-pgnetonly`) trên `met4` trong 5 um cuối trước mặt các chân. Tín hiệu thì vẫn được dùng vùng đó. Khi các stripe đã xong, blockage được gỡ đi.

Vì sao bộ đi dây lại để những lỗi này trong layout? Nó đã dời dây của mình hết mức có thể. Nhưng nó không được phép chạm vào dây nguồn, nên không còn lối thoát. Khi một lỗi DRC không tự biến mất, hãy nhìn vào những thứ mà bộ đi dây không được thay đổi: dây nguồn, chân và blockage.

## Bài tập: một cách sửa khác

**Yêu cầu.** Sửa lần chạy `pins` theo cách khác: vẫn giữ `KEEP_PINS=no`, và dời các stripe để chúng không gặp chân nào.

**Quy tắc.** Chỉ đổi `-start_offset` của các stripe `met4`. Đánh giá kết quả bằng DRC của Innovus.

**Trước khi viết:** các chân của RAM không cách đều nhau. Làm sao tìm được những tọa độ x còn trống?

**File:** `scripts/flow/3_power.tcl`. Sau đó khôi phục lại bằng `git checkout scripts/flow/3_power.tcl`.

**Chạy.** Bạn tìm được một offset tốt mà không cần chạy cả quy trình. Hãy in các chân ra trong Innovus, ở lần chạy `power`:

```tcl
foreach p [dbGet [dbGet top.insts.name u_ram_w -p].instTerms] { puts "[dbGet $p.name] [dbGet $p.pt]" }
```

**Hoàn thành khi** bạn có một con số dùng được, hoặc một lý do vì sao không có số nào.

<details>
<summary>Gợi ý</summary>

Một cặp stripe rộng 1.6 + 1.6 + 1.6 = 4.8 um, và cứ 40 um có một cặp. Bao nhiêu cặp băng qua RAM? Các khe giữa các chân rộng bao nhiêu?

</details>

<details>
<summary>Lời giải</summary>

Khi cứ 40 um có một stripe thì không có con số nào như vậy.

RAM `u_ram_w` có 74 chân tín hiệu trên `met4` ở cạnh dưới, từ x = 75 đến x = 462 um trong khối của ta. Có hai khe lớn, một khe 48 um bên trái và một khe 80 um bên phải. Giữa chúng, từ x = 124 đến 380 um, khe lớn nhất là 7.5 um, còn phần lớn chỉ rộng 1 đến 6 um. Một cặp stripe cần 4.8 um cộng khoảng cách hai bên, tức khoảng 5.8 um. Vậy ở đó chỉ vài khe là đủ chỗ cho một cặp, mà có đến mười cặp băng qua RAM, tất cả theo cùng một nhịp. Chúng tôi đã dùng một script nhỏ thử mọi offset từ 0 đến 40 um, mỗi bước 0.1 um: ngay cả offset tốt nhất cũng gặp 6 chân.

Với ít stripe hơn thì được. Ở khoảng cách 100 um, offset 49.2 um không gặp chân nào. Chúng tôi đã kiểm tra bằng một lần chạy đầy đủ, và DRC bằng 0. Nhưng con số này chỉ đúng với RAM này, ở chỗ này. Chỉ cần có người dời RAM 1 um là nó lại sai. Blockage thì lúc nào cũng dùng được. Vì vậy nó là cách sửa tốt hơn.

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| phép kiểm tra báo `dangling wire` | Một đầu dây không dẫn đến đâu cả. `editTrim -nets {VPWR VGND}` cắt bỏ những đầu như vậy. |
| RAM không nối với lưới | Kiểm tra `globalNetConnect` ở bước 1. Tên các chân phải khớp. |

## Cần nhớ

- Ring, stripe, rail, via. Dây rộng ở các lớp trên cùng, dây mảnh ở chỗ các cổng.
- Kiểm tra các mối nối của lưới trước khi đặt cổng.
- Bộ đi dây không sửa được thứ mà nó không được phép dời.

Tiếp theo: [Bài 9, sụt áp](05_voltage_drop.md)
