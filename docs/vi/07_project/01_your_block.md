<!-- en: 8cae7b1 -->
# Bài 26: Khối của riêng bạn

Học xong bài này, bạn đã tự lên kế hoạch và làm layout cho một netlist mà không ai chuẩn bị trước cho bạn.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn nên học xong bài 1 đến bài 18.

## 1. Nhiệm vụ

Ba bài cuối là một dự án. Bạn nhận netlist của một con chip hoàn chỉnh, *bộ đọc chữ số*. Nó nhận lần lượt từng điểm ảnh của một bức hình nhỏ rồi cho biết hình đó là chữ số nào. Nếu bạn đã học khóa RTL thì chính bạn đã làm ra nó ở chương cuối. Bạn biến nó thành layout, và bạn quyết định mọi thứ.

| | |
|---|---|
| Netlist | `design/reader/reader.v` |
| Constraint | `design/reader/reader.sdc`, chu kỳ clock 10 ns |
| RAM | không có |
| Chân | `clk`, `rst_n`, `in_valid`, `pixel[7:0]`, `in_ready`, `out_valid`, `result[3:0]`, và hai chân nguồn |

Nhóm sẽ dùng khối này đưa cho bạn các yêu cầu sau:

1. Mọi phép kiểm tra timing đều sạch ở 100 MHz, trong mọi corner.
2. DRC bằng 0, LVS sạch, không có lỗi antenna.
3. Sụt áp nhỏ hơn 20 mV.
4. Lõi không lớn hơn 250 x 250 um. Càng nhỏ càng tốt.
5. Một báo cáo ngắn, một trang, để người khác lặp lại được những gì bạn đã làm.

Hôm nay bạn lên kế hoạch cho khối và làm layout đầu tiên. Ở bài sau, bạn sửa nó cho đến khi mọi phép kiểm tra đều sạch.

## 2. Xem trước khi chạy

Đọc constraint trước:

```bash
cat design/reader/reader.sdc
```

> **Đoán trước:** hãy so chúng với `design/dot4/dot4.sdc`. Có hai chỗ khác nhau. Chỗ nào làm việc của bạn khó hơn, và chỗ nào bớt việc cho bạn?

<details>
<summary>Trả lời</summary>

Uncertainty cho setup là 0.5 ns thay vì 0.25 ns. Vậy mỗi đường bị bớt đi một phần tư ns. Dòng `set_false_path` thì bớt việc cho bạn: reset được phép đến bất cứ lúc nào, nên không ai phải kiểm tra những đường đó.

</details>

Giờ đọc netlist vào. Bước 1 không làm gì khác, nên chỉ mất vài giây:

```bash
pnr.sh run plan design=reader to=1
```

Khi chưa có dây, slack setup là 0.270 ns. Hãy ghi con số này lại. Đó là tất cả những gì bạn có cho phần dây: 0.270 ns, trừ khi Innovus tìm được những cổng nhanh hơn.

## 3. Chọn kích thước

Lõi phải lớn cỡ nào? Trước hết hãy xem các cell cần bao nhiêu diện tích:

```bash
pnr.sh open plan
```

Trong cửa sổ, gõ:

```tcl
set a 0; foreach x [dbGet top.insts.area] { set a [expr {$a + $x}] }; puts $a
exit
```

Chúng tôi được 25,128 um vuông cho 2647 cell. Sau này Innovus sẽ thêm một ít buffer, nên hãy tính dư ra 5 đến 10%.

> **Đoán trước:** bạn sẽ chọn mật độ nào, nếu khối không có RAM và phần khó nhất là dây?

<details>
<summary>Trả lời</summary>

50 đến 70% là điểm khởi đầu thường gặp. Thấp hơn thì phí diện tích, cao hơn thì việc đặt cell và bộ đi dây ít được tự do, mà buffer và các cell sửa hold cũng cần chỗ. Khối `dot4` của ta có 77%, nhưng con số đó tính cả các RAM. Riêng các cổng chỉ dùng chưa đến một phần năm vùng trống.

</details>

Ghi lựa chọn của bạn lại, cùng với những quyết định sau:

- kích thước, `CORE_W` và `CORE_H`. Chiều cao là bội số của 2.72 um thì khớp với các hàng.
- cạnh đặt các chân, `PIN_SIDE`
- khoảng cách giữa các stripe nguồn, `STRIPE_M4` và `STRIPE_M5`

## 4. Lần chạy đầu tiên

Trong `scripts/flow/settings.tcl`, kích thước bình thường của khối này là 220 x 220 um. Hãy dùng nó cho lần chạy đầu, kể cả khi bạn đã chọn kích thước khác, để so được số của bạn với số của chúng tôi:

