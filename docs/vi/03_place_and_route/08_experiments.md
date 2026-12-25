<!-- en: 717ed58 -->
# Các thí nghiệm

Bạn đã làm được một layout, với những quyết định do người khác đưa ra. Trong bài này, mỗi lần bạn đổi một quyết định rồi đo xem nó gây ra điều gì.

Script `scripts/innovus/experiment.sh` chạy lại cả quy trình với một thay đổi:

```bash
scripts/innovus/experiment.sh
```

```
ram_bottom   RAM at the bottom edge, its pins face the edge
ram_flipped  RAM at the bottom edge, turned over so that its pins face the logic
tight        a smaller core: only 8 rows of cells below the RAM
too_small    an even smaller core: only 4 rows below the RAM
hold_margin  hold uncertainty 0.40 ns, was 0.10
fast_clock   a clock period of 4 ns, was 20
```

Hãy ghi ra bạn mong đợi gì ở mỗi thí nghiệm rồi mới đọc tiếp. Sau đó chạy vài cái. Mỗi cái mất 3 đến 4 phút, và nhiều nhất ba cái chạy cùng lúc.

```bash
scripts/innovus/experiment.sh ram_bottom ram_flipped tight
scripts/innovus/experiment.sh table
```

Đây là kết quả của chúng tôi:

| Thí nghiệm | Slack setup (ns) | Slack hold (ns) | Dây (um) | Cell logic | DRC |
|---|---|---|---|---|---|
| bình thường | 7.800 | 0.158 | 19,788 | 499 | 0 |
| `ram_bottom` | 5.852 | 0.153 | 49,095 | 599 | 0 |
| `ram_flipped` | 7.876 | 0.142 | 19,654 | 497 | 0 |
| `tight` | 7.827 | 0.139 | 21,622 | 491 | 0 |
| `too_small` | -2.752 | 0.149 | 81,454 | 475 | 421 |
| `hold_margin` | 7.817 | -0.000 | 20,223 | 609 | 0 |
| `fast_clock` | -0.009 | 0.164 | 20,851 | 529 | 0 |

![Layout bình thường và bốn thí nghiệm, kèm slack và chiều dài dây](../../03_place_and_route/images/experiments.svg)

*Hình 1. Floorplan của các thí nghiệm, kèm slack setup và tổng chiều dài dây. Các ô vuông đen là chân dữ liệu của RAM, các vùng gạch chéo là cell.*

Hình vẽ chỉ có những thí nghiệm dùng floorplan khác.

## Một RAM quay nhầm hướng

Trong `ram_bottom`, các chân dữ liệu của RAM quay ra mép chip, nơi không có chỗ cho cell. Layout cần nhiều dây gấp 2.5 lần và thêm 100 cell. 84 trong số đó là buffer cho những dây dài. Slack giảm gần 2 ns.

![Các chân RAM quay về mép dưới](../../03_place_and_route/images/exp_ram_bottom.png)

Phần logic đã chuyển sang bên trái, cạnh các chân của chip. Các dây màu trắng là đầu ra dữ liệu của RAM. Tất cả phải chen qua khe hẹp ở dưới cùng, còn những dây khác chạy ngược lên ở bên phải. Hãy tự mở kết quả bằng `scripts/innovus/experiment.sh open ram_bottom`. Trong báo cáo timing của đường xấu nhất, một buffer nhỏ (`clkbuf_1`) mất 2.0 ns, vì nó phải nạp cho một sợi dây dài.

`ram_flipped` đặt RAM ở đúng chỗ đó, nhưng lật lại (`MX`), nên các chân quay về phía logic. Mọi con số đều tốt như layout bình thường. Vậy hướng của các chân mới quan trọng, còn vị trí thì không.

Cả hai trường hợp DRC đều sạch. Không phép kiểm tra nào báo cho bạn rằng floorplan tồi. Chỉ khi so sánh bạn mới nhận ra.

## Nhỏ được đến đâu

Lõi bình thường chỉ dùng 10% chỗ trống cho cell, trông thật lãng phí. `tight` làm lõi nhỏ đi 16%. Mật độ tăng lên 35%, và chẳng có gì tệ đi ngoài việc tốn thêm một ít dây. Với một con chip thật, chúng tôi sẽ chọn bản này.

`too_small` đi xa hơn, và bên dưới RAM chỉ còn 4 hàng. Hãy xem Innovus đã nói gì:

```bash
grep -E "Placement Density:|number of violations" work/pnr_exp/too_small/run.out
```

