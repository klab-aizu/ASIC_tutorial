<!-- en: 6813ce7 -->
# Công suất đi đâu

Học xong bài này, bạn đo được công suất của thiết kế với hoạt động thật, kiểm tra được một con số bằng tay, và nói được nên cải thiện chỗ nào trước.

## Ba loại công suất

- Switching power là để nạp và xả điện cho dây. Nó bằng C x V² x f: điện dung, bình phương điện áp nguồn, và số lần dây đi lên rồi đi xuống trong mỗi giây.
- Internal power được dùng bên trong các cell khi chúng chuyển mạch. Chân clock của một flip-flop tốn một ít ở mỗi cạnh, kể cả khi dữ liệu không đổi.
- Leakage (dòng rò) thì chảy suốt, kể cả khi không có gì chuyển mạch.

![Ba cách dòng điện chảy trong một cổng đảo](../../05_timing_power/images/power_kinds.svg)

*Hình 1. Ba loại công suất trong một cổng đảo: (a) nạp điện cho tải, (b) một dòng ngắn chạy qua cả hai transistor trong lúc chúng chuyển mạch, (c) một dòng nhỏ không bao giờ dừng.*

Hai loại đầu phụ thuộc vào việc mỗi dây thay đổi thường xuyên đến đâu. Genus đã phải đoán. Ta làm tốt hơn được, vì ta có mô phỏng.

## Ghi lại hoạt động

```bash
scripts/sim/run_gate.sh saif
```

Lệnh này chạy lại mô phỏng ở mức cổng của [chương kiểm chứng](../04_verification/01_gate_simulation.md). Nó còn ghi ra `work/sim_gate/uart_sram.saif`, chứa số lần thay đổi của từng net trong suốt 31.8 ms của bài test.

Kết quả chỉ sát thực tế khi bài test sát thực tế. Bài test của ta gửi byte liên tục không nghỉ, nên đây là một UART bận rộn. UART thật thì phần lớn thời gian ngồi chờ.

## Tính công suất

```bash
scripts/primetime/run_power.sh
```

```
POWER 0.001378528133698063 W
```

Đó là 1.38 mW ở corner điển hình. Thêm `gui` vào lệnh nếu bạn muốn giữ PrimeTime mở. Các báo cáo nằm trong `work/power/rpt`.

Hãy xem `activity.rpt` trước. Dòng `Nets` của nó phải có 100% ở cột `From Activity File`. Nếu không thì các tên trong file SAIF không khớp, và PrimeTime đã phải đoán phần còn lại.

Rồi mở `power.rpt`:

```
                        Internal  Switching  Leakage    Total
Power Group             Power     Power      Power      Power   (     %)  Attrs
--------------------------------------------------------------------------------
clock_network           3.290e-04 7.299e-05 7.190e-11 4.019e-04 (29.16%)  i
register                2.204e-06 1.731e-06 1.748e-09 3.937e-06 ( 0.29%)
combinational           2.395e-06 1.788e-06 1.315e-09 4.184e-06 ( 0.30%)
memory                  9.589e-04 3.340e-10 9.516e-06 9.685e-04 (70.25%)
```

Các flip-flop và phần logic làm việc thật sự, `register` và `combinational`, cộng lại chỉ chiếm 0.6%. Phần còn lại là clock và RAM. Ở 115200 baud, một dây dữ liệu thay đổi nhiều nhất một lần trong 434 chu kỳ clock. Clock thì thay đổi hai lần trong mỗi chu kỳ, dù có việc để làm hay không.

![Phần của RAM, của clock, và phần còn lại](../../05_timing_power/images/power_share.svg)

*Hình 2. Công suất của thiết kế bình thường, tổng cộng 1379 µW. RAM và clock chiếm 99.4%. Dải đen mỏng bên phải là các thanh ghi và phần logic.*

Chữ `i` sau `clock_network` nghĩa là đã tính cả chân clock của các flip-flop. Đó là phần lớn trong 329 µW internal power.

## Kiểm tra một con số bằng tay

```bash
less work/power/rpt/power_cells.rpt
```

Buffer `CTS_ccl_a_buf_00001` có switching power 8.47 µW. Trong báo cáo timing ở [bài đầu](01_first_session.md), net `CTS_5` của nó có điện dung 0.05 pF. Clock của ta là 50 MHz và nguồn là 1.8 V:

C x V² x f = 0.05 pF x 3.24 V² x 50 MHz = 8.1 µW

Báo cáo làm tròn điện dung đến hai chữ số. Tính ngược từ 8.47 µW, bạn được 0.0523 pF.

Điện áp được tính hai lần. Với 1.6 V thay vì 1.8 V, switching power giảm 21%.

(Các phần trăm trong `power_cells.rpt` tính theo những cell trong danh sách đó, không phải theo cả thiết kế. Chính chúng tôi cũng từng bị nhầm.)

## Con số của RAM

RAM dùng 70% công suất, và con số này cần một lời cảnh báo. Hãy nhìn vào thư viện của nó:

```bash
grep -n -A12 "internal_power" work/lib/*_TT.lib | less
```

Có bốn trường hợp, ứng với mọi tổ hợp của `csb0` và `web0`, và cả bốn có cùng một giá trị: 9.59 pJ cho mỗi cạnh clock. Một chu kỳ clock có hai cạnh, nên RAM tốn 2 x 9.59 pJ x 50 MHz = 959 µW, đúng bằng internal power trong báo cáo. Với một RAM không ai dùng đến, PrimeTime cũng báo cùng công suất đó. Trong một RAM thật, một chu kỳ không được chọn phải tốn ít hơn, và thư viện không cho ta biết là ít hơn bao nhiêu.

Báo cáo nói đúng một điều: chừng nào clock của RAM còn chạy thì nó còn tốn công suất.

## Cải thiện chỗ nào trước

Hãy xếp theo độ lớn. Các thanh ghi và phần logic là 0.6%, nên dù logic có hoàn hảo thì cũng gần như chẳng tiết kiệm được gì. Clock và RAM là 99%, và cả hai có cùng một nguyên nhân: clock vẫn chạy khi không ai cần. Bài sau sẽ tắt nó đi.

## Bài tập

1. Bỏ file SAIF ra. Khi đó tổng là 1.380 mW, gần như không đổi. Vậy có phải hoạt động không quan trọng?
2. Một viên pin cúc áo 220 mAh dùng được bao lâu, nếu nó chỉ phải nuôi con chip này ở 1.8 V?
3. UART nhận gấp mười lần dữ liệu. Những dòng nào của bảng thay đổi?

<details>
<summary>Lời giải</summary>

1. Không. Tổng không đổi vì clock và RAM quyết định nó, mà PrimeTime biết clock chuyển mạch bao nhiêu lần. Các dòng nhỏ thì sai khá nhiều: các thanh ghi được 1.3 µW thay vì 3.9, còn logic 5.9 thay vì 4.2. Trong một thiết kế mà logic nhiều hơn clock, tổng cũng sẽ sai.
2. 1.379 mW ở 1.8 V là 0.766 mA. 220 mAh dùng được 287 giờ, tức 12 ngày.
3. `register` và `combinational` tăng. Clock và RAM giữ nguyên, nên tổng chỉ thay đổi vài phần trăm.

</details>

Tiếp theo: [tiết kiệm công suất](06_save_power.md)
