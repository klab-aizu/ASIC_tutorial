<!-- en: 717ed58 -->
# Thực hành: sửa một lỗi timing

Trong bài thực hành này, layout đã xong rồi thì có người muốn clock nhanh hơn. Bạn tìm xem vì sao nó không đạt, sửa bằng đúng một cell, và chứng minh rằng nó chạy.

Một thay đổi nhỏ trên layout đã hoàn chỉnh gọi là ECO (engineering change order). Gần đến hạn chót, bạn không chạy lại cả quy trình. Bạn thay đổi càng ít càng tốt, để mọi thứ đã kiểm tra vẫn còn giá trị.

## Clock mới

Chu kỳ giảm từ 20 ns xuống 6.4 ns, tức 156 MHz. `design/constraints/uart_sram_fast.sdc` có các con số mới.

```bash
scripts/primetime/run_sta.sh fast
```

```
SLACK ff_n40C_1v95 setup 2.142687 hold 0.165034
SLACK ss_100C_1v60 setup -0.141463 hold 0.594391
```

Setup thất bại ở corner chậm. Hold ở corner nhanh không đổi, vì nó không phụ thuộc vào chu kỳ.

## Xem các đường lỗi

```bash
scripts/primetime/open.sh ss fast
```

![23 điểm cuối bị lỗi](../../05_timing_power/images/endpoints.png)

Dòng đầu của bảng có đủ mọi thứ cho một cái nhìn ban đầu: 23 điểm cuối bị lỗi (NVE), slack xấu nhất là -0.141 ns (WNS), và cộng tất cả lại là -2.399 ns (TNS). Biểu đồ cho thấy chúng phân bố thế nào. Tất cả đều thiếu gần như nhau, và danh sách bên dưới cho thấy tất cả đều là các bit của `out_reg`. Điều đó gợi ý một nguyên nhân chung.

Bấm vào điểm cuối đầu tiên trong danh sách, rồi bấm Inspect Worst Paths.

![Chi tiết một đường](../../05_timing_power/images/path_inspector.png)

Các thanh cho biết mỗi cell chiếm bao nhiêu thời gian. Rồi bấm Path Schematic:

![Đường bị lỗi, từ thanh ghi đến thanh ghi](../../05_timing_power/images/path_schematic.png)

Đây là một đường khác với đường ở 20 ns. Nó bắt đầu ở `state_reg[1]`, trạng thái của bộ điều khiển, và đi qua phần logic quyết định `out_reg` có nạp dữ liệu mới hay không.

## Tìm cell chung

Console cho bạn các con số:

```tcl
report_timing -nosplit
report_bottleneck -nosplit
```

Báo cáo thứ hai đếm xem có bao nhiêu đường lỗi đi qua mỗi cell. Sáu cell có con số 23, tức là mọi đường lỗi đều đi qua chúng. Làm cho một trong các cell này nhanh hơn thì mọi đường đều tốt lên.

| Cell | Loại | Độ trễ (ns) |
|---|---|---|
| `state_reg[1]` | `dfrbp_1` | 1.41 |
| `g3683__3680` | `nor2_1` | 0.99 |
| `g3675__5477` | `nand2_1` | 0.44 |
| `g3668__9315` | `or2_2` | 0.76 |
| `g3536__1881` | `o21a_1` | 0.74 |
| `FE_OFC43_n_111` | `clkbuf_2` | 0.94 |

Cái cuối là một buffer do Innovus thêm vào. Nó kéo 24 cell, và 0.94 ns là rất nhiều với một buffer.

![Các độ trễ dọc theo đường chậm nhất](../../05_timing_power/images/failing_path.svg)

*Hình 1. Các độ trễ dọc theo đường chậm nhất ở 6.4 ns, tính bằng nano giây. Cả 23 đường lỗi đều đi qua sáu cell đầu. Cell được tô xám chỉ là một buffer.*

## Thử trước khi làm

PrimeTime có thể thay một cell trong bộ nhớ rồi tính lại timing ngay lập tức:

```tcl
size_cell u_ctrl/FE_OFC43_n_111 sky130_fd_sc_hd__buf_2
update_timing
report_timing -nosplit
```

```
  slack (MET)                                                              0.09
```

Cả 23 lỗi đều biến mất. Cả hai đều là buffer có độ khỏe 2, vậy vì sao nó lại có ích? `clkbuf` được làm cho cây clock. Cạnh lên và cạnh xuống của nó có độ trễ gần bằng nhau, và cái giá phải trả là cạnh xuống yếu hơn. Đường của ta lại cần cạnh xuống.

Trước khi quyết định, hãy thử thêm vài cách khác. Lần nào cũng dùng `size_cell` trở về cell cũ, để bạn chỉ so một thay đổi:

| Thay đổi | Slack setup (ns) | Diện tích thêm (µm²) |
|---|---|---|
| không có gì | -0.141 | |
| `FE_OFC43_n_111` thành `buf_2` | 0.092 | 0 |
| `FE_OFC43_n_111` thành `buf_4` | 0.342 | 2.50 |
| `g3536__1881` thành `o21a_2` | 0.064 | 1.25 |
| `g3683__3680` thành `nor2_2` | 0.185 | 2.50 |
| `state_reg[1]` thành `dfrbp_2` | 0.179 | 1.25 |
| `g3722` thành `a22oi_2` | -0.148 | 5.00 |

