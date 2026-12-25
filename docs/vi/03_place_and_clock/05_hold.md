<!-- en: e60cc9f -->
# Bài 14: Hold

Học xong bài này, bạn đọc được báo cáo hold, và biết vì sao lỗi hold còn tệ hơn lỗi setup.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Cuộc đua

Ở một cạnh clock, FF1 gửi dữ liệu mới đi. Cũng ở cạnh đó, FF2 lưu dữ liệu cũ của nó. Trong một khoảng ngắn sau cạnh clock, gọi là *thời gian hold*, đầu vào của FF2 không được thay đổi. Vậy dữ liệu mới không được đến quá nhanh.

![Cuộc đua giữa dữ liệu và clock](../../03_place_and_clock/images/hold_race.svg)

*Hình 1. Vùng gạch chéo là khoảng thời gian cấm. Dữ liệu mới đến sau vùng đó, và khoảng cách chính là slack. Thời gian tính bằng ns, lấy từ một cặp flip-flop trong một thiết kế khác của chúng tôi.*

Chu kỳ clock không xuất hiện ở đâu trong phép kiểm tra này. Điều đó có một hệ quả:

> **Đoán trước:** con chip đã làm xong của bạn có một lỗi setup và một lỗi hold. Bạn vẫn đổi được tần số clock. Có cứu được con chip không?

<details>
<summary>Trả lời</summary>

Lỗi setup thì được: clock chậm lại là nó biến mất. Lỗi hold thì ở tần số nào cũng còn đó. Con chip coi như hỏng. Vì vậy không ai gửi một con chip có lỗi hold đến nhà máy.

</details>

Hold nguy cấp khi mọi thứ đều nhanh. Vì vậy ta kiểm tra nó ở một corner khác: cell nhanh, 1.95 V, -40 độ.

## 2. Đọc báo cáo

Đây là đường hold nguy cấp nhất của `first`, ngay sau khi dựng xong cây clock:

```bash
pnr.sh path first 5_clock_before hold
```

```
  Endpoint:   v_reg[3]/D (^) checked with  leading edge of 'clk'
  Beginpoint: v_reg[2]/Q (^) triggered by  leading edge of 'clk'
  Analysis View: hold_fast
  Other End Arrival Time          0.138
  + Hold                         -0.020
  + Phase Shift                   0.000
  + Uncertainty                   0.100
  = Required Time                 0.218
    Arrival Time                  0.345
    Slack Time                    0.127
```

- `Phase Shift` bằng 0, vì đó là cùng một cạnh clock.
- Thời gian hold là -0.020 ns. Nó âm, tức là flip-flop này cho phép dữ liệu thay đổi trước cạnh clock một chút.
- Dữ liệu đến lúc 0.345 ns và không được đến trước 0.218 ns. Ở đây, đến muộn thì tốt hơn.

Đường này đi thẳng từ một flip-flop đến flip-flop kế tiếp: `v_reg` là một thanh ghi dịch không có cổng nào ở giữa. Đây luôn là những ứng viên đầu tiên cho lỗi hold.

Trong mạch của ta, mọi phép kiểm tra hold đều đạt mà không cần sửa gì. Flip-flop của SKY130 đủ chậm, và skew của ta nhỏ.

## 3. Siết chặt hơn

Hãy đòi thêm dự phòng để có chuyện xảy ra. Chép file constraint rồi đổi uncertainty cho hold từ 0.10 thành 0.35 ns:

```bash
sed 's/-hold  0.10/-hold  0.35/' design/dot4/dot4.sdc > work/strict.sdc
grep uncertainty work/strict.sdc
```

Chạy quy trình hai lần với file này, một lần có sửa hold và một lần không:

```bash
pnr.sh run strict sdc=work/strict.sdc
pnr.sh run strictno sdc=work/strict.sdc HOLD_FIX=no
pnr.sh table strict strictno
```

```
run               setup ns   hold ns density %     wire um   cells    DRC
strict               0.069     0.000    77.061  53578.9350    1628      0
strictno             0.070    -0.132    77.045  53475.3600    1619      0
```

