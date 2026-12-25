<!-- en: 8cae7b1 -->
# Bài 11: Đọc và cải thiện timing

Học xong bài này, bạn đọc được báo cáo timing theo từng dòng, tìm được cổng yếu trên một đường chậm, và giải thích được Innovus đã làm gì với nó.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

Nếu cả khóa học bạn chỉ nhớ được một loại báo cáo thì hãy nhớ loại này.

## 1. Đường chậm nhất

Sau mỗi bước, Innovus ghi những đường chậm nhất vào một file. Các file đó rất rộng, nên chúng tôi có một bản rút gọn. Hãy xem đường chậm nhất sau bước đặt cell:

```bash
pnr.sh path first 4
```

```
Path 1: MET Setup Check with Pin s_reg[16]/CLK
  Endpoint:   s_reg[16]/D (v) checked with  leading edge of 'clk'
  Beginpoint: p0_reg[3]/Q (v) triggered by  leading edge of 'clk'
  Analysis View: setup_cold
  Other End Arrival Time          0.000
  - Setup                         0.414
  + Phase Shift                  10.000
  - Uncertainty                   0.250
  = Required Time                 9.336
  - Arrival Time                  9.335
  = Slack Time                    0.001
```

Đọc như sau. Đường này bắt đầu ở flip-flop `p0_reg[3]` và kết thúc ở `s_reg[16]`. `MET` nghĩa là nó đủ nhanh. View là corner lạnh. `(v)` là cạnh xuống, `(^)` là cạnh lên.

Tiếp theo là phần tính toán. Cạnh clock kế tiếp đến sau 10 ns (`Phase Shift`). Dữ liệu phải có mặt sớm hơn 0.414 ns, vì flip-flop cần thời gian setup này. Thêm 0.25 ns nữa là khoảng dự phòng của ta (`Uncertainty`). Vậy dữ liệu phải đến trước 9.336 ns. Nó đến lúc 9.335 ns, còn dư 1 ps.

> **Đoán trước:** chỉ còn dư 1 ps. Có phải xui không?

<details>
<summary>Trả lời</summary>

Không. Innovus dừng ngay khi slack không còn âm nữa. Làm một đường nhanh hơn mức cần thiết chỉ tốn diện tích và công suất. Vậy slack gần bằng 0 sau bước 4 nghĩa là công cụ đã phải cố gắng, và nó đã thành công.

</details>

## 2. Các cổng trên đường

Phần thứ hai của báo cáo có một dòng cho mỗi cổng:

```
  cell           output pin                                        delay  arrival
                 clk                                                        0.000
  dfxtp_1        p0_reg[3]/Q                                       0.686    0.686
  fa_1           ..ee_ADD_TC_OP_2_groupi_cdnfadd_003_0__1881/SU    1.285    1.971
  fa_1           ..ee_ADD_TC_OP_2_groupi_cdnfadd_003_1__5115/SU    1.269    3.240
  fah_1          csa_tree_ADD_TC_OP_2_groupi_g653__7098/COUT       0.762    4.002
  nand3_1        csa_tree_ADD_TC_OP_2_groupi_g652__8246/Y          0.223    4.226
  and3_1         csa_tree_ADD_TC_OP_2_groupi_g650__1705/X          0.389    4.615
  o21ai_2        csa_tree_ADD_TC_OP_2_groupi_g647__3680/Y          0.300    4.915
  fa_2           csa_tree_ADD_TC_OP_2_groupi_g645__5526/COUT       0.538    5.454
  nand4bb_1      g4799/Y                                           0.240    5.694
  o211a_1        csa_tree_ADD_TC_OP_2_groupi_g642__6260/X          0.327    6.021
  or2_0          csa_tree_ADD_TC_OP_2_groupi_g639__5477/X          0.522    6.543
  or4_1          g4798/X                                           1.470    8.013
  o211ai_2       csa_tree_ADD_TC_OP_2_groupi_g631__6161/Y          0.203    8.217
  fa_1           csa_tree_ADD_TC_OP_2_groupi_g625__7098/SUM        1.117    9.334
```

Các tên đến từ bước tổng hợp, và phần lớn đều xấu. Dù vậy bạn vẫn nhận ra cấu trúc: một flip-flop, một chuỗi bộ cộng đầy đủ (`fa`), rồi một ít logic cho số nhớ. Đó là bộ cộng cuối cùng của phép tính, cái cộng bốn tích lại với nhau.

Hãy nhìn cột `delay` và tìm những con số lạc lõng. Ở đây một cổng bình thường cần 0.2 đến 0.5 ns. Full adder là cell lớn, cần khoảng 1.2 ns. Và rồi có `g4798`, một cổng `or4_1`, với 1.47 ns.

Cổng OR bốn đầu vào có bốn transistor PMOS mắc nối tiếp. Ở 1.60 V và -40 độ, chúng gần như không dẫn điện. Trong trường hợp này bạn có hai lựa chọn: một phiên bản khỏe hơn của cell, hoặc những cổng khác làm cùng việc đó.

## 3. Làm được gì?

![Bốn cách làm một đường nhanh hơn](../../03_place_and_clock/images/ways_to_fix.svg)

*Hình 1. Bốn cách sửa mà Innovus dùng suốt.*