Dòng cuối mới là dòng thú vị. Một cell khỏe hơn lại làm mọi chuyện tệ đi. `g3722` nằm sau buffer chậm, mà cell khỏe hơn thì có đầu vào lớn hơn. Buffer giờ phải kéo nhiều hơn nên còn chậm hơn nữa. Thêm vào đó, chỉ một trong 23 đường đi qua cell này.

Ta chọn `buf_2`. Nó có cùng kích thước với cell cũ, nên trong layout không có gì phải dời. Với `buf_4`, các hàng xóm sẽ phải nhường chỗ.

PrimeTime cũng tự tìm được. Hãy đặt lại cell cũ rồi thử:

```tcl
size_cell u_ctrl/FE_OFC43_n_111 sky130_fd_sc_hd__clkbuf_2
fix_eco_timing -type setup -methods {size_cell} -slack_lesser_than 0
write_changes -format text -output changes.txt
```

Nó chọn đúng thay đổi đó. Giờ thì bạn biết vì sao. (`changes.txt` liệt kê mọi thứ bạn đã thay đổi trong phiên này, kể cả những lần bạn tự thử. Lựa chọn của PrimeTime là dòng cuối.)

## Sửa layout

Đến giờ mới chỉ có PrimeTime biết về cell mới. Hãy viết thay đổi này ra cho Innovus:

```bash
echo "ecoChangeCell -inst u_ctrl/FE_OFC43_n_111 -cell sky130_fd_sc_hd__buf_2" > work/fix.tcl
scripts/innovus/eco.sh work/fix.tcl
```

```
No DRC violations were found
New netlist and wires: work/eco/out
```

Việc này mất nửa phút. `scripts/innovus/eco.tcl` mở layout đã hoàn chỉnh, lấy các filler ra, thực hiện thay đổi, đặt filler lại, rồi để bộ đi dây sửa vài sợi dây không còn khớp. Mọi cell và dây khác ở nguyên chỗ cũ.

## Chứng minh

Layout mới có dây mới, nên dự đoán là chưa đủ. Hãy kiểm tra lại, ở cả hai corner:

```bash
scripts/primetime/run_sta.sh fast eco
```

```
SLACK ff_n40C_1v95 setup 2.142687 hold 0.165034
SLACK ss_100C_1v60 setup 0.090331 hold 0.594391
```

PrimeTime dự đoán 0.092 ns, còn layout thật được 0.090 ns. Hold vẫn ổn. Với một con chip thật, giờ bạn còn phải làm lại DRC, LVS và mô phỏng ở mức cổng, vì layout đã thay đổi.

![Các bước của bài thực hành này](../../05_timing_power/images/eco_loop.svg)

*Hình 2. Các bước sửa, kèm slack setup xấu nhất sau mỗi bước. Giá trị ở bước 2 là dự đoán, vì trong PrimeTime các dây không dịch chuyển.*

## Bài tập

1. Ở 20 ns, đường từ RAM là đường xấu nhất, còn ở 6.4 ns lại là một đường khác. Đường từ RAM có nửa chu kỳ và cần 2.183 ns. Đường từ `state_reg[1]` có trọn một chu kỳ và cần 6.541 ns. Ở chu kỳ nào thì chúng đổi chỗ cho nhau?
2. Chỉ với `size_cell`, layout chạy nhanh được đến đâu? Hãy chép `uart_sram_fast.sdc`, đổi chu kỳ, và dùng `fix_eco_timing`. Bắt đầu với 6.0 ns.
3. Giờ nhà máy đòi hold uncertainty 0.30 ns thay vì 0.10. Mở `scripts/primetime/open.sh ff`, đặt nó bằng `set_clock_uncertainty -hold 0.30 [get_clocks clk]`, rồi tìm cách sửa. Lần này `size_cell` không giúp được.

<details>
<summary>Lời giải</summary>

1. Các slack là P/2 - 2.183 và P - 6.541. Chúng bằng nhau khi P = 8.716 ns. Dưới mức đó, đường giữa các thanh ghi là đường xấu nhất. Bạn không thấy được điều này từ báo cáo ở 20 ns, vậy lúc nào cũng hãy kiểm tra ở đúng chu kỳ bạn muốn.
2. Chúng tôi xuống được đến 5.0 ns:

   | Chu kỳ (ns) | Slack trước (ns) | Số điểm cuối lỗi | Số cell thay đổi | Slack sau (ns) |
   |---|---|---|---|---|
   | 6.0 | -0.541 | 23 | 2 | 0.166 |
   | 5.5 | -1.041 | 29 | 5 | 0.124 |
   | 5.0 | -1.541 | 49 | 11 | 0.012 |

   Đây là các dự đoán. Với 11 thay đổi, nhiều dây dịch chuyển hơn, nên kết quả thật có thể lệch nhiều hơn.
3. Một đường thất bại, từ `s1_reg` đến `s2_reg`, với -0.035 ns. Dữ liệu phải chậm lại, nên nó cần một buffer:

   ```tcl
   fix_eco_timing -type hold -methods {insert_buffer} -buffer_list {sky130_fd_sc_hd__buf_1 sky130_fd_sc_hd__dlygate4sd1_1} -slack_lesser_than 0
   ```

   PrimeTime chèn một `buf_1` trước `s2_reg/D`. Trong Innovus, thay đổi tương tự là `ecoAddRepeater -term u_rx/s2_reg/D -cell sky130_fd_sc_hd__buf_1`. Sau `eco.sh`, slack là 0.011 ns.

</details>

Tiếp theo: [công suất đi đâu](05_power.md)
