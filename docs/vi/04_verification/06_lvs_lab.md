<!-- en: b7114ec -->
# Thực hành: tìm bốn lỗi LVS

Trong bài thực hành này, bạn nhận bốn con chip không khớp với netlist của chúng. DRC sẽ không phàn nàn gì về cả bốn. Với mỗi con chip, hãy tìm xem sai cái gì và sai ở đâu.

| Lab | Gợi ý |
|---|---|
| `lvs1` | có chuyện xảy ra với một sợi dây |
| `lvs2` | có chuyện xảy ra với hai sợi dây |
| `lvs3` | có người sửa netlist sau khi layout đã xong |
| `lvs4` | mọi thứ đều đã nối, nhưng không đúng chỗ |

Mỗi lab mất tối đa 45 giây. Hãy cố làm xong một lab rồi mới mở lời giải của nó.

## Lab 1, ta cùng làm

```bash
scripts/verify/lab.sh lvs1
```

```
Final result: Netlists do not match.
Layout: work/labs/lvs1.gds   Netlist: work/labs/lvs1.v   Report: work/labs/lvs1/lvs.rpt
```

Bắt đầu với các con số tổng:

```bash
grep "Number of" work/labs/lvs1/lvs.rpt | tail -2
```

```
Number of devices: 501                     |Number of devices: 501
Number of nets: 594 **Mismatch**           |Number of nets: 593 **Mismatch**
```

Layout thừa một net. Theo bảng ở [bài trước](05_lvs.md), có lẽ một net bị hở. Net nào?

```bash
sed -n '/NET mismatches/,/Netlists do/p' work/labs/lvs1/lvs.rpt
```

```
Net: sky130_sram_1kbyte_1rw1r_32x256_8_0/d |Net: ram_dout[6]
  sky130_sram_1kbyte_1rw1r_32x256_8/dout0[ |  sky130_fd_sc_hd__or2_0/A = 1
                                           |  sky130_sram_1kbyte_1rw1r_32x256_8/dout0[
                                           |
Net: sky130_fd_sc_hd__or2_0_0/A            |(no matching net)
  sky130_fd_sc_hd__or2_0/A = 1             |
```

Trong netlist, `ram_dout[6]` nối đầu ra của RAM với đầu vào của một cổng OR. Trong layout có hai net, một net chỉ có RAM và một net chỉ có cổng OR. Sợi dây giữa chúng bị đứt.

Giờ hãy tìm chỗ đứt. Mở layout:

```bash
scripts/verify/view.sh work/labs/lvs1.gds
```

1. Đi đến 258.4, 90 bằng Display > Goto Position. Đây là dây của `ram_dout[6]`, ngay dưới RAM. Bạn đã lần theo nó ở [bài đi dây](../03_place_and_route/06_routing.md).
2. Mở Tools > Trace Net rồi bấm nút Trace Net.
3. Bấm vào dây met4 chạy dọc (71/20).

KLayout lần theo sợi dây qua mọi lớp và tô sáng nó. Nó đi xuống từ RAM và dừng lại ở y = 65.2. Phóng to vào đó:

![Dây met2 bị đứt một đoạn](../../04_verification/images/lab_open.png)

Dây met2 ở giữa bị hở 0.6 µm.

Với một thiết kế bạn chưa quen, bạn có thể hỏi Innovus vị trí của một net. Mở thiết kế đã đi dây bằng `scripts/innovus/open.sh 4_route`, rồi gõ `selectNet {ram_dout[6]}` và `zoomSelected`.

## Lab 2, 3 và 4

Giờ đến lượt bạn:

```bash
scripts/verify/lab.sh lvs2
scripts/verify/lab.sh lvs3
scripts/verify/lab.sh lvs4
```

Ở lab 3, báo cáo trông khác đi. Các con số tổng lớn hơn, vì Netgen bó tay với vài cell và quay sang so từng transistor của chúng. Những cái tên ở cuối vẫn dẫn bạn đến đúng cell.

<details>
<summary>Lời giải lab 2</summary>

Layout có 592 net, ít hơn netlist một net. Một net bên trái có đủ các mối nối của hai net bên phải, `u_tx/n_22` và `CTS_6`. Chúng bị chập với nhau.

