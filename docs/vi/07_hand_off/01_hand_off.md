<!-- en: f80bd4f -->
# Bài 28: bàn giao

Học xong bài này, bạn viết được constraint cho một con chip, chạy được quy trình tổng hợp đầy đủ, kiểm tra các cổng ở bốn corner, và mô phỏng chúng với độ trễ thật. Khi đó, thiết kế đã sẵn sàng cho những người làm layout.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/28_hand_off/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Cho đến giờ, `synth.sh` đã làm việc tổng hợp thay bạn, với vài giả định cho đơn giản: đầu vào đến ngay đầu chu kỳ, đầu ra được dùng trọn chu kỳ, và clock thì hoàn hảo. Để so sánh hai thiết kế, như vậy là đủ. Với một con chip thật, phải có người mô tả môi trường xung quanh nó. Ở công ty, đó thường là việc của nhóm front-end, tức là việc của bạn.

![Từ RTL đến lúc bàn giao](../../07_hand_off/images/flow.svg)

*Hình 1. Các bước của bài này. Nhóm layout nhận netlist và các constraint.*

Con chip ở đây là phiên bản 3 của mạch đọc chữ số, bản nhỏ với điểm ảnh 4 bit. Module trên cùng mới, `reader.sv`, có thêm một khối lo việc reset. Trước hết, bạn chạy mô phỏng RTL để biết điểm xuất phát:

```bash
scripts/sim.sh labs/28_hand_off/tb_reader.sv
```

```
20 pictures, 20 read correctly, clock period 10.00 ns
RESULT: PASS
```

## Một reset sạch sẽ

Tín hiệu reset đến từ một nút bấm hoặc từ chip khác, nên nó có thể thay đổi bất cứ lúc nào. Lúc reset bắt đầu thì không sao. Lúc kết thúc mới nguy hiểm. Nếu `rst_n` lên 1 quá sát một cạnh clock, vài flip-flop thoát khỏi reset ngay chu kỳ này, vài cái khác thì muộn hơn một chu kỳ. Khi đó, máy trạng thái có thể khởi động ở một trạng thái không hề tồn tại.

Flip-flop có hai phép kiểm tra timing dành cho việc này. *Recovery time* cho biết reset phải kết thúc trước cạnh clock bao lâu. *Removal time* cho biết sau cạnh clock, reset còn phải giữ thêm bao lâu. Chúng giống như setup và hold, nhưng dành cho chân reset.

Bạn mở `reset_sync.sv`:

```systemverilog
// The reset starts at once, also without a clock. It ends in the middle of a clock cycle,
// so that all flip-flops have half a cycle until the next rising edge.
module reset_sync (
  input  logic clk, rst_n_in,
  output logic rst_n
);
  logic first, second;
  always_ff @(posedge clk or negedge rst_n_in)
    if (!rst_n_in) {second, first} <= 2'b00;
    else           {second, first} <= {first, 1'b1};

  always_ff @(negedge clk or negedge rst_n_in)   // the falling edge
    if (!rst_n_in) rst_n <= 0;
    else           rst_n <= second;
endmodule
```

![Reset bắt đầu ngay và kết thúc ở cạnh xuống](../../07_hand_off/images/reset.svg)

*Hình 2. Reset bên trong chip bắt đầu cùng lúc với chân bên ngoài. Nó kết thúc ở một cạnh xuống, cách xa cả hai cạnh lên.*

`first` và `second` là bộ đồng bộ của bài 16. Đầu vào là hằng số 1, sau khi hết reset thì đi lần lượt qua hai flip-flop. Flip-flop cuối cùng làm việc ở cạnh xuống. Đây là chỗ duy nhất trong khóa học ta dùng cạnh này.

## Các constraint

Các constraint nằm trong `reader.sdc`. SDC là định dạng mà gần như mọi công cụ tổng hợp, timing và layout đều đọc được:

```tcl
# The surroundings of the digit reader. Times in ns, capacitance in pF.

# 1. The clock: 100 MHz
create_clock -name clk -period 10 [get_ports clk]
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold  0.1 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

# 2. The other chips use a part of the cycle, too
set_input_delay  3 -clock clk [get_ports {in_valid pixel[*]}]
set_output_delay 3 -clock clk [get_ports {in_ready out_valid result[*]}]

# 3. What is connected to the pins
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n in_valid pixel[*]}]
set_load 0.05 [all_outputs]

# 4. Exceptions: rst_n may come at any time, reset_sync takes care of it
set_false_path -from [get_ports rst_n]
```

Ta xem từng phần một.

**Clock.** Chu kỳ là mục tiêu: 10 ns. *Uncertainty* (độ bất định) là khoảng thời gian ta trừ bớt của mọi đường. Trước khi có layout, dây clock chưa tồn tại. Sau này, clock sẽ đến flip-flop này sớm hơn flip-flop kia, và mỗi chu kỳ sẽ dài hoặc ngắn hơn chu kỳ trước một chút. Ta để dành 0.5 ns cho việc đó. Với hold thì chỉ 0.1 ns, vì ở đó cả hai flip-flop nhìn vào cùng một cạnh clock, và chỉ chênh lệch giữa chúng mới quan trọng. *Transition* là thời gian tín hiệu clock cần để đi lên.

**Độ trễ bên ngoài.** Một điểm ảnh đi ra từ flip-flop của một chip khác. Nó cần thời gian để ra khỏi chip đó và đi qua dây. `set_input_delay 3` nói rằng việc này mất 3 ns, vậy khi điểm ảnh đến chân của ta thì chu kỳ đã trôi qua 3 ns. `set_output_delay 3` nói rằng chip tiếp theo cần kết quả sớm hơn cạnh clock của nó 3 ns.

