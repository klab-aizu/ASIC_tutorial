<!-- en: 8cae7b1 -->
# Bài 15: Đi dây

Học xong bài này, bạn biết dây được tạo ra thế nào, lần theo được một net từ đầu đến cuối, và biết làm đứt một sợi dây rồi để Innovus tìm ra và sửa lại.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Giờ mọi cổng đã có chỗ, clock đã có cây. 2000 net còn lại vẫn mới chỉ là dự tính. Bước đi dây biến chúng thành kim loại thật.

## 1. Hai bước

![Đi dây tổng thể và đi dây chi tiết](../../04_routing/images/routing_steps.svg)

*Hình 1. (a) Bộ đi dây tổng thể chọn những ô mà net đi qua. (b) Bộ đi dây chi tiết đặt từng sợi dây lên một track.*

**Đi dây tổng thể** (global routing) chia khối thành các ô vuông như ở bài 10, rồi quyết định mỗi net băng qua những ô nào. Việc này nhanh và chưa để ý đến quy tắc thiết kế.

**Đi dây chi tiết** (detailed routing) sau đó đặt từng sợi dây lên đúng một track, đặt các via, và tuân theo các quy tắc trong LEF công nghệ. Lúc đầu nó cố tình chấp nhận lỗi, chẳng hạn hai dây trên cùng một track. Rồi nó sửa dần, hết vòng này đến vòng khác.

Bạn theo dõi được điều đó trong log:

```bash
grep -E "Complete .* Routing|number of violations|optimization iteration" work/pnr/first/run.out | head -12
```

```
#   number of violations = 0
#Complete Detail Routing.
#Complete Global Routing.
#   number of violations = 0
#   number of violations = 0
#Complete Detail Routing.
#Complete Global Routing.
#   number of violations = 7
#start 1st optimization iteration ...
#   number of violations = 6
#start 2nd optimization iteration ...
#   number of violations = 0
```

Hai vòng đầu là các net clock, được đi dây trước mọi net khác để có những track tốt nhất. Vòng thứ ba là tất cả các net còn lại. Sau lần thử đầu có 7 lỗi, rồi 6, rồi 0. Khối của ta dễ. Với một khối khó, con số bắt đầu bằng hàng nghìn, và nếu nó thôi giảm thì bộ đi dây đã thua. Thêm vòng nữa cũng không cứu được. Hãy quay lại bước đặt cell hoặc floorplan.

## 2. Dây nằm ở đâu?

```bash
grep -A12 "Routing Statistics" work/pnr/first/run.out | tail -13
```

| Lớp | Dây, um | Số via lên lớp kế tiếp |
|---|---|---|
| `li1` | 0 | 5029 |
| `met1` | 17,105 | 4991 |
| `met2` | 21,668 | 713 |
| `met3` | 10,752 | 236 |
| `met4` | 3,576 | 44 |
| `met5` | 374 | 0 |

> **Đoán trước:** điện trở của `met4` chỉ bằng một phần ba `met2`. Vì sao bộ đi dây lại đặt ít dây lên đó vậy?

<details>
<summary>Trả lời</summary>

Để từ `met2` lên `met4` rồi lại xuống, một net cần thêm bốn via, mỗi cái có vài ohm. Điều đó chỉ đáng với quãng dài. Các cổng của ta ở sát nhau, nên phần lớn net ở lại trên `met1` và `met2`. Bộ đi dây dùng các lớp trên cho dây đến RAM, vì các chân của RAM vốn đã nằm ở trên đó.

</details>

## 3. Lần theo một net

```bash
pnr.sh open first
```

Net `FE_OFN113_a_x_5` là một bit địa chỉ của RAM `u_ram_x`. (Tên này do Innovus đặt, nên lần chạy của bạn có thể có tên khác. `dbGet top.nets.name *a_x*` liệt kê mọi net của địa chỉ này. Hãy lấy một cái, rồi dùng tên của nó trong mọi lệnh bên dưới.) Chọn nó rồi phóng to đến nó:

```tcl
deselectAll
selectNet FE_OFN113_a_x_5
zoomSelected
```

![Một net từ cổng đến RAM](../../04_routing/images/one_net.png)

*Hình 2. Bit địa chỉ, từ một buffer đến chân RAM của nó.*

