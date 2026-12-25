<!-- en: 717ed58 -->
# Buổi đầu với PrimeTime

Học xong bài này, bạn tự tay nạp được một layout đã hoàn chỉnh vào PrimeTime, và biết mỗi file dùng để làm gì.

Innovus đã báo cáo timing của nó rồi. PrimeTime tính lại từ những file mà Innovus ghi ra. Phần lớn các nhóm chỉ tin kết quả thứ hai này, vì công cụ đã dựng layout không nên là người duy nhất chấm điểm cho nó. Việc này gọi là signoff.

![Những file PrimeTime cần, và chúng đến từ đâu](../../05_timing_power/images/files.svg)

*Hình 1. Các file đầu vào của PrimeTime. File hoạt động chỉ cần cho phần công suất.*

## Chuyển đổi thư viện

PrimeTime đọc thư viện ở định dạng `.db`. SKY130 chỉ có file `.lib`, nên Library Compiler phải chuyển đổi chúng một lần. Script khởi động tự làm việc này nếu cần, rồi mở một phiên trống:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/primetime/open.sh
```

Cửa sổ mở ra. Bạn có thể gõ lệnh trong terminal, hoặc trong tab Console ở dưới cùng cửa sổ.

## Nạp thiết kế

Cho PrimeTime biết thư viện nằm ở đâu, và dùng những cái nào:

```tcl
set_app_var search_path "$env(TUT_ROOT)/work/db"
set_app_var link_path "* sc_ss_100C_1v60.db ram_TT.db"
```

Dấu `*` nghĩa là "hãy tìm trong những thiết kế đã nạp trước". Ở đây ta dùng corner chậm.

Đọc netlist do Innovus tạo ra, và nối nó với các thư viện:

```tcl
set OUT $env(TUT_ROOT)/work/pnr/out
read_verilog $OUT/uart_sram.v
current_design uart_sram
link_design
```

`link_design` tìm cell trong thư viện cho từng instance. Nếu không tìm thấy, nó tạo một cái hộp rỗng và cảnh báo bạn. Cái hộp như vậy không có độ trễ, và mọi đường đi qua nó biến mất khỏi các báo cáo. Đừng bao giờ làm tiếp khi link thất bại.

Tiếp theo là dây:

```tcl
read_parasitics $OUT/uart_sram.spef
```

File SPEF có điện trở và điện dung của từng sợi dây. Hãy tìm một net bạn đã biết:

```bash
grep "ram_dout\[6\]" work/pnr/out/uart_sram.spef
```

Con số đứng trước tên là dạng rút gọn. Phần còn lại của file dùng con số này thay cho tên.

File cuối cùng có các constraint:

```tcl
read_sdc $env(TUT_ROOT)/design/constraints/uart_sram.sdc
set_propagated_clock [all_clocks]
update_timing
```

Đó là đúng file SDC bạn đã đưa cho Genus. Lúc đó chưa có cây clock. Giờ thì đã có, và `set_propagated_clock` bảo PrimeTime dùng độ trễ của các buffer thật trong đó.

## Báo cáo đầu tiên

```tcl
report_timing
```

Dòng cuối phải là:

```
  slack (MET)                                                              7.82
```

Đó là đường từ RAM đến `out_reg[6]` mà bạn đã biết từ [bước tổng hợp](../02_synthesis/04_read_timing.md). Lúc đó Genus phải ước lượng dây, và slack là 7.856 ns.

Muốn xem trọn đường đi kèm cả clock, hãy dùng:

```tcl
report_timing -path_type full_clock_expanded -input_pins -nets -transition_time -capacitance -nosplit
```

Hãy tìm các dòng của buffer clock `CTS_ccl_a_buf_00001`. Clock cần 0.28 ns để đến RAM, và RAM bắt đầu đọc muộn hơn đúng ngần đó. Clock của `out_reg[6]` đi qua một buffer khác.

## Các cảnh báo RC-005

Trong lúc chạy `update_timing`, nhiều dòng như thế này đã trôi qua:

```
Warning: Failed to compute the rising RC network delay from the pin 'CTS_ccl_a_buf_00001/X'
to the pin 'u_ram/clk0' in the network 'CTS_5'. (RC-005)
```

Đừng bỏ qua một cảnh báo có chữ "failed" khi bạn chưa biết lý do. Hãy hỏi PrimeTime:

```tcl
man RC-005
```

Một trong những lý do được nêu là "incompatible voltage swings", và đó chính là trường hợp của ta. Tất cả các net này đều đi đến RAM. Thư viện của RAM được làm cho 1.8 V, và nó tính điểm cuối của một cạnh lên ở 90% của mức đó, tức là 1.62 V. Ở corner chậm, các cell của ta chạy ở 1.60 V. Tín hiệu của chúng không bao giờ lên đến 1.62 V, nên PrimeTime không tìm được điểm cuối của cạnh.

![Một tín hiệu dừng ở 1.60 V không bao giờ đến 1.62 V](../../05_timing_power/images/rc005.svg)

*Hình 2. Ở corner chậm, cạnh lên dừng ở 1.60 V. Thư viện của RAM đo điểm cuối ở 1.62 V, mức mà tín hiệu không bao giờ đạt đến. Trục điện áp không theo tỉ lệ.*

Khi đó nó dùng một giá trị đơn giản hơn cho các dây này. Chúng ngắn, nên sai số nhỏ. Cách giải quyết đúng là một thư viện RAM cho corner chậm, mà chưa ai làm ra nó. Ở corner nhanh, với 1.95 V, không có lấy một cảnh báo nào như vậy.

Trong các bài sau, `open.sh` ẩn hai thông báo RC-005 và RC-008.

## Bài tập

1. Bỏ `read_parasitics` rồi chạy cũng những lệnh đó trong một phiên mới. Bạn được slack bao nhiêu, và vì sao nó tốt hơn?
2. Chuyện gì xảy ra nếu bạn dùng `sc_ff_n40C_1v95.db` và chỉ kiểm tra setup?
3. PrimeTime nói 7.817 ns, còn Innovus nói 7.800 ns. Có vấn đề gì không?

<details>
<summary>Lời giải</summary>

1. 7.877 ns. Không có file SPEF, PrimeTime chỉ có một ước lượng thô về dây lấy từ thư viện, và ước lượng đó quá đẹp.
2. Slack là 8.943 ns, ở corner mà mọi thứ đều nhanh. Một con chip từ một wafer chậm vẫn có thể hỏng. Setup phải được kiểm tra ở corner chậm.
3. Không. Hai công cụ tính độ trễ theo cách hơi khác nhau, và chênh vài phần trăm nano giây là bình thường. Nếu chênh 0.2 ns thì cần phải giải thích.

</details>

Tiếp theo: [mọi thứ đã được kiểm tra chưa?](02_is_everything_checked.md)
