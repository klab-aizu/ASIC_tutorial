<!-- en: 8cae7b1 -->
# Bài 19: Tự tay vẽ một cổng đảo

Học xong bài này, bạn đã tự vẽ một layout, từng hình chữ nhật một, và có bằng chứng là nó đúng.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bài này chỉ cần các công cụ miễn phí. Nếu bạn chưa xem bên trong một cell có gì, hãy đọc [bài 4](../01_basics/04_inside_a_cell.md) trước.

Innovus không bao giờ vẽ transistor. Nó dùng những cell mà người khác đã vẽ. Khi một phép kiểm tra ở các bài sau tìm ra lỗi trong một hình vẽ như vậy, bạn phải biết mình đang nhìn cái gì. Cách học tốt nhất là tự vẽ lấy một cell.

## 1. Bản phác

Ta vẽ một cổng đảo. Nó có một transistor NMOS ở dưới, một PMOS ở trên, và một dải poly làm gate cho cả hai.

![Bản phác của cổng đảo](../../05_drc/images/inv_plan.svg)

*Hình 1. Các phần của cổng đảo khi chưa có dây. Kích thước tính bằng um.*

Lúc nào cũng hãy phác trước như vậy. Cuối cùng phải nối được bốn thứ:

| Net | Nối |
|---|---|
| `VGND` | tap ở dưới và phía trái của NMOS |
| `VPWR` | tap ở trên và phía trái của PMOS |
| `Y` | phía phải của cả hai transistor |
| `A` | dải poly |

## 2. Mở Magic

Magic là một chương trình vẽ layout từ những năm 1980 mà đến nay vẫn được dùng. Nó kiểm tra quy tắc thiết kế ngay trong lúc bạn vẽ. Mở nó với một cell mới:

```bash
draw.sh inverter
```

![Magic với transistor đầu tiên](../../05_drc/images/magic_nmos.png)

*Hình 2. Magic sau mục 3.*

Hai cửa sổ mở ra. Cửa sổ lớn hiện layout. Cửa sổ nhỏ bên dưới là *console*, nơi bạn gõ lệnh. Cái hộp viền trắng là con trỏ của bạn. Mọi thứ bạn làm đều diễn ra bên trong hộp này.

| Việc | Cách làm |
|---|---|
| đặt góc dưới trái của hộp | chuột trái |
| đặt góc trên phải | chuột phải |
| phóng to đến hộp | `Ctrl` + `z` |
| thu nhỏ | `Shift` + `z` |
| xem toàn bộ | `v` |
| hoàn tác | `u` |
| xóa mọi lớp trong hộp | gõ `erase` vào console |

Bạn có thể vẽ bằng chuột: đặt hộp, rồi bấm nút giữa vào một màu trong danh sách bên phải. Muốn đúng kích thước thì gõ lệnh dễ hơn. Hai dòng sau trong console tạo một cái hộp rồi tô nó bằng diffusion loại n:

```tcl
box 0.35um 1.00um 1.40um 1.65um
paint ndiff
```

Bốn con số là cạnh trái, dưới, phải và trên.

## 3. NMOS

Bạn đã có diffusion. Giờ thêm gate:

```tcl
box 0.80um 0.85um 0.95um 3.95um
paint poly
```

Nhấn `v` trong cửa sổ layout. Chỗ hai hình cắt nhau đã đổi màu. Dùng chuột đặt hộp vào đó, gõ `select area`, rồi `what`. Magic trả lời `nmos`. Bạn chưa hề vẽ transistor nào. Nó có ở đó vì poly cắt ngang diffusion.

> **Đoán trước:** hộp diffusion cao 0.65 um và poly rộng 0.15 um. W và L của transistor này là bao nhiêu?

<details>
<summary>Trả lời</summary>

W = 0.65 um, L = 0.15 um. L là bề rộng của poly, vì dòng điện chạy ngang qua bên dưới nó, từ trái sang phải.

</details>

Hãy nhìn nút `DRC` trên thanh menu. Nó phải màu vàng, nghĩa là lúc này không có lỗi. Giờ hãy cố tình tạo một lỗi. Vẽ một dải poly thứ hai, quá hẹp và quá gần:

```tcl
box 1.05um 0.85um 1.15um 1.80um
paint poly
```

![Một hình vẽ có hai lỗi](../../05_drc/images/magic_error.png)

*Hình 3. Các chấm trắng đánh dấu lỗi, còn nút bấm cho biết có bao nhiêu lỗi.*

Để nguyên cái hộp ở đó, rồi hỏi vì sao:

```tcl
drc why
```

