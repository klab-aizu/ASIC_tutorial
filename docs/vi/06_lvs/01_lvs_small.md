<!-- en: 73158c4 -->
# Bài 23: LVS cho một cell nhỏ

Học xong bài này, bạn biết một chương trình LVS làm gì, và đọc báo cáo của nó là tìm được lỗi trong một layout có hai transistor.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bài này chỉ cần các công cụ miễn phí. Bạn cần cổng đảo ở [bài 19](../05_drc/01_draw_a_cell.md).

DRC hỏi layout có sản xuất được không. *LVS* (layout versus schematic) hỏi nó có đúng là mạch cần làm không. Một layout có thể theo đúng mọi quy tắc mà vẫn làm một việc hoàn toàn khác.

## 1. Nó hoạt động thế nào

![Các bước của LVS](../../06_lvs/images/lvs_flow.svg)

*Hình 1. Một chương trình tìm ra mạch từ hình vẽ, chương trình kia so nó với netlist.*

**Bước 1, trích xuất (extraction).** Magic tìm những chỗ poly cắt ngang diffusion. Mỗi chỗ là một transistor. Những hình chạm nhau thì thuộc cùng một net. Kết quả là một mạch ở dạng file văn bản.

**Bước 2, so sánh.** Giờ Netgen có hai mạch, một từ layout và một từ netlist. Tên thì khác nhau, vì layout gần như không có tên nào. Vậy nên nó so cấu trúc:

![Hai mạch với những cái tên khác nhau](../../06_lvs/images/graph_match.svg)

*Hình 2. Tên không khớp, nhưng các mối nối thì khớp. Đây là cùng một mạch.*

Nó xếp mọi net vào các nhóm: "nối với hai PMOS và một NMOS", và cứ thế. Rồi nó dùng thông tin về các hàng xóm để chia nhóm nhỏ dần, cho đến khi mỗi net có đúng một bạn ghép đôi, hoặc cho đến khi còn vài net không có ai để ghép.

## 2. Một cell sạch

Hãy dựng cổng đảo nếu bạn chưa có, rồi xem mạch mà Magic tìm thấy trong đó:

```bash
NOWINDOW=1 draw.sh inverter labs/19_draw/inverter.tcl
draw.sh check inverter labs/19_draw/inverter.spice
grep -A4 "subckt" work/lvs/inverter/layout.spice
```

Có hai dòng bắt đầu bằng `X`, mỗi transistor một dòng. Sau tên là bốn mối nối: drain, gate, source, và phần bulk bên dưới transistor. Tiếp theo là loại và kích thước:

```
X0 Y A VGND VGND sky130_fd_pr__nfet_01v8 ... w=0.65 l=0.15
X1 Y A VPWR VPWR sky130_fd_pr__pfet_01v8 ... w=1 l=0.15
```

(Các dòng của bạn có thêm vài con số nữa, còn drain và source có thể đổi chỗ cho nhau. Như vậy vẫn được, vì transistor thì đối xứng.)

## 3. Năm cổng đảo bị lỗi

Giờ mới đến việc thật. Chúng tôi đã làm năm cổng đảo, mỗi cái có một lỗi. Bốn trong số đó có DRC sạch hoàn toàn. Dựng và kiểm tra cái đầu tiên:

```bash
NOWINDOW=1 draw.sh inv1 labs/23_lvs_small/inv1.tcl
draw.sh check inv1 labs/19_draw/inverter.spice
```

Rồi cứ làm theo trình tự này:

1. Đọc DRC và dòng cuối của LVS.
2. Xem mạch tìm được, và so nó với các dòng ở mục 2: `grep "^X" work/lvs/inv1/layout.spice`
3. Nói xem sai ở đâu, trước khi nhìn layout.
4. Mở layout và tìm chỗ sai: `draw.sh inv1`

Làm như vậy cho `inv1` đến `inv5`.

> **Đoán trước:** bạn nghĩ ra được những lỗi nào trong một cổng đảo mà không vi phạm quy tắc thiết kế? Hãy thử nêu ba lỗi.

<details>
<summary>Trả lời: inv1</summary>

`DRC: 1 x All nwells must contain metal-connected N+ taps (nwell.4)`, kèm hai thông báo về một tap ở quá xa, và `Netlists do not match`.

Thiếu tap của N-well. Trong mạch, mối nối cuối của PMOS không phải là `VPWR` mà là một net riêng, `w_0_510#`. Magic tự đặt những cái tên như vậy cho các net không có nhãn. Well không được nối với nguồn. Trong năm cái, chỉ có lỗi này là DRC cũng nhận ra.