![Một chu kỳ được chia ra thế nào](../../07_hand_off/images/io_budget.svg)

*Hình 3. Phần còn lại cho logic của ta. Phần gạch chéo là uncertainty.*

**Các chân.** Một cell mạnh lái các đầu vào của ta, và mỗi đầu ra phải lái 0.05 pF. Nếu thiếu những dòng này, công cụ sẽ giả định nguồn lái hoàn hảo và không có tải nào.

**Ngoại lệ.** `set_false_path` bảo công cụ bỏ qua timing của một đường. Chân reset có thể thay đổi bất cứ lúc nào và đã có `reset_sync` lo, nên ở đó không có gì phải kiểm tra. Bạn hãy cẩn thận với lệnh này. Nếu viết nó cho nhầm đường, sẽ không ai kiểm tra đường đó nữa. Bên cạnh mỗi ngoại lệ, bạn hãy ghi lý do.

> **Đoán trước:** ở bài 27, phiên bản 3 chiếm 27879 um<sup>2</sup> và mất 8.65 ns, với giới hạn 10 ns. Bây giờ ta lấy đi 0.5 ns cho uncertainty và thêm khối reset. Con chip có còn vừa 10 ns không? Nó có lớn hơn không?

## Tổng hợp đầy đủ

Bạn mở `synth.tcl` bên cạnh bài này. Phần lớn các lệnh bạn đã biết từ [bài số 4 của phần Cơ bản](../00_basics/04_genus.md). Những lệnh sau là mới:

| Lệnh | Tác dụng |
|---|---|
| `lp_insert_clock_gating` | ngắt clock của những thanh ghi đang giữ nguyên giá trị, như ở bài 27 |
| `dont_use` | cấm dùng những cell ta không muốn, ở đây là các cell làm trễ và các cell dành cho thiết kế công suất thấp đặc biệt |
| `check_design -unresolved` | tìm những module được dùng nhưng không tồn tại |
| `read_sdc` | đọc các constraint |
| `check_timing_intent` | tìm lỗ hổng trong các constraint |
| `report_design_rules` | cho biết cell nào phải lái quá nhiều, hoặc tín hiệu nào lên quá chậm |
| `write_sdf` | ghi độ trễ của từng cell vào một file cho chương trình mô phỏng |

Chạy lệnh sau, mất khoảng ba phút:

```bash
scripts/hand_off.sh synth
```

```
check of the constraints:
 Timing exceptions with no effect                                                          1
 Inputs without clocked external delays                                                    1
                                                                           Total:          2
area: 24981 um2 in 2611 cells
slack of the slowest path: 0.000 ns
The results are in work/hand_off/reader
```

Mạch vừa khít, và còn nhỏ hơn ở bài 27. Diện tích giảm nhờ clock gating: thanh ghi giữ nguyên giá trị thì không cần multiplexer trước từng bit nữa. Slack bằng 0 là chuyện bình thường. Khi một đường đã đủ nhanh, Genus chọn cell nhỏ hơn để tiết kiệm diện tích, cho đến khi không còn dư gì.

### Đọc các cảnh báo

Công cụ in ra hàng trăm dòng, và phần lớn không quan trọng. Bạn phải biết những dòng quan trọng. Hai dòng đầu ở trên đến từ `check_timing.rpt`. Bạn tra xem chúng có nghĩa gì:

```bash
less work/hand_off/reader/check_timing.rpt
```

Nhấn phím cách để sang trang tiếp theo, nhấn `q` để thoát.

1. "Inputs without clocked external delays" nêu tên `rst_n`. Đúng vậy, ta cố ý không khai báo độ trễ cho nó.
2. "Timing exceptions with no effect" nêu tên dòng `set_false_path`. `rst_n` không có độ trễ, nên Genus vốn đã không có đường nào để kiểm tra ở đó, và ngoại lệ này không thay đổi gì. Ta vẫn giữ dòng đó, vì các công cụ khác và những người khác cũng đọc file này.

Cả hai cảnh báo đều có lời giải thích. Nếu có cảnh báo thứ ba mà bạn không giải thích được, hãy dừng ở đây và tìm nguyên nhân. Bài tập 2 cho thấy thiếu một dòng có thể đắt đến mức nào.

Sau đó bạn xem các báo cáo khác trong `work/hand_off/reader`:

| File | Cần xem gì |
|---|---|
| `check_design.rpt` | "Unresolved References", "Undriven" và "Multidriven" đều phải bằng 0 |
| `timing.rpt` | các đường chậm nhất: chúng có bắt đầu và kết thúc ở nơi bạn chờ đợi không? |
| `rules.rpt` | "no violations" cho transition và điện dung |
| `gating.rpt` | bao nhiêu flip-flop có clock ngắt được: ở đây là 97.8% |
| `area.rpt`, `gates.rpt` | kích thước, và những cell nào đã được dùng |

Trong `timing.rpt`, đường chậm nhất đi từ thanh ghi chứa tích `core_conv_p_reg` đến tổng `core_conv_sum_reg`. Đó là các bộ cộng cho chín tích của lớp tích chập.

## Bốn corner

Lâu nay ta luôn tổng hợp với transistor chậm ở 100 °C và 1.60 V. Nhưng con chip cũng phải chạy được vào mùa đông, và cả khi nhà máy có một ngày đẹp trời cho ra toàn transistor nhanh. Một tổ hợp của tốc độ transistor, nhiệt độ và điện áp gọi là một *corner*, và thư viện cell có một file cho mỗi corner.

