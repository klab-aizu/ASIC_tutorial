<!-- en: e60cc9f -->
# Bài 20: Các nhóm quy tắc thiết kế

Học xong bài này, bạn đọc được thông báo của một lỗi DRC, biết đó là loại vấn đề gì, và biết cách sửa thường dùng.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bài này chỉ cần các công cụ miễn phí.

SKY130 có vài trăm quy tắc thiết kế. Không ai thuộc hết, và bạn cũng không cần thuộc. Gần như tất cả đều thuộc về vài nhóm, và mỗi nhóm có một lý do và một cách sửa.

## 1. Vì sao có quy tắc?

Người ta làm chip bằng cách chiếu các hình lên wafer bằng ánh sáng rồi khắc. Ánh sáng làm nhòe các hình nhỏ, các lớp không bao giờ chồng lên nhau thật chính xác, và bước khắc nào cũng ăn mòn nhiều hơn hoặc ít hơn dự tính một chút. Các quy tắc chừa đủ chỗ cho những sai lệch này. Vi phạm một quy tắc thì chip có thể vẫn chạy, nhưng không phải lần nào cũng chạy.

![Năm loại quy tắc](../../05_drc/images/drc_rules.svg)

*Hình 1. (a) Độ rộng. (b) Khoảng cách. (c) Enclosure: kim loại phải lớn hơn via. (d) Diện tích. (e) Khoảng cách giữa các N-well.*

| Nhóm | Đòi hỏi gì | Nếu không có thì sao | Cách sửa thường dùng |
|---|---|---|---|
| width (độ rộng) | hình phải đủ rộng | dây bị đứt | làm rộng ra |
| space (khoảng cách) | hai hình phải đủ xa nhau | chúng chạm nhau | dời một hình, hoặc nối liền nếu cùng một net |
| enclosure (phần bao) | kim loại phải phủ ra ngoài contact | contact trượt khỏi kim loại | làm kim loại lớn ra |
| extension (phần nhô ra) | gate phải nhô ra ngoài diffusion | transistor không bao giờ tắt | kéo dài poly |
| area (diện tích) | hình không được quá nhỏ | nó bong ra | kéo dài hình |
| exact size (đúng kích thước) | mọi via có cùng kích thước | kim loại không lấp đầy lỗ | dùng via của thư viện |
| latch-up | có một tap đủ gần | chip có thể tự làm chập nguồn của nó | thêm một tap cell |
| density (mật độ) | chỗ nào cũng đủ kim loại, nhưng không quá nhiều | bề mặt không phẳng | metal fill (bài 22) |

## 2. Lần lượt vi phạm từng quy tắc

Chúng tôi đã vẽ sẵn một hình có sáu lỗi, xếp lần lượt từ trái sang phải. Hãy dựng rồi mở nó:

```bash
draw.sh rules labs/20_rules/rules.tcl
```

![Sáu hình vẽ nhỏ](../../05_drc/images/magic_rules.png)

*Hình 2. Sáu hình vẽ. Các chấm trắng đánh dấu lỗi.*

Đi từ trái sang phải. Với mỗi hình:

1. Dùng chuột trái và chuột phải đặt hộp bao quanh nó. Chừa ra một ít ở mọi phía.
2. Gõ `drc why` vào console.
3. Quyết định xem nó thuộc nhóm nào.
4. Nói bạn sẽ sửa gì, trước khi xem lời giải.

> **Đoán trước:** một trong sáu hình có hai thông báo, vì quy tắc đó có hai phần. Hình nào?

<details>
<summary>Trả lời</summary>

| Hình | Thông báo | Nhóm | Cách sửa |
|---|---|---|---|
| 1 | `Metal1 width < 0.14um (met1.1)` | độ rộng | rộng 0.14 um thay vì 0.10 |
| 2 | `Metal1 spacing < 0.14um (met1.2)` | khoảng cách | dời một hình đi 0.04 um |
| 3 | `Metal1 overlap of local interconnect contact < 0.03um (met1.4)` và `< 0.06um in one direction (met1.5)` | enclosure | kim loại lớn thêm 0.03 um ở hai phía, 0.06 um ở hai phía còn lại |
| 4 | `Metal1 minimum area < 0.083um^2 (met1.6)` | diện tích | dài 0.42 um thay vì 0.2 |
| 5 | `poly overhang of transistor < 0.13um (poly.8)` | extension | poly nhô ra ngoài diffusion 0.13 um |
| 6 | `poly spacing to Diffusion < 0.075um (poly.4)` | khoảng cách, giữa hai lớp | dời poly đi 0.055 um |

Hình thứ ba là đáp án của câu hỏi. Kim loại được phép sát ở hai phía nếu nó phủ ra xa hơn ở hai phía kia. Nhiều quy tắc enclosure hoạt động như vậy, vì thường thì dây nào cũng chạy tiếp theo một hướng.

Còn một lỗi nữa. Trong lúc bạn vẽ, Magic chỉ kiểm tra những quy tắc nhanh. Phép kiểm tra đầy đủ là `draw.sh check rules`, và nó còn báo `N-diff distance to P-tap must be < 15.0um (LU.2)`. Đó là quy tắc latch-up: chúng tôi đã vẽ diffusion mà không có tap nào.

