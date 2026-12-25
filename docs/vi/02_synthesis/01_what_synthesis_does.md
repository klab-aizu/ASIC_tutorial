<!-- en: 717ed58 -->
# Bước tổng hợp làm gì

Học xong bài này, bạn giải thích được cái gì đi vào bước tổng hợp và cái gì đi ra, và tra được một cell trong thư viện.

Verilog nói mạch phải hoạt động thế nào. Bước tổng hợp dựng hoạt động đó bằng những cell có trong thư viện của nhà máy. Để làm việc này, Genus cần bốn thứ:

| Đầu vào | File | Để làm gì |
|---|---|---|
| Thiết kế | `design/rtl/*.v` | biết phải dựng cái gì |
| Thư viện cell | `.lib` | chức năng, độ trễ, diện tích và công suất của từng cell |
| Đường viền cell | `.lef` | kích thước thật của các cell, để ước lượng chiều dài dây |
| Constraint | `.sdc` | nó phải chạy nhanh cỡ nào và xung quanh nó có gì |

![Bốn đầu vào, một netlist và các báo cáo](../../02_synthesis/images/inputs_outputs.svg)

*Hình 1. Đầu vào và đầu ra của bước tổng hợp.*

Nó ghi ra một netlist: một file Verilog chỉ gồm các cell của thư viện và dây nối giữa chúng. Hãy so hai bên. Đây là một dòng trong `mem_ctrl.v`:

```verilog
is_write <= (rx_data == "W");
```

Trong netlist, thay vào đó bạn thấy những dòng như sau, gồm tên cell, tên của lần dùng cell đó (instance) và các chân:

```verilog
sky130_fd_sc_hd__nor2_1 g3477__6131(.A (n_..), .B (n_..), .Y (n_..));
```

## Tên của các cell

`sky130_fd_sc_hd__nor2_1` có ba phần. `sky130_fd_sc_hd` là thư viện (high density), `nor2` là chức năng, một cổng NOR hai đầu vào, còn `1` là độ khỏe. `nor2_4` có cùng chức năng nhưng transistor lớn hơn. Nó kéo dây dài nhanh hơn, chiếm nhiều diện tích hơn, và cell đứng trước phải vất vả hơn để kéo nó.

## Mở thư viện

File `.lib` là văn bản thường. Hãy tìm cổng NOR của ta trong đó:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
grep -n 'cell ("sky130_fd_sc_hd__nor2_1")' $SC/lib/sky130_fd_sc_hd__ss_100C_1v60.lib
```

Mở file bằng `less`, gõ số dòng rồi gõ `G`. Tìm những mục sau:

- `area : 3.7536`, tính bằng micron vuông
- `function : "(!A&!B)"` ở chân `Y`
- `cell_rise` và `cell_fall`, độ trễ khi đầu ra đi lên hoặc đi xuống

Độ trễ là một cái bảng. `index_1` là đầu vào thay đổi chậm đến mức nào (transition, tính bằng ns), và `index_2` là đầu ra phải kéo bao nhiêu (tải, tính bằng pF). Đầu vào chậm hoặc tải nặng thì trễ nhiều hơn. Ở [bài 4](04_read_timing.md), bạn sẽ tính một độ trễ từ bảng này rồi so với Genus.

## Các corner

Tên file kết thúc bằng `ss_100C_1v60`: transistor chậm, 100 °C, 1.60 V. Các con chip từ cùng một nhà máy không giống nhau, và khi dùng thì nhiệt độ và nguồn cũng thay đổi. Ta tổng hợp với corner chậm, vì thiết kế nào đủ nhanh ở đó thì ở mọi nơi khác cũng đủ nhanh.

RAM chỉ có corner điển hình, nên đặt cạnh những cell chậm thì độ trễ của nó quá lạc quan. Hãy nhớ điều này khi đọc báo cáo.

## Bài tập

1. Tìm `sky130_fd_sc_hd__nor2_4` trong thư viện. So với `nor2_1`, diện tích của nó thế nào?
2. `sky130_fd_sc_hd__dfrtp_1` là flip-flop ta dùng nhiều nhất. Các chân `CLK`, `D`, `RESET_B` và `Q` của nó làm gì, và reset có tác dụng ở mức nào?

<details>
<summary>Lời giải</summary>

1. 11.26 so với 3.75 micron vuông, tức là gấp ba diện tích để có độ khỏe gấp bốn. Cell nào cũng có một phần phụ không lớn lên theo transistor.
2. `CLK` là clock, `D` là đầu vào, `Q` là đầu ra. `_B` ở cuối `RESET_B` nghĩa là tích cực ở mức thấp, khớp với `rst_n` trong code Verilog của ta.

</details>

Tiếp theo: [viết constraint](02_constraints.md)
