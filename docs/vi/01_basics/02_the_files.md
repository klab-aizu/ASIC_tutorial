<!-- en: 8cae7b1 -->
# Bài 2: Các file

Học xong bài này, bạn mở được mọi file mà Innovus đọc, tìm được con số mình cần, và tự tính được độ trễ của một cổng.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`.

Phần lớn rắc rối trong quy trình backend không đến từ công cụ. Chúng đến từ một file đầu vào sai hoặc thiếu, rồi công cụ cặm cụi nhiều giờ trên một thứ sai. Vì vậy, bài này nói về việc đọc.

![Năm loại file đi vào Innovus](../../01_basics/images/files.svg)

*Hình 1. Những gì đi vào và những gì đi ra. Hai file mô tả thiết kế của ta, ba file còn lại đến từ nhà máy.*

## 1. Netlist

Mạch của ta tên là `dot4`. Nó nhân hai dãy số có dấu 8 bit rồi cộng các tích lại, việc mà mạng nơ-ron làm gần như suốt ngày. Mỗi dãy nằm trong một RAM riêng. Nếu muốn xem code Verilog, nó ở `design/dot4/rtl/dot4.v`. Backend bắt đầu sau đó một bước, từ các cổng.

Hãy xem một cổng và một RAM trong netlist:

```bash
grep -m1 -A1 "nand2_1" design/dot4/dot4.v
grep -A7 "u_ram_x(" design/dot4/dot4.v
```

Dòng đầu bắt đầu bằng `sky130_fd_sc_hd__nand2_1 g2948__4319(.A (wr_full), .B (full_sel), .Y`. Nó nói ba điều: loại cell, tên của cell này, và net ở mỗi chân. Tên loại cũng có quy luật. `sky130_fd_sc_hd` là thư viện ("hd" là high density), `nand2` là chức năng, `_1` là độ khỏe. `nand2_4` làm cùng một việc, với các transistor rộng gấp bốn.

Đếm số cell của mỗi loại, nhiều nhất xếp trước:

```bash
grep -oE "^ +sky130_[a-z0-9_]+" design/dot4/dot4.v | sort | uniq -c | sort -rn | head -5
```

```
    196   sky130_fd_sc_hd__nand2_1
    192   sky130_fd_sc_hd__fa_1
    148   sky130_fd_sc_hd__dfrtp_1
    142   sky130_fd_sc_hd__dfxtp_1
    122   sky130_fd_sc_hd__and2_1
```

`fa` là bộ cộng đầy đủ (full adder), có nhiều vì mạch có bốn bộ nhân. `dfrtp` và `dfxtp` là flip-flop, loại có reset và loại không có.

Trong file này không có gì nói về vị trí. Mọi cell đều có thể nằm ở bất cứ đâu.

## 2. LEF: đường viền của một cell

Để đặt một cell, công cụ phải biết nó to bao nhiêu. Để nối nó, công cụ phải biết các chân ở đâu. Mọi thứ khác trong cell lúc này không quan trọng, và bỏ chúng đi thì công cụ chạy nhanh hơn nhiều. Bản rút gọn này của cell nằm trong file *LEF*. Hãy xem cổng NAND:

```bash
grep -A48 "MACRO sky130_fd_sc_hd__nand2_1$" $SC/lef/sky130_fd_sc_hd.lef
```

```
MACRO sky130_fd_sc_hd__nand2_1
  CLASS CORE ;
  SIZE 1.380 BY 2.720 ;
  SITE unithd ;
  PIN A
    DIRECTION INPUT ;
    USE SIGNAL ;
    ANTENNAGATEAREA 0.247500 ;
    PORT
      LAYER li1 ;
        RECT 0.940 1.075 1.275 1.325 ;
    END
  END A
```

(Chúng tôi đã bỏ bớt vài dòng.) Cell rộng 1.38 um và cao 2.72 um. Chân A là một hình chữ nhật trên lớp `li1`, cho bằng hai góc. Mọi độ dài tính bằng um, đo từ góc dưới bên trái của cell.

![Cổng NAND dạng LEF và dạng GDS](../../01_basics/images/lef_view.svg)

*Hình 2. Cùng một cell, hai cách nhìn. Trong LEF (a) chỉ có đường viền và các chân. Các transistor nằm trong file GDS (b), mãi đến cuối ta mới thêm vào.*

Mọi cell trong thư viện đều cao 2.72 um. Nhờ vậy chúng đứng được thành hàng và dùng chung các dây nguồn ở cạnh trên và cạnh dưới. RAM có file LEF riêng:

```bash
grep -m1 SIZE $SRAM/lef/$RAM_NAME.lef
```

Nó ghi 479.78 x 397.5 um. Một RAM to bằng 50,000 cổng NAND, nên chính nó sẽ quyết định hình dáng con chip.

## 3. LEF công nghệ: các lớp và quy tắc

Một file LEF thứ hai mô tả dây. Hãy xem lớp kim loại đầu tiên:

```bash
grep -A32 "^LAYER met1$" $SC/techlef/sky130_fd_sc_hd__nom.tlef
```

| Dòng | Ý nghĩa |
|---|---|
| `DIRECTION HORIZONTAL` | dây trên lớp này thường chạy từ trái sang phải |
| `PITCH 0.34` | khoảng cách từ giữa dây này đến giữa dây kế tiếp |
| `WIDTH 0.14` | dây hẹp nhất |
| `SPACINGTABLE` ... `WIDTH 0 0.14`, `WIDTH 3 0.28` | khe hở nhỏ nhất: 0.14 um, hoặc 0.28 um khi nằm cạnh dây rộng từ 3 um trở lên |
| `AREA 0.083` | hình nhỏ nhất, tính bằng um vuông |
| `RESISTANCE RPERSQ 0.125` | điện trở của một mẩu hình vuông, tính bằng ohm |

![Sáu lớp dây và hướng của chúng](../../01_basics/images/metal_stack.svg)

*Hình 3. (a) Mặt cắt qua các lớp. Via nối lớp này với lớp kế tiếp. (b) Các lớp cạnh nhau chạy theo hướng khác nhau, nhờ vậy dây bắt chéo được.*

Hãy làm tương tự với các lớp khác và tự điền bảng này trước khi mở bảng của chúng tôi. Bạn sẽ cần nó ở bài 8 và bài 9.

<details>
<summary>Bảng</summary>

| Lớp | Hướng | Pitch, um | Độ rộng nhỏ nhất, um | Ohm mỗi ô vuông | Dùng cho |
|---|---|---|---|---|---|
| `li1` | dọc | 0.46 | 0.17 | 12.8 | bên trong các cell |
| `met1` | ngang | 0.34 | 0.14 | 0.125 | rail nguồn, dây ngắn |
| `met2` | dọc | 0.46 | 0.14 | 0.125 | tín hiệu |
| `met3` | ngang | 0.68 | 0.30 | 0.047 | tín hiệu, quãng dài |
| `met4` | dọc | 0.92 | 0.30 | 0.047 | nguồn, quãng dài |
| `met5` | ngang | 3.40 | 1.60 | 0.0285 | nguồn |

</details>

Điện trở của một sợi dây bằng số ô vuông của nó nhân với điện trở một ô. Một dây `met1` dài 100 um, rộng 0.14 um có 100 / 0.14 = 714 ô, tức 89 ohm. Cùng độ dài đó trên `li1` với độ rộng 0.17 um là 7500 ohm. Vì vậy không ai dùng `li1` cho quãng dài hơn vài um.

## 4. LIB: độ trễ của một cell

Một cổng cần bao nhiêu thời gian? Có hai thứ quyết định: tín hiệu ở đầu vào dốc cỡ nào, và đầu ra phải nạp bao nhiêu điện dung.

![Một cổng, một sợi dây, và cổng kế tiếp](../../01_basics/images/stage_delay.svg)

*Hình 4. Cổng `U1` phải nạp cho sợi dây và cho đầu vào của `U2`. Độ trễ của bản thân sợi dây được tính riêng.*

File *LIB* có một bảng cho mỗi đường đi qua cell. Đây là cổng NAND, từ A đến Y đi xuống, với transistor chậm trong thời tiết lạnh (file `ss_n40C_1v60`, tên này sẽ giải thích ở dưới). Thời gian tính bằng ns, tải tính bằng pF:

| đầu vào lên trong | 0.0005 pF | 0.0014 | 0.0041 | 0.0117 | 0.0335 |
|---|---|---|---|---|---|
| 0.010 ns | 0.033 | 0.041 | 0.064 | 0.127 | 0.310 |
| 0.028 | 0.041 | 0.049 | 0.071 | 0.136 | 0.319 |
| 0.079 | 0.064 | 0.073 | 0.096 | 0.160 | 0.342 |
| 0.224 | 0.116 | 0.130 | 0.163 | 0.229 | 0.411 |
| 0.630 | 0.215 | 0.243 | 0.303 | 0.411 | 0.609 |

Giả sử đầu vào cần 0.079 ns để lên. Cổng phải kéo một sợi dây 20 um và đầu vào của ba cổng NAND khác. Nó mất bao lâu?

1. Dây đứng một mình có khoảng 0.15 fF mỗi um, vậy 20 um là 3.0 fF.
2. LIB nói một đầu vào của cổng NAND có 2.2 fF. Ba cái là 6.6 fF.
3. Cộng lại là 9.6 fF, tức 0.0096 pF. Nó nằm giữa cột 0.0041 và cột 0.0117.
4. Hàng 0.079 ns cho 0.096 và 0.160 ns. Tải của ta nằm ở (0.0096 - 0.0041) / (0.0117 - 0.0041) = 72% quãng đường, nên độ trễ là 0.096 + 0.72 · 0.064 = **0.142 ns**.

Công cụ làm đúng như vậy cho từng cổng, hàng triệu lần. Giờ bạn đã biết các con số của nó từ đâu ra, và biết luôn điều gì làm mạch chậm: dây dài, nhiều nơi nhận, và những cạnh tín hiệu lừ đừ.

> **Đoán trước:** dây dài gấp mười lần, thành 200 um. Cổng cần thêm bao nhiêu thời gian?

<details>
<summary>Trả lời</summary>

Riêng dây giờ đã có 30 fF, cộng với các đầu vào là 36.6 fF. Nó vượt qua cột cuối của bảng một chút, nên độ trễ khoảng 0.37 ns, hơn hai lần rưỡi. Trong layout, khoảng cách giữa hai cell quan trọng hơn bản thân các cell.

</details>

### Corner

Cùng những cell đó mà có đến 18 file LIB. Hãy xem tên của chúng:

```bash
ls $SC/lib
```

Con chip phải chạy được khi transistor làm ra bị chậm và pin gần cạn, và cũng phải chạy được khi transistor nhanh trong một ngày lạnh. Mỗi tổ hợp là một *corner*. `ss_n40C_1v60` nghĩa là transistor chậm, âm 40 độ, 1.60 V. Ta dùng ba corner:

| Corner | Độ trễ NAND trong ví dụ của ta | Ta kiểm tra gì với nó |
|---|---|---|
| `ss_100C_1v60` | 0.18 ns | đường dài nhất có đủ nhanh không? |
| `ss_n40C_1v60` | 0.14 ns | cũng vậy |
| `ff_n40C_1v95` | 0.05 ns | đường ngắn nhất có đủ chậm không? |

Khi đầu ra đi xuống, corner nóng chậm hơn. Khi đầu ra đi lên thì ngược lại: corner lạnh cần 0.21 ns, corner nóng cần 0.16 ns. Ở điện áp thấp, cái lạnh làm một số transistor yếu đi. Vì vậy, với một đường dài, không ai nói trước được corner nào mới là corner chậm, và ta kiểm tra cả hai.

## 5. SDC: phải nhanh đến đâu

Cuối khóa RTL, bạn đã viết một file như vậy. File của ta rất ngắn:

```bash
cat design/dot4/dot4.sdc
```

Nó khai báo clock, khoảng thời gian mà các khối bên ngoài cần, và những gì nối vào các chân. Ở backend, không ai kiểm tra được những con số này có đúng không. Công cụ tin chúng.

## 6. Dây: bảng điện dung

LEF biết điện trở của dây, nhưng điện dung thì phụ thuộc vào hàng xóm. Hai dây chạy cạnh nhau một quãng dài tạo thành một tụ điện. Để tính điều này, Innovus đọc một *cap table*. SKY130 không có sẵn bảng này nên chúng tôi đã tính ra một bảng. Script ghi lại độ cao và độ dày của mỗi lớp, rồi một chương trình trong Innovus tính điện trường cho hàng nghìn cách sắp xếp:

```bash
grep -A12 "^M3$" scripts/flow/sky130.captbl
```

Đây là `met2`. Innovus coi `li1` là lớp thứ nhất, nên `M3` là `met2`. Mỗi dòng là một tổ hợp của độ rộng và khoảng cách. `Ctot` là toàn bộ điện dung của 1 um dây, `Cc` là phần với một dây hàng xóm. Ở khoảng cách nhỏ nhất, 0.14 um, điện dung của dây lớn gần gấp đôi so với khi nó đứng một mình. Bạn sẽ gặp lại điều này ở bài 16.

> **Nên biết:** chúng tôi mô tả mọi thứ giữa các dây như một vật liệu duy nhất. Chip thật còn có những lớp mỏng bằng vật liệu khác ở giữa. Bảng của chúng tôi đủ tốt để học, còn nhà máy thì đưa cho khách hàng một bảng đo thật.

## Bài tập 1: tìm trong các file

**Yêu cầu.** Trả lời các câu hỏi sau bằng `grep` trong các file của bài này.

1. Flip-flop `sky130_fd_sc_hd__dfrtp_1` rộng bao nhiêu?
2. Các chân dữ liệu của RAM nằm trên lớp nào, ở cạnh nào?
3. Ở corner `ss_n40C_1v60`, `nand2_1` được phép kéo tải lớn nhất là bao nhiêu?
4. Khoảng cách nhỏ nhất giữa hai dây trên `met3` là bao nhiêu?

**Chạy.** Không có script, chỉ dùng `grep` kèm `-A` để xem thêm dòng.

**Hoàn thành khi** bạn có bốn con số kèm đơn vị.

<details>
<summary>Gợi ý</summary>

Câu 1 và 2: các file LEF, tìm `MACRO` và `PIN dout0[0]`. Câu 3: `max_capacitance` trong LIB. Câu 4: LEF công nghệ.

</details>

<details>
<summary>Lời giải</summary>

1. 9.20 um, tức 20 site, mỗi site 0.46 um.
2. Trên `met4`, ở y = 0 đến 1.06 um. Đó là cạnh dưới.
3. 0.0797 pF.
4. 0.30 um, hoặc 0.40 um khi nằm cạnh dây rộng từ 3 um trở lên.

</details>

## Bài tập 2: một cổng khỏe hơn

**Yêu cầu.** Cổng NAND của bạn phải kéo 0.0335 pF, và đầu vào cần 0.079 ns. Bảng cho 0.342 ns, quá chậm. Hãy tìm xem `nand2_4` thì được bao nhiêu, và phải trả giá gì.

**Trước khi viết:** cổng khỏe hơn có transistor rộng hơn. Vậy điện dung đầu vào của chính nó thay đổi thế nào?

**Chạy.** Dùng trình soạn thảo tìm `cell ("sky130_fd_sc_hd__nand2_4")` trong file LIB `ss_n40C_1v60`. Bạn cần `area`, `capacitance` của chân A, và bảng `cell_fall`.

**Hoàn thành khi** bạn nói được nó nhanh hơn bao nhiêu, to hơn bao nhiêu, và ai là người trả giá.

<details>
<summary>Lời giải</summary>

Độ trễ nằm giữa cột 0.0204 (0.108 ns) và cột 0.0704 pF (0.223 ns), tức 0.138 ns. Như vậy là nhanh gấp 2.5 lần. Cell có diện tích 11.3 um vuông thay vì 3.8, gấp ba lần. Đầu vào của nó có 7.9 fF thay vì 2.2. Cổng đứng trước phải kéo chỗ đó, nên chậm đi. Vậy cell khỏe hơn chỉ có ích khi tải phía sau nó lớn. Ở bài 11, bạn sẽ xem Innovus ra quyết định này vài trăm lần.

</details>

## Cần nhớ

- Netlist: những cổng nào. SDC: nhanh đến đâu. LEF: kích thước và chân. LIB: độ trễ. Cap table: dây.
- Độ trễ của một cổng tra từ bảng, theo độ dốc đầu vào và tải.
- Dây dài tốn thời gian hơn cổng.
- Corner là một tổ hợp của transistor, điện áp và nhiệt độ. Ở đây setup có hai corner chậm.

Tiếp theo: [Bài 3, giờ đầu tiên với Innovus](03_innovus.md)
