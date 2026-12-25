<!-- en: e60cc9f -->
# Bài 27: Làm đến khi sạch lỗi

Học xong bài này, bạn có một layout sạch của bộ đọc chữ số, và một báo cáo mà người khác làm theo được.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `r10` ở bài 26.

## 1. Cách làm việc

Bốn đường quá chậm, nhiều nhất là 0.059 ns. Bạn đã có một danh sách ý tưởng. Đến đây, sai lầm mà phần lớn mọi người mắc phải là đổi năm thứ cùng lúc. Nếu kết quả tốt hơn, họ không biết vì sao, mà nếu tệ hơn thì họ cũng không biết.

Vậy hãy làm thế này:

1. Chọn một ý tưởng và ghi lại điều bạn mong đợi.
2. Chỉ đổi đúng một thứ đó, trong một lần chạy mới có tên riêng.
3. So sánh bằng `pnr.sh table`.
4. Ghi lại kết quả, kể cả khi nó chẳng giúp gì.

Còn một điều bạn nên biết. Chạy lại cùng một bước với một khác biệt nhỏ xíu, slack cũng đổi 20 đến 50 ps (bạn đã thấy điều này ở bài 10). Một ý tưởng cho bạn 20 ps có thể chỉ là may. Một ý tưởng cho bạn 200 ps thì không.

## 2. Thực đơn

| Ý tưởng | Thiết lập | Bắt đầu từ |
|---|---|---|
| kích thước khác | `CORE_W=... CORE_H=...` | bước 1 |
| chú trọng hơn vào những chỗ đông | `CONGESTION=high` | `from=r10:3` |
| useful skew | `USEFUL_SKEW=yes` | `from=r10:4` |
| ít skew hơn | `TARGET_SKEW=0.05` | `from=r10:4` |
| sửa thêm một lần sau khi đi dây | làm bằng tay, xem bên dưới | bước 6 đã lưu |

Cách cuối cần vài lệnh trong Innovus:

```bash
pnr.sh open r10 6
```

```tcl
optDesign -postRoute -setup -hold
timeDesign -postRoute -outDir second -prefix second
exit
```

> **Đoán trước:** trong năm cách, bạn sẽ thử cách nào trước, và vì sao?

<details>
<summary>Trả lời</summary>

Không có một đáp án đúng duy nhất. Nhưng hãy xem mỗi cách tốn bao nhiêu. Sửa thêm một lần chỉ mất một phút và gần như không thay đổi gì trong layout, nên thử nó rất rẻ. Đổi kích thước mất năm phút và thay đổi mọi thứ. Thứ tự hợp lý là từ rẻ đến đắt.

</details>

## Bài tập 1: sửa timing

**Yêu cầu.** Tìm một lần chạy của bộ đọc chữ số không có lỗi setup và hold nào.

**Quy tắc.** Constraint và netlist giữ nguyên. Lõi tối đa 250 x 250 um.

**Trước khi chạy, hãy đoán:** lõi lớn hơn có giúp không? Bộ đi dây có thêm chỗ, nhưng dây lại dài ra.

**Hoàn thành khi** `pnr.sh report NAME` cho thấy ở dòng cuối có 0 đường quá chậm, cho cả setup và hold, và DRC sạch. Hãy giữ một bảng mọi lần chạy của bạn. Bạn cần nó cho báo cáo.

<details>
<summary>Gợi ý</summary>

Thử đổi kích thước theo cả hai hướng, nhỏ hơn và lớn hơn. Hãy chạy hai lần cùng lúc nếu phòng lab của bạn có đủ licence.

</details>

<details>
<summary>Lời giải</summary>

Các lần chạy của chúng tôi. Tất cả đều bắt đầu từ cùng một netlist, và `r10` là lần đầu:

```
run               setup ns   hold ns density %     wire um   cells    DRC
r10                 -0.059     0.112    54.599 118428.4400    2846      0
rslew               -0.059     0.112    54.599 118428.4400    2846      0
rcong                0.037     0.132    54.539 118870.3050    2846      0
r10b                 0.006     0.142    42.243 113037.1800    2867      0
r10m                 0.060     0.148    67.664 125025.9650    2851      3
ruse                 0.263     0.114    55.303 119780.2050    2843      0
```

| Lần chạy | Chúng tôi đã đổi gì | Chuyện gì xảy ra |
|---|---|---|
| `rslew` | `TARGET_SKEW=0.05` | Không gì cả, không một sợi dây nào đổi. Các clock gate giới hạn skew, và công cụ bỏ qua mong muốn đó. |
| `rcong` | `CONGESTION=high` | Sạch. Tốt hơn 0.096 ns, hơn mức nhiễu một chút. |
| `r10b` | 250 x 250 um | Sạch. Dây thậm chí còn ngắn lại, vì ít phải đi vòng. Nhưng chỉ còn dư 6 ps, mà diện tích lớn hơn 29%. |
| `r10m` | 200 x 200 um | Timing ổn, nhưng còn ba lỗi DRC. |
| `ruse` | `USEFUL_SKEW=yes` | Sạch, còn dư 0.263 ns. Kích thước vẫn như cũ. |

Sửa thêm một lần bằng tay cũng được. Trên bước 6 đã lưu của `r10`, slack đi từ -0.056 lên 0.013 ns trong một phút. Sau đó bạn vẫn phải làm bước 7.