> **Đoán trước:** khi lạnh đi, con chip chạy nhanh hơn hay chậm hơn?

PrimeTime đọc netlist cùng `reader.sdc` rồi kiểm tra setup và hold ở bốn corner. Bạn chạy lệnh sau (lần đầu còn phải chuẩn bị các thư viện, mất thêm nửa phút):

```bash
scripts/hand_off.sh timing
```

```
corner         meaning                                  setup ns    paths    hold ns    paths
ss_100C_1v60   slow transistors, hot, low voltage          -0.01        1       0.60        0
ss_n40C_1v60   slow transistors, cold, low voltage         -1.03        8       0.62        0
tt_025C_1v80   typical transistors                          2.61        0       0.26        0
ff_n40C_1v95   fast transistors, cold, high voltage         3.10        0       0.14        0
```

Cột "paths" đếm số điểm cuối có slack âm. Số -0.01 ở dòng đầu chỉ là chênh lệch làm tròn giữa Genus và PrimeTime. Dòng thứ hai mới là vấn đề thật: khi lạnh, con chip chậm quá 1.03 ns.

Hầu hết mọi người đoán ngược lại, và ở điện áp cao thì họ đúng. Cái lạnh tác động đến transistor theo hai cách. Electron di chuyển dễ hơn, làm transistor nhanh hơn. Đồng thời transistor cần điện áp cao hơn mới mở, làm nó chậm đi. Ở 1.60 V, điện áp chẳng còn dư bao nhiêu, nên tác động thứ hai thắng. Hiện tượng này gọi là *temperature inversion* (đảo ngược theo nhiệt độ).

Bạn nhìn cả cột hold nữa. Transistor càng nhanh thì con số này càng xấu, vì giá trị mới chạy qua phần logic quá sớm. Đó là lý do người ta kiểm tra hold ở corner nhanh và setup ở corner chậm.

### Sửa lại

Ta đã tổng hợp với nhầm corner. Bạn chạy lại với thư viện lạnh bằng cách thêm từ `cold`, rồi kiểm tra các corner một lần nữa:

```bash
scripts/hand_off.sh synth cold
scripts/hand_off.sh timing cold
```

```
area: 25128 um2 in 2647 cells
slack of the slowest path: 0.078 ns
The results are in work/hand_off/cold
corner         meaning                                  setup ns    paths    hold ns    paths
ss_100C_1v60   slow transistors, hot, low voltage           0.91        0       0.60        0
ss_n40C_1v60   slow transistors, cold, low voltage          0.07        0       0.62        0
tt_025C_1v80   typical transistors                          2.61        0       0.26        0
ff_n40C_1v95   fast transistors, cold, high voltage         3.10        0       0.14        0
```

Bây giờ mọi corner đều ổn, chỉ tốn thêm 0.6% diện tích. Nếu làm xong layout rồi mới phát hiện ra, việc sửa sẽ vất vả hơn nhiều. Đây là phiên bản ta sẽ bàn giao.

Những con số này chưa tính đến dây. Layout sẽ thêm độ trễ của dây vào, và công cụ layout sẽ thay vài cell bằng loại mạnh hơn để lấy lại thời gian. Khoản uncertainty 0.5 ns cũng là phần dự phòng cho việc này.

## Mô phỏng các cổng

Phép kiểm tra timing tin mọi điều bạn viết trong constraint. Mô phỏng ở mức cổng thì không đọc constraint. Nó dùng netlist, một mô hình Verilog cho mỗi cell, và các độ trễ trong file SDF. Testbench vẫn như trước. Ở mỗi cạnh clock, từng flip-flop kiểm tra setup, hold, recovery và removal của mình. Nếu có phép kiểm tra nào không đạt, đầu ra thành X.

Bạn chạy với 20 ảnh:

```bash
scripts/hand_off.sh gates cold
```

```
timing violations: 0
20 pictures, 20 read correctly, clock period 10.00 ns
RESULT: PASS
```

Bạn cũng có thể chạy cả 200 ảnh, mất một phút rưỡi. Ở máy chúng tôi, kết quả giống hệt mô hình, đúng 198 ảnh:

```bash
scripts/hand_off.sh gates cold +n=200
```

Bạn xem lúc khởi động trong cửa sổ ModelSim:

```bash
scripts/hand_off.sh gates cold gui +n=1
```

Bấm tab `Wave`, gõ `wave zoom range 0ns 160ns` vào `Transcript` rồi nhấn Enter.

![Reset trong mô phỏng ở mức cổng](../../07_hand_off/images/gate_reset.png)

*Hình 4. `rst_n` kết thúc ở 38 ns, chẳng trùng với cạnh nào. Reset bên trong kết thúc sau cạnh xuống ở 60 ns.*

`result` chưa xác định cho đến khi ảnh đầu tiên xong. Thanh ghi của nó không có reset, và cũng không cần, vì không ai nhìn nó trước khi `out_valid` bằng 1. Còn những đầu ra như `in_ready` và `out_valid` thì sau reset không bao giờ được là X. Testbench có kiểm tra điều này.

### Mô phỏng này đã phát hiện ra gì

`reset_sync` đầu tiên của chúng tôi có hai flip-flop, cả hai đều ở cạnh lên. Hầu hết sách viết như vậy. Mô phỏng RTL báo đúng, và PrimeTime không phàn nàn gì về reset ở bất kỳ corner nào. Mô phỏng ở mức cổng thì cho kết quả này:

