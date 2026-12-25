<!-- en: 6813ce7 -->
# Corner và khoảng dự phòng

Học xong bài này, bạn biết vì sao một thiết kế phải được kiểm tra nhiều lần, và trong các con số có những khoảng dự phòng nào.

## Ba corner

Các con chip từ cùng một nhà máy không phải đều nhanh như nhau. Chúng cũng chậm đi khi nóng hoặc khi điện áp nguồn giảm. Một corner là một tổ hợp của ba điều này. Hãy chạy script, nó kiểm tra corner chậm và corner nhanh:

```bash
scripts/primetime/run_sta.sh
```

```
SLACK ff_n40C_1v95 setup 8.942687 hold 0.165034
SLACK ss_100C_1v60 setup 7.816523 hold 0.714839
```

Thêm cả corner điển hình:

| Corner | Transistor | Nhiệt độ | Điện áp | Slack setup (ns) | Slack hold (ns) |
|---|---|---|---|---|---|
| `ss_100C_1v60` | chậm | 100 °C | 1.60 V | 7.817 | 0.715 |
| `tt_025C_1v80` | điển hình | 25 °C | 1.80 V | 8.581 | 0.310 |
| `ff_n40C_1v95` | nhanh | -40 °C | 1.95 V | 8.943 | 0.165 |

Setup tệ nhất ở corner chậm, vì dữ liệu đến muộn. Hold tệ nhất ở corner nhanh, vì dữ liệu mới có thể đến trước khi dữ liệu cũ được lưu xong. Con chip nào cũng phải đạt cả hai.

![Slack setup và hold ở ba corner](../../05_timing_power/images/corner_slack.svg)

*Hình 1. (a) Slack setup và (b) slack hold ở ba corner.*

Với một con chip đã làm xong, bạn có thể hạ tần số clock để chữa một lỗi setup. Lỗi hold thì ở tần số nào cũng còn đó. Vì vậy hold nguy hiểm hơn.

## Lần theo đường hold

Mở corner nhanh:

```bash
scripts/primetime/open.sh ff
```

```tcl
report_timing -delay_type min -path_type full_clock_expanded -nosplit
```

Đường này đi từ `s1_reg` đến `s2_reg`, hai flip-flop bắt lấy `rxd`. Giữa chúng chỉ có một sợi dây, nên không có gì làm dữ liệu chậm lại. Hãy tự cộng thử:

| | Thời gian (ns) |
|---|---|
| clock đến `s1` | 0.11 |
| `s1` thay đổi đầu ra | + 0.26 |
| **dữ liệu đến `s2`** | **0.37** |
| clock đến `s2` | 0.12 |
| uncertainty | + 0.10 |
| thời gian hold của `s2` | - 0.01 |
| **dữ liệu phải ổn định đến** | **0.21** |

Hiệu của hai số là slack, 0.165 ns nếu tính đủ các chữ số. Chu kỳ clock không xuất hiện ở đâu trong phép tính này.

## Dự phòng bên trong một con chip

Một corner giả định rằng mọi transistor trên con chip nhanh như nhau. Thực tế thì hai buffer trên cùng một con chip hơi khác nhau. Hãy bảo PrimeTime làm các đường muộn chậm thêm 5% và các đường sớm nhanh thêm 5%:

```tcl
set_timing_derate -late 1.05
set_timing_derate -early 0.95
update_timing
report_timing -delay_type min -path_type full_clock_expanded -nosplit
```

Slack hold giảm từ 0.165 xuống 0.152 ns. Giờ hãy nhìn buffer clock trong báo cáo. Hai flip-flop dùng chung nó, và nó xuất hiện hai lần: với giá trị nhanh ở nửa trên và giá trị chậm ở nửa dưới. Nhưng đó chỉ là một buffer, nó không thể vừa nhanh vừa chậm cùng lúc.

Dòng `clock reconvergence pessimism` trả lại phần chênh lệch này. Hãy tắt nó đi để xem nó đáng giá bao nhiêu:

```tcl
set_app_var timing_remove_clock_reconvergence_pessimism false
update_timing
report_timing -delay_type min -nosplit
```

Giờ slack là 0.141 ns. Trong một con chip lớn với cây clock dài, chênh lệch này có thể lớn hơn nhiều lần, và nó quyết định bạn phải sửa hàng trăm đường hay không phải sửa đường nào.

![Một buffer mà cả hai flip-flop dùng chung](../../05_timing_power/images/crpr.svg)

*Hình 2. Cả hai flip-flop dùng chung buffer đầu tiên. Khi kiểm tra hold, PrimeTime tính nó nhanh hơn 5% trên đường đến `s1` và chậm hơn 5% trên đường đến `s2`. Phần hiệu chỉnh xóa bỏ mâu thuẫn này.*

Một con số như 5% từ đâu ra? Nhà máy cho nó, hoặc cho một bảng có giá trị riêng cho từng cell. PDK mở SKY130 không có những con số như vậy, nên script của chúng tôi không dùng derate. Với một con chip thật, đó là một chỗ thiếu.

## Tất cả các khoảng dự phòng trong một danh sách

| Khoảng dự phòng | Đặt ở đâu | Giá trị của ta |
|---|---|---|
| corner | thư viện bạn nạp | chậm và nhanh |
| jitter của clock và những điều chưa biết | `set_clock_uncertainty` | 0.25 ns cho setup, 0.10 ns cho hold |
| khác biệt bên trong con chip | `set_timing_derate` | không có |
| thế giới bên ngoài | `set_input_delay`, `set_output_delay` | 20% chu kỳ |

Không có dự phòng, một con chip có thể chạy tốt trên bàn của bạn rồi hỏng vào mùa hè. Dự phòng quá nhiều thì bạn trả tiền cho những cell và công suất chẳng ai cần.

## So với Innovus

Innovus báo 7.800 ns cho setup và 0.158 ns cho hold. PrimeTime có 7.817 và 0.165 trên cũng những đường đó.

Ở phiên bản đầu tiên của chúng tôi, hai con số setup lệch nhau 0.26 ns. Trong lúc dựng cây clock, Innovus đã dời điểm bắt đầu của clock đi -0.27 ns. Trong báo cáo setup, điều này được áp dụng cho clock của RAM nhưng không áp dụng cho clock của flip-flop ở cuối, nên slack trông tốt hơn sự thật. Dòng sau trong `pnr.tcl` tắt nó đi:

```tcl
set_ccopt_property update_io_latency false
```

Chúng tôi chỉ phát hiện ra vì một công cụ thứ hai cho câu trả lời khác.

## Bài tập

1. Muốn xem công suất mất vì dòng rò, bạn sẽ kiểm tra corner nào?
2. Thư viện RAM của ta chỉ có cho corner điển hình. Điều này nguy hiểm cho phép kiểm tra nào trong hai phép, và vì sao?
3. Quay lại corner chậm và áp dụng 5% ở đó. Slack setup còn bao nhiêu? Bạn có chấp nhận không?

<details>
<summary>Lời giải</summary>

1. Transistor nhanh ở nhiệt độ cao. PDK này có `ff_100C_1v95` cho việc đó.
2. Cho cả hai. Ở corner chậm, RAM thật chậm hơn thư viện của ta nói, nên slack setup quá đẹp. Ở corner nhanh, thời gian hold và độ trễ đầu ra của nó cũng không phải là giá trị thật.
3. 7.709 ns, ít hơn trước 0.107 ns. Với slack nhiều như vậy thì không thành vấn đề. Ở bài sau có một clock mà với nó thì đó sẽ là vấn đề.

</details>

Tiếp theo: [sửa một lỗi timing](04_fix_a_violation.md)
