<!-- en: d86d935 -->
# Bài 10: sửa những đường chậm

Ở [bài 9](09_timing_reports.md), bạn đã tìm ra đường chậm nhất của một thiết kế. Giờ bạn sẽ làm nó nhanh lên. Chỉ có vài loại đường chậm, và mỗi loại có một thuốc riêng. Cuối bài, `find_max` chạy ở 400 MHz, và bạn biết con số nào trong báo cáo mách cho mình cách xử lý.

> **Trước khi bắt đầu:** bạn cần project `timing` từ bài 9. Không cần board. Các file nằm trong `labs/10_fix`.

## Mục tiêu: 400 MHz

1. Sửa chu kỳ trong `clk.xdc` thành `2.500` rồi lưu. Đó là 400 MHz.
2. Đặt `find_max` làm top, chạy implementation, rồi ghi lại WNS và số tầng của đường chậm nhất.

| | WNS | Levels | Logic | Net |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 26 | 4.3 ns | 5.3 ns |

Nhiều tầng, vậy vấn đề là quá nhiều logic giữa hai thanh ghi. Trước khi rải thanh ghi khắp nơi, hãy nhìn vào hình dạng của mạch.

## Thuốc 1: đổi hình dạng

Vòng lặp so từng số một, hết số này đến số khác. Phép so sánh cuối phải chờ tất cả các phép trước. Nhưng ta cũng có thể làm như một giải bóng đá đấu loại: các cặp đấu cùng lúc, rồi đội thắng gặp nhau ở vòng sau.

![Chuỗi và cây](../../03_timing_and_debug/images/chain_tree.svg)

*Hình 1. Với 16 số, chuỗi có 15 phép so sánh nối đuôi nhau, còn cây chỉ có 4 vòng.*

Cả hai đều cần 15 phép so sánh, nên kích thước gần như bằng nhau. `max_tree.sv` làm việc này bằng hai vòng lặp, một cho các vòng đấu và một cho các trận trong một vòng:

```systemverilog
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        if (v[r][2*i+1] > v[r][2*i]) begin v[r+1][i] = v[r][2*i+1]; p[r+1][i] = p[r][2*i+1]; end
        else                         begin v[r+1][i] = v[r][2*i];   p[r+1][i] = p[r][2*i];   end
```

**Đoán trước:** 4 phép so sánh thay vì 15. Liệu có đạt 400 MHz không?

1. Thêm `max_tree.sv` và `max_pipe.sv` làm file thiết kế, và `tb_max.sv` làm file mô phỏng. Mô phỏng `tb_max` trước. Nó so sánh mọi phiên bản với nhau và phải báo `RESULT: PASS`.
2. Đặt `max_tree` làm top rồi chạy implementation.

| | WNS | Levels | LUT | Flip-flop |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 26 | 501 | 276 |
| `max_tree` | -1.669 ns | 12 | 464 | 276 |

Tốt hơn nhiều, mà không tốn thêm gì: kết quả vẫn ra ở đúng chu kỳ như trước. Nhưng vẫn chưa đủ.

Với phép cộng thì bạn không phải tự làm. Từ `a + b + c + d`, Vivado tự dựng thành cây. Còn với vòng lặp có `if`, nó không biết rằng thứ tự không quan trọng.

## Thuốc 2: thêm thanh ghi vào giữa

Nếu quãng đường quá dài cho một chu kỳ, hãy đi trong nhiều chu kỳ. Đặt một thanh ghi sau mỗi vòng đấu:

![Cây có thanh ghi](../../03_timing_and_debug/images/pipe.svg)

*Hình 2. Một pipeline. Năm nhóm số cùng đang trên đường.*

Trong code chỉ có vài chữ thay đổi. Vòng lặp chuyển từ `always_comb` sang `always_ff`, và `=` thành `<=`. Hãy xem `max_pipe.sv`.

1. Đặt `max_pipe` làm top rồi chạy implementation.

![Timing của pipeline](../../03_timing_and_debug/images/pipe_summary.png)

*Hình 3. Vẫn phép tính đó, ở 400 MHz.*

| | WNS ở 400 MHz | Chu kỳ ngắn nhất | Tần số cao nhất | Có kết quả sau |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 9.61 ns | 104 MHz | 2 chu kỳ |
| `max_tree` | -1.669 ns | 4.17 ns | 240 MHz | 2 chu kỳ |
| `max_pipe` | 0.839 ns | 1.66 ns | 602 MHz | 5 chu kỳ |

Mỗi chu kỳ vẫn có một kết quả mới. Chỉ là từng kết quả ra muộn hơn 3 chu kỳ.

> **Cẩn thận với các tín hiệu đi cùng.** Nếu bạn làm trễ một tín hiệu, mọi tín hiệu đi cùng nó cũng phải chờ. Ở đây vị trí `p` đi qua đúng những thanh ghi như số `v`. Nếu quên, mô phỏng sẽ cho một số đúng đi kèm vị trí của nhóm khác. Đây là lỗi hay gặp nhất khi làm pipeline.

