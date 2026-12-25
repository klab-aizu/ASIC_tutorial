<!-- en: 8cae7b1 -->
# Bài 21: DRC cho cả chip

Học xong bài này, bạn chạy được DRC trên một layout có một trăm nghìn hình, tìm được từng lỗi trong cửa sổ, và sửa được nó.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Chạy thử

```bash
drc.sh first
```

Sau khoảng nửa phút, bạn thấy `DRC_TOTAL 0`. Script làm ba việc:

1. KLayout bỏ phần bên trong các RAM. Chỉ còn lại đầu các dây của chúng. Transistor trong RAM được xếp sát hơn mức quy tắc bình thường cho phép. Nhà máy có quy tắc riêng cho chúng, và những người làm RAM đã kiểm tra rồi. Nếu ta kiểm tra lại bằng quy tắc bình thường, ta sẽ nhận hàng nghìn lỗi mà không phải lỗi.
2. Magic đọc layout và kiểm tra mọi quy tắc.
3. Các lỗi được ghi vào một file mà KLayout hiển thị được.

> **Đoán trước:** Innovus đã nói `No DRC violations` rồi. Magic còn tìm được gì mà Innovus không tìm được?

<details>
<summary>Trả lời</summary>

Mọi thứ bên dưới `li1`: well, diffusion, poly, tap. Innovus chỉ thấy các cell như những cái hộp. Ví dụ, thiếu một filler thì N-well có một khe hở, và Innovus chẳng bận tâm.

</details>

## 2. Một layout có lỗi

`lab.sh` tạo một bản sao layout của bạn rồi giấu lỗi vào đó:

```bash
lab.sh drc1
```

Nó in ra lệnh để kiểm tra. Hãy chạy lệnh đó:

```bash
drc.sh work/labs/drc1.gds dot4
```

```
8	Metal2 overlap of via2 < 0.045um in one direction (via2.4a - via2.4)
5	Metal3 overlap of via2 < 0.025um (met3.4)
5	Metal2 width < 0.14um (met2.1)
2	Metal3 spacing < 0.3um (met3.2)
1	N-well spacing < 1.27um (nwell.2a)
1	Metal1 minimum area < 0.083um^2 (met1.6)
DRC_TOTAL 22
```

(Các số của bạn có thể hơi khác, vì layout của bạn không giống hệt của chúng tôi.) Cột đầu là số chỗ được đánh dấu, không phải số lỗi. Chúng tôi chỉ tạo ra năm lỗi. Một lỗi có thể vi phạm hai quy tắc, và một lỗi dài thì nhận vài dấu.

## 3. Tìm chúng

Mở layout cùng với danh sách lỗi:

```bash
view.sh work/labs/drc1.gds drc edit
```

`edit` cho phép bạn sửa layout.

![Marker browser](../../05_drc/images/drc_markers.png)

*Hình 1. KLayout với marker browser.*

Nếu marker browser không tự mở, hãy chọn `Tools > Marker Browser` trong menu.

1. Ở phần bên trái, bấm vào một quy tắc. Phần giữa hiện các dấu của nó.
2. Bấm vào một dấu. Layout nhảy đến chỗ đó.
3. Khi mọi lớp đều hiện thì màu sắc rất rối. Hãy ẩn hết, rồi chỉ hiện những lớp mà quy tắc nhắc đến.
4. Quyết định xem nó thuộc nhóm nào (bài 20), và cách sửa nhỏ nhất là gì.

Hãy xử lý hết theo thứ tự này: trước tiên là những quy tắc có một hai dấu, sau đó mới đến những quy tắc khác.

## 4. Sửa

Trong KLayout, bạn cần ba công cụ:

| Việc | Cách làm |
|---|---|
| vẽ một hình chữ nhật | bấm vào lớp trong danh sách, rồi `Box` trên thanh công cụ, rồi bấm hai lần |
| dời một cạnh | chọn `Partial`, bấm vào cạnh, rồi bấm vào chỗ mới |
| xóa | chọn `Select`, bấm vào hình, nhấn `Delete` |

Muốn gõ đúng kích thước, hãy chọn một hình rồi nhấn `q`. Một cửa sổ hiện tọa độ các góc của nó, và bạn sửa được các con số.

Lưu kết quả bằng `File > Save As` với tên `work/labs/drc1_fixed.gds`, rồi kiểm tra lại:

```bash
drc.sh work/labs/drc1_fixed.gds dot4
```

> **Đoán trước:** bốn trong năm lỗi là những hình không nối với cái gì cả. Bạn sẽ làm gì với chúng?

<details>
<summary>Lời giải cho cả năm lỗi</summary>

Lệnh này in ra những gì script đã làm, kèm vị trí trong layout của bạn:

