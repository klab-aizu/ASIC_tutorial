<!-- en: 6813ce7 -->
# Mọi thứ đã được kiểm tra chưa?

Học xong bài này, bạn phân biệt được một slack tốt là do thiết kế tốt hay chỉ do thiếu constraint.

PrimeTime chỉ báo cáo những gì nó được bảo phải kiểm tra. Một đường không có clock thì hoàn toàn không có slack, nên nó không thể thất bại. Có ba báo cáo cho biết đã bỏ sót những gì. Hãy nạp thiết kế ở corner chậm:

```bash
scripts/primetime/open.sh ss
```

## Đã đọc hết các dây chưa?

```tcl
report_annotated_parasitics
```

```
                    |         |         |         |   RC    |   Not   |
Net Type            |  Total  | Lumped  |  RC pi  | network |Annotated|
--------------------+---------+---------+---------+---------+---------+
Internal nets       |         |         |         |         |         |
  - Pin to pin nets |     555 |       0 |       0 |     555 |       0 |
  - Driverless nets |       8 |       0 |       0 |       0 |       8 |
  - Loadless nets   |      32 |       0 |       0 |       0 |      32 |
```

Con số quan trọng là số 0 ở cuối dòng `Pin to pin nets`. Mọi dây nối hai cell đều có giá trị thật. 32 net không có tải là đầu ra của cổng RAM thứ hai, mà ta không dùng.

## Constraint đã đủ chưa?

```tcl
check_timing -verbose
```

Nó phải có hai cảnh báo:

- một cổng không có driving cell, `clk`
- một chân clock không có clock, `u_ram/clk1`, clock của cổng RAM không dùng

Bạn giải thích được cả hai, nên chúng không sao. Nếu thiết kế của bạn có cảnh báo thứ ba, hãy tìm hiểu nó là gì trước khi đọc bất cứ slack nào.

## Những phép kiểm tra nào bị bỏ qua?

```tcl
report_analysis_coverage
```

```
Type of Check         Total              Met         Violated         Untested
--------------------------------------------------------------------------------
setup                   195       181 ( 93%)         0 (  0%)        14 (  7%)
hold                    195       181 ( 93%)         0 (  0%)        14 (  7%)
recovery                140       140 (100%)         0 (  0%)         0 (  0%)
removal                 140       140 (100%)         0 (  0%)         0 (  0%)
```

Recovery và removal là các phép kiểm tra setup và hold dành cho chân reset. Cả 140 flip-flop đều có chúng.

Có 14 phép kiểm tra setup chưa được làm. Hãy hỏi lý do:

```tcl
report_analysis_coverage -status_details untested -check_type setup -nosplit
```

| Chân | Lý do trong báo cáo | Vì sao |
|---|---|---|
| `u_rx/s1_reg/D` | `false_paths` | `rxd` có thể thay đổi bất cứ lúc nào, nên ta đã loại nó ra trong file SDC |
| `addr1`, `csb1` (9 chân) | `constant_disabled` | cổng RAM không dùng, được nối với hằng số |
| `wmask0` (4 chân) | `constant_disabled` | lúc nào ta cũng ghi cả bốn byte |

Cộng lại đúng bằng 14. Một hằng số không bao giờ thay đổi, nên nó không thể đến muộn.

![Các đường được kiểm tra, false path, và các đầu vào hằng số](../../05_timing_power/images/path_types.svg)

*Hình 1. Các đường ứng với 195 phép kiểm tra setup. Nét liền: 181 đường được kiểm tra. Nét đứt: false path từ `rxd`. Nét chấm: 13 đầu vào hằng số của RAM.*

## Làm hỏng nó

Giờ hãy xem một sai lầm nghiêm trọng trông thế nào. Xóa clock đi:

```tcl
remove_clock [all_clocks]
report_timing
```

```
No constrained paths.
```

Không có thông báo lỗi, và cũng không có đường nào vi phạm. Một script chỉ tìm chữ "VIOLATED" trong log sẽ coi đây là thành công. Các phép kiểm tra ở trên thì không bị lừa:

```tcl
check_timing
report_analysis_coverage
```

`check_timing` cảnh báo có 142 chân clock không có clock và 322 điểm cuối không có constraint. Trong báo cáo coverage, 100% mọi thứ đều chưa được kiểm tra.

Những trường hợp thật thường nhỏ hơn. Có người đổi tên một cổng clock, một khối bị mất clock, và báo cáo ngắn đi một chút. Vì vậy lần nào bạn cũng nên so coverage với lần chạy trước.

Đóng PrimeTime bằng `exit`.

## Bài tập

1. Xóa dòng có `set_false_path` trong một bản sao của file SDC, rồi nạp thiết kế với nó: `SDC=/path/to/copy.sdc scripts/primetime/open.sh ss`. Số phép kiểm tra chưa được làm thay đổi thế nào?
2. Có người thấy một đường có slack -3 ns, viết `set_false_path` cho nó, và báo cáo sạch. Khi nào như vậy là đúng, và khi nào là sai?
3. Thiết kế có bao nhiêu flip-flop, và bạn thấy điều đó ở dòng nào của báo cáo coverage?

<details>
<summary>Lời giải</summary>

1. Từ 14 xuống 13. Giờ PrimeTime kiểm tra `rxd` theo clock, cứ như chiếc PC ở đầu bên kia biết clock của ta.
2. Đúng nếu đường đó không bao giờ được dùng đến, hoặc timing của nó thật sự không quan trọng, như với `rxd` và hai flip-flop đồng bộ của nó. Nếu không thì con chip vẫn có vấn đề, còn báo cáo thì giấu đi.
3. 140, ở các dòng recovery và removal, vì flip-flop nào cũng có reset.

</details>

Tiếp theo: [corner và khoảng dự phòng](03_corners_and_margins.md)