```
timing violations: 9
125.0 ns: in_ready is x and out_valid is x
...
0 pictures, 0 read correctly, clock period 10.00 ns
RESULT: FAIL, 101 errors
```

Vi phạm đầu tiên trong `sim.log` là:

```
** Error: $removal( posedge CLK &&& awake:55 ns, posedge RESET_B &&& awake:55628 ps, 660 ps );
```

Cạnh clock ở 55 ns, còn reset kết thúc ở 55.628 ns, tức sau đó 0.628 ns. Flip-flop thì đòi reset phải giữ thêm 0.660 ns.

Vì sao PrimeTime không thấy gì? Bạn so độ trễ của cùng một flip-flop trong hai công cụ. Dây reset đi đến 50 cell nên rất chậm. PrimeTime tính ra 2.26 ns và hài lòng. Genus thì bỏ dây reset ra khỏi phép tính, vì sau này công cụ layout sẽ đặt cả một cây buffer ở đó. Trong file SDF, nó chỉ có 0.628 ns.

Vậy bên nào đúng? Trước khi có layout thì không ai biết. Độ trễ thật phụ thuộc vào các buffer. Một thiết kế chỉ chạy được khi một sợi dây đủ chậm thì không nên đem bàn giao. Khi flip-flop cuối làm việc ở cạnh xuống, reset cách cả hai cạnh lên nửa chu kỳ, và câu trả lời không còn quan trọng nữa. Cái giá là thêm một flip-flop.

Khi một phép kiểm tra không đạt, bạn hãy tìm ra lý do rồi mới kết luận đó có phải báo động giả hay không. Khi hai công cụ không đồng ý với nhau, thường là có điều gì đó để bạn hiểu thêm về thiết kế của mình.

### Chạy quá nhanh

Testbench cũng chạy được với clock nhanh hơn. Bạn thử với 8 ns:

```bash
scripts/hand_off.sh gates cold +n=2 +clk=8
```

```
timing violations: 27
picture 0: xxxx, the model says 7
picture 1: xxxx, the model says 2
2 pictures, 0 read correctly, clock period 8.00 ns
RESULT: FAIL, 2 errors
```

Lúc nào cũng xem vi phạm đầu tiên trước. Những vi phạm khác thường chỉ là hậu quả của nó:

```bash
grep -m1 "setup(" work/hand_off/cold/sim.log
```

```
** Error: $setup( negedge D &&& awake:1997033 ps, posedge CLK &&& awake:1997148 ps, 307 ps );
```

Đầu vào `D` của `core_conv_sum_reg[11]` thay đổi trước cạnh clock 115 ps. Flip-flop cần 307 ps.

Để xem trong dạng sóng, bạn mở cửa sổ với cùng các tùy chọn. Sau đó gõ hai dòng bên dưới vào `Transcript`. Dòng đầu thêm `D` và `Q` của flip-flop này. `restart -f; run 2100ns` thì mô phỏng lại từ đầu, vì ModelSim chỉ ghi lại những tín hiệu đã có trong cửa sổ:

```bash
scripts/hand_off.sh gates cold gui +n=2 +clk=8
```

```
do ../../../labs/28_hand_off/wave_setup.do
restart -f; run 2100ns; wave zoom range 1980ns 2022ns
```

![D thay đổi quá muộn và Q thành X](../../07_hand_off/images/gate_setup.png)

*Hình 5. `D` xuống ngay trước cạnh clock ở 1997 ns. Sau đó `Q` là X trong một chu kỳ (đường nằm ở giữa).*

Con chip không hỏng ngay ở điểm ảnh đầu tiên mà sau 2 micro giây, khi một đường chậm được dùng đến lần đầu. Chúng tôi đã thử thêm vài chu kỳ khác:

| chu kỳ clock | số ảnh | kết quả |
|---|---|---|
| 10 ns | 200 | không có vi phạm |
| 9.8 ns | 20 | không có vi phạm |
| 9.6 ns | 20 | 1 vi phạm, nhưng mọi ảnh đều đúng |
| 9.5 ns | 20 | 2 vi phạm, sai 2 ảnh |
| 9 ns | 10 | 59 vi phạm, sai 9 ảnh |

Ở 9.5 ns, năm ảnh đầu đều đúng, đến ảnh thứ sáu thì sai. Nếu chỉ thử năm ảnh, bạn sẽ tưởng mọi thứ đều ổn. Báo cáo timing xem xét tất cả các đường, kể cả những đường mà ảnh của bạn không bao giờ dùng đến. Bạn cần cả hai: báo cáo timing để biết tốc độ, còn mô phỏng để bắt lỗi trong constraint và trong reset.

Báo cáo hứa hẹn nhiều hơn một chút so với những gì mô phỏng làm được. Không tính uncertainty, đường chậm nhất cần 10 - 0.5 - 0.08 = 9.42 ns, vậy mà ở 9.6 ns đã có vi phạm. Chúng tôi đã so độ trễ của mọi cell trên đường này. Tất cả đều khớp, trừ một bộ cộng đầy đủ (full adder): 0.96 ns trong báo cáo, 1.17 ns trong file SDF. Bộ cộng này có hai độ trễ từ số nhớ vào đến tổng đi xuống, một cho lúc số nhớ đi lên và một cho lúc số nhớ đi xuống. Báo cáo biết trường hợp nào đang xảy ra. File SDF ở đây chỉ có chỗ cho một con số, nên Genus đã ghi con số chậm hơn. 0.2 ns bị thiếu nằm ở đó.