```
poly spacing < 0.21um (poly.2)
poly width < 0.15um (poly.1a)
```

Muốn sửa một layout, bạn chỉ cần lệnh này. Nó cho biết quy tắc nào bị vi phạm và con số đúng phải là bao nhiêu. Nhấn `u` trong cửa sổ layout để bỏ dải poly đó, và xem lại nút bấm đã vàng trở lại chưa.

## 4. PMOS

PMOS cũng vậy, nhưng dùng diffusion loại p, và nó đứng trong một N-well. Poly thì đã có sẵn.

```tcl
box 0.00um 2.55um 1.75um 4.75um
paint nwell
box 0.35um 2.80um 1.40um 3.80um
paint pdiff
```

Well lớn hơn diffusion nhiều. Nó phải rộng hơn diffusion ít nhất 0.18 um ở mọi phía, và còn phải chứa cả tap.

## 5. Contact

Contact là một cái lỗ trong lớp thủy tinh, bên trong có kim loại. Trong Magic, contact có tên riêng tùy theo nó đứng trên cái gì:

```tcl
box 0.47um 1.20um 0.64um 1.45um
paint ndiffc
box 1.11um 1.20um 1.28um 1.45um
paint ndiffc
box 0.47um 3.05um 0.64um 3.55um
paint pdiffc
box 1.11um 3.05um 1.28um 3.55um
paint pdiffc
```

Bạn chỉ vẽ một vùng, sau này Magic tự lấp nó bằng số ô vuông nhỏ nhiều nhất có thể.

Dải poly quá hẹp cho một contact. Hãy làm nó rộng ra ở giữa, giữa hai transistor, rồi đặt contact ở đó:

```tcl
box 0.42um 2.05um 0.95um 2.35um
paint poly
box 0.50um 2.115um 0.67um 2.285um
paint polycont
```

## 6. Các tap

Tấm wafer phải được nối với `VGND` và N-well phải được nối với `VPWR` (bài 4). Muốn vậy, hãy vẽ một dải diffusion loại p bên ngoài well và một dải loại n bên trong, mỗi dải có một contact dài:

```tcl
box 0.35um 0.10um 1.40um 0.50um
paint psubdiff
box 0.47um 0.215um 1.28um 0.385um
paint psubdiffcont
box 0.35um 4.15um 1.40um 4.55um
paint nsubdiff
box 0.47um 4.265um 1.28um 4.435um
paint nsubdiffcont
```

## 7. Dây

Mọi dây của cell này đều đi vừa trên `li1`, mà Magic gọi là `li`:

```tcl
box 0.35um 0.215um 1.40um 0.385um
paint li
box 0.47um 0.215um 0.64um 1.53um
paint li
box 0.35um 4.265um 1.40um 4.435um
paint li
box 0.47um 2.97um 0.64um 4.435um
paint li
box 1.11um 1.12um 1.28um 3.63um
paint li
box 0.42um 2.115um 0.75um 2.285um
paint li
```

Theo thứ tự, đó là: `VGND`, đoạn nối nó với NMOS, `VPWR`, đoạn nối nó với PMOS, Y, và A.

![Cổng đảo đã xong](../../05_drc/images/magic_inv.png)

*Hình 4. Cổng đảo đã xong.*

## 8. Đặt tên

Layout không có tên cho các net của nó. Muốn nói dây nào là A, bạn đặt một nhãn lên dây đó, còn `port make` biến nhãn thành một chân có số thứ tự:

```tcl
box 0.80um 0.24um 0.95um 0.36um
label VGND c li
port make 1
box 0.80um 4.29um 0.95um 4.41um
label VPWR c li
port make 2
box 0.52um 2.14um 0.64um 2.26um
label A c li
port make 3
box 1.13um 2.14um 1.26um 2.26um
label Y c li
port make 4
save inverter
quit
```

Hai dòng cuối lưu cell lại rồi đóng Magic.

## 9. Nó có đúng không?

Như mọi khi, có hai câu hỏi. Có sản xuất được không, và nó có phải là cổng đảo không? Với câu thứ hai, ta cần một thứ để so. `labs/19_draw/inverter.spice` là mạch ở dạng file văn bản, mỗi transistor một dòng. Hãy xem nó rồi chạy cả hai phép kiểm tra:

```bash
cat labs/19_draw/inverter.spice
draw.sh check inverter labs/19_draw/inverter.spice
```

```
DRC: total: 0
LVS:

Final result: Circuits match uniquely.
```

