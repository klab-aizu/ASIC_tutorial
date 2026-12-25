<!-- en: 717ed58 -->
# Một cell trong mọi loại file

Học xong bài này, bạn mở được một file thư viện và tìm ra thứ mình cần. Chương nào sau đây cũng dùng đến kỹ năng này.

Ta lấy cell đơn giản nhất, cổng đảo `sky130_fd_sc_hd__inv_1`. Tên của nó có ba phần: thư viện, chức năng, và độ khỏe.

## Verilog: nó làm gì

```bash
sed -n '/^module sky130_fd_sc_hd__inv_1 /,/^endmodule/p' $SC/verilog/sky130_fd_sc_hd.v | less
```

Có vài phiên bản, có và không có chân nguồn. Bản có chân nguồn gồm một `not`, và phía sau là một phép kiểm tra rằng `VPWR` bằng 1 và `VGND` bằng 0. Không có nguồn thì đầu ra là X. Trong đó không có độ trễ nào. Sau này ModelSim lấy độ trễ từ một file khác.

## SPICE: các transistor

```bash
sed -n '/^.subckt sky130_fd_sc_hd__inv_1 /,/^.ends/p' $SC/spice/sky130_fd_sc_hd.spice
```

```
.subckt sky130_fd_sc_hd__inv_1 A VGND VNB VPB VPWR Y
X0 VGND A Y VNB sky130_fd_pr__nfet_01v8 w=650000u l=150000u
X1 VPWR A Y VPB sky130_fd_pr__pfet_01v8_hvt w=1e+06u l=150000u
.ends
```

Hai transistor, một NMOS nối xuống đất và một PMOS nối lên nguồn. Cả cổng đảo chỉ có vậy. PMOS rộng hơn, 1 µm thay vì 0.65 µm, vì với cùng độ rộng thì nó dẫn điện kém hơn.

![Hai transistor của cổng đảo, và cách nó chuyển mạch](../../00_setup/images/inverter.svg)

*Hình 1. (a) Mạch của cổng đảo. (b) Độ trễ được đo giữa điểm 50% của hai cạnh. Input transition là thời gian kéo dài của cạnh đầu vào. Tải lớn hơn làm cạnh đầu ra chậm hơn.*

Khi `A` xuống, PMOS dẫn và kéo `Y` lên. Ngược lại, NMOS kéo nó xuống. Độ trễ là thời gian giữa hai cạnh, đo ở mức một nửa điện áp nguồn.

## LEF: cái hộp và các chân

```bash
sed -n '/^MACRO sky130_fd_sc_hd__inv_1$/,/^END sky130_fd_sc_hd__inv_1$/p' $SC/lef/sky130_fd_sc_hd.lef | less
```

```
  SIZE 1.380 BY 2.720 ;
  SITE unithd ;
  PIN A
    DIRECTION INPUT ;
    PORT
      LAYER li1 ;
        RECT 0.320 1.075 0.650 1.315 ;
```

Cell rộng 1.38 µm và cao 2.72 µm. Mọi cell đều cao như vậy, để chúng xếp vừa thành hàng. Chân `A` là một hình chữ nhật trên lớp `li1`, và bộ đi dây phải nối trúng vào đó. File này không nhắc gì đến transistor.

## Liberty: nó nhanh cỡ nào

```bash
grep -n 'inv_1"' $SC/lib/sky130_fd_sc_hd__tt_025C_1v80.lib | head -3
```

Mở file bằng `less`, gõ số dòng rồi gõ `G`, bạn đến ngay chỗ đó. Tìm những dòng sau:

| Dòng | Nghĩa |
|---|---|
| `area : 3.7536` | 1.38 x 2.72 µm² |
| `capacitance : 0.0023020` | tải của đầu vào `A`, 2.3 fF |
| `function : "(!A)"` | đầu ra là đảo của `A` |
| `max_capacitance : 0.1812840` | tải lớn nhất nó kéo được, 181 fF |

Tiếp theo là các bảng. Đây là một phần của `cell_rise`, độ trễ cho đến khi đầu ra đã lên, tính bằng ns:

