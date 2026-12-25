<!-- en: 8cae7b1 -->
# Bài 25: Năm con chip bị lỗi

Học xong bài này, bạn đã tìm được năm lỗi trong một khối có 1600 cell, chỉ với báo cáo LVS và layout.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Cả bài này là một bài tập dài. Cứ từ từ. Trong dự án thật, người ta mất nhiều ngày với các lỗi LVS, và thứ tạo ra khác biệt không phải là công cụ. Đó là thứ tự bạn xem xét mọi thứ.

## 1. Trình tự

1. **Đếm.** So số net và số device với bảng ở bài 23.

   ```bash
   lvs.sh show lvs1
   ```

2. **Đếm các loại.** Hãy làm việc này cả khi số device bằng nhau.

   ```bash
   lvs.sh count lvs1
   ```

3. **Xem những net không có bạn ghép đôi.** Tìm một cái tên bạn biết. Bên trái là layout, nơi các net có tên kiểu `buf_2_7/X` (chân X của buffer số 7). Bên phải là netlist với tên thật.
4. **Đi đến chỗ đó.** Mở lần chạy đã hoàn chỉnh trong Innovus rồi chọn net trong netlist:

   ```tcl
   deselectAll
   selectNet NAME
   zoomSelected
   ```

   Giờ bạn biết phải nhìn vào đâu trong layout bị lỗi. Mở layout đó trong KLayout, `view.sh work/labs/lvs1.gds`, rồi đi đến cùng tọa độ. Vị trí của chuột hiện ở góc dưới bên phải.
5. **Nói xem phải sửa thế nào.**

## 2. Làm chung lỗi đầu tiên

```bash
lab.sh lvs1
lvs.sh work/labs/lvs1.gds work/labs/lvs1.v dot4
lvs.sh show lvs1
```

```
LAYOUT                                       NETLIST
Number of devices: 1622                      Number of devices: 1622
Number of nets: 2001 **Mismatch**            Number of nets: 2000 **Mismatch**

Nets without a partner: 2
  Net: RAM_0/a                               Net: FE_OFN113_a_x_5
    RAM/addr0[                                 buf_2/X = 1
                                               RAM/addr0[
  Net: buf_2_7/X                             (no matching net)
    buf_2/X = 1

Netlists do not match.
```

(Trong layout của bạn, lỗi có thể nằm ở một net khác.) Layout thừa một net, vậy đây là hở mạch. Net `FE_OFN113_a_x_5` phải đi từ đầu ra của một buffer đến một chân địa chỉ của RAM. Trong layout có hai mảnh: một mảnh chỉ có chân RAM, mảnh kia chỉ có đầu ra của buffer. Ở giữa thiếu một cái gì đó.

![Đoạn bị thiếu](../../06_lvs/images/lvs1_gap.png)

*Hình 1. Chỗ đứt trên dây `met2`.*

`lab.sh answer lvs1` in ra vị trí để bạn kiểm tra lại.

## 3. Đến lượt bạn

Làm bốn lỗi còn lại theo cách tương tự: `lvs2`, `lvs3`, `lvs4`, `lvs5`. Với mỗi lỗi, hãy ghi lại:

- loại lỗi, khi mới chỉ xem các con số đếm
- tên của net hoặc cell
- tọa độ
- cách sửa

**Quy tắc.** Chỉ dùng `lab.sh answer` khi bạn đã có câu trả lời của riêng mình.

> **Đoán trước:** ở `lvs3`, `lvs4` và `lvs5`, chúng tôi không sửa layout. Chúng tôi sửa netlist. LVS có biết được bên nào sai không?

<details>
<summary>Trả lời câu hỏi trên</summary>

Không. Nó chỉ thấy hai bên khác nhau. Bên nào đúng là do bạn quyết định. Nếu có người làm ECO trên layout mà quên netlist thì layout mới là bên đúng.

</details>