</details>

<details>
<summary>Trả lời: inv2</summary>

DRC sạch. `Top level cell failed pin matching`.

Hai chân nguồn bị đổi chỗ. Mạch bên trong là một cổng đảo hoàn hảo, nhưng chân tên `VPWR` lại nối với NMOS. Trên một con chip, cell này sẽ làm chập nguồn. Tên của các chân cũng là một phần của mạch.

</details>

<details>
<summary>Trả lời: inv3</summary>

DRC sạch. `The following cells had property errors`.

Các mối nối đều đúng, nhưng một transistor sai kích thước: NMOS có W = 0.42 um thay vì 0.65. Trong báo cáo `work/lvs/inv3/lvs.rpt` có dòng `w circuit1: 0.42   circuit2: 0.65   (delta=43%, cutoff=1%)`. Cổng đảo này vẫn chạy, nhưng cạnh xuống của nó chậm hơn mọi người nghĩ. Phép tính timing sẽ sai.

</details>

<details>
<summary>Trả lời: inv4</summary>

DRC sạch. `Netlists do not match`.

Dây của đầu ra bị đứt. Drain của PMOS và drain của NMOS nằm trên hai net khác nhau, nên mạch có nhiều hơn netlist một net, `a_190_560#`. Hở mạch luôn làm tăng thêm một net.

</details>

<details>
<summary>Trả lời: inv5</summary>

DRC sạch. `Top level cell failed pin matching`.

A và Y bị nối với nhau bằng một mảnh `li`. Trong mạch, cả hai transistor có Y vừa làm gate vừa làm drain, còn A thì biến mất. Chập mạch luôn làm mất đi một net.

</details>

## 4. Quy luật

![Bốn loại lỗi](../../06_lvs/images/lvs_mismatch.svg)

*Hình 3. Bốn loại lỗi. Chỉ cần số net là đã biết đó là loại nào.*

| Số net trong layout | Số linh kiện trong layout | Loại lỗi |
|---|---|---|
| nhiều hơn | bằng nhau | hở mạch |
| ít hơn | bằng nhau | chập mạch |
| bằng nhau | bằng nhau | hai net bị đổi chỗ, hoặc một chân sai tên |
| | khác nhau | thiếu một cell, thừa một cell, hoặc cell sai loại |

Hãy nhớ bảng này. Trên một con chip có một triệu cổng, đây là thứ đầu tiên bạn nhìn vào.

## Bài tập: tự làm một lỗi

**Yêu cầu.** Làm một cổng NAND bị lỗi để đố một người khác. Nó phải có DRC sạch và LVS thất bại, và lỗi đó không được là một trong năm lỗi ở trên.

**Quy tắc.** Sửa nhiều nhất hai dòng của `labs/19_draw/nand2.tcl`.

**Trước khi viết:** cổng NAND có những thứ mà cổng đảo không có: hai đầu vào, và các transistor mắc nối tiếp.

**File:** `work/draw/nand_bad.tcl`

**Chạy.**

```bash
cp labs/19_draw/nand2.tcl work/draw/nand_bad.tcl
NOWINDOW=1 draw.sh nand_bad work/draw/nand_bad.tcl
draw.sh check nand_bad labs/19_draw/nand2.spice
```

**Hoàn thành khi** DRC là 0, LVS thất bại, và người kia đã tìm ra lỗi.

<details>
<summary>Lời giải</summary>

Vài ý tưởng:

- Đổi chỗ hai nhãn A và B. Về mặt logic, hai đầu vào của cổng NAND như nhau. Nhưng LVS báo `Top level cell failed pin matching`, vì trong layout chúng không như nhau: một trong hai NMOS nằm cạnh `VGND`, cái kia nằm cạnh Y.
- Làm cho dây từ đầu phải của PMOS đến `VPWR` quá ngắn: `rect li 1.75 2.97 1.92 3.63`. (Nếu bạn bỏ hẳn nó đi, các contact sẽ không có kim loại, và DRC sẽ phàn nàn.) Khi đó PMOS của đầu vào B không còn nối với nguồn. Chừng nào A còn bằng 0 thì không ai nhận ra. Khi A = 1 và B = 0, chẳng có gì kéo đầu ra lên.

</details>

## Cần nhớ

- Bước trích xuất tìm ra transistor và net, bước so sánh nhìn vào cấu trúc chứ không nhìn tên.
- Thừa một net: hở mạch. Thiếu một net: chập mạch.
- DRC sạch không nói lên điều gì về chức năng.

Tiếp theo: [Bài 24, LVS cho cả chip](02_lvs_chip.md)