| Cách sửa | Có ích khi | Phải trả giá |
|---|---|---|
| cổng khỏe hơn | cổng phải kéo tải lớn | diện tích, và cổng đứng trước phải kéo nhiều hơn |
| buffer | dây dài | diện tích, và độ trễ của chính buffer |
| dời các cổng | dây dài một cách vô lý | những dây khác dài ra |
| dùng cổng khác | trên đường có một loại cell chậm | không mất gì, nếu có cách làm tốt hơn |

Nhìn tên là biết Innovus đã làm gì. Nó đặt tên cell mới là `FE_OFC...` nếu đó là buffer cho dây dài hoặc cho nhiều nơi nhận, và `FE_RC_...` nếu nó đã thay cổng bằng những cổng khác. Hãy so cũng đường đó ở cuối quy trình:

```bash
pnr.sh path first
```

Ví dụ, `o21ai_2` của đường cũ đã biến mất, và giờ có `FE_RC_11_0`.

## 4. Nhìn bằng cửa sổ

```bash
pnr.sh open first
```

1. Trong menu, chọn `Timing > Debug Timing...` rồi `OK`. Innovus tính các đường, và một cửa sổ mới mở ra.
2. Các cột cho biết mỗi mức slack có bao nhiêu đường. Bên dưới là danh sách các đường.
3. Bấm đúp vào đường đầu tiên. Cửa sổ hiện các phần của nó, còn cửa sổ layout tô sáng đường tín hiệu đi xuyên qua khối.

![Đường chậm nhất trong layout](../../03_place_and_clock/images/path.png)

*Hình 2. Đường chậm nhất của `first`. Các lớp kim loại và dây nguồn đã được ẩn.*

## Bài tập 1: nhanh được đến đâu?

**Yêu cầu.** Tìm chu kỳ clock ngắn nhất mà Innovus đạt được với netlist của ta.

**Quy tắc.** Netlist được làm cho 10 ns. Bạn chỉ được đổi `PERIOD`. Slack setup ở cuối không được âm.

**Trước khi chạy, hãy đoán:** ở 10 ns, chương trình tổng hợp chỉ còn slack 17 ps. Vậy backend có làm tốt hơn hẳn được không?

**Chạy.**

```bash
pnr.sh run fast9 PERIOD=9
pnr.sh run fast8 PERIOD=8
pnr.sh table first fast9 fast8
```

Tiếp tục với những giá trị của bạn.

**Hoàn thành khi** bạn biết giới hạn, sai số trong 0.5 ns, và biết clock nhanh hơn tốn thêm bao nhiêu cell.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
fast9                0.090     0.101    77.101  53378.8150    1697      0
fast8                0.022     0.127    77.209  54212.8600    1883      0
fast7                0.008     0.138    77.611  60009.9350    2694      0
fast65               0.013     0.143    77.831  61203.5550    3021      0
```

Ngay cả 6.5 ns cũng chạy được, 154 MHz thay vì 100. Lúc đầu lần chạy đó có 67 đường quá chậm, đường xấu nhất thiếu 2.94 ns. Chúng tôi dừng ở đó, nên bạn có thể tìm được chu kỳ còn ngắn hơn.

Nhưng không miễn phí. Số cell gần gấp đôi, từ 1619 lên 3021, và phần lớn mức tăng đó đến trong khoảng từ 8 xuống 7 ns.

Vì sao backend lại làm tốt hơn bước tổng hợp nhiều vậy? Vì bước tổng hợp cũng dừng ngay khi đạt 10 ns. 17 ps không phải là giới hạn của mạch. Đó là chỗ mà công cụ thấy đã đủ. Nếu ngay từ đầu bạn biết mình cần 7 ns, hãy nói với bước tổng hợp. Nó chọn được một kiểu bộ cộng khác, còn Innovus thì không.

</details>

## Bài tập 2: tự đọc một đường

**Yêu cầu.** Xem đường chậm nhất của `fast8` rồi so với đường của `first`.

```bash
pnr.sh path fast8
```

Hãy trả lời: nó có đi qua cùng một phần của mạch không? Trên đó, Innovus đã thêm những cổng nào? Giờ cổng nào yếu nhất?

**Hoàn thành khi** bạn giải thích được vì sao đường này có nhiều cổng hơn đường cũ mà lại nhanh hơn.

<details>
<summary>Lời giải</summary>

Đó là một đường khác. Nó kết thúc ở `result_reg[21]`, trong bộ cộng cộng tổng vào kết quả (`add_83_37`). Đường cũ đã được cải thiện nhiều đến mức giờ đường này chậm nhất. Chuyện rất thường gặp: sửa xong đường chậm nhất thì đường tiếp theo thế chỗ.

Khoảng hai phần ba số cổng có tên chứa `FE_RC` hoặc `FE_OFC`. Chúng nhỏ và đơn giản: `nand2`, `inv`, `o21bai`. Một cell chậm có chức năng phức tạp được thay bằng hai ba cell nhanh, nên có nhiều cổng hơn, nhưng tổng độ trễ lại nhỏ hơn.

Cổng yếu nhất là `FE_OFC208_n_419`, một `clkbuf_1` với 0.45 ns.

</details>

## Cần nhớ

- Slack = thời điểm phải đến - thời điểm đến thật.
- Lướt cột độ trễ và tìm con số lạc lõng.
- Công cụ dừng ở 0. Slack dương nhỏ là bình thường.
- Các cách sửa: cổng khỏe hơn, buffer, dây ngắn hơn, cổng khác.

Tiếp theo: [Bài 12, cây clock](03_clock_tree.md)