### Các cổng có giống RTL không?

200 ảnh là dấu hiệu tốt nhưng chưa phải bằng chứng. Ở bước này, các công ty dùng thêm một công cụ nữa, một chương trình *formal equivalence checking* (kiểm tra tương đương hình thức), như Conformal của Cadence hay Formality của Synopsys. Nó nhận RTL và netlist rồi chứng minh bằng toán học rằng mỗi flip-flop nhận cùng một giá trị ở cả hai bên, với mọi đầu vào có thể có. Ở đây chúng tôi không có công cụ này, nên quy trình của ta thiếu bước đó. Nếu công ty bạn có, hãy chạy nó sau mỗi lần tổng hợp.

## Bàn giao

Những file sau được gửi cho nhóm layout:

| File trong `work/hand_off/cold` | Để làm gì |
|---|---|
| `reader.v` | netlist, file quan trọng nhất |
| `reader.sdc` | các constraint |
| `timing.rpt`, `rules.rpt`, `check_timing.rpt` | cho biết tình trạng của thiết kế |
| `corners.txt` | bốn corner |

Bạn viết thêm một trang giấy đi kèm. Một người chưa từng nói chuyện với bạn phải bắt đầu được công việc nhờ trang đó. Với con chip của ta, nó có thể là:

```
Design       reader, digit recognition for 14 x 14 pixels, git commit ...
Size         25128 um2 of cells, 2647 cells, no memories
Clock        clk, 100 MHz. 0.5 ns of uncertainty for setup, 0.1 ns for hold
Reset        rst_n, active low, may change at any time
Corners      setup worst at ss, -40 C, 1.60 V: 0.07 ns left. Hold worst at ff, -40 C, 1.95 V: 0.14 ns left
Known        Genus gives 2 warnings about rst_n in check_timing.rpt, both are intended
Checked      RTL and gates with 200 pictures. No formal equivalence check
Slow part    the adders of the convolution, core_conv_sum_reg
Contact      ...
```

Dòng "No formal equivalence check" cần phải có ở đó. Bạn hãy nói rõ những gì mình chưa làm, vì người khác sẽ dựa vào đó.

Trước khi gửi đi, bạn soát lại danh sách này:

- [ ] Mọi testbench đều đạt với đúng bản RTL đã được tổng hợp, và bản đó đã nằm trong Git.
- [ ] Bạn giải thích được từng cảnh báo về thiết kế và về constraint.
- [ ] Setup và hold đều đạt ở mọi corner.
- [ ] Mô phỏng ở mức cổng đạt, có độ trễ và không có vi phạm nào.
- [ ] Mỗi ngoại lệ trong file SDC đều có lý do ghi bên cạnh.
- [ ] Trang đi kèm nói rõ những gì còn thiếu.

## Bài tập

### Bài tập 1: chia chu kỳ (trên giấy)

Mạch đọc chữ số có những người hàng xóm mới. Chu kỳ clock là 8 ns, với uncertainty 0.4 ns cho setup.

- Chip camera cần 4.2 ns từ cạnh clock của nó cho đến khi điểm ảnh có mặt ở chân của nó. Dây nối đến chip của ta mất 0.8 ns.
- Dây từ `result` của ta đến chip màn hình mất 0.8 ns. Chip màn hình có thời gian setup 1.5 ns.

**Yêu cầu:**

1. Bạn viết những con số nào vào `set_input_delay` và `set_output_delay`?
2. Với mỗi loại đường trong ba loại ở Hình 3, còn lại bao nhiêu thời gian cho logic của ta?
3. Ở 10 ns, các đường của ta cần những khoảng thời gian sau, đã gồm thời gian setup của flip-flop: 1.29 ns từ `in_valid`, 2.99 ns đến `in_ready`, 9.51 ns ở bên trong. Đường nào vừa với chu kỳ mới?
4. Bạn sẽ đề xuất gì với trưởng dự án?

**Hoàn thành khi** bạn có hai dòng SDC, ba khoảng thời gian và một đề xuất.

<details>
<summary>Gợi ý</summary>

Bạn vẽ lại Hình 3 với các con số mới. Mọi thứ xảy ra bên ngoài chip của ta đều thuộc về input delay hoặc output delay, kể cả dây nối.

</details>

<details>
<summary>Lời giải</summary>

1. `set_input_delay 5` (4.2 + 0.8) và `set_output_delay 2.3` (0.8 + 1.5).
2. Từ một đầu vào: 8 - 0.4 - 5 = 2.6 ns. Đến một đầu ra: 8 - 0.4 - 2.3 = 5.3 ns. Bên trong: 8 - 0.4 = 7.6 ns.
3. Đường đầu vào và đường đầu ra vừa. Đường bên trong thì không: nó cần 9.51 ns mà chỉ có 7.6 ns.
4. Đường chậm đi từ các tích, qua các bộ cộng, đến tổng. Genus dừng ở 9.5 ns vì như vậy đã đủ, nên trước hết hãy thử tổng hợp với 8 ns. Nó sẽ tìm ra bộ cộng nhanh hơn, đổi lấy thêm diện tích. Nếu vẫn chưa đủ, đặt một thanh ghi vào giữa các bộ cộng như ở bài 18. Việc này tốn một chu kỳ và vài flip-flop, và bộ điều khiển phải chờ thêm. Bạn cũng có thể hỏi xem clock có thật sự cần nhanh hơn không: ở 10 ns, con chip đã đọc được hơn 50000 ảnh mỗi giây.