```bash
pnr.sh run r10 design=reader
```

```
r10:
  1_import        setup slack   0.270 ns (0 paths too slow)   hold slack       - ns (-)
  4_place         setup slack   0.007 ns (0 paths too slow)   hold slack       - ns (-)
  5_clock         setup slack   0.067 ns (0 paths too slow)   hold slack   0.109 ns (0)
  6_route_before  setup slack  -2.047 ns (8 paths too slow)   hold slack   0.112 ns (0)
  7_finish        setup slack  -0.059 ns (4 paths too slow)   hold slack   0.112 ns (0)
  DRC: No DRC violations were found   antenna: No Violations Found
```

Lần đầu tiên trong khóa học này, một lần chạy kết thúc với lỗi setup. Bốn đường quá chậm.

## 5. Xem layout

```bash
pnr.sh open r10
```

![Bộ đọc chữ số](../../07_project/images/reader.png)

*Hình 1. Layout đầu tiên của bộ đọc chữ số. Không có RAM, nên các hàng và lưới nguồn rất đều đặn.*

Hãy đi khắp khối như một giám khảo. Thử trả lời những câu sau bằng các lệnh ở những bài trước:

1. Có chỗ nào đông không? (`reportCongestion -overflow -hotSpot`, ở bước 4)
2. Các clock gate nằm ở đâu? Thiết kế này tắt clock cho những thanh ghi không thay đổi. Gõ `selectInst *RC_CGIC_INST*`.
3. Đường chậm nhất đi qua những đâu trong khối?

## Bài tập: đọc lỗi timing

**Yêu cầu.** Tìm xem vì sao bốn đường này quá chậm. Chưa sửa gì cả.

```bash
pnr.sh path r10
```

Trả lời các câu hỏi:

1. Phần nào của 10 ns dành cho clock, và skew ảnh hưởng thế nào đến đường này?
2. Những cổng nào chậm nhất? Do chính cổng đó hay do tải của nó?
3. Giữa bước 5 và bước 6, thời gian đi đâu mất? Slack là 0.067 ns trước khi đi dây và -2.047 ns sau khi đi dây.

**Hoàn thành khi** bạn có danh sách ít nhất ba điều có thể giúp được.

<details>
<summary>Gợi ý</summary>

Với câu 2, hãy nhìn các cổng đơn giản. Bình thường ở đây một cổng đảo cần 0.05 đến 0.2 ns. Trong Innovus, dòng này đếm số chân trên một net, gồm một chân kéo và mọi chân nhận: `llength [dbGet [dbGet top.nets.name NET -p].instTerms]`.

</details>

<details>
<summary>Lời giải</summary>

1. Clock đến flip-flop đầu sau 1.041 ns, và đến flip-flop cuối sau 0.864 ns. Mỗi lối đi qua một buffer và một clock gate. Skew lấy mất 0.18 ns của đường này, gấp ba lần phần còn thiếu ở cuối.
2. `inv_2` với 0.956 ns, `and2b_4` với 1.503 ns, một `inv_2` nữa với 0.840 ns, và `nor2_1` với 1.015 ns. Cổng đảo vốn không chậm. Các cổng này có tải lớn: nhiều nơi nhận, và dây dài đến từng nơi. Điểm đầu của đường là một thanh ghi mà phần lớn con chip phụ thuộc vào.
3. Trước khi đi dây, Innovus ước lượng dây. Ở đây, với vài net có nhiều nơi nhận, nó ước lượng quá ngắn. Sau khi đi dây, nó biết dây thật, và 8 đường quá chậm. Phần sửa trong bước 6 lấy lại được gần 2 ns, nhưng chưa đủ.

Những gì có thể giúp:

- một kích thước lõi khác, để dây ngắn lại hoặc bộ đi dây có thêm chỗ
- ít skew hơn, hoặc useful skew, vì ở đó mất 0.18 ns
- đặt cell kỹ hơn ở những chỗ đông
- chạy thêm một vòng `optDesign -postRoute`, vì vòng đầu đã đến rất gần
- sửa code RTL, nếu mọi cách khác đều không được

</details>

## Cần nhớ

- Đọc constraint trước lần chạy đầu tiên.
- Chọn kích thước dựa vào diện tích các cell và một mật độ.
- Một cổng đảo mất 1 ns là có vấn đề về tải.
- Slack trước khi đi dây chỉ là ước lượng.

Tiếp theo: [Bài 27, làm đến khi sạch lỗi](02_until_clean.md)
