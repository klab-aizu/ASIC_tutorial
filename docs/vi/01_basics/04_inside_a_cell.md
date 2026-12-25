<!-- en: e60cc9f -->
# Bài 4: Bên trong một cell

Học xong bài này, bạn nhận ra được một transistor khi nhìn thấy nó trong layout, và biết các màu trong chương trình layout nghĩa là gì. Về sau bạn cần điều này cho DRC và LVS.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bài này chỉ cần KLayout.

## 1. Một transistor nhìn từ trên xuống

Transistor *NMOS* là một công tắc. Khi gate của nó bằng 1, dòng điện chạy được giữa hai chân còn lại, source và drain. Transistor *PMOS* thì ngược lại: nó dẫn khi gate bằng 0. Mọi cổng logic trong khóa này đều làm từ hai loại đó.

![Transistor nhìn từ trên và nhìn từ bên](../../01_basics/images/transistor.svg)

*Hình 1. (a) Nhìn từ trên, transistor là một dải poly vắt ngang một mảnh diffusion. (b) Mặt cắt dọc theo đường nét đứt.*

Trong layout không có ký hiệu cho transistor. Chỉ có hai hình cắt nhau:

- *Diffusion* là một mảnh silicon dẫn điện.
- *Poly* là một sợi dây silicon nằm bên trên, cách ra bằng một lớp thủy tinh rất mỏng (lớp oxide).

Ở chỗ chúng cắt nhau, poly đóng mở dòng điện trong lớp diffusion bên dưới. Transistor có *chiều dài* L, là bề rộng của dải poly, ở đây là 0.15 um. *Chiều rộng* W của nó là chiều cao của mảnh diffusion. Transistor rộng thì cho nhiều dòng điện hơn.

Hai loại cần đứng trên hai loại nền khác nhau. NMOS đứng trên silicon loại p của tấm wafer. PMOS cần silicon loại n, nên trước hết nhà máy tạo ra một vùng lớn như vậy, gọi là *N-well*.

![Cổng đảo dưới dạng mạch và dưới dạng mặt cắt qua chip](../../01_basics/images/inverter.svg)

*Hình 2. Một cổng đảo. Khi A bằng 1, NMOS nối Y với `VGND`. Khi A bằng 0, PMOS nối Y với `VPWR`. Hai tap nối tấm wafer và N-well với nguồn.*

## 2. Mở các cell

1. Khởi động KLayout với layout của mọi cell chuẩn:

   ```bash
   klayout -nn $PDK/libs.tech/klayout/tech/sky130A.lyt -l $PDK/libs.tech/klayout/tech/sky130A.lyp $SC/gds/sky130_fd_sc_hd.gds
   ```

2. Bên trái là danh sách các cell. Bấm vào đó, nhấn `Ctrl+F` rồi gõ `inv_1`. Đi đến `sky130_fd_sc_hd__inv_1`.
3. Bấm chuột phải vào cell rồi chọn `Show As New Top`.
4. Nhấn `F2` để vừa cửa sổ, rồi `*` để thấy mọi mức.

![Cổng đảo nhỏ nhất trong KLayout](../../01_basics/images/inv_kl.png)

*Hình 3. Cell `inv_1`. PMOS ở nửa trên, nằm trong N-well.*

| Muốn làm | Thì dùng |
|---|---|
| cho cell vừa cửa sổ | `F2` |
| phóng to một vùng | kéo bằng nút chuột phải |
| phóng to, thu nhỏ | con lăn chuột |
| hiện hoặc ẩn một lớp | bấm đúp vào nó trong danh sách bên phải |
| đo khoảng cách | `Ruler` trên thanh công cụ, rồi bấm hai lần |

## 3. Tìm từng phần

Có rất nhiều lớp. Hãy ẩn tất cả (bấm chuột phải vào danh sách lớp, `Hide All`), rồi bấm đúp để hiện lần lượt từng lớp. Xem kỹ mỗi lớp trước khi thêm lớp tiếp theo:

| Bước | Hiện | Bạn thấy gì |
|---|---|---|
| 1 | `nwell` | nửa trên của cell |
| 2 | `diff` | hai hình chữ nhật, mỗi transistor một hình |
| 3 | `poly` | gate. Nó vắt ngang cả hai hình chữ nhật, vậy có hai transistor dùng chung một gate. |
| 4 | `licon1` | những ô vuông nhỏ, là các contact xuống diffusion và poly |
| 5 | `li1` | lớp dây đầu tiên: Y nối hai transistor ở bên phải |
| 6 | `mcon` và `met1` | các rail nguồn ở cạnh trên và cạnh dưới |

