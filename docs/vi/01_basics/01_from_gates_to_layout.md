<!-- en: 8cae7b1 -->
# Bài 1: Từ các cổng đến layout

Học xong bài này, bạn đã biến một netlist thành layout hoàn chỉnh một lần, từ đầu đến cuối. Bạn chưa cần hiểu hết các bước. Phần còn lại của khóa học sẽ đi qua từng bước một.

> **Trước khi bắt đầu:** làm xong phần [cài đặt](../00_setup/01_setup.md). Trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`.

## 1. Còn thiếu gì?

Sau bước tổng hợp, bạn có một danh sách các cổng và các kết nối giữa chúng. Nhà máy không làm ra chip từ đó được. Họ cần các bản vẽ, mỗi lớp của chip một bản, với hàng triệu hình chữ nhật. *Backend* là phần việc tạo ra những bản vẽ này.

![Con đường từ netlist đến layout](../../01_basics/images/flow.svg)

*Hình 1. Khóa học đi theo hình này từ trên xuống dưới.*

Trên đường đi có bốn câu hỏi:

1. Mỗi cổng nằm ở đâu? Các RAM nằm ở đâu?
2. Làm sao để cổng nào cũng có điện áp nguồn?
3. Mỗi sợi dây đi đường nào?
4. Kết quả có đủ nhanh không, có làm ra được không, và nó có còn là mạch của ta không?

Một chương trình, *Innovus* của Cadence, lo ba câu đầu. Các chương trình khác kiểm tra lại việc nó làm.

## 2. Mạch của ta

`dot4` đọc hai dãy số từ hai RAM, nhân chúng theo từng cặp, rồi cộng các tích lại. Nó có 1467 cổng và hai RAM 1 KB. Nó đủ nhỏ để chạy xong trong vài phút, mà vẫn có đủ những vấn đề của một mạch lớn.

Nếu muốn xem code Verilog, hãy mở `design/dot4/rtl/dot4.v`. Làm backend thì không cần đến nó.

## 3. Chạy tất cả một lần

Cho chạy cả quy trình. `first` là tên của lần chạy, bạn đặt tên nào cũng được. Khóa học này dùng `first` làm mốc để so sánh mọi thứ.

```bash
pnr.sh run first
```

Script khởi động Innovus không có cửa sổ và in một dòng sau mỗi bước. Hãy để ý thời gian:

```
  1_import        6 s
  2_floorplan     2 s
  3_power         3 s
  4_place        65 s
  5_clock        85 s
  6_route        54 s
  7_finish        8 s
first:
  1_import        setup slack   0.563 ns (0 paths too slow)   hold slack       - ns (-)
  4_place         setup slack   0.001 ns (0 paths too slow)   hold slack       - ns (-)
  5_clock         setup slack   0.101 ns (0 paths too slow)   hold slack   0.127 ns (0)
  6_route_before  setup slack   0.070 ns (0 paths too slow)   hold slack   0.118 ns (0)
  7_finish        setup slack   0.070 ns (0 paths too slow)   hold slack   0.118 ns (0)
  DRC: No DRC violations were found   antenna: No Violations Found