Không sửa thì có 15 đường lỗi (`pnr.sh report strictno`). Có sửa thì slack hold xấu nhất đúng bằng 0.000 ns. Như mọi khi, công cụ dừng ngay khi vừa đủ. Setup vẫn tốt như trước.

Hãy tìm các cell mà Innovus đã thêm:

```bash
grep -oE "sky130_fd_sc_hd__[a-z0-9_]+ FE_PHC[A-Za-z0-9_]*" work/pnr/strict/out/dot4.v | cut -d' ' -f1 | sort | uniq -c
```

Tên của các buffer cho hold bắt đầu bằng `FE_PHC`. Có chín cái: 4 `dlygate4sd2_1`, 3 `clkbuf_1` và 2 `buf_6`. `dlygate` là một cell cố tình làm cho chậm. Bên trong nó có những transistor dài. Vậy 9 cell sửa được 15 đường, vì vài đường đi chung một đoạn.

## 4. Sửa hold lúc nào?

Trước khi có cây clock, mọi flip-flop nhận clock cùng lúc, nên không có skew và hold trông vẫn ổn. Lúc đó sửa thì vô nghĩa. Lần đầu tiên là sau cây clock (bước 5), rồi thêm một lần nữa sau khi đi dây (bước 6), khi đã biết dây thật.

Một buffer cho hold làm đường chậm đi, mà cũng đường đó lại không được chậm quá mức setup cho phép. Nếu có một lối ngắn và một lối dài cùng đến một flip-flop, buffer phải nằm ở chỗ chỉ lối ngắn đi qua. Công cụ tìm được những chỗ như vậy. Làm bằng tay thì chẳng vui vẻ gì.

## Bài tập: một đường không có lời giải?

**Yêu cầu.** Với mỗi đường, hãy quyết định xem có sửa được không và sửa thế nào. Chu kỳ là 10 ns, và mọi khoảng dự phòng đã nằm trong các con số.

| Đường | Slack setup | Slack hold | Giữa hai flip-flop |
|---|---|---|---|
| A | 6.0 ns | -0.10 ns | không có gì |
| B | 0.05 ns | -0.10 ns | một cổng, có lối ngắn qua đầu vào 1 và lối dài qua đầu vào 2 |
| C | 0.05 ns | -0.10 ns | một buffer, và chỉ có một lối này |

**Trước khi viết:** một cell trễ cần khoảng 0.1 ns ở corner nhanh, và khoảng gấp ba ở corner chậm.

**Hoàn thành khi** mỗi đường có một cách sửa hoặc một lý do.

<details>
<summary>Lời giải</summary>

- **A:** Thêm một buffer ở đâu cũng được. Nó lấy mất 0.3 ns của slack setup, mà slack thì thừa.
- **B:** Vấn đề setup nằm ở lối dài, vấn đề hold nằm ở lối ngắn. Đặt buffer ngay trước đầu vào 1. Lối dài không đi qua đó.
- **C:** Buffer nào trên đường này cũng cần 0.3 ns ở corner chậm, mà chỉ còn 0.05 ns. Vậy buffer không dùng được. Bạn phải động đến clock: cho cạnh ở flip-flop thứ hai đến sớm hơn một chút thì giúp hold, nhưng hại setup đúng bằng ngần đó, 0.1 ns, cũng vẫn quá nhiều. Còn lại là giảm dự phòng, giảm chênh lệch giữa các corner, hoặc sửa mạch. Trong thực tế, đường như vậy rất hiếm. Một đường chỉ có một buffer thì không thể chậm, trừ khi clock của hai flip-flop rất khác nhau. Vậy hãy xem cây clock trước.

</details>

## Cần nhớ

- Hold không phụ thuộc vào chu kỳ clock. Chip có lỗi hold thì không cứu được.
- Kiểm tra nó ở corner nhanh.
- Thanh ghi dịch là ứng viên đầu tiên.
- Sửa nó sau khi có cây clock, bằng buffer trên lối ngắn.

Tiếp theo: [Bài 15, đi dây](../04_routing/01_routing.md)
