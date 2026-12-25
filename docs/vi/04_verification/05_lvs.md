<!-- en: 6813ce7 -->
# So layout với netlist

Học xong bài này, bạn biết một công cụ lấy mạch ra từ các hình vẽ thế nào, và đọc được một báo cáo LVS.

DRC không biết mạch phải làm gì. Một con chip trống không cũng vượt qua được nó. LVS (layout versus schematic) tìm xem các hình vẽ có tạo thành đúng mạch trong netlist của bạn không.

![Hai con đường đến cùng một mạch](../../04_verification/images/lvs_flow.svg)

*Hình 1. LVS so mạch tìm được trong layout với netlist.*

```bash
scripts/verify/run_lvs.sh
```

Sau khoảng 45 giây:

```
Final result: Circuits match uniquely.
```

## Bước 1: lấy mạch ra từ hình vẽ

Magic đọc file GDS và tìm các transistor, tức là những chỗ poly cắt ngang silicon hoạt động. Những hình chạm nhau, hoặc được nối bằng một via, thuộc về cùng một net. Kết quả là một netlist SPICE. Hãy xem cổng NOR ở [bài 2](02_inside_the_gds.md):

```bash
sed -n '/^.subckt sky130_fd_sc_hd__nor2_1 /,/^.ends/p' work/lvs/uart_sram.spice
```

```
.subckt sky130_fd_sc_hd__nor2_1 VPB VNB VGND VPWR A B Y
X0 VPWR A a_109_297# VPB sky130_fd_pr__pfet_01v8_hvt ad=0.26 pd=2.52 as=0.105 ps=1.21 w=1 l=0.15
X1 VGND A Y VNB sky130_fd_pr__nfet_01v8 ad=0.169 pd=1.82 as=0.08775 ps=0.92 w=0.65 l=0.15
X2 a_109_297# B Y VPB sky130_fd_pr__pfet_01v8_hvt ad=0.105 pd=1.21 as=0.26 ps=2.52 w=1 l=0.15
X3 Y B VGND VNB sky130_fd_pr__nfet_01v8 ad=0.08775 pd=0.92 as=0.169 ps=1.82 w=0.65 l=0.15
.ends
```

Mỗi dòng là một transistor: drain, gate, source và body, rồi đến loại và kích thước. `X0` nối `VPWR` với một net tên là `a_109_297#`, còn `X2` nối net đó với `Y`. Vậy hai transistor PMOS mắc nối tiếp, như bạn đã thấy trong hình. Net này không có tên trong layout, và Magic đã tạo ra một cái tên từ vị trí của nó.

## Bước 2: so hai mạch

Netgen đọc netlist này và netlist của Innovus, rồi cố tìm bạn ghép đôi cho từng linh kiện và từng net. Tên không cần phải giống nhau. Một net được nhận ra nhờ những gì nối vào nó.

Báo cáo là `work/lvs/lvs.rpt`. Nó dài, vì trước hết từng cell được so riêng. Hãy đi đến cuối:

```
Number of devices: 501                     |Number of devices: 501
Number of nets: 593                        |Number of nets: 593
rxd                                        |rxd
clk                                        |clk
rst_n                                      |rst_n
txd                                        |txd
VGND                                       |VGND
VPWR                                       |VPWR
```

Bên trái là layout và bên phải là netlist. `VGND` là một net duy nhất ở cả hai bên, vậy các thông báo về `VGND` trong [báo cáo kết nối](../03_place_and_route/07_check.md) không phải là hở mạch thật.

Cũng như ở DRC, RAM được coi là một khối đã hoàn chỉnh. LVS kiểm tra xem mỗi dây có đến đúng chân RAM không, chứ không nhìn vào bên trong.

## Netlist phải có những gì

Script dùng `uart_sram_pg.v`. Khác với netlist để mô phỏng, nó có các chân nguồn, và có cả các tap cell cùng những cell `decap_3` ở hai đầu hàng. Về mặt logic chúng không làm gì cả, nhưng `decap_3` chứa transistor, nên Magic tìm thấy chúng trong layout. Lúc đầu chúng tôi để thiếu chúng, và LVS báo thừa hai linh kiện.

Con chip cũng cần các chân `VPWR` và `VGND` của riêng nó. `createPGPin` thêm chúng trong [bài về nguồn](../03_place_and_route/03_power.md). Thiếu chúng, Netgen kết thúc bằng `Top level cell failed pin matching`.

## Đọc một kết quả không khớp

Bắt đầu với hai con số tổng:

| Linh kiện | Số net trong layout | Có lẽ là |
|---|---|---|
| bằng nhau | ít hơn trong netlist | hai net bị chập |
| bằng nhau | nhiều hơn trong netlist | một net bị hở |
| bằng nhau | bằng nhau | nối sai, hoặc sai cell |
| khác nhau | | thiếu hoặc thừa một cell |

![Bốn lỗi, và ảnh hưởng của chúng đến số net](../../04_verification/images/lvs_mismatch.svg)

*Hình 2. Những lỗi điển hình trong layout. Ở trường hợp nào, netlist cũng là hai mối nối riêng biệt. (a) Hở mạch: thừa một net. (b) Chập mạch: thiếu một net. (c) Dây bị tráo: số net bằng nhau. (d) Sai cell: số net bằng nhau.*

Sau đó tìm `NET mismatches` và xem vài net ở bên dưới. Bỏ qua phần còn lại của báo cáo cho đến khi bạn giải thích được những net này.

## Bài tập

1. Lấy cổng đảo `sky130_fd_sc_hd__inv_2` ra từ cũng file đó. Nó có bốn transistor, trong khi một cổng đảo chỉ cần hai. Vì sao?
2. Trường hợp nào DRC sạch mà LVS thất bại? Còn ngược lại?
3. Cả 32 dây dữ liệu đến RAM bị nối sai thứ tự, trong layout lẫn trong netlist. LVS có tìm ra không?

<details>
<summary>Lời giải</summary>

1. `X0` và `X3` có ba mối nối giống nhau, `X1` và `X2` cũng vậy. Chúng mắc song song. Số 2 trong tên nghĩa là khỏe gấp đôi, và hai transistor đứng cạnh nhau cho ra điều đó.
2. Một dây kết thúc quá sớm gây ra lỗi LVS mà không gây lỗi DRC. Hai dây song song hơi quá gần nhau gây ra lỗi DRC, còn LVS vẫn khớp.
3. Không. LVS chỉ so hai bên với nhau. Nếu cả hai có cùng một lỗi thì chúng khớp. Mô phỏng sẽ tìm ra lỗi này.

</details>

Tiếp theo: [tìm bốn lỗi LVS](06_lvs_lab.md)
