<!-- en: d4c3920 -->
# Bài 24: LVS cho cả chip

Học xong bài này, bạn chạy được LVS trên một khối hoàn chỉnh, và biết những thứ nằm ngoài layout có thể làm nó thất bại.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Chạy thử

```bash
lvs.sh first
lvs.sh show first
```

```
LAYOUT                                       NETLIST
Number of devices: 1622                      Number of devices: 1622
Number of nets: 2000                         Number of nets: 2000

Circuits match uniquely.
```

Lệnh đầu cần khoảng một phút. Lệnh thứ hai chỉ in phần quan trọng của báo cáo, vì bản đầy đủ dài hơn hai nghìn dòng.

Ở đây một *device* (linh kiện) là một cell hoặc một RAM, không phải một transistor. Trước hết Netgen so từng loại cell với netlist của thư viện, xuống tận transistor. Nếu một loại khớp thì từ đó về sau nó được coi như một cái hộp. Cách này gọi là so sánh *phân cấp* (hierarchical). Nó tiết kiệm thời gian, và lỗi cũng dễ đọc hơn.

> **Đoán trước:** `pnr.sh table first` nói rằng có 1619 cell. Ba device còn lại từ đâu ra?

<details>
<summary>Trả lời</summary>

Hai cái là các RAM, vì chúng không phải cell chuẩn. Cái thứ ba là cả 1318 end cap gộp lại. Chúng là những tụ điện nằm giữa cùng hai net, nên Netgen đếm chúng là một: `decap_3 (1318->1)`.

</details>

## 2. Netlist nào?

Netlist từ bước tổng hợp sẽ không khớp. Innovus đã thêm buffer, thay cổng, và dựng cây clock. Vì vậy cuối cùng nó ghi ra netlist của riêng nó. Có hai phiên bản, cả hai đều nằm trong `work/pnr/first/out`:

| File | Dùng cho | Có gì bên trong |
|---|---|---|
| `dot4.v` | mô phỏng, timing | phần logic |
| `dot4_pg.v` | LVS | phần logic, các chân nguồn, và những cell không có logic nhưng có linh kiện bên trong |

`pg` là viết tắt của power và ground. LVS cần phần nguồn, vì layout có nó. Nó cũng cần các end cap, vì bên trong chúng có những transistor được dùng làm tụ điện. Đây là lệnh trong bước 7:

```tcl
saveNetlist out/dot4_pg.v -includePowerGround -includePhysicalCell $PHYS -excludeLeafCell
```

Ở đây có một lỗ hổng. LVS so layout với một netlist do Innovus viết ra. Nếu Innovus đã làm sai phần logic thì cả hai bên có cùng một lỗi, và LVS nói "match". Vì vậy cần một phép kiểm tra thứ hai, so netlist từ bước tổng hợp với netlist của Innovus. Nó gọi là *equivalence checking* (kiểm tra tương đương), và những chương trình như Conformal hay Formality làm việc này. Chúng chứng minh rằng hai netlist tính ra cùng kết quả. Chúng ta không có chương trình nào như vậy, nên quy trình của ta thiếu phép kiểm tra này. Hãy nói rõ điều đó khi bạn bàn giao một layout.

## 3. RAM là một hộp đen

RAM do người khác làm, và LVS của riêng nó đã được làm ở đó. Ta không nhìn vào bên trong. Magic chỉ nạp đường viền và các chân của nó, còn trong netlist nó là một module rỗng. Vậy LVS của ta kiểm tra xem mọi chân của RAM có nối đúng net không, và chỉ vậy thôi.

Cách này chỉ dùng được nếu cả hai bên dùng cùng tên cho các chân. Nếu một RAM có phiên bản file mới, hãy kiểm tra điều đó trước.

## 4. Khi mọi thứ đều sai

Đôi khi LVS báo hàng nghìn chỗ không khớp, nhưng layout thì ổn. Hãy xem những điều sau trước khi lục tìm trong layout:

| Bạn thấy | Lý do |
|---|---|
| mọi cell đều không khớp ở `VPB` hoặc `VNB` | Các well chưa được nối trong netlist. Xem `globalNetConnect` ở bước 1 và bước 7. |
| thiếu hẳn một loại cell | Nó không có trong danh sách `PHYS` của bước 7, hoặc GDS của thư viện chưa được gộp vào. |
| thiếu mọi chân của khối | Layout không có nhãn cho các chân. |
| RAM không có bạn ghép đôi | Tên của nó hoặc các chân của nó ở hai bên khác nhau. |
| layout có *ít* device hơn | Bạn đang so với netlist của một lần chạy khác. |