</details>

### Bài tập 2: năm lỗi trong constraint

Một đồng nghiệp đã viết constraint cho con chip của ta và bảo là xong rồi. Môi trường xung quanh vẫn như trong `reader.sdc`, nhưng file này có năm lỗi.

**Yêu cầu:** tìm năm lỗi đó và sửa lại. Trong lúc tìm, đừng xem `reader.sdc`.

**Quy định:**

- Clock là 100 MHz, với uncertainty 0.5 ns cho setup và 0.1 ns cho hold.
- Các chip bên cạnh cần 3 ns của chu kỳ, ở mọi đầu vào trừ `rst_n` và ở mọi đầu ra.
- Mỗi đầu ra lái 0.05 pF.

**File:** `labs/28_hand_off/ex/broken.sdc`

**Chạy** lệnh này để xem PrimeTime nghĩ gì về netlist của ta với constraint của bạn. Lệnh cần kết quả của `scripts/hand_off.sh synth`, và mất khoảng 20 giây:

```bash
scripts/hand_off.sh compare labs/28_hand_off/ex/broken.sdc
```

Khi bạn chưa sửa gì, nó in ra:

```
slack in ns                     your file        right
setup, from in_valid                 none         5.21   <- different
setup, from pixel[*]                96.60         6.10   <- different
setup, to in_ready                   none         3.51   <- different
setup, to out_valid               -458.65         5.27   <- different
setup, to result[*]               -501.57         5.26   <- different
setup, between flip-flops         -555.16        -0.01   <- different
hold, from in_valid                  none         3.74   <- different
hold, from pixel[*]                  3.13         3.13
hold, to in_ready                    none         4.36   <- different
hold, to out_valid                 416.59         4.12   <- different
hold, to result[*]                 401.27         3.91   <- different
hold, between flip-flops             0.60         0.60
RESULT: FAIL, 10 lines are different
```

"none" nghĩa là không ai kiểm tra đường này.

**Trước khi viết:** bạn chọn một dòng trong bảng rồi hỏi xem những lệnh nào trong file ảnh hưởng đến nó. Mỗi lần chỉ sửa một lỗi, rồi chạy lại.

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

<details>
<summary>Gợi ý 1</summary>

Có hai đường hoàn toàn không được kiểm tra. Với một đường thì có một dòng viết thiếu, với đường kia thì có một dòng bị thừa.

</details>

<details>
<summary>Gợi ý 2</summary>

Độ trễ hàng trăm nano giây thì không thể do logic. Điều gì làm một cell chậm đến thế? Bạn đọc các đơn vị ở những dòng đầu của file.

</details>

<details>
<summary>Gợi ý 3</summary>

Nếu chỉ còn "setup, between flip-flops" và vài dòng khác tốt hơn mức đúng 0.5 ns, bạn so các dòng dành cho setup và cho hold ở phần clock.

</details>

<details>
<summary>Lời giải</summary>

1. `-period 100` phải là `-period 10`. 100 MHz là 10 ns. Ai đó đã viết nhầm tần số vào đây.
2. Thiếu uncertainty cho setup: `set_clock_uncertainty -setup 0.5 [get_clocks clk]`.
3. `in_valid` không có input delay. Phải là `[get_ports {in_valid pixel[*]}]`.
4. `set_load 50` nghĩa là 50 pF, gấp một nghìn lần mức đúng. Phải là `0.05`.
5. `set_false_path -to [get_ports in_ready]` phải bỏ đi. Đây là một đầu ra bình thường, và chip bên cạnh dùng nó ngay trong cùng chu kỳ.

Lỗi 1, 2, 3 và 5 làm timing trông tốt hơn thực tế. Đó là những lỗi nguy hiểm, vì báo cáo vẫn xanh. Lỗi 4 làm timing trông tệ hơn, nên bạn thấy ngay.

Chúng tôi cũng đã chạy quy trình tổng hợp đầy đủ với file sai này. `check_timing.rpt` chỉ tìm ra lỗi số 3: nó liệt kê `in_valid` cạnh `rst_n` như một đầu vào không có độ trễ. Trong `rules.rpt` có những cell phải lái 50000 fF trong khi chỉ được phép 1454. Không công cụ nào biết được bạn muốn 10 ns, hay `in_ready` là quan trọng. Muốn vậy thì phải có người đọc file. Bạn hãy nhờ một đồng nghiệp làm việc đó.

</details>

### Bài tập 3: con chip tự kiểm tra mình

Khi chip từ nhà máy về, vài con bị hỏng. Kiểm tra bằng máy thì mỗi giây đều tốn tiền. Vì vậy nhiều con chip mang theo một khối nhỏ để kiểm tra khối lớn. Bạn hãy dựng khối đó cho mạch đọc chữ số.

![Khối tự kiểm tra và mạch đọc chữ số](../../07_hand_off/images/self_test.svg)

*Hình 6. `self_test` nằm cạnh mạch đọc chữ số, gửi điểm ảnh cho nó và xem kết quả.*

**Yêu cầu:** sau `start`, khối này gửi bốn "bức ảnh", mỗi ảnh 196 điểm. Các điểm ảnh được tạo bằng một thanh ghi dịch có hồi tiếp: vẫn là thanh ghi dịch ở bài 7, nhưng bit mới được tính từ vài bit cũ. Mạch này gọi là LFSR. Các số trông như nhiễu, nhưng lần nào cũng y như nhau, nên một con chip lành lặn luôn cho cùng bốn kết quả. Parameter `EXPECT` chứa các kết quả này. Với con chip của ta, chúng là 5, 5, 2 và 2, viết thành `16'h5522`.

