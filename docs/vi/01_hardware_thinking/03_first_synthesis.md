<!-- en: 998f108 -->
# Bài 3: từ code đến cổng

Học xong bài này, bạn đọc được diện tích và độ trễ của một thiết kế, tìm ra đường chậm nhất, và biết khi nào nên tự sửa code, khi nào cứ để công cụ lo.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/03_first_synthesis/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Đến giờ ta vẫn nói về bộ cộng và multiplexer. Nhưng nhà máy không làm ra những thứ đó từ lời mô tả của bạn. Nhà máy cung cấp vài trăm loại cell nhỏ, ví dụ cổng NAND hai đầu vào hoặc flip-flop, và công cụ tổng hợp ghép mạch của bạn từ những cell ấy.

![Từ code đến cell](../../01_hardware_thinking/images/synthesis_steps.svg)

*Hình 1. Công cụ tổng hợp đọc code, chuyển thành các khối như bộ cộng, rồi dựng từng khối bằng cell trong thư viện. Giới hạn thời gian quyết định cell nào được chọn.*

## Ví dụ nhỏ nhất mà vẫn có ích

`labs/03_first_synthesis/fulladd4.sv` cộng hai số 4 bit:

```systemverilog
module fulladd4 (
  input  logic [3:0] a, b,
  output logic [4:0] s
);
  assign s = a + b;
endmodule
```

Bạn tổng hợp thử. Vì ta không đưa giới hạn nào nên giới hạn mặc định là 10 ns:

```bash
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fulladd4           -              10         73       3.29       4      0
```

Bốn bit thì bốn cell. Script đã lưu các báo cáo vào thư mục `work/synth/fulladd4_10` (tên thiết kế kèm giới hạn thời gian). Để xem đó là những cell nào, bạn in báo cáo này ra:

```bash
cat work/synth/fulladd4_10/gates.rpt
```

```
         Gate          Instances   Area
------------------------------------------
sky130_fd_sc_hd__fa_1          3  60.058
sky130_fd_sc_hd__ha_1          1  12.512
------------------------------------------
total                          4  72.570
```

`fa` là full adder (bộ cộng đầy đủ), `ha` là half adder (bộ cộng bán phần). Con số ở cuối là độ mạnh: loại `_4` có transistor lớn hơn loại `_1`, nên đẩy được dây dài nhanh hơn và cũng chiếm nhiều diện tích hơn.

Muốn xem mạch dưới dạng hình vẽ, bạn chạy lại lệnh trên kèm `gui`. Bước này cần có màn hình đồ họa:

```bash
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv gui
```

Sau khoảng nửa phút, cửa sổ Genus mở ra và hiện sơ đồ mạch. Xem xong, bạn gõ `exit` trong terminal. Nếu bạn để Genus mở, lần tổng hợp sau sẽ phải chờ.

![Sơ đồ mạch trong Genus](../../01_hardware_thinking/images/adder_schematic.png)

*Hình 2. Bốn cell trong Genus. Mỗi cell chuyển số nhớ của mình sang cell kế tiếp.*

## Độ trễ từ đâu mà ra

Cổng nào cũng cần thời gian. Khi đầu vào thay đổi, các transistor phải nạp hoặc xả điện cho sợi dây ở đầu ra, xong rồi cổng tiếp theo mới thấy sự thay đổi. Báo cáo timing liệt kê con đường chậm nhất đi qua mạch. Bạn in báo cáo ra và xem bảng ở cuối:

```bash
cat work/synth/fulladd4_10/timing.rpt
```

```
#  Timing Point   Arc        Edge   Cell                    Delay  Arrival
#                                                            (ps)     (ps)
  b[0]            -          F      (arrival)                   0       10
  g294__4319/COUT A->COUT    F      sky130_fd_sc_hd__ha_1     402      412
  g293__6260/COUT CIN->COUT  F      sky130_fd_sc_hd__fa_1     849     1261
  g292__5107/COUT CIN->COUT  F      sky130_fd_sc_hd__fa_1     873     2134
  g291__2398/SUM  CIN->SUM   R      sky130_fd_sc_hd__fa_1    1143     3276
  s[3]            -          R      (port)                     18     3294
```

