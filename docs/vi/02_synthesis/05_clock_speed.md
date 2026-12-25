<!-- en: 717ed58 -->
# Chạy nhanh được đến đâu

Học xong bài này, bạn biết Genus làm gì khi bạn đòi nó chạy nhanh hơn, và cái giá phải trả.

Ở 50 MHz, thiết kế còn dư gần 8 ns. Script dưới đây tổng hợp lại nó ở vài chu kỳ clock và in một dòng cho mỗi chu kỳ:

```bash
scripts/genus/sweep.sh
```

Nó mất khoảng hai phút. Bạn cũng có thể tự chọn chu kỳ, ví dụ `scripts/genus/sweep.sh 10`.

```
period ns  slack ps   cells    area um2   slowest path (without the RAM in the area)
20         7856       448      6028       u_ram/clk0 to u_ctrl/out_reg[6]/D
6          490        451      6052       u_ctrl/state_reg[1]/CLK to u_ctrl/out_reg[5]/D
4          2          465      5837       u_rx/cnt_reg[0]/CLK to u_rx/cnt_reg[8]/D
3          3          577      6352       u_rx_idx_reg[0]/CLK to u_rx_state_reg[0]/D
2.5        -244       840      8092       u_rx_rx_data_reg[1]/CLK to u_ctrl_out_reg[23]/D
```

Trước khi đọc tiếp, hãy nhìn từng cột từ trên xuống dưới và thử giải thích cái gì thay đổi.

![Diện tích và slack với năm chu kỳ clock](../../02_synthesis/images/area_speed.svg)

*Hình 1. Diện tích cell (các cột, không tính RAM) và slack setup với năm chu kỳ clock. Ở 2.5 ns, timing không đạt (gạch chéo).*

## Bảng cho thấy điều gì

**Đường chậm nhất thay đổi.** Ở 20 ns, đó là đường từ RAM, vốn chỉ có nửa chu kỳ. Bớt chu kỳ đi 1 ns thì nó mất 0.5 ns, còn một đường giữa hai flip-flop mất trọn 1 ns. Đến 6 ns thì các đường này đã vượt qua nó.

**Genus dừng khi timing đã đạt.** Ở 4 ns và ở 3 ns, slack gần như đúng bằng 0. Điều đó không có nghĩa 4 ns là giới hạn. Genus làm việc cho đến khi slack không còn âm rồi quay sang tiết kiệm diện tích, nên slack 2 ps chỉ cho bạn biết rằng đã đạt mục tiêu.

**Tốc độ tốn diện tích, nhưng chỉ khi gần giới hạn.** Từ 20 xuống 3 ns, diện tích gần như không đổi. Ở 2.5 ns, so với 20 ns, thiết kế có gần gấp đôi số cell và nhiều hơn 34% diện tích, vậy mà vẫn không đạt. Genus đã thử cell lớn hơn, thêm buffer và những cách cộng nhanh hơn, và không còn gì để thử nữa.

**Các con số không thay đổi đều đặn.** Bản 4 ns nhỏ hơn bản 20 ns. Bước tổng hợp thử nhiều phương án và giữ lại cái tốt nhất nó tìm được, không phải lúc nào cũng là cái tốt nhất có thể có. Đừng suy diễn nhiều từ một chênh lệch vài phần trăm.

Tên instance cũng thay đổi. Ở 3 ns, `u_rx/idx_reg` trở thành `u_rx_idx_reg`, vì Genus đã bỏ ranh giới giữa các module để tối ưu xuyên qua đó.

## Ở 2.5 ns thì bạn sẽ làm gì

Đến đây, bắt công cụ cố thêm cũng chẳng được bao nhiêu. Con đường đi tiếp là sửa code Verilog. Cách thường dùng là pipeline: đặt một flip-flop vào giữa đường chậm, để mỗi nửa có trọn một chu kỳ. Kết quả ra muộn hơn một chu kỳ, và phần còn lại của thiết kế phải tính đến điều đó.

![Một đường dài trở thành hai đường ngắn](../../02_synthesis/images/pipeline.svg)

*Hình 2. Pipeline: (a) toàn bộ logic trong một chu kỳ clock, (b) thêm một thanh ghi thì mỗi nửa có trọn một chu kỳ.*

Cũng hãy nhớ những gì còn thiếu ở đây. RAM không có corner chậm, còn dây chỉ là ước lượng. Hãy chừa một ít slack sau bước tổng hợp, vì việc đặt cell và đi dây sẽ dùng mất một phần.

## Bài tập

1. Ở bài trước, bạn đã tính ra slack 2856 ps cho đường từ RAM ở 10 ns. Chạy `scripts/genus/sweep.sh 10` rồi so sánh.
2. Tìm giới hạn chính xác hơn, với các chu kỳ giữa 2.5 và 3 ns.
3. So `work/syn_sweep/20/rpt/gates.rpt` với file tương ứng trong `2.5`. Những cell nào chỉ xuất hiện ở phiên bản nhanh?

<details>
<summary>Lời giải</summary>

1. Chúng tôi được 2870 ps. Điểm cuối giờ là `out_reg[5]`, hàng xóm của bit ta đã tính, vì Genus chọn hơi khác một chút. Ước lượng của ta vẫn chỉ lệch chưa đến 1%.
2. Thử `scripts/genus/sweep.sh 2.9 2.8 2.7 2.6`. Chúng tôi được 1, 0, 0 và -136 ps, vậy giới hạn nằm giữa 2.7 và 2.6 ns.
3. Tìm những con số lớn hơn ở cuối tên, như `_2` và `_4`, và tìm xem có nhiều cổng đảo và buffer hơn không.

</details>

Tiếp theo: [những lỗi hay gặp](06_mistakes.md)