Nếu bạn gõ đúng như trên, bạn sẽ thấy y hệt như vậy. Nếu không, dòng DRC nêu tên quy tắc bị vi phạm. Còn với LVS, hãy xem lại bảng ở mục 1 rồi lấy ngón tay lần theo từng net.

Nếu bạn bị lạc ở đâu đó, file `labs/19_draw/inverter.tcl` có đủ mọi lệnh, và lệnh sau dựng rồi mở cell đã hoàn chỉnh:

```bash
draw.sh inverter labs/19_draw/inverter.tcl
```

## Bài tập: một cổng NAND

**Yêu cầu.** Vẽ một cổng NAND hai đầu vào. Nó có những transistor giống cổng đảo, nhưng mỗi loại hai cái.

![Mạch của cổng NAND](../../05_drc/images/nand_circuit.svg)

*Hình 5. Hai NMOS mắc nối tiếp, hai PMOS mắc song song.*

**Quy tắc.**

- Mọi transistor có L = 0.15 um. NMOS có W = 0.65 um, PMOS có W = 1.00 um.
- Chỉ dùng `li` cho dây.
- Các chân tên là `VGND`, `VPWR`, `A`, `B` và `Y`.

**Trước khi viết:** hãy phác một bản như Hình 1. Hai NMOS nối tiếp không cần contact ở giữa, nên chỉ cần một mảnh diffusion với hai gate. Trên diffusion của PMOS, từ trái sang phải, các net phải theo thứ tự nào để cả hai đầu đều là `VPWR`?

**File:** `work/draw/nand2.tcl`, mỗi lệnh một dòng. Sửa một file dễ hơn làm lại một loạt cú bấm chuột. Bạn có thể dùng cách viết gọn trong lời giải của chúng tôi: chép mấy dòng đầu có `proc rect` và `proc pin` từ `labs/19_draw/inverter.tcl`.

**Chạy.**

```bash
draw.sh nand2 work/draw/nand2.tcl
draw.sh check nand2 labs/19_draw/nand2.spice
```

**Hoàn thành khi** DRC là 0 và LVS báo `Circuits match uniquely.`

<details>
<summary>Gợi ý</summary>

Bắt đầu từ cổng đảo. Làm cả hai mảnh diffusion rộng thêm 0.64 um, rồi thêm một dải poly thứ hai cách dải đầu 0.64 um về bên phải. Ở phía PMOS, thứ tự là `VPWR`, gate, Y, gate, `VPWR`. Ở phía NMOS là `VGND`, gate, gate, Y. Vậy dây của Y phải đi từ giữa PMOS đến đầu bên phải của NMOS.

</details>

<details>
<summary>Lời giải</summary>

File đầy đủ là `labs/19_draw/nand2.tcl`. Hãy dựng nó dưới một tên khác rồi so với bản của bạn:

```bash
draw.sh nand2_ours labs/19_draw/nand2.tcl
```

Đây là những dòng khác với cổng đảo:

```tcl
rect ndiff 0.35 1.00 2.04 1.65      ;# one piece for both NMOS
rect poly  0.80 0.85 0.95 3.95
rect poly  1.44 0.85 1.59 3.95
rect li 1.11 1.75 1.28 3.63         ;# Y: down from the middle of the PMOS,
rect li 1.11 1.75 1.92 1.92         ;# to the right,
rect li 1.75 1.12 1.92 1.92         ;# and down to the last NMOS
```

</details>

## Khi có gì đó không ổn

| Bạn thấy | Cách xử lý |
|---|---|
| không có gì được tô | Hộp rỗng hoặc đang ở chỗ khác. Gõ `box` để xem nó ở đâu. |
| tô được, nhưng ở rất xa các phần khác | Bạn quên `um`. Không có nó, Magic đếm bằng đơn vị nhỏ của riêng nó. |
| có lỗi mãi không hết | Đặt hộp bao quanh các chấm trắng rồi gõ `drc why`. |
| LVS báo `failed pin matching` | Thiếu một nhãn, hoặc nhãn nằm nhầm dây. |
| `quit` hỏi có lưu không | Bạn đã sửa gì đó sau lệnh `save`. |

## Cần nhớ

- Poly cắt ngang diffusion là một transistor. Bạn vẽ các hình, còn linh kiện thì từ đó mà ra.
- `drc why` cho biết quy tắc và con số.
- NMOS nào cũng cần một tap nối `VGND` ở gần, N-well nào cũng cần một tap nối `VPWR`.
- DRC và LVS là hai câu hỏi khác nhau. Lúc nào bạn cũng cần cả hai.

Tiếp theo: [Bài 20, các nhóm quy tắc](02_rules.md)
