<!-- en: 8cae7b1 -->
# Bài 28: Lần kiểm tra timing cuối cùng

Học xong bài này, bạn kiểm tra được một layout đã hoàn chỉnh bằng một chương trình timing thứ hai, trong mọi corner, và có danh sách tất cả những gì phải sạch trước khi một layout được gửi đi.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1, PrimeTime và Library Compiler.

## 1. Vì sao phải kiểm tra lại?

Innovus đã tính timing rất nhiều lần. Nhưng Innovus cũng là chương trình làm ra layout, và một chương trình không nên tự chấm điểm cho mình. Nếu nó đọc sai một file thì nó sai ở cả hai vai. Vì vậy lần kiểm tra cuối, gọi là *signoff*, được làm bằng một chương trình khác. Ở đây là PrimeTime.

![File nào đi vào phép kiểm tra nào](../../07_project/images/signoff.svg)

*Hình 1. Ba file đi ra từ Innovus. Netlist và dây đi vào phép kiểm tra timing, layout đi vào DRC và LVS.*

Thông tin về dây nằm trong một file SPEF (*standard parasitic exchange format*). Nó có điện trở và điện dung của từng đoạn dây. Hãy xem một net:

```bash
grep -A15 -m1 "^\*D_NET" work/pnr/first/out/cold.spef
```

`*CAP` mở đầu danh sách tụ điện, `*RES` mở đầu danh sách điện trở. Những số có dấu sao là tên rút gọn, được giải thích ở đầu file.

> **Đoán trước:** có file SPEF cho `slow` và cho `cold`. Vì sao lại hai file? Dây thì vẫn là dây đó.

<details>
<summary>Trả lời</summary>

Điện trở của kim loại tăng theo nhiệt độ. Ở 100 độ, một sợi dây có điện trở cao hơn ở -40 độ.

</details>

## 2. Chạy thử

```bash
signoff.sh first
```

Lần đầu, script chuyển các thư viện sang định dạng của PrimeTime. Việc này mất khoảng 20 giây. Sau đó bạn thấy mỗi corner một dòng:

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        0.996      0.000        0                  0
cold   ss_n40C_1v60   cold        0.114      0.000        0                  0
fast   ff_n40C_1v95   cold        0.118      0.000        0                  0
```

- `slow` và `cold` kiểm tra setup, `fast` kiểm tra hold.
- `sum` cộng mọi slack âm lại, còn `failing` đếm những đường quá chậm hoặc quá nhanh.
- `nets without wire` phải bằng 0. Nếu không, file SPEF thuộc về một phiên bản khác của netlist, và mọi con số khác đều vô giá trị.

Lúc nào cũng hãy nhìn cột cuối trước.

Slack setup của Innovus là 0.070 ns, còn PrimeTime có 0.114 ns. Slack hold ở cả hai là 0.118 ns. Chênh 44 ps có tệ không? Hãy nhớ lại bài 16: Innovus có tính nhiễu xuyên âm, và khi không tính, nó được 0.091 ns. Script của ta không tính nhiễu xuyên âm. Phần còn lại, 23 ps, là 0.2% của đường. Hai chương trình khớp nhau đến mức này là dấu hiệu tốt.

> **Đoán trước:** corner lạnh tệ hơn corner nóng nhiều. Nhiều người chỉ kiểm tra corner nóng, vì "nóng thì chậm". Họ sẽ bỏ sót điều gì?

<details>
<summary>Trả lời</summary>

Ở corner nóng, slack gần 1 ns, nên mạch trông như còn dư dả. Ở corner lạnh, nó là 0.114 ns. Ở điện áp thấp, transistor của công nghệ này chậm đi khi lạnh, vì nó khó bật hơn. Hiện tượng này gọi là *temperature inversion*. Chỉ khi kiểm tra cả hai bạn mới biết được.

</details>

Hãy làm tương tự với khối của bạn ở bài 27. Đây là layout `ruse` của chúng tôi:

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        1.259      0.000        0                  0
cold   ss_n40C_1v60   cold        0.308      0.000        0                  0
fast   ff_n40C_1v95   cold        0.112      0.000        0                  0
```

Còn nếu bạn kiểm tra `r10`, layout đầu tiên của bộ đọc chữ số, PrimeTime tìm thấy ba đường lỗi với -0.048 ns. Cả hai chương trình đều đồng ý rằng nó chưa đủ tốt.