<details>
<summary>Gợi ý cho lvs2</summary>

Netlist có net `a_x[2]`, còn layout không có gì giống vậy. Nó đi đâu rồi? Khi hai net chạm nhau, một trong hai biến mất. Hãy lần theo `a_x[2]` trong Innovus và tìm một hàng xóm đến gần nó.

</details>

<details>
<summary>Trả lời: lvs2</summary>

1999 net thay vì 2000: chập mạch. Net `a_x[2]` bị nối với một dây bên cạnh bằng một mảnh `met2` nhỏ. Mảnh này theo đúng mọi quy tắc thiết kế, nên DRC sạch. Cách sửa: bỏ mảnh đó đi.

Bạn cũng có thể tìm những net có nhiều mối nối trong layout hơn trong netlist. Net bị chập cùng là một trong số đó.

</details>

<details>
<summary>Trả lời: lvs3</summary>

Số device và số net ở hai bên bằng nhau, nhưng là 2477 và 2285, không phải 1622 và 2000. Nếu các loại không khớp, Netgen mở những cell đó ra và đếm transistor của chúng. `lvs.sh count lvs3` sẽ giúp bạn:

```
sky130_fd_sc_hd__nand2_1	layout 201	netlist 200
sky130_fd_sc_hd__nor2_1	layout 84	netlist 85
```

Có một cell là cổng NAND trong layout và cổng NOR trong netlist. Tên của nó trong netlist có ghi ở báo cáo: `mul_76_30_g1005__9945`. Đây là một phần của một bộ nhân (`mul`), nên đôi khi mạch sẽ tính ra kết quả sai.

Cách sửa tùy vào bên nào đúng. Hãy xem netlist của Innovus từ cùng lần chạy đó. Nếu ở đó là cổng NAND thì đã có người sửa file mà bạn đem ra so.

</details>

<details>
<summary>Trả lời: lvs4</summary>

Mọi con số đếm đều bằng nhau, các loại cũng vậy. Vậy có hai mối nối bị đổi chỗ. Báo cáo nêu bốn net không có bạn ghép đôi, và chúng liên quan với nhau:

```
  Net: buf_2_10/A                            Net: a_x[2]
  Net: buf_2_7/A                             Net: a_x[5]
```

Hai bit địa chỉ 2 và 5 của RAM `u_ram_x` bị đổi chỗ.

Lỗi này rất đặc biệt. Nếu bạn ghi vào RAM rồi đọc lại với cùng địa chỉ bị đổi chỗ, bạn vẫn nhận được đúng dữ liệu. Một bài test RAM đơn giản sẽ đạt. Nó chỉ thất bại khi có ai khác, ví dụ một chương trình test, đọc nội dung theo thứ tự.

</details>

<details>
<summary>Trả lời: lvs5</summary>

Báo cáo trông kinh khủng: 1640 net và 708 device không có bạn ghép đôi, chỉ vì một lỗi duy nhất. Đừng đọc hết. Số đếm là đủ:

```
sky130_fd_sc_hd__clkbuf_8	layout 14	netlist 13
```

Trong netlist thiếu một `clkbuf_8`. Đó là một buffer của cây clock, nên cả một nhóm flip-flop bị mất clock. Khi Netgen so các nhóm net, sự khác biệt này lan ra mọi thứ phía sau những flip-flop đó.

Những lỗi đầu tiên trong một danh sách dài hiếm khi là nguyên nhân. Nếu danh sách rất dài, hãy tìm một điều duy nhất giải thích được tất cả.

</details>

## Cần nhớ

- Đếm net và device trước, rồi đến các loại, sau cùng mới xem từng net.
- LVS không nói được bên nào sai.
- Một danh sách dài những chỗ không khớp thường chỉ có một nguyên nhân. Clock và nguồn là những ứng viên hàng đầu.

Tiếp theo: [Bài 26, khối của riêng bạn](../07_project/01_your_block.md)