| Cạnh đầu vào | Tải 3.6 fF | 9.5 fF | 25.4 fF | 67.9 fF |
|---|---|---|---|---|
| 0.023 ns | 0.044 | 0.078 | 0.168 | 0.409 |
| 0.053 ns | 0.057 | 0.090 | 0.181 | 0.419 |
| 0.122 ns | 0.085 | 0.121 | 0.211 | 0.450 |

Tải lớn hơn thì trễ nhiều hơn. Cạnh đầu vào chậm cũng làm trễ nhiều hơn. Mọi con số timing trong khóa học này đều đến từ những bảng như vậy.

## Độ khỏe

`inv_1`, `inv_2`, `inv_4` và `inv_8` làm cùng một việc:

![Bốn cổng đảo với 1, 2, 4 và 8 cặp transistor](../../00_setup/images/inverters.png)

Mỗi đường màu đỏ là một gate. Cell lớn hơn chỉ đơn giản là có nhiều transistor mắc song song hơn. Các độ trễ sau ứng với tải 25.4 fF và cạnh đầu vào 0.053 ns:

| Cell | Diện tích (µm²) | Tải đầu vào (fF) | Trễ cạnh lên (ns) | Trễ cạnh xuống (ns) |
|---|---|---|---|---|
| `inv_1` | 3.75 | 2.3 | 0.181 | 0.114 |
| `inv_2` | 3.75 | 4.5 | 0.115 | 0.069 |
| `inv_4` | 6.26 | 9.0 | 0.085 | 0.050 |
| `inv_8` | 11.26 | 17.7 | 0.066 | 0.039 |

Cell lớn thì nhanh hơn, nhưng cell đứng trước nó phải kéo một đầu vào lớn hơn. Vì vậy các công cụ không dùng cell lớn nhất ở mọi nơi.

## Các corner bằng con số

Cùng một `inv_1`, cùng cạnh và tải, trong ba file:

| Corner | Trễ cạnh lên (ns) | Trễ cạnh xuống (ns) | Công suất rò (nW) |
|---|---|---|---|
| `ff_n40C_1v95` | 0.140 | 0.080 | 0.003 |
| `tt_025C_1v80` | 0.181 | 0.114 | 0.005 |
| `ss_100C_1v60` | 0.263 | 0.202 | 4.026 |

Từ corner nhanh đến corner chậm, độ trễ tăng gần gấp đôi. Công suất rò phụ thuộc chủ yếu vào nhiệt độ. Giữa hai dòng cuối, nó tăng khoảng 750 lần. Trong file `tt_100C_1v80`, nơi chỉ có nhiệt độ khác với `tt_025C_1v80`, nó là 1.158 nW, vẫn gấp khoảng 220 lần.

## GDS: các hình vẽ

Bức ảnh ở trên được tạo từ file GDS. Ở [chương 4](../04_verification/02_inside_the_gds.md), bạn sẽ tự mở một cell như vậy và tìm hai transistor bên trong.

## Bài tập

1. `inv_1` và `inv_2` có cùng diện tích. Vậy có khi nào ta lại dùng `inv_1`?
2. Trong `tt_025C_1v80`, với cùng cạnh và tải, `nand2_1` có độ trễ cạnh lên 0.197 ns còn `nor2_1` là 0.377 ns. Hãy xem transistor của chúng trong file SPICE. Khác biệt từ đâu ra?
3. Một `inv_1` kéo bốn `inv_4`. Không tính dây thì tải lớn bao nhiêu, và với cạnh 0.053 ns thì độ trễ cạnh lên khoảng bao nhiêu?

<details>
<summary>Lời giải</summary>

1. Đầu vào của nó chỉ có một nửa tải. Nếu đầu ra không phải kéo gì nhiều, `inv_1` làm cho cell đứng trước nhanh hơn, và nó tốn ít công suất hơn.
2. Trong cổng NOR, hai transistor PMOS mắc nối tiếp, nên đầu ra phải được kéo lên qua cả hai. Trong cổng NAND, chúng mắc song song, và chỉ cần một cái. Vì vậy bước tổng hợp thích dùng cổng NAND trên các đường chậm.
3. 4 x 9.0 = 36 fF. Trong bảng, giá trị này nằm giữa 25.4 fF (0.181 ns) và 67.9 fF (0.419 ns). Đi một phần tư quãng đường thì được khoảng 0.24 ns.

</details>

Tiếp theo: [thiết kế](../01_rtl_simulation/01_design.md)
