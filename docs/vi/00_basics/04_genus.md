<!-- en: 998f108 -->
# Cơ bản 4: dùng Genus để tạo ra cổng

Trong bài này, bạn sẽ tự gõ từng lệnh để biến mạch của mình thành các cổng, rồi học cách đọc hai báo cáo quan trọng nhất.

| | |
|---|---|
| Cần chuẩn bị | file `my/basics/press.sv` từ [Cơ bản 1](01_first_circuit.md) |
| Làm xong sẽ có | file `my/basics/press_gates.v` |
| Công cụ | Genus của Cadence |

## Tổng hợp là gì

Chương trình mô phỏng chỉ giả vờ như mạch của bạn có thật. Muốn làm ra mạch, phải có người chọn linh kiện thật để ghép lại. Nhà máy sản xuất chip cung cấp một bộ các mạch nhỏ làm sẵn, gọi là cell: cổng AND, cổng OR, flip-flop, mỗi loại lại có vài kích cỡ. Công cụ tổng hợp đọc code của bạn rồi tìm ra một nhóm cell làm đúng việc đó.

Khóa học dùng Genus. (Một công cụ nổi tiếng khác là Design Compiler của Synopsys, các bước cũng như vậy, chỉ khác tên lệnh.) Bộ cell là thư viện mã nguồn mở SKY130 mà bạn đã tải về lúc cài đặt.

## Bước 1: khởi động Genus

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
cd my/basics
genus
```

Sau vài giây, Genus hiện dấu nhắc và chờ bạn gõ lệnh:

```
@genus:root: 1>
```

Từ lúc này, những gì bạn gõ là lệnh cho Genus, không phải cho Linux. Ngôn ngữ của các lệnh này là Tcl. Bạn gõ từng lệnh một, xong mỗi lệnh thì nhấn Enter. Genus in ra rất nhiều chữ, nhưng bạn chỉ cần để ý những dòng bắt đầu bằng `Error`.

## Bước 2: nạp thư viện cell

```tcl
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib
```

Dòng đầu cho biết thư viện nằm ở thư mục nào, trong đó biến `SC` đã được `env.sh` đặt sẵn. Dòng sau nạp file mô tả các cell: mỗi cell làm gì, lớn bao nhiêu, nhanh đến mức nào. Ở đây sẽ có vài cảnh báo về file này, bạn cứ bỏ qua.

Tên file kết thúc bằng `ss_100C_1v60`, nghĩa là các con số bên trong ứng với transistor chậm, ở 100 °C và điện áp 1.60 V. Đây là một trong những trường hợp chậm nhất, và cả khóa học dùng nó. Chip thật phải đủ nhanh trong mọi trường hợp, bài 28 sẽ kiểm tra những trường hợp còn lại.

## Bước 3: nạp thiết kế

```tcl
read_hdl -language sv press.sv
elaborate press
```

`read_hdl` đọc code và kiểm tra lỗi. `elaborate` dựng mạch trong bộ nhớ, nhưng mới chỉ bằng những linh kiện lý tưởng mà không nhà máy nào làm ra được.

## Bước 4: cho biết mạch phải nhanh đến đâu

```tcl
create_clock -name clk -period 10
set_input_delay 0 -clock clk [all_inputs]
set_output_delay 0 -clock clk [all_outputs]
```

Ba dòng này cho mạch 10 ns để đi từ đầu vào đến đầu ra. Những yêu cầu như vậy gọi là constraint (ràng buộc). Mạch nhỏ của ta không có clock, nên clock ở đây chỉ là clock giả định để đặt ra giới hạn thời gian. Nếu bạn không đặt giới hạn nào, Genus sẽ không biết nên ưu tiên tiết kiệm diện tích hay ưu tiên chạy nhanh.

## Bước 5: tổng hợp

```tcl
syn_generic
syn_map
syn_opt
```

Lệnh đầu rút gọn phần logic. Lệnh thứ hai chọn cell. Lệnh thứ ba cải thiện dần kết quả, cho đến khi đạt giới hạn thời gian với diện tích nhỏ nhất có thể. Mạch nhỏ như của ta chỉ mất vài giây, còn chip lớn có thể mất hàng giờ.

## Bước 6: Genus đã chọn những cell nào

```tcl
report_gates
```

```
          Gate           Instances  Area               Library
---------------------------------------------------------------------------
sky130_fd_sc_hd__and2_0          1  6.256    sky130_fd_sc_hd__ss_100C_1v60
---------------------------------------------------------------------------
total                            1  6.256
```

Chỉ có một cell là `and2`, tức cổng AND hai đầu vào. Đó chính là thứ bạn đã yêu cầu khi viết `&`. Tên cell nào cũng bắt đầu bằng `sky130_fd_sc_hd__`, bạn có thể bỏ qua phần này. Số `_0` ở cuối là kích cỡ, ở đây là cỡ nhỏ nhất.

Diện tích của nó là 6.256 micromet vuông. Một micromet bằng một phần nghìn milimet, nên mỗi milimet vuông chứa được khoảng 160000 cổng như thế này.

## Bước 7: mạch nhanh đến đâu

```tcl
report_timing
```

Báo cáo mở đầu bằng rất nhiều con số và kết thúc bằng một bảng:

```
# Timing Point   Flags   Arc   Edge          Cell            Fanout Load Trans Delay Arrival Instance
#                                                                   (fF)  (ps)  (ps)   (ps)  Location
#-----------------------------------------------------------------------------------------------------
  right          -       -     F     (arrival)                    1  1.8     0     0       0    (-,-)
  g11__2398/X    -       B->X  F     sky130_fd_sc_hd__and2_0      1  0.3    44   229     229    (-,-)
  run            -       -     F     (port)                       -    -     -     0     230    (-,-)
