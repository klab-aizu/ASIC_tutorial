<!-- en: 717ed58 -->
# Pad làm gì

Học xong bài này, bạn biết bên trong một I/O pad có gì, nó cần những nguồn nào, và vì sao số pad nguồn lại nhiều hơn bạn tưởng.

Đến giờ, thiết kế kết thúc ở những chân kim loại nhỏ ở mép lõi. Không sợi dây nào của vỏ chip gắn vừa lên đó, và một tia lửa điện từ ngón tay bạn sẽ phá hỏng transistor đầu tiên ở phía sau. Một con chip thật có một vòng I/O cell bao quanh lõi.

## Bốn nhiệm vụ trong một cell

1. Tiếp xúc: bond pad là một ô kim loại vuông khoảng 60 x 60 µm. Một sợi dây vàng hoặc đồng nối nó với vỏ chip.
2. Kéo tải: đầu ra phải nạp điện cho các dây trên bo mạch, 10 pF trở lên. Gấp khoảng một nghìn lần tải của một cổng trong lõi.
3. Chuyển mức điện áp: lõi chạy ở 1.8 V còn bo mạch ở 3.3 V. Pad chuyển đổi giữa hai mức. (Nó cũng chạy được với những điện áp khác. Để cho chắc, phép kiểm tra timing của ta lấy thư viện 3.0 V ở corner chậm và 5.5 V ở corner nhanh.)
4. Bảo vệ: các diode lớn và mạch kẹp dẫn điện tích tĩnh điện vào đường nguồn trước khi nó đến được lõi.

![Bốn nhiệm vụ bên trong một pad](../../06_io_pads/images/four_jobs.svg)

*Hình 1. Bên trong một I/O pad: (1) tiếp xúc với vỏ chip, (2) đầu ra khỏe, (3) các bộ chuyển mức giữa 3.3 V và 1.8 V, (4) bảo vệ chống phóng tĩnh điện.*

![Pad GPIO, bond pad nằm dưới lớp kim loại trên cùng ở bên trái](../../06_io_pads/images/pad_layout.png)

Đây là `sky130_ef_io__gpiov2_pad_wrapped`, được xoay nằm ngang. Nó có kích thước 80 x 211 µm. Toàn bộ logic trong thiết kế của ta đặt vào đó còn thừa hơn một nửa chỗ. Các hàng đều đặn ở bên trái là những transistor đầu ra lớn và phần bảo vệ. Các đường ở mép phải là chỗ nối của nó với lõi.

Muốn tự xem, trước hết hãy chạy quy trình dựng chip của chương này. Rồi mở layout bằng `scripts/verify/view.sh work/chip_pnr/out/uart_sram_chip.gds`, và chọn cell đó với Show As New Top.

## Các nguồn

| Net | Điện áp | Dùng cho |
|---|---|---|
| `VCCD`, `VSSD` | 1.8 V và đất | lõi, và phần logic bên trong pad |
| `VDDIO`, `VSSIO` | 3.3 V và đất | các transistor đầu ra khỏe |
| `VDDA`, `VSSA` | 3.3 V và đất | phần analog của pad |
| `VDDIO_Q`, `VSSIO_Q` | 3.3 V và đất | một bản yên tĩnh cho các mạch đầu vào |
| `VCCHIB`, `VSWITCH` | 1.8 V và 3.3 V | các nguồn phụ cho buffer đầu vào và các công tắc analog |

Vì sao lại nhiều đất như vậy? Khi một đầu ra chuyển mạch, trong thoáng chốc có một dòng lớn chạy qua sợi dây mảnh ra vỏ chip. Điện áp của nó nhảy lên. Nếu các đầu vào dùng chung đất đó, chúng có thể tưởng cú nhảy này là một tín hiệu.

Con chip có mười hai pad: bốn tín hiệu, hai cho mỗi loại `VCCD` và `VSSD`, và một cho mỗi loại `VDDIO`, `VSSIO`, `VDDA` và `VSSA`. Nguồn của lõi có hai pad mỗi loại, ở hai phía đối diện, để dòng điện có đường ngắn hơn.

![Tất cả các cell của vòng pad](../../06_io_pads/images/ring_map.svg)

*Hình 2. Vòng pad. Các pad tín hiệu rộng 80 µm, các pad nguồn rộng 75 µm. `VCCD` là 1.8 V, `VDDIO` và `VDDA` là 3.3 V, các pad `VSS` là đất. Các cell đen hẹp là connection cell, còn các spacer lấp khoảng trống giữa các cell.*

## Các file

Con chip có pad là một thiết kế thứ hai, `uart_sram_chip`. Lõi từ các chương trước nằm bên trong nó, không thay đổi. Các file của nó nằm trong `design/chip/` và `scripts/chip/`, kết quả được ghi vào `work/chip_*`, nên những gì bạn đã làm trước đây không bị ghi đè.

## Bài tập

1. Lõi là 560 x 480 µm, còn chip là 1064 x 984 µm. Lõi chiếm bao nhiêu phần diện tích chip?
2. Thiết kế của ta có bốn tín hiệu. Chip có thể có bao nhiêu pad tín hiệu trước khi phải lớn ra? Mỗi cạnh có khoảng 580 µm giữa các góc.
3. Người thiết kế gọi một con chip là "pad limited" thì nghĩa là gì?

<details>
<summary>Lời giải</summary>

1. 0.269 trong 1.047 mm², tức 26%.
2. Một pad tín hiệu rộng 80 µm, nên một cạnh chứa được 7 cái, tổng cộng 28. 8 pad nguồn (mỗi cái 75 µm) chiếm một phần trong số đó, nên còn lại khoảng 20 chỗ cho tín hiệu.
3. Kích thước chip do các pad quyết định, không phải do logic. Con chip của ta là như vậy: dù lõi nhỏ hơn, nó vẫn cần một vòng cho mười hai pad và bốn góc.

</details>

Tiếp theo: [dùng một pad](02_use_a_pad.md)