(Chúng tôi đã lược bớt vài cột.) Bạn hãy lần theo trên Hình 3. `b[0]` đi vào half adder, số nhớ của nó sang cell kế tiếp, cứ thế cho đến khi bộ cộng cuối cùng cho ra `s[3]`. Cộng hết các độ trễ lại, bạn được 3.29 ns như trong bảng.

![Đường chậm nhất đi qua bộ cộng](../../01_hardware_thinking/images/adder_path.svg)

*Hình 3. Nét đậm là đường chậm nhất. Các bit khác có kết quả sớm hơn và phải chờ.*

Đường này gọi là critical path (đường tới hạn). Nó quyết định tốc độ của cả mạch, nên làm nhanh những chỗ khác cũng chẳng ích gì.

Một lưu ý về các con số: ta dùng bộ số liệu chậm của thư viện, với transistor chậm, nhiệt độ 100 °C và điện áp thấp. Chip bình thường chạy nhanh hơn khoảng hai lần. Nhờ vậy ta có sẵn một khoảng dự phòng. Tuy nhiên, đây chưa phải điều kiện chậm duy nhất: trước khi đem sản xuất, người ta kiểm tra ở nhiều điều kiện, và bài 28 sẽ chỉ cách làm.

## Giới hạn thời gian

Con số 10 ns trong bảng là giới hạn ta đặt cho Genus: mọi đường tín hiệu phải ngắn hơn thế. Trong thiết kế thật, đó là khoảng thời gian giữa hai cạnh clock. Genus cố đạt giới hạn với diện tích nhỏ nhất, và đạt rồi thì dừng. Bạn có thể đưa nhiều giới hạn trong một lệnh, mỗi giới hạn cho ra một dòng. Chạy thử:

```bash
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv 10 1.5
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fulladd4           -              10         73       3.29       4      0
fulladd4           -             1.5         99       1.28      19      0
```

Vẫn dòng code ấy mà giờ nhanh hơn 2.5 lần, với 19 cell và thêm 36% diện tích. Khi có đủ thời gian, bốn cell cộng nối đuôi nhau là lời giải rẻ nhất. Còn trong 1.5 ns, số nhớ không kịp đi qua cả bốn, nên Genus đã dựng một mạch khác.

Vậy một thiết kế không chỉ có một diện tích và một tốc độ. Nó có cả một đường cong, và giới hạn thời gian chọn ra một điểm trên đó. Khi có ai nói cho bạn diện tích của một khối, hãy hỏi lại là ở clock nào.

## Hai cách viết cùng một thứ

Ở đây, `y` bằng `a + b` hoặc `c + d`:

![Chọn rồi cộng, hoặc cộng rồi chọn](../../01_hardware_thinking/images/pick_or_add.svg)

*Hình 4. (a) Hai multiplexer và một bộ cộng. (b) Hai bộ cộng và một multiplexer.*

Trước khi đọc tiếp, bạn thử nghĩ xem mạch nào nhỏ hơn, mạch nào nhanh hơn?

Nếu chỉ đếm khối thì (a) bớt được một bộ cộng nên phải nhỏ hơn. Ở (b), `sel` chỉ cần đến ở cuối đường, sau khi đã cộng xong, nên nếu `sel` là tín hiệu đến muộn thì (b) nhanh hơn.

Hai phiên bản nằm trong `pick_then_add.sv` và `add_then_pick.sv`. Bạn tổng hợp cả hai, mỗi mạch với ba giới hạn thời gian:

```bash
scripts/synth.sh labs/03_first_synthesis/pick_then_add.sv labs/03_first_synthesis/add_then_pick.sv 10 2 1
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
pick_then_add      -              10        317       5.73      41      0
pick_then_add      -               2        567       1.99     106      0
pick_then_add      -               1       1036       1.32     208      0
add_then_pick      -              10        304       5.82      35      0
add_then_pick      -               2        567       1.99     106      0
add_then_pick      -               1       1036       1.32     208      0
```