`max_pipe` có 256 LUT và 522 flip-flop. Các thanh ghi gần như không tốn gì, vì cạnh mỗi LUT đã có sẵn flip-flop mà trước đó chưa ai dùng. Số LUT thậm chí còn ít hơn trước: khi có đủ thời gian, Vivado không cần giở mẹo để chạy cho nhanh.

## Thuốc 3: một thanh ghi sau bộ nhớ hoặc DSP

`ram_add.sv` đọc các số từ bộ nhớ rồi cộng vào một tổng. Với `REG = 0`, số đi thẳng từ block RAM vào bộ cộng. Với `REG = 1`, ở giữa có thêm một thanh ghi.

1. Đặt `ram_add` làm top rồi chạy implementation, lần đầu với `REG = 0`, lần sau với `REG = 1`.

| | WNS ở 400 MHz | Logic | Net |
|---|---|---|---|
| `REG = 0` | 0.033 ns | 1.98 ns | 0.42 ns |
| `REG = 1` | 0.865 ns | 1.10 ns | 0.47 ns |

Với `REG = 0` thì vừa khít. Riêng block RAM đã cần hơn nửa chu kỳ để đưa dữ liệu ra ngoài. Có thêm thanh ghi thứ hai, thời gian này giảm hẳn, vì trong mỗi BRAM có sẵn một thanh ghi như vậy ngay ở đầu ra. Đó là lý do số flip-flop không đổi: Vivado đã đặt `rdata2` vào trong block RAM.

Vậy hãy nhớ cho mọi thiết kế nhanh: đọc bộ nhớ cần hai chu kỳ, một cho bản thân bộ nhớ và một cho đường ra. Với DSP thì bạn đã biết từ bài 6.

## Thuốc 4: nhân bản một thanh ghi quá bận

`wide_enable.sv` có một tín hiệu cho phép (enable) dùng cho 4096 flip-flop. Đường này không có chút logic nào, chỉ có dây. Nhưng sợi dây phải đến 4096 nơi.

1. Đặt `wide_enable` làm top, chạy implementation, rồi xem cột *High Fanout* của đường chậm nhất.

Slack là 1.509 ns, vậy chẳng có vấn đề gì. Nhưng hãy nhìn số flip-flop: 4121. Ta chỉ viết 4097! Và đường chậm nhất bắt đầu từ `en_reg_replica_23`. Vivado đã thấy sợi dây bận rộn và tự tạo **24 bản sao** của thanh ghi, mỗi bản nằm gần những nơi nó phải đến.

Cách này hiệu quả vì `en` đi thẳng ra từ một thanh ghi. Nếu bạn viết `if (start && count == 5)` thì sợi dây bận bắt đầu sau một đoạn logic, và thời gian còn lại cho quãng đường dài sẽ ít đi. Hãy tính tín hiệu như vậy sớm hơn một chu kỳ rồi cất vào thanh ghi.

Nếu một sợi dây như thế quá chậm, có hai cách:

- Cho tín hiệu chờ thêm một chu kỳ, tức là thêm một thanh ghi nữa. Khi đó Vivado đặt được các bản sao gần những nơi cần đến.
- Yêu cầu bản sao ngay trong code. Vivado tạo nhiều thanh ghi giống nhau, mỗi cái lo tối đa 500 nơi:

```systemverilog
  (* max_fanout = 500 *) logic en;
```

## Dùng thuốc nào?

Hãy nhìn đường chậm nhất rồi dò theo danh sách này:

| Bạn thấy | Vấn đề | Thuốc |
|---|---|---|
| nhiều tầng, logic delay lớn | quá nhiều thứ giữa hai thanh ghi | 1, rồi 2 |
| điểm đầu hoặc điểm cuối là BRAM hay DSP | các thanh ghi trong khối chưa được dùng | 3 |
| ít tầng, net delay lớn, fanout cao | một sợi dây đi đến quá nhiều nơi | 4 |
| ít tầng, net delay lớn, fanout thấp | điểm đầu và điểm cuối ở xa nhau | thêm một thanh ghi dọc đường |
| chỉ vài đường bị lỗi, và thiếu chưa đến khoảng 0.2 ns | Vivado không gặp may | đổi chiến lược: **Settings**, **Implementation**, **Strategy**, ví dụ `Performance_Explore` |

Luôn sửa đường chậm nhất trước rồi chạy lại. Đường tiếp theo thường thuộc loại khác.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| sau khi làm pipeline, kết quả sai nhưng gần đúng | có tín hiệu không chờ những tín hiệu đi cùng | đếm số thanh ghi trên từng đường |
| làm pipeline mà không khá hơn | đường chậm nhất giờ nằm ở chỗ khác | đọc lại báo cáo từ đầu |
| không làm pipeline được, vì chu kỳ sau đã cần kết quả (`sum <= sum + x`) | đường đi chạy thành vòng | giữ phép tính trong vòng càng nhỏ càng tốt, và làm mọi việc khác trước đó |
| Vivado đã xóa thanh ghi của bạn | nó giống hệt một thanh ghi khác | thường thì không sao. Đặt `(* keep = "true" *)` phía trước để ngăn lại |