Bây giờ dùng thước đo hai transistor. Đo L ngang qua poly, và đo W dọc theo poly, chỉ tính đoạn nằm trên diffusion.

> **Đoán trước:** PMOS và NMOS có rộng bằng nhau không?

<details>
<summary>Trả lời</summary>

Không. PMOS có W = 1.00 um, còn NMOS là 0.65 um. Các điện tích trong PMOS di chuyển chậm hơn, nên nó phải rộng hơn mới cho dòng điện tương đương. Cả hai đều có L = 0.15 um.

</details>

## 4. Tap ở đâu?

Hãy nhìn lại Hình 2. Tấm wafer và N-well phải được nối với nguồn, nếu không các transistor không hoạt động đúng. Hãy tìm một mẩu `tap` trong `inv_1`. Không có.

Thư viện bỏ nó đi để tiết kiệm chỗ. Thay vào đó, có một cell chỉ chứa hai cái tap: `sky130_fd_sc_hd__tapvpwrvgnd_1`. Hãy mở nó theo cách tương tự. Trong chip thật, gần transistor nào cũng phải có một cell như vậy, và ta phải tự thêm vào (bài 7). Nếu bạn quên, Innovus sẽ không phàn nàn. LVS thì có.

## 5. Một cell có hai đầu vào

Mở `sky130_fd_sc_hd__nand2_1`, ẩn hết rồi hiện đúng những lớp đó. Lần này có hai dải poly vắt ngang diffusion.

- Ở nửa dưới, hai NMOS đứng nối tiếp: `VGND`, gate, gate, Y. Dòng điện phải qua cả hai. Giữa chúng không có contact, vì không ai cần nối đến điểm này.
- Ở nửa trên, hai bên mỗi gate đều có contact. PMOS nào trong hai cái cũng nối được Y với `VPWR`.

Mọi cổng CMOS đều theo kiểu này: bên dưới mắc nối tiếp thì bên trên mắc song song.

## Bài tập 1: đọc mạch từ layout

**Yêu cầu.** Mở cell `sky130_fd_sc_hd__nor2_1`. Vẽ mạch của nó ra giấy, với bốn transistor.

**Quy tắc.** Chưa làm xong thì đừng tra netlist. Hãy lần theo các contact và `li1`.

**Trước khi viết:** lần này, các transistor mắc nối tiếp nằm ở nửa nào?

**Hoàn thành khi** bản vẽ của bạn giải thích được bảng này:

| A | B | Y |
|---|---|---|
| 0 | 0 | 1 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | 0 |

<details>
<summary>Gợi ý</summary>

Bắt đầu từ `VPWR` ở nửa trên rồi đi đến Y. Bạn băng qua bao nhiêu dải poly?

</details>

<details>
<summary>Lời giải</summary>

![Mạch của cổng NOR](../../01_basics/images/nor2_circuit.svg)

*Hình 4. Hai PMOS mắc nối tiếp. Chỉ khi cả hai đầu vào bằng 0, Y mới được nối với `VPWR`. NMOS nào cũng tự mình kéo Y xuống được.*

Bạn có thể so với netlist của nhà máy:

```bash
grep -A6 "subckt sky130_fd_sc_hd__nor2_1 " $SC/spice/sky130_fd_sc_hd.spice
```

`pfet` là PMOS, `nfet` là NMOS. Ba tên đầu tiên sau mỗi `X` là drain, gate và source, tên thứ tư là well hoặc tấm wafer bên dưới.

</details>

## Bài tập 2: độ khỏe nghĩa là gì?

**Yêu cầu.** So sánh `inv_1`, `inv_2` và `inv_4`. Với mỗi cell, hãy đếm số gate và cộng chiều rộng của mọi PMOS.

**Hoàn thành khi** bạn giải thích được con số ở cuối tên.

<details>
<summary>Lời giải</summary>

`inv_1` có một gate và 1.00 um PMOS, `inv_2` có hai gate và 2.00 um, `inv_4` có bốn gate và 4.00 um. Các gate trong cùng một cell được nối với nhau và làm việc như một transistor rộng. Không ai làm một transistor duy nhất có W = 4 um, vì nó không vừa chiều cao của hàng.

</details>

## Cần nhớ

- Poly vắt ngang diffusion là một transistor. L là bề rộng của poly, W là chiều dài đoạn cắt nhau.
- PMOS ở trên, trong N-well, NMOS ở dưới, hai rail nguồn dùng chung ở hai cạnh.
- Các cell chuẩn không có tap. Phải có người thêm chúng vào.

Tiếp theo: [Bài 5, kích thước của chip](../02_floorplan/01_size.md)