| Điểm ảnh | 0 | 1 | 2 | 3 | 4 | 5 | ... |
|---|---|---|---|---|---|---|---|
| Giá trị | 1 | 2 | 4 | 8 | 17 | 35 | ... |

**Quy định:**

- `start` bằng 1 trong một chu kỳ. Điểm ảnh đầu tiên sau mỗi lần bắt đầu là 1. Điểm tiếp theo là điểm cũ dịch trái một bit, và bit 0 mới là `pixel[7] ^ pixel[5] ^ pixel[4] ^ pixel[3]`.
- Handshake như thường lệ: một điểm ảnh được nhận khi `in_valid` và `in_ready` đều bằng 1. Trước lúc đó, nó không được thay đổi.
- Gửi đúng 4 * 196 = 784 điểm ảnh, rồi đưa `in_valid` về 0.
- `done` về 0 khi bắt đầu và lên 1 khi kiểm tra xong. Khi đó `ok` chỉ bằng 1 nếu cả bốn kết quả đều đúng và đúng thứ tự.
- Một con chip hỏng có thể không bao giờ trả lời. Nếu sau 8192 chu kỳ vẫn chưa có đủ bốn kết quả, bạn đưa `done` lên 1 và `ok` về 0. Con chip lành cần khoảng 7150 chu kỳ.
- Sau `done`, một lần `start` mới phải chạy được.
- Tối đa 2800 um<sup>2</sup> và 10 ns.

**Trước khi viết:** bạn cần những thanh ghi nào? Bộ đếm cho 784 điểm ảnh cần bao nhiêu bit, bộ đếm cho 8192 chu kỳ cần bao nhiêu bit?

**File:** `labs/28_hand_off/ex/self_test.sv`

**Chạy** testbench. Nó lấy một con chip lành, sau đó làm đứt từng sợi dây bên trong và xem khối của bạn có nhận ra không:

```bash
scripts/sim.sh labs/28_hand_off/ex/self_test.sv
```

```
healthy chip                    ok = 1 after 7147 cycles
the same once more              ok = 1 after 7147 cycles
the sums never start again      ok = 0 after 7147 cycles
argmax never sees a better one  ok = 0 after 7147 cycles
all kernels without a bias      ok = 0 after 7147 cycles
a bug that the test misses      ok = 1 after 7147 cycles
a chip that hangs               ok = 0 after 8192 cycles
RESULT: PASS
```

Số chu kỳ của bạn có thể hơi khác. Sau đó kiểm tra kích thước:

```bash
scripts/synth.sh labs/28_hand_off/ex/self_test.sv
```

**Hoàn thành khi** cả hai lệnh đều in ra `PASS`. Rồi bạn trả lời câu hỏi này: có một con chip hỏng mà vẫn được `ok = 1`. Sao lại như vậy, và bạn có thể làm gì?

<details>
<summary>Gợi ý 1</summary>

Phía gửi chỉ cần một bộ đếm cho số điểm ảnh còn lại: `in_valid` bằng 1 chừng nào nó khác 0. Thanh ghi dịch và bộ đếm chỉ tiến khi có một điểm ảnh được nhận.

</details>

<details>
<summary>Gợi ý 2</summary>

Bạn gom các kết quả vào một thanh ghi dịch 16 bit: `seen <= {seen[11:0], result}`. Sau bốn kết quả, so nó với `EXPECT`. Đếm số chu kỳ bằng một bộ đếm riêng, và dùng một flip-flop để ghi nhớ là đã hết giờ.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/28_hand_off/ex/self_test.sv
module self_test #(parameter logic [15:0] EXPECT = 16'h0000) (
  input  logic       clk, rst_n,
  input  logic       start,
  output logic       in_valid,           // to the digit reader
  input  logic       in_ready,
  output logic [7:0] pixel,
  input  logic       out_valid,          // from the digit reader
  input  logic [3:0] result,
  output logic       done, ok
);
  logic [9:0]  left;                     // pixels that still have to go out
  logic [1:0]  n;                        // number of the next result
  logic [15:0] seen;                     // the four results, the first one on the left
  logic        busy, late;
  logic [13:0] timer;                    // a broken chip may never answer

  assign in_valid = (left != 0);
  assign ok       = done && !late && (seen == EXPECT);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      left  <= 0;
      n     <= 0;
      busy  <= 0;
      late  <= 0;
      timer <= 0;
      done  <= 0;
      seen  <= 0;
      pixel <= 8'h01;
    end else if (start && !busy) begin
      left  <= 4 * 196;
      n     <= 0;
      busy  <= 1;
      late  <= 0;
      timer <= 0;
      seen  <= 0;
      done  <= 0;
      pixel <= 8'h01;
    end else begin
      if (in_valid && in_ready) begin
        left  <= left - 1;
        pixel <= {pixel[6:0], pixel[7] ^ pixel[5] ^ pixel[4] ^ pixel[3]};
      end
      if (busy && out_valid) begin
        seen <= {seen[11:0], result};
        n    <= n + 1;
        if (n == 3) begin
          busy <= 0;
          done <= 1;
        end
      end
      if (busy) timer <= timer + 1;
      if (timer[13]) begin               // 8192 cycles: give up
        busy  <= 0;
        done  <= 1;
        late  <= 1;
        left  <= 0;
        timer <= 0;
      end
    end