`CTS_6` là một net clock. Nó kéo 16 flip-flop, nên con chip này sẽ không chạy được chút nào.

Hai dây chạy cạnh nhau trên met2 ở gần 215.7, 60. Một mảnh met2 nhỏ nối chúng lại:

![Một mảnh met2 nối hai dây](../../04_verification/images/lab_short.png)

Với DRC thì đây là một hình hợp lệ: đủ rộng, và không có khe nào quá nhỏ.

</details>

<details>
<summary>Lời giải lab 3</summary>

Tìm `Instance:` ở cuối báo cáo. Bên trái luôn hiện `nor2_1`, bên phải luôn là `u_ctrl/g3450__5107`. Hãy tra nó:

```bash
grep "g3450__5107" work/labs/lvs3.v work/pnr/out/uart_sram_pg.v
```

Trong netlist của lab, cell này là `nand2_1`. Trong layout, nó là `nor2_1`. Hai con số tổng bằng nhau, vì cả hai cell đều có bốn transistor.

Trong thực tế, chuyện này xảy ra khi có người sửa netlist vào phút cuối mà quên layout.

</details>

<details>
<summary>Lời giải lab 4</summary>

Hai dây địa chỉ của RAM bị tráo, `addr0[2]` và `addr0[5]`. Báo cáo hiện `FE_OFN4_ram_addr_5` và `FE_OFN7_ram_addr_2`, cả hai bên đều có cùng loại mối nối. Báo cáo cắt bớt những tên chân dài, nên hãy so các chân trong hai netlist:

```bash
diff work/labs/lvs4.v work/pnr/out/uart_sram_pg.v
```

Một con chip bị tráo dây như vậy sẽ vượt qua mọi mô phỏng của bộ nhớ. Từ nào cũng được ghi vào một địa chỉ sai rồi đọc lại từ đúng địa chỉ sai đó. Với UART của ta, chuyện này chẳng bao giờ thành vấn đề. Nó thành vấn đề ngay khi có thứ khác đọc cùng RAM này.

</details>

## Đã sẵn sàng để sản xuất chưa?

Chưa. Bảng này cho biết thiết kế đang ở đâu:

| Kiểm tra | Tình trạng |
|---|---|
| timing trong Innovus | xong |
| mô phỏng ở mức cổng | đạt |
| DRC và LVS | sạch, không tính bên trong RAM |
| timing bằng công cụ thứ hai, công suất | [chương sau](../05_timing_power/01_first_session.md) |
| I/O pad | [chương cuối](../06_io_pads/01_what_a_pad_does.md) |
| seal ring, metal fill, mật độ kim loại | không có trong khóa học này |

Seal ring bảo vệ mép con chip khi nó được cắt ra khỏi wafer. Metal fill đặt những hình giả vào các vùng trống, vì nhà máy cần lượng kim loại ở mọi nơi gần như nhau. Chúng thường được làm ở tận cuối cùng, và nhiều khi nhà máy tự thêm vào.

## Bài tập

1. Mô phỏng ở mức cổng có tìm ra lỗi của lab 1, lab 2 hay lab 3 không? Nó dùng netlist của Innovus.
2. Sửa lab 1 trong KLayout rồi chạy LVS trên đó. Bạn cần `edit`, và `GDS=... scripts/verify/run_lvs.sh` kiểm tra file của chính bạn.

<details>
<summary>Lời giải</summary>

1. Lab 1 và 2 là lỗi trong layout, mà mô phỏng không bao giờ nhìn đến layout. Ở lab 3, chính netlist bị sai, nên mô phỏng có thể tìm ra. Và đúng là vậy: chúng tôi nhận được `no reply` ở lần đọc đầu tiên, vì cổng này là một phần của bộ điều khiển.
2. Vẽ một hình chữ nhật trên met2 (69/20) từ 256.84, 64.5 đến 256.98, 65.3. Nó phủ lên cả hai đầu dây. Chọn lớp trong danh sách trước, rồi chọn Box trên thanh công cụ, và chỉnh lại các con số bằng `q`. Khi đó LVS kết thúc bằng `Circuits match uniquely`.

</details>

Tiếp theo: [timing với PrimeTime](../05_timing_power/01_first_session.md)