```

![Mỗi bước thêm vào những gì](../../01_basics/images/steps.svg)

*Hình 2. Các bước, lần lượt từng bước một. Lúc đầu các cell và RAM chưa có chỗ. Cuối cùng, mọi thứ đã được nối.*

| Bước | Chuyện gì xảy ra | Bài |
|---|---|---|
| 1 import | đọc mọi file | 2, 3 |
| 2 floorplan | kích thước của khối, chỗ cho RAM và chân | 5 đến 7 |
| 3 power | dây rộng cho điện áp nguồn | 8, 9 |
| 4 place | chỗ cho từng cell | 10, 11 |
| 5 clock | cây buffer cho clock | 12 đến 14 |
| 6 route | mọi dây còn lại | 15, 16 |
| 7 finish | lấp các khe trống, kiểm tra, ghi file | 17, 18, 22 |

## 4. Đọc bản tóm tắt

Các dòng cuối so sánh timing sau mỗi bước. *Slack* là thời gian còn dư. Nếu đường chậm nhất cần 9.8 ns mà clock cho 10 ns thì slack là 0.2 ns. Slack âm nghĩa là mạch quá chậm.

![Setup và hold](../../01_basics/images/setup_hold.svg)

*Hình 3. (a) Setup: dữ liệu phải đến trước cạnh clock kế tiếp. (b) Hold: sau cạnh clock, nó không được thay đổi quá sớm.*

> **Đoán trước:** hãy xem slack setup sau bước 1 và sau bước 7. Vì sao nó thay đổi nhiều vậy, dù các cổng vẫn thế?

<details>
<summary>Trả lời</summary>

Sau bước 1, chưa có gì được đặt vào chỗ, nên Innovus không biết dây dài bao nhiêu. Nó dùng một ước lượng đơn giản. Qua mỗi bước, nó biết nhiều hơn: đầu tiên là vị trí, rồi đến clock thật, rồi đến dây thật. Xen vào giữa, nó còn sửa những đường quá chậm bằng cổng khỏe hơn và buffer thêm vào.

</details>

## 5. Xem kết quả

Mở layout trong Innovus:

```bash
pnr.sh open first
```

1. Chờ đến khi hiện ra cửa sổ có layout bên trong. Mất khoảng 20 giây.
2. Nhấn `f` để thấy toàn bộ.
3. Phóng to: giữ nút chuột phải và kéo một khung quanh một vùng nhỏ giữa hai RAM. Làm lại vài lần cho đến khi bạn thấy từng sợi dây.
4. Bấm vào một sợi dây. Tên của nó hiện ở dòng dưới cùng. Nhấn `q` để xem thuộc tính.
5. Nhấn `f` để quay lại.

![Layout hoàn chỉnh](../../01_basics/images/first_full.png)

*Hình 4. `dot4` trong Innovus. Hai RAM chiếm phần lớn diện tích. Mọi cổng đều nằm trong kênh ở giữa.*

![Kênh ở giữa, phóng to](../../01_basics/images/first_zoom.png)

*Hình 5. Một góc nhỏ của kênh. Mỗi màu là một lớp.*

Đóng Innovus bằng cách gõ `exit` vào terminal mà bạn đã dùng để mở nó.

Bây giờ mở cũng thứ đó trong KLayout. Đây chính là file sẽ gửi cho nhà máy:

```bash
view.sh first
```

Nếu KLayout hỏi có hiện mọi mức không, trả lời `Yes`. Nhấn `F2` để vừa cửa sổ, rồi `*` để hiện mọi mức. Giờ bạn nhìn được cả bên trong các cell, đến tận transistor. Innovus chưa bao giờ thấy những thứ đó. Nó chỉ làm việc với đường viền, còn phần ruột được thêm vào khi nó ghi file.

## 6. Hai phép kiểm tra cuối

Thứ nhất: bản vẽ có theo đúng quy tắc của nhà máy không? Phép kiểm tra này gọi là *DRC* (design rule check). Mất khoảng nửa phút:

```bash
drc.sh first
```

```
DRC_TOTAL 0
```

Thứ hai: đó có còn là mạch của ta không? Để biết, một chương trình đọc bản vẽ, tìm các transistor và dây trong đó, rồi so với netlist. Việc này gọi là *LVS* (layout versus schematic). Mất khoảng một phút:

```bash
lvs.sh first
```

Ở cuối, bạn phải thấy `Final result: Circuits match uniquely.`

Giờ bạn đã có một layout có thể đem đi sản xuất. Từ đây trở đi, ta sẽ tháo nó ra xem.

## Bài tập: lần chạy thứ hai

**Yêu cầu.** Cho clock chậm lại rồi xem có gì thay đổi. Chạy quy trình với chu kỳ 14 ns, rồi so hai lần chạy.

**Quy tắc.** Đừng sửa file nào. Mọi thiết lập của quy trình đều đổi được ngay trên dòng lệnh. Danh sách nằm trong `scripts/flow/settings.tcl`.

**Trước khi chạy, hãy đoán:** khối có nhỏ lại không? Có ít cell hơn không? Dây có ngắn hơn không?

**Chạy.**

```bash
pnr.sh run slow PERIOD=14
pnr.sh table first slow
```

Các cột của bảng:

| Cột | Ý nghĩa |
|---|---|
| `setup ns`, `hold ns` | slack xấu nhất ở cuối |
| `density %` | phần diện tích lõi bị cổng và RAM che phủ |
| `wire um` | tổng chiều dài của mọi dây tín hiệu |
| `cells` | số cổng |
| `DRC` | số lỗi quy tắc thiết kế mà Innovus thấy |

**Hoàn thành khi** bạn có bảng đó và một lời giải thích cho từng cột.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
slow                 3.078     0.141    77.025  53162.4800    1608      0
```

- Slack setup tăng từ 0.07 lên 3.08 ns, vì mỗi chu kỳ có thêm 4 ns.
- Slack hold không đi theo chu kỳ clock. Thay đổi nhỏ kia là do vị trí khác và dây khác.
- Số cell và chiều dài dây gần như giữ nguyên. Netlist được làm cho 10 ns, và Innovus chỉ thêm vào chứ không bớt. Clock chậm hơn không khiến nó bỏ cổng nào đi. Muốn mạch nhỏ hơn, bạn phải bắt đầu lại từ bước tổng hợp.
- Công suất không có trong bảng, nhưng có trong `work/pnr/slow/rpt/power.rpt`. Nó giảm từ 6.26 xuống 4.46 mW, vì mọi thứ chuyển mạch ít hơn.

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| `Run: source scripts/setup/env.sh` | Bạn đã mở terminal mới. Nạp lại các thiết lập. |
| `Innovus stopped` | Xem các dòng cuối của `work/pnr/first/run.out`. Thường là do hết license trống, hoặc ổ đĩa đầy. |
| `cannot open display` | Terminal không nối với màn hình nào. Dùng VNC hoặc `ssh -X`. |
| cửa sổ trống trơn | nhấn `f` |

## Cần nhớ

- Backend biến một netlist thành các bản vẽ cho nhà máy.
- Innovus chỉ biết đường viền và chân của các cell.
- Slack là thời gian còn dư. Nó phải từ 0 trở lên.
- DRC: có làm ra được không? LVS: có đúng là mạch của ta không?

Tiếp theo: [Bài 2, các file](02_the_files.md)