## Bài tập

### Bài tập 1: bao nhiêu thanh ghi? (trên giấy)

**Yêu cầu.** Một phép tính mất 9 ns. Mỗi chu kỳ, thanh ghi tốn 0.3 ns, tính cả lúc xuất phát và setup.

1. Khi không có thanh ghi nào ở giữa, mạch nhanh đến đâu?
2. Bạn cắt nó thành 3 phần bằng nhau. Giờ nó nhanh đến đâu, và một kết quả mất bao lâu từ đầu đến cuối?
3. Bạn cắt nó thành 30 phần. Nó nhanh đến đâu, và vì sao đó không phải ý hay?

**Hoàn thành khi** cả ba câu đều có con số.

<details>
<summary>Lời giải</summary>

1. 9.3 ns, tức 107 MHz.
2. Mỗi chu kỳ 3.3 ns, tức 303 MHz. Một kết quả mất 3 x 3.3 = 9.9 ns, lâu hơn trước một chút. Nhưng cứ 3.3 ns lại có một kết quả mới bắt đầu.
3. 0.6 ns, tức 1667 MHz. Nhưng mạng clock, DSP và bộ nhớ trên chip của ta không chạy nổi từ 1000 MHz trở lên, dây không bao giờ ngắn đến thế, và một nửa thời gian mất vào thanh ghi.

</details>

### Bài tập 2: so sánh hai bức ảnh

**Yêu cầu.** Bộ nén video phải tìm trong bức ảnh trước khối nào giống khối hiện tại nhất. Để làm việc đó, nó tính **tổng các hiệu tuyệt đối** (SAD) của 16 cặp điểm ảnh:

```text
sum = |a[0] - b[0]| + |a[1] - b[1]| + ... + |a[15] - b[15]|
```

`labs/10_fix/ex/sad.sv` tính đúng, nhưng tính trong một chu kỳ. Hãy làm cho nó đủ nhanh để chạy ở 400 MHz.

| | WNS ở 400 MHz |
|---|---|
| hiện tại | -1.418 ns |
| mục tiêu của bạn | từ 0 trở lên |

**Quy tắc.**

- Các cổng giữ nguyên, và chu kỳ nào cũng có thể có một nhóm mới đi vào.
- Số chu kỳ tùy bạn. `out_valid` phải bằng 1 đúng lúc `sum` của một `in_valid` đi ra.

**Trước khi viết**, hãy liệt kê các bước: trừ, lấy trị tuyệt đối, cộng. Những bước nào gộp vừa trong 2.5 ns? Phép cộng cần bao nhiêu vòng?

**File:** `labs/10_fix/ex/sad.sv`

**Chạy:** mô phỏng với `labs/10_fix/ex/tb_sad.sv`. Sau đó đặt `sad` làm top rồi chạy implementation.

**Hoàn thành khi** testbench báo `RESULT: PASS`, và WNS không âm.

<details>
<summary>Gợi ý 1</summary>

Bộ cộng 12 bit chỉ cần chưa đến 1 ns. Vậy mỗi chu kỳ làm một phép tính là rất an toàn, bạn khỏi phải nghĩ thêm.

</details>

<details>
<summary>Gợi ý 2</summary>

`out_valid` là `in_valid` trễ đi đúng số chu kỳ mà các con số cần. Đó là một thanh ghi dịch, mỗi bước một bit. Chỉ phần này cần reset.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
module sad (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a [16], b [16],
  output logic        out_valid,
  output logic [11:0] sum
);
  logic [7:0]  a1 [16], b1 [16];
  logic [8:0]  diff [16];
  logic [11:0] s [5][16];                 // round r has 16 >> r numbers
  logic [6:0]  valid;                     // one bit for each step

  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    for (int i = 0; i < 16; i++) begin
      diff[i] <= a1[i] - b1[i];                             // bit 8 is the sign
      s[0][i] <= diff[i][8] ? 8'(-diff[i]) : diff[i][7:0];
    end
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        s[r+1][i] <= s[r][2*i] + s[r][2*i+1];
    if (!rst_n) valid <= 0;
    else        valid <= {valid[5:0], in_valid};
  end

  assign sum       = s[4][0];
  assign out_valid = valid[6];
endmodule
```

`8'(...)` cắt kết quả còn 8 bit. Mạch này mất 7 chu kỳ, và WNS là 0.882 ns. Bạn cũng có thể gộp hai bước làm một để tốn ít chu kỳ hơn.

</details>

## Cần nhớ

- Hình dạng trước, thanh ghi sau. Cây tốt hơn chuỗi.
- Trong pipeline, mọi tín hiệu đi cùng nhau phải mất số chu kỳ như nhau.
- Hãy cho mỗi BRAM và mỗi DSP dùng đủ các thanh ghi của nó.
- Một sợi dây đi đến hàng nghìn nơi thì chậm, dù không có chút logic nào.
- Sửa đường chậm nhất, rồi đo lại.

Ở [bài 11](11_clocks.md), một thiết kế sẽ có hai clock, kèm theo một kiểu lỗi mới mà mô phỏng không tự cho bạn thấy.