```

Bạn đọc bảng từ trên xuống. Tín hiệu xuất phát từ chân `right` ở thời điểm 0. Nó đi qua cổng AND mất 229 ps (pico giây, 1000 ps bằng 1 ns). Đến 230 ps thì nó tới chân `run`.

Ở phần đầu báo cáo có dòng `Slack:= 9770`. Slack là khoảng thời gian còn dư: cho phép 10000 ps, mạch dùng hết 230 ps. Slack dương là tốt. Slack âm nghĩa là mạch quá chậm.

## Bước 8: xem mạch bằng hình vẽ

Bước này cần có màn hình đồ họa (VNC).

```tcl
gui_show
gui_sv_load [get_db designs]
```

Một cửa sổ mở ra, hiện sơ đồ mạch của bạn: hai đầu vào, một cổng AND, một đầu ra. Bạn lăn chuột để phóng to, thu nhỏ.

Sau đó lưu kết quả rồi thoát:

```tcl
write_hdl > press_gates.v
exit
```

## Bước 9: đọc kết quả

Khi đã quay về Linux, bạn xem thử file vừa lưu:

```bash
cat press_gates.v
```

```systemverilog
module press(left, right, run);
  input left, right;
  output run;
  wire left, right;
  wire run;
  sky130_fd_sc_hd__and2_0 g11__2398(.A (left), .B (right), .X (run));
endmodule
```

Đây vẫn là Verilog, và bạn đọc được nó: một module, bên trong có một cell `and2_0` với các chân nối vào dây của bạn. File như thế này gọi là netlist. Trong một dự án chip, công cụ ở bước kế tiếp sẽ đọc file này để xếp các cell lên tấm silicon.

## Đến lượt chiếc đèn

Bây giờ ta làm lại với một mạch có clock. Các lệnh đã được viết sẵn trong một file để bạn khỏi phải gõ lại. Bạn chép file đó về cùng với thiết kế:

```bash
cp ../../labs/00_basics/blink.sv ../../labs/00_basics/genus_blink.tcl .
cat genus_blink.tcl
genus -files genus_blink.tcl
```

Lệnh `cat` hiện nội dung file. Các lệnh trong đó vẫn như ở trên, chỉ thay `press` bằng `blink`. Khác biệt duy nhất là thiết kế này có clock thật, nên `create_clock` được đưa thêm tên chân clock. Tùy chọn `-files` chạy hết các lệnh, sau đó Genus chờ bạn.

Trước khi đọc tiếp, bạn thử đoán xem sẽ có bao nhiêu cell? Trong code có một flip-flop và một dấu `~` để đảo giá trị.

```
           Gate            Instances   Area               Library
-----------------------------------------------------------------------------
sky130_fd_sc_hd__dfrbp_1          1  28.778    sky130_fd_sc_hd__ss_100C_1v60
-----------------------------------------------------------------------------
total                             1  28.778
```

Chỉ có một. `df` là flip-flop, còn `r` cho biết flip-flop này có reset. Loại này có sẵn hai đầu ra, một là giá trị đang lưu, một là giá trị đảo của nó, nên Genus không cần thêm cổng nào cho dấu `~`. Bạn xem hình rồi thoát bằng `exit`:

```tcl
gui_show
gui_sv_load [get_db designs]
```

![Sơ đồ mạch của blink](../../00_basics/images/blink_schematic.png)

*Hình 1. Flip-flop trong Genus. Đầu ra thứ hai vòng về đầu vào dữ liệu.*

Bạn so sánh hai diện tích: nhớ một bit tốn 28.8, còn cổng AND chỉ tốn 6.3. Nhớ là việc đắt đỏ, và bạn sẽ gặp lại điều này ở gần như mọi bài sau.

## Cách làm nhanh

Từ giờ trở đi, một script sẽ gõ các lệnh này thay bạn:

```bash
cd ~/WORKSPACE/rtl_design
scripts/synth.sh labs/00_basics/press.sv labs/00_basics/blink.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
press              -              10          6       0.38       1      0
blink              -              10         29       1.06       1      1
```

| Cột | Ý nghĩa |
|---|---|
| `design` | tên module |
| `param` | một thông số của thiết kế, là `-` nếu không có. Bạn sẽ gặp ở bài 5. |
| `limit ns` | thời gian bạn cho phép, mặc định là 10 ns |
| `area um2` | tổng diện tích các cell, tính bằng micromet vuông |
| `delay ns` | thời gian mà đường chậm nhất cần |
| `cells` | số cell |
| `FFs` | số flip-flop trong đó, cũng là số bit mà mạch nhớ được |

Độ trễ của `press` ở đây là 0.38 ns, trong khi lúc nãy là 0.23 ns. Lý do là script giả định đầu vào được đẩy bởi một cổng thật và đầu ra có nối với dây thật, và cả hai đều tốn thời gian.

Các báo cáo ở bước 6 và bước 7 được lưu thành file, mỗi thiết kế một thư mục:

```bash
cat work/synth/press_10/gates.rpt
cat work/synth/press_10/timing.rpt
```

Các lệnh mà script dùng nằm trong `scripts/lib/genus.tcl`. Đến giờ bạn đã biết gần hết chúng.

<details>
<summary>Máy bạn không có Genus? Hãy dùng công cụ miễn phí</summary>

Khi không tìm thấy Genus, `scripts/synth.sh` sẽ dùng Yosys và in ra cùng loại bảng, chỉ khác đôi chút về con số. Bạn hãy đọc từ bước 2 đến bước 9 để hiểu quá trình, sau đó chạy các lệnh trong phần "Cách làm nhanh".

</details>

Tiếp theo: [Cơ bản 5, cách làm một bài tập](05_an_exercise.md)