Chúng tôi chọn `ruse`, và nó thắng cách biệt. Ở bài 13, useful skew chẳng giúp được gì. Ở đây thì có, nhờ các clock gate. Các tín hiệu enable của chúng phải đến sớm, còn những thanh ghi phía sau thì nhận clock muộn. Có nhiều chỗ một đường chậm nằm cạnh một đường nhanh. Vậy một thiết lập vô dụng ở khối này có thể là thiết lập tốt nhất ở khối sau. Vì thế hãy thử chứ đừng sưu tầm công thức.

```bash
pnr.sh run ruse design=reader USEFUL_SKEW=yes
```

</details>

## 3. Tất cả các phép kiểm tra

Giờ layout phải vượt qua mọi thứ. Thay `NAME` bằng tên lần chạy tốt nhất của bạn:

```bash
drc.sh NAME
lvs.sh NAME
ir_drop.sh NAME
cat work/pnr/NAME/rpt/antenna.rpt
```

> **Đoán trước:** trên cùng một diện tích, khối này cần nhiều dòng điện hơn `dot4` rất nhiều. Sụt áp sẽ lớn hơn hay nhỏ hơn?

<details>
<summary>Trả lời</summary>

Nhỏ hơn. Trên mỗi mm vuông, bộ đọc chữ số cần công suất gấp khoảng bốn lần `dot4`. Nhưng khối nhỏ đến mức tổng dòng điện chỉ là 1.55 mA, và quãng đường từ chân nguồn đến mỗi cổng rất ngắn. Chúng tôi được 1.16 mV, thấp hơn giới hạn 20 mV rất nhiều. Thứ quan trọng là dòng điện *và* khoảng cách.

</details>

Nếu có phép kiểm tra nào không sạch, hãy quay lại bài nói về nó. Nhớ thứ tự: tìm nguyên nhân trước, rồi sửa, rồi chạy lại *tất cả* các phép kiểm tra. Sửa timing có thể gây ra lỗi DRC, và ngược lại.

## Bài tập 2: báo cáo

**Yêu cầu.** Viết một trang về layout của bạn cho nhóm sẽ dùng khối này.

**Quy tắc.** Người khác phải làm lại được đúng layout đó từ báo cáo. Chỗ nào dùng được con số thì đừng dùng tính từ.

**File:** `work/report.md`

Báo cáo cần có:

1. kích thước khối và mật độ cell
2. lệnh chính xác của lần chạy cuối cùng
3. một bảng: slack setup và hold, DRC, LVS, antenna, sụt áp
4. bảng các lần chạy khác của bạn, mỗi lần một câu: bạn đã mong đợi gì và chuyện gì đã xảy ra
5. bạn sẽ làm gì tiếp nếu có thêm một tuần

**Hoàn thành khi** một người khác, hoặc chính bạn hai tuần sau, trả lời được câu hỏi này chỉ từ báo cáo: vì sao lõi có kích thước như vậy?

<details>
<summary>Lời giải: báo cáo của chúng tôi</summary>

**Bộ đọc chữ số, layout `ruse`**

Lõi là 220 x 220 um, cả khối kể cả ring nguồn là 252 x 252 um. Mật độ cell là 55%. Chúng tôi chọn kích thước này vì ở 200 x 200 um (68%), sau khi đi dây vẫn còn ba lỗi chập mạch và khoảng cách.

Lệnh: `pnr.sh run ruse design=reader USEFUL_SKEW=yes`

| Kiểm tra | Kết quả |
|---|---|
| Setup, Innovus | 0.263 ns, không có đường lỗi |
| Hold, Innovus | 0.114 ns, không có đường lỗi |
| DRC, Innovus và Magic | 0 |
| LVS | Circuits match uniquely |
| Antenna | không có lỗi |
| Sụt áp | 1.16 mV |

Nếu có thêm một tuần, chúng tôi sẽ thử 210 x 210 um với useful skew.

</details>

## Bài tập 3: nhỏ hơn nữa

**Yêu cầu.** Nếu còn thời gian, hãy tìm lõi nhỏ nhất mà vẫn vượt qua mọi phép kiểm tra.

**Trước khi chạy, hãy đoán:** đến mật độ nào thì không chạy được nữa? Cái gì thất bại trước, timing hay đi dây?

**Hoàn thành khi** bạn có một kích thước chạy được, một kích thước không chạy được, và lý do.

<details>
<summary>Lời giải</summary>

Ở 200 x 200 um với các thiết lập bình thường, timing sạch nhưng còn ba lỗi DRC: hai chỗ chập mạch và một lỗi khoảng cách giữa các dây tín hiệu. Mật độ là 68%. Vậy ở đây việc đi dây thất bại trước, và bộ đi dây lấy timing ra để trả giá: trước lần sửa cuối, slack xấu nhất là -4.703 ns.

Giới hạn nằm đâu đó giữa 200 và 220 um. Chúng tôi chưa đi tìm, nên con số của bạn có thể là con số đầu tiên.

</details>

## Cần nhớ

- Mỗi lần chạy chỉ đổi một thứ, và lần nào cũng ghi chép.
- Bắt đầu từ những ý tưởng rẻ.
- Sau mỗi lần sửa, chạy lại mọi phép kiểm tra.
- Kết quả mà không ai lặp lại được thì không phải là kết quả.

Tiếp theo: [Bài 28, lần kiểm tra timing cuối cùng](03_signoff.md)