## Bài tập 1: nhầm netlist

**Yêu cầu.** Cố tình làm điều mà ai cũng gặp một lần: so layout với nhầm netlist.

**Chạy.** Trước hết với netlist của lần chạy `slow` ở bài 1, rồi với netlist chỉ có logic, không có nguồn:

```bash
lvs.sh work/pnr/first/out/dot4.gds work/pnr/slow/out/dot4_pg.v dot4
lvs.sh count dot4
lvs.sh work/pnr/first/out/dot4.gds work/pnr/first/out/dot4.v dot4
lvs.sh count dot4
```

`lvs.sh count` so xem mỗi loại cell xuất hiện bao nhiêu lần ở mỗi bên.

**Trước khi chạy, hãy đoán:** cả hai lần chạy đều xuất phát từ cùng một netlist. Chúng có khác nhau nhiều đến vậy không?

**Hoàn thành khi** bạn nhận ra được cả hai tình huống từ báo cáo.

<details>
<summary>Lời giải</summary>

**Netlist của một lần chạy khác.** 1310 net và 885 device không có bạn ghép đôi, và `count` cho thấy nhiều loại chênh nhau một chút. Cả hai lần chạy bắt đầu từ cùng một netlist, nhưng Innovus đã thêm những buffer khác nhau và thay những cổng khác nhau. Báo cáo nêu tên cả những cell không ai động đến, vì việc tìm bạn ghép đôi bị lạc. Khi bạn thấy nhiều chênh lệch nhỏ rải khắp mọi loại, hãy xem lại tên file trước.

Các con số cũng lạ: 12709 device thay vì 1622. Vài loại chỉ xuất hiện ở một bên, nên Netgen mở mọi cell thuộc những loại không khớp ra rồi đếm transistor của chúng.

**Netlist không có nguồn.** `count` chỉ in một dòng:

```
sky130_fd_sc_hd__decap_3	layout 1318	netlist 0
```

Trong netlist thiếu tất cả end cap, và chỉ thiếu chúng. Nhưng báo cáo có 4252 net không có bạn ghép đôi. Ở đó, chân nguồn của mọi cell đều để hở, nên netlist có 8478 net thay vì 2000. Nếu số net cao gấp mấy lần bình thường, hãy nghĩ đến phần nguồn.

</details>

## Bài tập 2: ai đã kiểm tra cái gì?

**Yêu cầu.** Với mỗi lỗi, hãy ghi phép kiểm tra đầu tiên tìm ra nó (kiểm tra tương đương không có trong quy trình của ta, nhưng một công ty thì có): timing, kết nối, DRC, LVS, kiểm tra tương đương, mô phỏng, hay không phép nào.

1. Bước tổng hợp xóa nhầm một cổng.
2. Hai dây `met2` của hai net khác nhau chạm nhau.
3. Thiếu một sợi dây.
4. Code Verilog cộng ở chỗ đáng lẽ phải trừ.
5. Thiếu các tap cell.
6. File thư viện nói một cổng NAND cần 0.1 ns, nhưng thực tế nó cần 0.2 ns.
7. Có người sửa đầu ra của một cổng trong file GDS đã hoàn chỉnh.

**Hoàn thành khi** mỗi lỗi có một câu trả lời và một lý do.

<details>
<summary>Lời giải</summary>

1. Kiểm tra tương đương. Mô phỏng ở mức cổng cũng tìm ra, nếu bài test có dùng đến cổng này. LVS thì không, vì nó so với netlist sau khi đã có lỗi.
2. DRC của Innovus (`Short`), sau đó đến LVS.
3. Kiểm tra kết nối trong Innovus, sau đó đến LVS.
4. Chỉ có mô phỏng. Mọi phép kiểm tra khác đều so một phiên bản của mạch với một phiên bản khác.
5. DRC của Magic, với các quy tắc latch-up.
6. Không phép nào. Mọi công cụ đều tin thư viện. Vì vậy nhà máy phải đo trên các chip thử nghiệm.
7. Chỉ có DRC và LVS trên file GDS cuối cùng. Vì vậy các phép kiểm tra này luôn chạy trên phiên bản cuối của file đó, không bao giờ trên bản cũ hơn.

</details>

## Cần nhớ

- LVS so layout với netlist của Innovus, nên bạn cần thêm cả kiểm tra tương đương.
- Hàng nghìn chỗ không khớp thường chỉ có một nguyên nhân, nằm ngoài layout.
- RAM là hộp đen. Ta chỉ kiểm tra các mối nối của nó.

Tiếp theo: [Bài 25, năm con chip bị lỗi](03_lvs_labs.md)