## 3. Đọc đường chậm nhất

```bash
signoff.sh path first cold
```

Hãy so nó với `pnr.sh path first`. Đó là cùng một đường, từ `p0_reg[3]` đến `s_reg[16]`. Thứ tự các dòng thì khác: PrimeTime hiện clock trước, rồi đến dữ liệu, rồi đến phần tính toán.

## 4. Không có hai transistor nào giống nhau

Mọi phép tính của ta đều dùng một con số cho mỗi loại cổng. Trên một con chip thật, hai cổng giống nhau ở hai chỗ khác nhau có tốc độ hơi khác nhau. Để an toàn, hãy làm phía chậm của mỗi phép kiểm tra chậm thêm một chút, và phía nhanh nhanh thêm một chút. Cách này gọi là *derating*:

![Derating](../../07_project/images/derate.svg)

*Hình 2. Với phép kiểm tra setup, clock đến FF1 và dữ liệu được tính muộn hơn 5%, còn clock đến FF2 sớm hơn 5%.*

Đoạn đường clock mà cả hai flip-flop dùng chung thì không thể vừa sớm vừa muộn cùng lúc. Chương trình tìm đoạn này và trả lại phần chênh lệch. Trong báo cáo, dòng đó tên là `clock reconvergence pessimism`. Trong cây của ta, `clk` kéo thẳng mọi buffer, nên không có đoạn nào chung và dòng này ghi 0.

```bash
signoff.sh first derate=2
signoff.sh first derate=5
```

| Derating | slow | cold | fast |
|---|---|---|---|
| 0% | 0.996 | 0.114 | 0.118 |
| 2% | 0.817 | -0.082, 3 đường | 0.109 |
| 5% | 0.548 | -0.375, 17 đường | 0.095 |

Với 5%, layout của ta không đủ nhanh. Điều đó không có nghĩa là nó hỏng. Nó có nghĩa là bạn phải biết nhà máy đòi khoảng dự phòng nào, và phải dùng nó ngay từ đầu. Khoảng dự phòng của ta là uncertainty 0.25 ns. Nếu bạn dùng thêm derating, có thể bạn đang tính cùng một rủi ro hai lần.

## Bài tập 1: nó chạy được ở tần số nào?

**Yêu cầu.** Với derating 5%, hãy tìm chu kỳ clock ngắn nhất mà layout `first` chạy được. Không sửa layout.

**Trước khi viết:** việc này có cần đến công cụ không?

**Hoàn thành khi** bạn có một chu kỳ tính bằng ns, một tần số tính bằng MHz, và đã kiểm tra lại bằng PrimeTime.

<details>
<summary>Gợi ý</summary>

Trong phép tính slack setup, chu kỳ xuất hiện đúng một lần. File constraint là `work/pnr/first/design.sdc`. Hãy làm trên một bản sao của lần chạy, để `first` giữ nguyên.

</details>

<details>
<summary>Lời giải</summary>

Slack là -0.375 ns, nên chu kỳ phải dài thêm 0.375 ns: 10.375 ns, tức 96.4 MHz. Các đường đến chân cũng có chu kỳ dài hơn, nên chúng không tệ đi.

```bash
cp -r work/pnr/first work/pnr/first_slower
sed -i 's/-period 10/-period 10.376/' work/pnr/first_slower/design.sdc
signoff.sh first_slower derate=5
```

Giờ slack ở corner lạnh là 0.001 ns, và không có đường nào lỗi. Slack hold vẫn là 0.095 ns, vì nó không phụ thuộc vào chu kỳ.

Trong thực tế, chip được phân loại đúng như vậy: cùng một layout được bán thành sản phẩm nhanh hơn hoặc chậm hơn, tùy kết quả đo.

</details>

## Bài tập 2: nhầm dây

**Yêu cầu.** Tìm xem PrimeTime nói gì nếu file SPEF thuộc về một layout khác.

**Trước khi chạy, hãy đoán:** có báo lỗi không?

**Chạy.**

```bash
cp -r work/pnr/first work/pnr/mixed
cp work/pnr/slow/out/*.spef work/pnr/mixed/out/
signoff.sh mixed
```

**Hoàn thành khi** bạn nói được trong một dự án thật thì làm sao nhận ra chuyện này.