Các cell cần nhiều chỗ hơn số chỗ hiện có, 102.5%. Bước tối ưu nén được chúng vào ở mức 98.8%, nhưng khi đó ước lượng cho thấy overflow 6.3% với dây ngang. Bộ đi dây bắt đầu với hơn 600 lỗi và kẹt lại ở khoảng 330. Nếu không giới hạn thì nó chạy mãi, nên script dừng nó sau 8 vòng.

![Các lỗi trong một lõi quá nhỏ](../../03_place_and_route/images/exp_too_small.png)

Các dấu trắng là lỗi, phần lớn là chập mạch và dây quá gần nhau. Dây phải đi vòng rất xa, nên layout có nhiều dây gấp bốn lần, và timing thiếu 2.75 ns.

Lời cảnh báo đã có từ bước đặt cell, rất lâu trước khi bộ đi dây bắt đầu. Nếu bạn thấy những con số như vậy, hãy dừng lại và sửa floorplan. Đi dây thêm cũng vô ích.

## Ép công cụ sửa hold

`hold_margin` đòi thêm 0.40 ns dự phòng ở mọi đường hold, trong khi bình thường ta chỉ đòi 0.10. Nhiều đường ngắn không còn đạt nữa, nên Innovus thêm độ trễ. Ta có thêm 110 cell, trong đó có 22 cổng trễ tên là `dlygate4sd2_1`. Slack setup không bị ảnh hưởng, vì độ trễ được thêm vào các đường ngắn, còn đường chậm nhất là một đường khác.

Slack hold cuối cùng được in ra là `-0.000`, với một đường lỗi. Nó thiếu chưa đến một pico giây. Công cụ vẫn tính đó là lỗi, và bạn cũng nên vậy: hãy chạy `optDesign -postRoute -hold` thêm một lần, hoặc đòi dự phòng ít hơn một chút.

Dự phòng quá nhiều thì tốn diện tích và công suất. Vì vậy bạn không thể cứ chọn bừa một con số thật lớn.

## Clock 4 ns

Ở [bài về tốc độ clock](../02_synthesis/05_clock_speed.md), bước tổng hợp đạt 4 ns và còn dư 0.002 ns. Sau khi làm layout, slack là -0.009 ns và có hai đường lỗi.

Bước tổng hợp phải ước lượng dây và clock. Layout thì có dây và clock thật. Đường xấu nhất cũng đã đổi. Với 20 ns, nó bắt đầu ở RAM. Giờ nó đi từ thanh ghi `rx_data[2]` của bộ nhận, qua phần logic so sánh trong bộ điều khiển.

Bạn có thể sửa 9 ps này bằng một vòng tối ưu nữa. Thói quen tốt hơn là đặt cho bước tổng hợp một mục tiêu nhanh hơn mức bạn cần 5 đến 10%.

## Bài tập

1. Với một con chip thật, bạn sẽ chọn thí nghiệm nào, và vì sao?
2. Tự làm một thí nghiệm: lõi như trong `tight`, còn RAM lật lại và nằm ở dưới cùng. Bạn phải sửa những con số nào trong hai dòng `floorPlan` và `placeInstance`? Hãy chép script của `tight` (bạn phải chạy thí nghiệm này trước), sửa nó, rồi chạy:

   ```bash
   mkdir -p work/pnr_exp/mine
   cp work/pnr_exp/tight/pnr.tcl work/pnr_exp/mine
   gedit work/pnr_exp/mine/pnr.tcl
   scripts/innovus/experiment.sh own mine
   ```

   Bảng ở cuối giờ có thêm một dòng `mine`.
3. Tìm lõi nhỏ nhất mà vẫn đi dây không có lỗi. Bắt đầu ở khoảng giữa `tight` và `too_small`, mỗi kích thước một thư mục riêng, như ở bài tập 2.

<details>
<summary>Lời giải</summary>

1. `tight`. Timing như nhau mà diện tích nhỏ hơn, và chip nhỏ hơn thì rẻ hơn.
2. Lõi vẫn là `520 432`, còn RAM đến `40 20 MX`. Giờ các hàng trống nằm phía trên nó. Chúng tôi được slack setup 7.707 ns, slack hold 0.144 ns, 21,284 um dây và không có lỗi nào.
3. Câu này không có một đáp án đúng duy nhất. Hãy đổi chiều cao từng bước 2.72 um, tức một hàng, rồi nhìn mật độ sau khi đặt cell và overflow. Chỉ thêm bớt một hàng, bạn thấy được điểm mà bộ đi dây bắt đầu chật vật.

</details>

Tiếp theo: [mô phỏng netlist đã hoàn chỉnh](../04_verification/01_gate_simulation.md)