</details>

Phần trong ngoặc là số hiệu của quy tắc. Bạn có thể tra nó trong [tài liệu của SKY130](https://skywater-pdk.readthedocs.io/en/main/rules/periphery.html), nơi quy tắc nào cũng có một hình nhỏ.

## 3. Những gì bộ đi dây không thể biết

Innovus biết quy tắc cho kim loại và via từ LEF công nghệ. Nó không biết gì về poly, diffusion và well, vì nó không bao giờ thấy chúng. Từ đó sinh ra hai loại lỗi:

- Nếu hai cell cạnh nhau để lại một khe hở trong N-well, Innovus không nhận ra.
- Nếu ở gần không có tap cell nào, Innovus cũng không nhận ra.

Vì vậy luôn có một phép kiểm tra thứ hai với đủ mọi lớp. Ta làm bằng Magic, các công ty làm bằng Calibre hoặc Pegasus. Magic biết phần lớn các quy tắc, nhưng không phải tất cả. Với một con chip thật, tiếng nói cuối cùng thuộc về chương trình mà nhà máy chấp nhận.

## Bài tập 1: sửa sáu hình vẽ

**Yêu cầu.** Chép file có sáu hình vẽ, rồi sửa các con số cho đến khi DRC không còn lỗi nào.

**Quy tắc.** Sửa càng ít càng tốt. Không xóa hình nào. Với thông báo latch-up, hãy thêm một tap.

**Trước khi viết:** một dây rộng 0.20 um phải dài bao nhiêu để có diện tích 0.083 um vuông?

**File:** `work/draw/fixed.tcl`

**Chạy.**

```bash
cp labs/20_rules/rules.tcl work/draw/fixed.tcl
draw.sh fixed work/draw/fixed.tcl
draw.sh check fixed
```

**Hoàn thành khi** bạn thấy `DRC: total: 0`.

<details>
<summary>Gợi ý</summary>

Tap giống như trong cổng đảo: một mảnh `psubdiff` với một `psubdiffcont` và `li` ở trên. Đặt nó giữa hình 5 và hình 6. Ở đó, nó đủ gần cả hai.

</details>

<details>
<summary>Lời giải</summary>

File đầy đủ là `labs/20_rules/fixed.tcl`. Đây là những dòng đã thay đổi:

```tcl
rect met1 0.0 0.0 0.14 2.0                    ;# 1: wider
rect met1 3.34 0.0 3.54 2.0                   ;# 2: moved to the right
rect met1 5.97 0.54 6.20 1.2                  ;# 3: 0.03 left and right, 0.06 below
rect met1 8.0 0.0 8.20 0.42                   ;# 4: 0.20 x 0.42 = 0.084
rect poly 10.4 -0.13 10.55 0.75               ;# 5: longer below
rect poly 13.675 0.0 13.855 1.0               ;# 6: 0.075 away
rect psubdiff 11.8 0.0 12.3 0.6               ;# the tap
rect psubdiffcont 11.965 0.215 12.135 0.385
rect li 11.965 0.1 12.135 0.5
```

</details>

## Bài tập 2: những quy tắc nhìn thấy được

**Yêu cầu.** Xem lại cổng đảo của bạn ở bài 19. Với mỗi nhóm sau, hãy tìm một chỗ mà bạn đã tuân theo quy tắc mà không biết: độ rộng, khoảng cách, enclosure, extension.

**Quy tắc.** Đo trong Magic: đặt hộp từ cạnh này sang cạnh kia rồi gõ `box`. Console in ra kích thước của nó.

**Hoàn thành khi** bạn có bốn chỗ, mỗi chỗ kèm con số đo được và con số nhỏ nhất được phép.

<details>
<summary>Gợi ý</summary>

Muốn tìm giới hạn thì hãy làm cho nó tệ đi. Sửa hình vẽ từng chút một cho đến khi `drc why` hiện con số.

</details>

<details>
<summary>Lời giải</summary>

Một đáp án có thể là:

| Nhóm | Chỗ | Của ta | Được phép |
|---|---|---|---|
| độ rộng | dải poly | 0.15 um | 0.15 um |
| khoảng cách | dây của A và Y trên `li1` | 0.36 um | 0.17 um |
| enclosure | N-well quanh diffusion loại p, cạnh dưới | 0.25 um | 0.18 um |
| extension | poly nhô ra ngoài diffusion của NMOS | 0.15 um | 0.13 um |

</details>

## Cần nhớ

- Các nhóm: độ rộng, khoảng cách, enclosure, extension, diện tích, đúng kích thước, latch-up, mật độ.
- Hãy đọc con số trong thông báo. Nó cho biết phải sửa gì và sửa bao nhiêu.
- Innovus chỉ kiểm tra kim loại và via. Phép kiểm tra mọi lớp phải do một công cụ khác làm.

Tiếp theo: [Bài 21, DRC cho cả chip](03_drc_chip.md)
