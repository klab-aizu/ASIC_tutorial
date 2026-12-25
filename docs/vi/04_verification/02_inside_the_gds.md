<!-- en: 6813ce7 -->
# Nhìn vào trong file GDS

Học xong bài này, bạn tìm được đường đi lối lại trong một layout đã hoàn chỉnh, và nhận ra một transistor trong đó.

File GDS là thứ mà nhà máy nhận được. Nó chỉ chứa những hình vẽ trên các lớp có đánh số. Trong đó không có cell nào tên là "NOR" biết làm việc gì, và cũng không có net. Các bài sau sẽ kiểm tra xem những hình này có sản xuất được không và có tạo thành đúng mạch không. Trước hết, hãy học cách đọc chúng.

## Cài các công cụ mã nguồn mở

SKY130 có sẵn file quy tắc cho Magic, Netgen và KLayout. Bạn cài được cả ba bằng conda, không cần quyền admin:

```bash
conda create -p ~/WORKSPACE/eda_tools/sky130 --override-channels -c litex-hub -c conda-forge magic netgen klayout
```

Sau đó thêm chúng vào cuối `PATH` trong `scripts/setup/site.sh`, rồi source lại `env.sh`:

```bash
export PATH=$PATH:~/WORKSPACE/eda_tools/sky130/bin
```

Khi nằm ở cuối `PATH`, bản Python mà conda cài kèm không thay chỗ bản mà các công cụ khác của bạn đang dùng.

## Mở con chip

```bash
scripts/verify/view.sh
```

KLayout hỏi có hiện toàn bộ các cấp không. Bấm Yes.

![Toàn bộ con chip trong KLayout](../../04_verification/images/gds_full.png)

| Việc | Cách làm |
|---|---|
| xem trọn con chip | `F2` |
| phóng to một vùng | kéo bằng chuột phải |
| phóng to, thu nhỏ | con lăn chuột |
| hiện mọi cấp bên trong | `*` |
| đo khoảng cách | Ruler trên thanh công cụ, rồi bấm hai lần |
| ẩn hiện một lớp | bấm đúp vào nó trong danh sách bên phải |
| đi đến một vị trí | Display > Goto Position |

Trong Innovus, RAM là một cái hộp rỗng. Giờ bạn thấy các ô nhớ ở giữa, xung quanh là các bộ giải mã và các mạch đọc ghi.

![Các cell chuẩn và dây bên dưới RAM](../../04_verification/images/gds_zoom.png)

## Các lớp

Lớp nào cũng có hai con số. PDK định nghĩa chúng nghĩa là gì:

| Lớp | Số | Là gì |
|---|---|---|
| nwell | 64/20 | vùng dành cho transistor PMOS |
| diff | 65/20 | vùng silicon hoạt động |
| poly | 66/20 | gate của các transistor |
| li1 | 67/20 | dây cục bộ bên trong một cell |
| met1 | 68/20 | kim loại thứ nhất |
| met2 | 69/20 | kim loại thứ hai |
| met3 | 70/20 | kim loại thứ ba |
| met4 | 71/20 | kim loại thứ tư |
| met5 | 72/20 | kim loại thứ năm |

Hai lớp được nối với nhau bằng một lớp riêng gồm những ô vuông nhỏ, ví dụ via (68/44) giữa met1 và met2.

## Một cell

Mở cây cell ở góc trên bên trái và tìm `sky130_fd_sc_hd__nor2_1`. Bấm chuột phải vào nó rồi chọn Show As New Top.

![Cổng NOR từ trên xuống dưới](../../04_verification/images/nor2.png)

Hai thanh màu xanh dương là rail nguồn trên met1, `VPWR` ở trên và `VGND` ở dưới. Các đường dọc màu đỏ là poly, mỗi đầu vào một đường. Các vùng màu xanh lá là silicon hoạt động.

Chỗ nào poly cắt ngang silicon hoạt động thì đó là một transistor. Hãy đếm các chỗ cắt: hai ở vùng xanh lá phía trên và hai ở vùng phía dưới. Vùng trên nằm trong N-well (đường viền mảnh), nên hai cái đó là PMOS. Hai cái ở dưới là NMOS.

![Một transistor nhìn từ trên xuống và nhìn ngang](../../04_verification/images/transistor.svg)

*Hình 1. Một transistor NMOS: (a) nhìn từ trên, (b) cắt dọc theo đường nét đứt.*

Ở vùng trên, giữa hai gate không có contact. Tại đó hai transistor PMOS mắc nối tiếp. Cổng NOR CMOS hoạt động như vậy: đầu ra chỉ lên 1 khi cả hai đầu vào bằng 0.

![Mạch của cổng NOR](../../04_verification/images/nor2_circuit.svg)

*Hình 2. Mạch của cell `nor2_1`. `Y` chỉ bằng 1 khi cả hai transistor PMOS cùng dẫn. Điểm giữa chúng không có contact trong layout, và Magic gọi nó là `a_109_297#`.*

Bạn đã thấy chính cell này trong file `.lib` dưới dạng bảng độ trễ, và trong file LEF dưới dạng một cái hộp có chân. Giờ bạn đã biết cả ba mặt của nó.

## Bài tập

1. Dùng thước đo chiều dài gate (tức là độ rộng của một đường poly). Từ cái tên SKY130, bạn đã đoán con số nào?
2. Đo chiều cao của cell, từ giữa rail này đến giữa rail kia. Trước đây bạn đã thấy con số này ở đâu?
3. Mở `sky130_fd_sc_hd__nand2_1`. Có gì khác, và điều đó cho bạn biết gì?
4. Nhấn `*` trong cả con chip rồi nhìn một ô nhớ của RAM. So kích thước của nó với một flip-flop, `sky130_fd_sc_hd__dfrtp_1`.

<details>
<summary>Lời giải</summary>

1. Nó là 0.15 µm, lớn hơn một chút so với 130 nm trong tên của công nghệ.
2. 2.72 µm, chiều cao của một hàng trong [bài đầu của place and route](../03_place_and_route/01_import.md).
3. Giờ chỗ thiếu contact nằm ở vùng dưới. Các transistor NMOS mắc nối tiếp còn các PMOS mắc song song, và như vậy nó là cổng NAND.
4. Các ô nhớ lặp lại sau mỗi 3.12 x 1.97 µm, tức khoảng 6 µm². Flip-flop chiếm 9.2 x 2.72 µm, tức 25 µm², gấp bốn lần, và còn cần thêm các cổng để chọn đúng từ nhớ. Vì vậy ta dùng một macro RAM cho 1 KB.

</details>

Tiếp theo: [quy tắc thiết kế](03_drc.md)