1. Bấm vào một đoạn của net rồi nhấn `q`. Bạn thấy lớp, độ rộng và chiều dài.
2. Đi từ đầu này sang đầu kia, và ghi lại thứ tự các lớp.
3. Lập danh sách các đoạn dây bằng một lệnh:

   ```tcl
   foreach w [dbGet [dbGet top.nets.name FE_OFN113_a_x_5 -p].wires] { puts "[dbGet $w.layer.name] [dbGet $w.length]" }
   ```

## 4. Làm đứt nó

Xóa một đoạn dây rồi xem ai nhận ra. Vẫn trong cửa sổ đó:

```tcl
set w [lindex [dbGet [dbGet top.nets.name FE_OFN113_a_x_5 -p].wires] 1]
deselectAll
select_obj $w
deleteSelectedFromFPlan
verifyConnectivity -net FE_OFN113_a_x_5
```

`verifyConnectivity` báo một net bị hở.

![Hở mạch và chập mạch](../../04_routing/images/open_short.svg)

*Hình 3. Hai lỗi mà một sợi dây có thể mắc. (a) Hở mạch: thiếu một đoạn. (b) Chập mạch: hai net chạm nhau.*

Giờ sửa nó:

```tcl
ecoRoute
verifyConnectivity -net FE_OFN113_a_x_5
exit
```

`ecoRoute` tìm những net chưa hoàn chỉnh và chỉ đi dây cho chúng. Mọi net khác giữ nguyên.

> **Đoán trước:** phép kiểm tra nào tìm ra chập mạch: DRC, kiểm tra kết nối, hay cả hai?

<details>
<summary>Trả lời</summary>

`verify_drc` tìm ra, dưới dạng lỗi loại `Short`. `verifyConnectivity` chỉ nhìn từng net một và thấy mọi thứ đã nối, nên nó không nhận ra. Vì vậy lúc nào bạn cũng phải chạy cả hai.

</details>

## Bài tập: ít lớp hơn

**Yêu cầu.** Mỗi lớp đều tốn tiền ở nhà máy. Hãy tìm xem khối của ta có chạy được với ba lớp kim loại cho tín hiệu không.

**Quy tắc.** `TOP_LAYER=met3` giới hạn các tín hiệu. Lưới nguồn vẫn dùng `met4` và `met5`.

**Trước khi chạy, hãy đoán:** các chân của RAM nằm trên `met4`. Chuyện gì sẽ xảy ra?

**Chạy.** Lần này lâu hơn bình thường vài lần, đến 20 phút trên một server bận, vì bộ đi dây cứ thử đi thử lại.

```bash
pnr.sh run met3 from=first:3 TOP_LAYER=met3
pnr.sh table again3 met3
```

**Hoàn thành khi** bạn biết nó có chạy được không, và dây đã đi đâu.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
again3               0.077     0.145    77.025  52452.3100    1606      0
met3                 0.005     0.116    77.053  53983.3200    1621    222
```

(`again3` là lần chạy không thay đổi gì ở bài 10.)

Không được: 222 lỗi DRC. Hãy mở lần chạy đó và xem vài lỗi bằng violation browser. Tất cả đều nằm quanh các RAM. Một lỗi điển hình là `Metal Short` giữa một dây trên `met3` và blockage của RAM trên `met3`.

Các chân của RAM nằm trên `met4`, và vùng quanh chúng bị chặn ở các lớp bên dưới. Bộ đi dây không được dùng `met4`, nên nó cố chui từ dưới lên, xuyên qua blockage.

Bản thân phần logic thì ba lớp là đủ. RAM mới là thứ quyết định bạn cần bao nhiêu lớp. Muốn bớt lớp, bạn phải có một RAM với chân kiểu khác.

</details>

## Cần nhớ

- Ô vuông trước, track sau.
- Hãy theo dõi số lỗi qua từng vòng. Nó phải giảm nhanh.
- Kiểm tra kết nối tìm ra hở mạch, DRC tìm ra chập mạch.
- `ecoRoute` chỉ sửa những gì chưa hoàn chỉnh.

Tiếp theo: [Bài 16, những sợi dây làm phiền nhau](02_crosstalk.md)