Khác biệt không đáng kể. Genus nhận ra mỗi lúc chỉ có một trong hai tổng được dùng, nên đã tự động dùng chung bộ cộng. Ở 2 ns, hai kết quả giống hệt nhau.

Giới hạn cuối cùng thì quá ngắn. Độ trễ là 1.32 ns trong khi chỉ cho phép 1 ns, nghĩa là mạch không đạt, dù đã tốn gấp ba diện tích để cố. Khi thấy `delay` lớn hơn `limit`, bạn hiểu là công cụ đã bó tay và đến lượt bạn ra tay.

## Những gì công cụ không làm được

Với những chuyện nhỏ như trên, bạn không cần viết code cầu kỳ. Công cụ biết rút gọn logic, dùng chung những khối không bao giờ cần cùng lúc, biến chuỗi thành cây, và chọn cell. Nó làm những việc đó giỏi hơn bạn.

Tuy vậy, công cụ chỉ làm việc trên đúng cái mạch bạn đã mô tả. Nó sẽ không bao giờ:

- đổi việc gì xảy ra ở chu kỳ clock nào,
- dùng chung một khối ở hai thời điểm khác nhau như `sum4_time`,
- nhận ra công thức của bạn có thể viết đơn giản hơn,
- thắc mắc xem bạn có thật sự cần 32 bit không.

Đây mới là những quyết định quan trọng, và chúng thuộc về bạn. Bài tập 2 cho thấy một quyết định như vậy đáng giá bao nhiêu.

## Bài tập

### Bài tập 1: một chuỗi dài (đo và giải thích)

File `labs/03_first_synthesis/xor_chain.sv` đã hoàn chỉnh, bạn không cần sửa gì. Mạch này nối 16 bit bằng XOR, và theo code thì mỗi phép XOR phải chờ phép trước nó. Như vậy có 15 phép nối đuôi nhau.

1. Một phép XOR mất khoảng 0.25 ns. Vậy cả chuỗi mất bao lâu? Hãy ghi con số của bạn ra.
2. Tổng hợp mạch:

```bash
scripts/synth.sh labs/03_first_synthesis/xor_chain.sv
```

3. So cột `delay ns` với con số của bạn. Genus đã làm gì? Muốn xem đường chậm nhất, bạn mở báo cáo:

```bash
cat work/synth/xor_chain_10/timing.rpt
```

**Hoàn thành khi** bạn giải thích được sự khác biệt bằng một câu.

<details>
<summary>Lời giải</summary>

15 lần 0.25 ns là gần 4 ns, nhưng kết quả chỉ là 1.34 ns với 15 cell. Phép XOR không phụ thuộc thứ tự, nên Genus đã xếp lại chuỗi thành hình cây. Giờ đây mỗi bit chỉ đi qua khoảng bốn cổng.

</details>

### Bài tập 2: làm cho mạch nhỏ lại

**Yêu cầu.** `labs/03_first_synthesis/ex/weighted.sv` tính `y = a * k + b * k`. Kết quả thì đúng, nhưng mạch quá lớn. Bạn sửa code sao cho kết quả vẫn như cũ mà diện tích không quá 2200 micromet vuông.

**File:** `labs/03_first_synthesis/ex/weighted.sv`

**Chạy** cả hai lệnh. Lệnh đầu kiểm tra kết quả có còn đúng không, lệnh sau đo diện tích:

```bash
scripts/sim.sh labs/03_first_synthesis/ex/weighted.sv
scripts/synth.sh labs/03_first_synthesis/ex/weighted.sv
```

**Hoàn thành khi** lệnh đầu kết thúc bằng `RESULT: PASS` và lệnh sau kết thúc bằng `BUDGET: PASS`. Khi bạn chưa sửa gì, lệnh đầu đã báo đúng sẵn, còn lệnh sau báo `BUDGET: FAIL`.

<details>
<summary>Gợi ý</summary>

Bạn tạm quên code đi và nhìn vào công thức. Hồi đi học, người ta dạy gì về `a * k + b * k`? Nếu cần một tín hiệu để chứa tổng của hai số 8 bit thì nó phải rộng 9 bit.