```bash
lab.sh answer drc1
```

| Lỗi | Quy tắc | Cách sửa |
|---|---|---|
| một dây `met2` rộng 0.10 um | met2.1 | làm rộng 0.14 um, hoặc xóa |
| hai dây `met3` cách nhau 0.20 um | met3.2 | dời một dây đi 0.10 um |
| `via2` quá sát mép kim loại | via2.4a, met3.4 | làm kim loại lớn ra |
| một mảnh `met1` quá nhỏ | met1.6 | kéo dài đến 0.60 um, hoặc xóa |
| thiếu một filler | nwell.2a | đặt cell đó lại |

Trong một layout thật, một hình không nối với gì luôn đáng để hỏi: nó từ đâu ra? Nếu không ai cần thì xóa đi.

Lỗi filler là thú vị nhất. Bạn nhìn thấy nó ngay trong cửa sổ: trong một hàng đầy cell có một khe hở 0.92 um. N-well ở bên trái và bên phải dừng lại ở khe hở, và hai phần đó quá gần nhau. Trong Innovus, cách sửa là `addFiller`. Trong KLayout, bạn có thể làm bằng tay:

1. Chọn `Edit > Mode > Instance`. Nếu bạn không thấy các tùy chọn cho instance mới, hãy nhấn `F3`.
2. Gõ tên cell, ở đây là `sky130_fd_sc_hd__fill_2`.
3. Bấm vào góc dưới trái của khe hở. Cell phải được xoay giống các hàng xóm. Nhấn `q` để chỉnh lại vị trí và hướng.

</details>

## Bài tập: ba lỗi khó hơn

**Yêu cầu.** Làm tương tự với lab thứ hai, `drc2`. Lần này, một trong các lỗi nằm ngay cạnh một tín hiệu.

**Quy tắc.** Đừng xem lời giải trước khi bạn có cách sửa cho từng lỗi. Sau khi sửa, DRC phải bằng 0.

**Trước khi bắt đầu:** một trong các lỗi này còn gây ra một vấn đề khác mà không quy tắc DRC nào mô tả trực tiếp. Hãy thử tìm xem đó là lỗi nào.

**File:** `work/labs/drc2_fixed.gds`

**Chạy.**

```bash
lab.sh drc2
drc.sh work/labs/drc2.gds dot4
view.sh work/labs/drc2.gds drc edit
```

**Hoàn thành khi** `drc.sh work/labs/drc2_fixed.gds dot4` in ra `DRC_TOTAL 0`.

<details>
<summary>Gợi ý</summary>

Lần này khe hở trong N-well rộng 0.46 um. Cell nào trong thư viện của ta chỉ rộng một site?

</details>

<details>
<summary>Lời giải</summary>

```
4	Metal2 spacing < 0.14um (met2.2)
1	via3 width < 0.32um (via3.1 + 2 * via3.4)
1	N-well spacing < 1.27um (nwell.2a)
DRC_TOTAL 6
```

- **met2.2:** Có người đã thêm một mảnh `met2` ngay cạnh một tín hiệu, cách 0.08 um thay vì 0.14. Nó không nối với gì, vậy hãy xóa nó.
- **via3.1:** Một `via3` có kích thước 0.15 x 0.20 um. Mọi via của lớp này phải đúng 0.20 x 0.20. Hãy vẽ lại nó với kích thước đúng.
- **nwell.2a:** Khe hở rộng đúng một site, 0.46 um. Ở đây thiếu một tap cell. Hãy đặt `sky130_fd_sc_hd__tapvpwrvgnd_1` vào khe hở, tại góc dưới trái và xoay giống các hàng xóm. Đây là lỗi nguy hiểm. Nếu bạn lấp khe hở bằng một `fill_1`, DRC lại vui vẻ như cũ. Nhưng các cổng ở gần mất đi một tap. Ở đây những tap khác vẫn đủ gần, nên không có thông báo nào về latch-up. Nếu thiếu thêm vài cái nữa, con chip có thể tự phá hủy nó.

DRC sạch chưa chắc là đã sửa đúng. Hãy hỏi xem trước đó ở đấy có gì.

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| hàng nghìn lỗi bên trong một RAM | Cell của RAM có tên khác với dự kiến, nên nó chưa được bỏ ra. |
| các dấu nằm sai chỗ | Bạn mở một file khác với file bạn đã kiểm tra. |
| KLayout không cho bạn vẽ | Bạn quên `edit`. |

## Cần nhớ

- Số dấu không phải là số lỗi.
- Bắt đầu với những quy tắc chỉ có vài dấu.
- Hãy tìm nguyên nhân, đừng tìm đường ngắn nhất về số 0.

Tiếp theo: [Bài 22, mật độ và fill](04_density.md)
