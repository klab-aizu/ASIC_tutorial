<!-- en: 717ed58 -->
# Dùng một pad

Học xong bài này, bạn thiết lập được một pad làm đầu vào hoặc đầu ra, và biết các chế độ khác làm gì.

Trong SKY130 chỉ có một loại pad tín hiệu, và nó làm được mọi thứ. Các chân điều khiển quyết định nó là gì.

## Thử mọi chế độ

`design/labs/tb_pad.v` chỉ có một pad và không có gì khác. Hãy chạy nó:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/chip/lab_pad.sh
```

```
OE_N = 0: the chip drives the pad
  DM    OUT=0  OUT=1
  000   HiZ    HiZ
  001   HiZ    HiZ
  010   St0    Pu1
  011   Pu0    St1
  100   St0    HiZ
  101   HiZ    St1
  110   St0    St1
  111   Pu0    Pu1
```

`DM` là drive mode, gồm ba bit. Các cột cho thấy bạn sẽ đo được gì ở bond pad. `St` là một transistor khỏe, `Pu` là một điện trở vài kΩ, còn `HiZ` nghĩa là không ai kéo pad.

| `DM` | Tên | Dùng cho |
|---|---|---|
| `000` | tắt | tín hiệu analog |
| `001` | chỉ làm đầu vào | `clk`, `rst_n`, `rxd` |
| `010` | số 0 khỏe, số 1 yếu | đầu vào có điện trở kéo lên, dùng cho nút bấm |
| `011` | số 0 yếu, số 1 khỏe | tương tự, nhưng kéo xuống |
| `100` | open drain | các bus mà nhiều chip dùng chung, ví dụ I²C |
| `101` | open source | hiếm gặp |
| `110` | đầu ra khỏe | `txd` |
| `111` | đầu ra yếu | tín hiệu chậm, ít nhiễu |

![Bốn trong tám chế độ](../../06_io_pads/images/drive_modes.svg)

*Hình 1. Tầng đầu ra ở bốn trong tám chế độ. Mỗi công tắc chỉ đóng với giá trị `OUT` ghi bên cạnh nó.*

Phần thứ hai của kết quả là khi pad làm đầu vào:

```
DM = 001, OE_N = 1: the board drives the pad
  PAD=0  IN=0
  PAD=1  IN=1
  PAD=1  IN=0  with INP_DIS = 1
Both drive: DM = 110, OUT = 0, and the board sends 1
  PAD=StX  IN=x
```

`INP_DIS` tắt buffer đầu vào. Ở trường hợp cuối, chip kéo pad xuống 0 còn bo mạch kéo nó lên 1. Chương trình mô phỏng hiện X. Trên bo mạch thật, một dòng lớn chạy cho đến khi một trong hai bên hỏng.

`scripts/chip/lab_pad.sh gui` hiện cũng lần chạy đó dưới dạng sóng, trong tab Wave.

## Hai module

`design/chip/pads.v` dùng những điều trên cho hai module nhỏ:

| Chân | `pad_in` | `pad_out` |
|---|---|---|
| `DM` | `001` | `110` |
| `OE_N` (0 = kéo pad) | 1 | 0 |
| `INP_DIS` (1 = tắt đầu vào) | 0 | 1 |

`uart_sram_chip.v` nối ba `pad_in`, một `pad_out` và lõi với nhau. Bạn không thấy các pad nguồn trong Verilog. Chúng không có tín hiệu nào, nên sau này Innovus mới thêm vào.

## Các chân kết thúc bằng `_H`

`ENABLE_H`, `HLD_H_N` và ba chân khác thuộc về phía 3.3 V. Nếu bạn nối một chân như vậy lên 1 theo cách thông thường, bước tổng hợp lấy một cell 1.8 V cho nó, mà với một mạch 3.3 V thì 1.8 V không phải là một số 1 rõ ràng. Mô phỏng vẫn đạt, vì Verilog không có điện áp.

Pad có hai đầu ra dành cho việc này, `TIE_HI_ESD` và `TIE_LO_ESD`. Ta nối chúng quay lại các chân `_H` của chính pad đó:

![Tie cell cho 1.8 V, đầu ra của pad cho 3.3 V](../../06_io_pads/images/tie_loop.svg)

*Hình 2. Nối một đầu vào 3.3 V lên 1: (a) sai, tie cell chỉ cho 1.8 V, (b) đúng, dùng đầu ra mà pad có sẵn cho việc này.*

```verilog
.ENABLE_H(hi), .HLD_H_N(hi), .ENABLE_VDDA_H(hi), .ENABLE_INP_H(lo), .ENABLE_VSWITCH_H(lo),
...
.TIE_HI_ESD(hi), .TIE_LO_ESD(lo)
```

Như vậy các pad luôn bật. Các chân `_H` cũng có thể giữ pad ở một trạng thái an toàn trong lúc các nguồn đang lên. Muốn vậy cần một mạch power-on reset, mà ta không có, nên không có gì bảo vệ con chip này lúc khởi động.

## Mô phỏng và tổng hợp con chip

```bash
scripts/chip/run_sim.sh rtl
scripts/chip/run_synth.sh
```

Lệnh đầu chạy testbench của lõi, xuyên qua các pad. Nó phải kết thúc bằng `RESULT: PASS (173 reply bytes checked)`.

Bước tổng hợp mất khoảng 20 giây và in ra slack 7390 ps. Trong `design/constraints/uart_sram_chip.sdc`, tải trên `txd` giờ là 10 pF cho bo mạch. Đường chậm nhất đi từ thanh ghi của `txd` qua pad đầu ra, và riêng cái pad này đã cần 7 ns.

## Bài tập

1. Bus I²C có một điện trở nối lên 3.3 V trên bo mạch, và mỗi chip chỉ được phép kéo đường dây xuống 0. Bạn cần chế độ nào, và gửi số 1 thế nào?
2. Đổi pad của `txd` trong `pads.v` thành `DM = 001` rồi chạy mô phỏng RTL. Chuyện gì xảy ra? Xong thì đổi lại.
3. Một nút bấm nối pad xuống đất khi có người nhấn. Bạn chọn giá trị nào cho `DM`, `OE_N` và `OUT` để không cần điện trở trên bo mạch?

<details>
<summary>Lời giải</summary>

1. `100`, open drain. Muốn gửi số 1, bạn đặt `OUT` bằng 1. Pad buông ra, và điện trở kéo đường dây lên.
2. Bài test thất bại. Ở chế độ này pad không kéo gì cả, nên không câu trả lời nào ra khỏi chip.
3. `DM = 010`, `OE_N = 0`, `OUT = 1`. Pad kéo nhẹ đường dây lên 1, và nút bấm đủ khỏe để kéo nó xuống 0. `INP_DIS` phải bằng 0 để bạn đọc được nó.

</details>

Tiếp theo: [dựng một cạnh của vòng pad](03_build_one_side.md)