</details>

<details>
<summary>Lời giải</summary>

Chỉ nhân một lần:

```systemverilog
// labs/03_first_synthesis/ex/weighted.sv
module weighted (
  input  logic [7:0]  a, b, k,
  output logic [16:0] y
);
  logic [8:0] sum;
  assign sum = a + b;
  assign y   = sum * k;
endmodule
```

Diện tích giảm từ 3022 xuống 1931 micromet vuông, tức là bớt 36%. Genus sẽ không bao giờ tự làm việc này cho bạn, vì trong mắt nó, đây là hai bộ nhân với đầu vào khác nhau. Còn bạn thì biết tính chất phân phối, và đó là cách tối ưu rẻ nhất trên đời.

</details>

### Bài tập 3: khoảng cách giữa hai số

**Yêu cầu.** Mạch có hai đầu vào 8 bit `a` và `b`. Đầu ra `y` là khoảng cách giữa chúng, không bao giờ âm. Với `a` = 10 và `b` = 3 thì kết quả là 7, với `a` = 3 và `b` = 10 cũng là 7. Mạch được phép chiếm tối đa 350 micromet vuông và mất tối đa 10 ns.

**File:** `labs/03_first_synthesis/ex/absdiff.sv`

**Chạy:**

```bash
scripts/sim.sh labs/03_first_synthesis/ex/absdiff.sv
scripts/synth.sh labs/03_first_synthesis/ex/absdiff.sv
```

**Bạn nên làm theo hai bước.** Đầu tiên, viết phiên bản dễ nghĩ ra nhất bằng `if` hoặc `? :`, cho đến khi lệnh đầu báo `RESULT: PASS`. Phiên bản này sẽ hơi quá lớn. Sau đó tìm cách làm nhỏ lại cho đến khi lệnh sau báo `BUDGET: PASS`.

**Hoàn thành khi** cả hai đều báo `PASS`.

<details>
<summary>Gợi ý 1, cho phiên bản dễ nghĩ ra</summary>

Nếu `a` lớn hơn thì kết quả là `a - b`, ngược lại là `b - a`.

</details>

<details>
<summary>Gợi ý 2, cho phiên bản nhỏ hơn</summary>

Phiên bản đầu vừa so sánh vừa trừ, mà so sánh thực chất cũng là một phép trừ. Hãy chỉ trừ một lần, với 9 bit: `d = {1'b0, a} - {1'b0, b}`. Nếu `a` nhỏ hơn, bit cao nhất `d[8]` bằng 1 và kết quả là số âm. Muốn đổi số âm thành số dương, bạn đảo mọi bit rồi cộng 1. Cách viết `{8{d[8]}}` tạo ra tám bản sao của một bit.

</details>

<details>
<summary>Lời giải</summary>

Cách viết dễ nghĩ ra `(a > b) ? a - b : b - a` chiếm 365 micromet vuông. Mạch này nhanh (3.7 ns), nhưng ta có tới 10 ns. Thật ra chỉ cần một phép trừ:

```systemverilog
// labs/03_first_synthesis/ex/absdiff.sv
module absdiff (
  input  logic [7:0] a, b,
  output logic [7:0] y
);
  logic       a_less;
  logic [8:0] d;

  assign d      = {1'b0, a} - {1'b0, b};   // bit 8 is 1 if a < b
  assign a_less = d[8];
  assign y      = (d[7:0] ^ {8{a_less}}) + a_less;
endmodule
```

`x ^ 1` đảo một bit, `x ^ 0` giữ nguyên bit đó. Nhờ vậy, dòng cuối chỉ đảo bit và cộng 1 khi `a` nhỏ hơn. Mạch này chiếm 332 micromet vuông và mất 9.3 ns. Ta đã bỏ đi phần tốc độ không cần đến để đổi lấy diện tích. Vì sao đảo bit rồi cộng 1 lại đổi được dấu, bài sau sẽ giải thích.

</details>

Tiếp theo: [Bài 4, biểu diễn số](04_numbers.md)
