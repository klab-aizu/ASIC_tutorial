<!-- en: f910e70 -->
# Thực hành: tìm năm lỗi DRC

Trong bài thực hành này, bạn nhận một layout có năm lỗi cài sẵn. Bạn tìm chúng trong KLayout, sửa, rồi chạy lại DRC cho đến khi sạch.

```bash
scripts/verify/lab.sh drc
GDS=$PWD/work/labs/drc.gds scripts/verify/run_drc.sh
```

```
Layout: work/labs/drc.gds
DRC_TOTAL 15
```

Năm lỗi cho ra 15 thông báo, vì Magic tách vài lỗi thành nhiều mảnh. Điều này bình thường. Một sai lầm có thể gây ra hàng nghìn thông báo, vậy hãy đếm theo quy tắc trước:

```bash
cut -f1,2 work/drc/drc.rpt
```

```
1	N-well spacing < 1.27um (nwell.2a)
2	Metal3 spacing < 0.3um (met3.2)
8	Metal2 overlap of via2 < 0.045um in one direction (via2.4a - via2.4)
3	Metal2 width < 0.14um (met2.1)
1	Metal2 minimum area < 0.0676um^2 (met2.6)
```

## Nhảy đến một lỗi

```bash
scripts/verify/view.sh work/labs/drc.gds drc edit
```

`drc` nạp danh sách lỗi, còn `edit` cho phép bạn sửa layout.

1. Mở Tools > Marker Browser.
2. Mở By Category. Mỗi quy tắc có một dòng.
3. Bấm vào dòng của met3, rồi bấm vào mục đầu tiên dưới Markers.

![Marker browser, và hai dây met3 quá gần nhau](../../04_verification/images/markers.png)

Cửa sổ nhảy đến chỗ đó, và đường viền đen cho biết quy tắc bị vi phạm ở đâu. Hãy ẩn những lớp bạn không cần, nếu không bạn chẳng thấy được mấy. Bấm đúp vào một lớp để ẩn nó. Ở đây bạn chỉ cần met3 (70/20).

Hai dây màu xanh nhạt cách nhau 0.2 µm. Hãy đo bằng thước. Quy tắc đòi 0.3 µm.

## Sửa lỗi

1. Bấm chọn dây dưới hoặc dây trên, rồi nhấn `q`. Một cửa sổ hiện các tọa độ của nó.
2. Sửa chúng để khoảng cách là 0.3 µm trở lên, rồi bấm OK.

Bạn cũng có thể kéo dây bằng chuột. Gõ số thì chính xác hơn.

Giờ hãy tự tìm và sửa các lỗi còn lại. Với mỗi lỗi, ghi lại ba điều: quy tắc nào, sai ở đâu, và bạn sẽ làm gì. Lỗi N-well là khó nhất.

![Khe hở trong N-well](../../04_verification/images/nwell_gap.png)

Hãy nhìn hàng chứa nó. Bên trái và bên phải khe hở là gì, và ở giữa đáng lẽ phải có gì?

Xong rồi thì lưu layout bằng File > Save As với tên `work/labs/drc_fixed.gds`, và kiểm tra:

```bash
GDS=$PWD/work/labs/drc_fixed.gds scripts/verify/run_drc.sh
```

Nếu con số chưa phải 0, hãy mở lại marker browser. Sửa một chỗ mà gây ra lỗi mới ngay bên cạnh là chuyện thường.

<details>
<summary>Lời giải</summary>

| Quy tắc | Ở đâu (µm) | Sai gì | Một cách sửa |
|---|---|---|---|
| met3.2 | 43, 320 | hai dây cách nhau 0.2 µm | dời dây trên lên 0.1 µm |
| met2.1 | 45, 300 | một dây rộng 0.10 µm | làm rộng 0.14 µm |
| met2.6 | 45, 360 | một mảnh 0.14 x 0.30 µm, 0.042 µm² | kéo dài đến 0.50 µm |
| via2.4 | 45, 340 | ô vuông met2 lớn đúng bằng via | làm thành 0.4 x 0.4 µm |
| nwell.2a | 41, 493 | thiếu một filler | đặt lại `sky130_fd_sc_hd__fill_2` tại 40.48, 491.98 |

Với filler, hãy chọn Instance trên thanh công cụ, nhập tên cell, rồi bấm vào gần khe hở. Sau đó chọn nó, nhấn `q`, và gõ đúng vị trí.

Với năm chỗ sửa này, chúng tôi được `DRC_TOTAL 0`.

</details>

## Lỗi N-well dạy ta điều gì

Không ai vẽ N-well của hàng này thành một mảnh liền. Mỗi cell mang theo phần của nó, và các phần nối liền vì các cell chạm nhau. Chỉ thiếu một filler rộng 0.92 µm là có một khe hở, và rail nguồn trên met1 cũng bị hở theo. Lệnh `addFiller` trong [bài đi dây](../03_place_and_route/06_routing.md) là để ngăn chuyện này.

Hãy chạy lại phép kiểm tra trên layout thật, để báo cáo thuộc về nó:

```bash
scripts/verify/run_drc.sh
```

Tiếp theo: [so layout với netlist](05_lvs.md)