<details>
<summary>Lời giải</summary>

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        1.049      0.000        0                119
cold   ss_n40C_1v60   cold        0.296      0.000        0                119
fast   ff_n40C_1v95   cold        0.106      0.000        0                119
```

Không có lỗi nào, chỉ có cảnh báo trong log. Không có đường nào thất bại. Slack setup thậm chí còn tốt hơn trước, 0.296 thay vì 0.114 ns! Có 119 net không có dây nào cả, nên chúng được tính như thể ngắn vô cùng. Các net còn lại đều có dây, nhưng một số dây đó thuộc về một layout khác.

Chỉ có cột cuối để lộ sai lầm. Vì vậy hãy nhìn nó trước tiên.

</details>

## 5. Danh sách

Trước khi một layout đến nhà máy, có người đi qua một danh sách như dưới đây rồi ký tên. Chữ signoff từ đó mà ra.

| Kiểm tra | Lệnh | Phải là |
|---|---|---|
| setup trong mọi corner chậm | `signoff.sh NAME` | không có đường lỗi |
| hold ở corner nhanh | `signoff.sh NAME` | không có đường lỗi |
| net nào cũng có dây của nó | `signoff.sh NAME`, cột cuối | 0 |
| thời gian cạnh lên và tải | `work/signoff/NAME/cold.limits` | không có dòng nào ghi `VIOLATED` |
| những đường không được kiểm tra | `work/signoff/NAME/cold.check` | mục nào cũng có lời giải thích |
| quy tắc thiết kế | `drc.sh NAME` | 0 |
| layout so với netlist | `lvs.sh NAME` | `Circuits match uniquely.` |
| antenna | `work/pnr/NAME/rpt/antenna.rpt` | `No Violations Found` |
| sụt áp | `ir_drop.sh NAME` | thấp hơn giới hạn của bạn |
| mật độ | `density.sh NAME` | trong giới hạn, hoặc có thỏa thuận với những người làm con chip |
| netlist so với code Verilog | kiểm tra tương đương (bài 24). Ta không có công cụ cho việc này | bằng nhau, hoặc một ghi chú rằng còn thiếu |

Hãy thử mục "những đường không được kiểm tra" với `first`. File nói rằng hai chân clock không có clock, `u_ram_w/clk1` và `u_ram_x/clk1`. Đó có phải là sai không?

<details>
<summary>Trả lời</summary>

Không. `clk1` thuộc về cổng thứ hai của RAM, mà ta không dùng. Trong netlist nó được nối với 0. Đó là một lời giải thích, và giờ bạn có thể ghi nó vào danh sách.

File còn cảnh báo rằng `clk` không có cell nào kéo. Điều đó cũng đúng: SDC của ta khai báo một cell kéo cho mọi đầu vào, trừ clock. Trong một con chip thật, phải có người nói cái gì kéo chân clock.

</details>

## Những gì quy trình của ta bỏ qua

Các phép kiểm tra của ta là thật, nhưng một công ty làm nhiều hơn. Nếu bạn đi tiếp trong nghề này, bạn sẽ gặp những thứ sau:

- DRC với file quy tắc của nhà máy trong Calibre hoặc Pegasus, thay cho các quy tắc trong Magic
- trích xuất dây bằng một chương trình như StarRC hoặc Quantus, nhìn vào hình dạng thật quanh từng sợi dây. Bảng của ta chỉ biết những dây có hàng xóm ở khoảng cách đều nhau.
- nhiễu xuyên âm trong signoff, và derating với giá trị riêng cho từng cổng
- sụt áp với dòng điện thật theo thời gian
- dây và pad quanh khối. Chương 6 của branch [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) hướng dẫn cách đặt một khối vào trong một vòng I/O pad.

## Cần nhớ

- Signoff dùng một chương trình khác với chương trình đã làm ra layout.
- Nhìn `nets without wire` trước khi nhìn slack.
- Kiểm tra cả nóng lẫn lạnh. Corner nào chậm hơn là tùy vào điện áp.
- Mục nào trong báo cáo cũng cần một cách sửa hoặc một lời giải thích.

Đây là bài cuối. Bạn bắt đầu với một netlist, và giờ bạn biến được nó thành layout, tìm ra nó sai ở đâu, và sửa được nó.

Quay lại [trang tổng quan](../../../README.vi.md)