endmodule
```

Khối này chiếm 2307 um<sup>2</sup> với 53 flip-flop, vậy phần tự kiểm tra làm con chip lớn thêm khoảng 9%.

Lỗi mà không ai nhận ra là một sợi dây trong lớp dense luôn bằng 0. Nó làm thay đổi các điểm số, nhưng điểm lớn nhất vẫn là lớn nhất, mà ta thì chỉ nhìn vào chữ số. Có hai cách để cải thiện: gửi nhiều ảnh hơn, hoặc nhìn nhiều hơn là chỉ chữ số. Ví dụ, bạn có thể cộng mọi điểm số lại rồi so tổng. Chip thật còn có một cách khác nữa. Các flip-flop được nối thành những thanh ghi dịch dài, để máy kiểm tra ghi và đọc được từng cái một. Cách này gọi là *scan*, và công cụ tổng hợp thêm nó vào giúp bạn được.

</details>

## Ôn tập thiết kế: phần G

1. Con số cho `set_input_delay` lấy từ đâu ra?
2. Báo cáo timing xanh, mà con chip lại hỏng trong phòng thí nghiệm. Bạn kiểm tra ba điều gì về constraint trước tiên?
3. Vì sao ta tổng hợp với thư viện lạnh, còn kiểm tra hold thì với thư viện nhanh?
4. Bạn đã có báo cáo timing cho mọi corner. Vì sao vẫn mô phỏng các cổng?
5. Mô phỏng ở mức cổng cho ra 300 vi phạm. Bạn làm gì?
6. Nhóm layout xin thêm 0.3 ns. Bạn có thể đề nghị gì, và cái giá là gì?

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Từ tài liệu kỹ thuật (data sheet) của con chip đứng trước ta: thời gian từ cạnh clock của nó đến chân đầu ra, cộng với dây nối. Nếu chưa ai biết con số này, hai bên hãy thống nhất mỗi bên được bao nhiêu phần của chu kỳ và ghi lại.
2. Chu kỳ clock cùng đơn vị của nó, những đường không được kiểm tra (`check_timing` liệt kê nhiều đường như vậy), và các ngoại lệ: từng false path có thật sự không quan trọng không?
3. Với setup, điều cần xét là corner chậm nhất, và ở 1.60 V thì đó là corner lạnh. Với hold, mối nguy là một giá trị đến quá sớm, nên phải xét corner nhanh nhất.
4. Báo cáo timing tin vào constraint. Mô phỏng thì không biết đến chúng, nên nó tìm ra một ngoại lệ sai, một vấn đề với reset, hoặc một thanh ghi không bao giờ nhận được giá trị.
5. Chỉ nhìn vi phạm đầu tiên. Flip-flop nào, phép kiểm tra nào, thiếu bao nhiêu? Sau đó tìm đường ấy trong báo cáo timing. Nếu không có ở đó thì có một constraint bị thiếu hoặc bị sai.
6. Thêm một thanh ghi vào đường chậm nhất thì tốn một chu kỳ và một ít diện tích. Cell nhanh hơn thì tốn diện tích và năng lượng. Ít bit hơn thì giảm độ chính xác, nên những người làm mô hình phải đồng ý. Clock chậm hơn thì bớt số ảnh mỗi giây, và nhiều khi đó lại là câu trả lời rẻ nhất.

</details>

## Đi tiếp từ đây

Bạn đã bắt đầu với một cổng và một flip-flop. Bây giờ bạn có một con chip đọc được chữ số, và bạn nói được nó tốn bao nhiêu, nhanh đến đâu, và làm sao bạn biết nó chạy đúng.

Với thiết kế tiếp theo, bạn hãy mang theo những câu hỏi này:

1. Giới hạn là gì: thời gian, diện tích, năng lượng, hay số giờ làm việc của bạn?
2. Có bao nhiêu phép tính, và có bao nhiêu chu kỳ cho chúng?
3. Phải lưu những giá trị nào, và lưu trong bao lâu?
4. Ai chờ ai?
5. Làm sao tôi biết kết quả là đúng?

Vài gợi ý:

- **Làm layout.** [Khóa backend](https://github.com/klab-aizu/ASIC_tutorial/tree/backend-in-depth) (tiếng Anh) bắt đầu đúng ở chỗ khóa này dừng lại. Khóa đó dạy từ đầu về floorplan, cây clock, routing, DRC và LVS, và dự án cuối chính là layout của mạch đọc chữ số này, làm từ đúng hai file `reader.v` và `reader.sdc` mà bạn có trong `work/hand_off/cold`.
- **Lấy một thuật toán khác** và đi qua bảy bước của [bài 20](../05_algorithm_to_rtl/01_method.md): một bộ lọc trong lĩnh vực của bạn, một mã kiểm tra (checksum), hay một bài toán sắp xếp. Bạn nên bắt đầu với thứ gì đó viết vừa một trang Python.
- **Cho accelerator một bộ xử lý.** Có những lõi RISC-V nhỏ với mã nguồn mở. Bạn nối mạch đọc chữ số với một lõi như vậy, mỗi tín hiệu ứng với một thanh ghi. Khi đó phần mềm có thể gửi ảnh vào.
- **Đọc RTL của người khác.** Bạn đã biết đủ để theo được. Với mỗi khối, hãy hỏi xem nó lưu gì, điều gì giới hạn tốc độ của nó, và tác giả đã chấp nhận hy sinh những gì để có được điều đó.

Quay lại [danh sách các bài học](../../../README.vi.md)
