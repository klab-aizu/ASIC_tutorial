<!-- en: 8cae7b1 -->
# Bài 3: Giờ đầu tiên với Innovus

Học xong bài này, bạn nạp được một thiết kế vào Innovus, di chuyển được trong cửa sổ, và tìm ra lỗi trong các file đầu vào trước khi chúng làm bạn mất cả ngày.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`.

## 1. Nạp thiết kế

Chỉ chạy bước đầu tiên của quy trình, rồi mở thứ nó đã lưu:

```bash
pnr.sh run import to=1
pnr.sh open import
```

![Innovus sau khi import](../../01_basics/images/import.png)

*Hình 1. Các RAM và cell chưa có chỗ, nên chỉ có những hàng trống. Innovus tự chọn kích thước. Ta sẽ đổi nó ở bước 2.*

Innovus có hai bộ mặt: cửa sổ, và terminal mà bạn đã dùng để mở nó. Terminal hiện `innovus 1>` và chờ lệnh. Mỗi nút trong cửa sổ cũng chạy một lệnh, và Innovus ghi tất cả vào file `open.cmd`. Vì vậy, nếu không biết tên một lệnh, hãy bấm vào nút rồi xem trong file này.

| Muốn làm | Thì dùng |
|---|---|
| xem toàn bộ | `f` |
| phóng to một vùng | kéo bằng nút chuột phải |
| thu nhỏ, phóng to | `Shift` + `z`, `z` |
| di chuyển | các phím mũi tên |
| xem thuộc tính của thứ đang chọn | `q` |
| hủy công cụ đang dùng | `Esc` |
| đo khoảng cách | `k`, rồi bấm hai lần. `Shift` + `k` xóa các thước |

## 2. Bước đầu tiên làm gì

Mở `scripts/flow/1_import.tcl` bằng trình soạn thảo. Đó là một danh sách lệnh viết bằng ngôn ngữ Tcl. Phần đầu cho Innovus biết các file của bài 2 nằm ở đâu:

```tcl
set init_verilog $env(NETLIST)
set init_top_cell $DESIGN
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef]
set init_mmmc_file $env(FLOW)/view.tcl
init_design
```

LEF công nghệ phải đứng đầu, vì các file khác dùng những lớp khai báo trong đó.

Tiếp theo, cổng nào cũng phải biết net nào là nguồn của mình. Trong netlist không hề có nguồn. Các dòng này nối nguồn theo tên chân:

```tcl
globalNetConnect VPWR -type pgpin -pin VPWR -inst *
globalNetConnect VGND -type pgpin -pin VGND -inst *
```

Các RAM gọi chân nguồn của mình là `vccd1` và `vssd1`, nên chúng cũng có một dòng riêng. Nếu bạn quên, chẳng ai phàn nàn cho đến lúc LVS, và khi đó bạn có hai RAM không có nguồn.

### Các view

File `view.tcl` mô tả con chip phải chạy được trong những điều kiện nào. Nó ghép bốn thứ lại:

| Phần | Nó là gì | Của ta |
|---|---|---|
| library set | độ trễ của các cell | chậm nóng, chậm lạnh, nhanh lạnh |
| RC corner | dây | một cap table, ở 100 và ở -40 độ |
| constraint mode | file SDC | `func` |
| analysis view | mỗi thứ một cái | `setup_slow`, `setup_cold`, `hold_fast` |

Từ giờ, Innovus tính mỗi đường nhiều lần, và luôn cho bạn xem kết quả xấu nhất. Một dự án thật có thể có đến 50 view.

## 3. Kiểm tra trước khi đi tiếp

Các dòng cuối của bước này ghi ra ba báo cáo. Hãy đọc chúng mỗi khi bạn nhận được một netlist mới. Trong một terminal thứ hai:

```bash
cd ~/WORKSPACE/backend_design
less work/pnr/import/rpt/check_netlist.rpt
less work/pnr/import/rpt/check_timing.rpt
```

(`q` để thoát `less`.) Trong báo cáo đầu, hãy tìm những dòng kết thúc bằng một con số. Phần lớn phải bằng 0. Có vài dòng khác 0, và như vậy là ổn:

| Dòng | Của ta | Vì sao ổn |
|---|---|---|
| `Output Floating nets (No FanOut)` | 68 | đầu ra của flip-flop và RAM mà không ai dùng |
| `Dont use cells in design` | 1 | chính là RAM. Công cụ không được tự thêm loại này. |

Báo cáo thứ hai liệt kê những phần của mạch không được kiểm tra timing:

| Cảnh báo | Của ta | Vì sao ổn |
|---|---|---|
| `constant_clock_pin` | 4 | cổng thứ hai của mỗi RAM đang tắt, clock của nó bằng 0 |
| `ideal_clock_waveform` | 2 | chưa có cây clock |
| `no_drive` | 2 | ta không nói cái gì kéo chân `clk` |

"Ổn" là điều bạn phải tự xác minh một lần cho mỗi dòng. Khi netlist tiếp theo đến, bạn chỉ cần so với những con số cũ.

## 4. Bốn bộ đầu vào bị hỏng

Giờ đến lượt bạn. `break.sh` tạo ra những bản sao có lỗi của các file. Có bốn bản, mỗi bản có một lỗi vẫn hay gặp trong dự án thật. Cả bốn lần, bước import đều chạy xong. Innovus không dừng, và đó mới là chỗ nguy hiểm.

Chuẩn bị bản đầu tiên:

```bash
break.sh 1
```

Nó in ra lệnh để import. Chép lệnh đó rồi chạy:

```bash
pnr.sh run broken1 to=1 netlist=work/broken/in1.v sdc=work/broken/in1.sdc
```

Sau đó đi tìm lỗi. Bạn có ba chỗ để tìm:

1. Hai báo cáo trong `work/pnr/broken1/rpt`. So chúng với báo cáo của lần chạy tốt:

   ```bash
   diff work/pnr/import/rpt/check_netlist.rpt work/pnr/broken1/rpt/check_netlist.rpt
   ```

2. Các lỗi trong log:

   ```bash
   grep -E "^\*\*ERROR" work/pnr/broken1/run.out
   ```

3. Các cảnh báo. Có hàng trăm cái, nên hãy đếm chúng theo mã số rồi so với lần chạy tốt:

   ```bash
   grep -oE "^\*\*WARN: \([A-Z]+-[0-9]+\)" work/pnr/broken1/run.out | sort | uniq -c
   ```

> **Đoán trước:** bản tóm tắt timing của lần chạy hỏng trông y hệt lần chạy tốt. Loại lỗi nào giấu mình được như vậy?

<details>
<summary>Trả lời: bộ 1</summary>

Net `n_275` không còn ai kéo nữa. Một cổng trong netlist là `nand2_3`, mà thư viện không có cell nào như vậy. Chỉ có 1, 2, 4 và 8. Log nói điều đó trong một cảnh báo, `IMPVL-346`:

```
Module 'sky130_fd_sc_hd__nand2_3' is instantiated in the netlist, but is not defined in the LEF files.
```

Innovus coi nó là một cái hộp rỗng. Hộp không có chức năng thì không có độ trễ, nên các đường qua nó không hề được kiểm tra. Slack không xấu đi. Trong dự án thật, chuyện này xảy ra khi bước tổng hợp dùng một phiên bản thư viện khác.

</details>

Bây giờ làm tương tự với 2, 3 và 4. Với mỗi bộ, hãy viết ra ba điều: bạn thấy lỗi trong báo cáo nào, sai ở đâu, và chuyện gì đã xảy ra nếu không ai để ý.

<details>
<summary>Trả lời: bộ 2</summary>

`check_netlist.rpt` ghi `Floating Instance terminals 1`, và nói rõ tên: đầu vào `csb0` của `u_ram_x`. Đây là chân bật RAM. Nó không được nối, nên trên chip thật nó mang giá trị nào cũng được, và RAM lúc chạy lúc không. Timing thì trông hoàn hảo.

</details>

<details>
<summary>Trả lời: bộ 3</summary>

Trong log có những lỗi bắt đầu bằng `TCLCMD`:

```
**ERROR: (TCLCMD-917): Cannot find 'ports' that match 'clock' (File design.sdc, Line 4).
```

File SDC hỏi một cổng tên `clock`, nhưng cổng của ta tên là `clk`. Vậy là không có clock, mà không có clock thì không có gì để kiểm tra. Bản tóm tắt hiện slack 0.000 và không có đường nào quá chậm. `check_timing.rpt` có khoảng 1800 dòng thay vì 40, mỗi điểm không có clock một dòng. Khi slack đúng bằng 0, hoặc không có đường nào cả, hãy nghi ngờ.

</details>

<details>
<summary>Trả lời: bộ 4</summary>

Lỗi này thì nhìn thấy được: slack khoảng -8.4 ns, và 411 đường quá chậm. Có người đã viết chu kỳ 1 ns thay vì 10. Khi mọi đường cùng chậm một lúc, hãy xem constraint trước khi xem mạch.

Trong cùng file đó còn một lỗi thứ hai. `check_timing.rpt` có một cảnh báo mới về các đầu vào không có độ trễ. Dòng `set_input_delay` bị thiếu, nên không ai kiểm tra các đường từ chân đến những flip-flop đầu tiên.

</details>

## Bài tập: phép kiểm tra của riêng bạn

**Yêu cầu.** Đọc báo cáo bằng mắt thì không làm lâu được. Hãy viết một script nhỏ `check_import.sh NAME` in ra `ok` hoặc `BAD` cho một lần chạy, và tìm được cả bốn lỗi.

**Quy tắc.** Chỉ dùng các file trong `work/pnr/NAME`. Với lần chạy `import`, nó phải báo `ok`.

**Trước khi viết:** hãy chọn một con số hoặc một từ cho mỗi lỗi. Cái nào bằng 0 trong lần chạy tốt?

**File:** `work/check_import.sh`

**Chạy.**

```bash
for n in import broken1 broken2 broken3 broken4; do bash work/check_import.sh $n; done
```

**Hoàn thành khi** bạn thấy một `ok` và bốn lần `BAD` kèm lý do.

<details>
<summary>Gợi ý</summary>

`grep -c WORD FILE` đếm số dòng có một từ. Bốn thứ cần đếm là `IMPVL-346`, `Floating Instance terminals  0`, `TCLCMD-917`, và từ trong cảnh báo mới của bộ 4.

</details>

<details>
<summary>Lời giải</summary>

```bash
#!/bin/bash
# check_import.sh NAME
D=$TUT_ROOT/work/pnr/$1; bad=
grep -q "IMPVL-346" $D/run.out && bad="$bad unknown-cell"
grep -q "Floating Instance terminals  0" $D/rpt/check_netlist.rpt || bad="$bad floating-input"
grep -q "TCLCMD-917" $D/run.out && bad="$bad wrong-name-in-sdc"
grep -q "no_input_delay" $D/rpt/check_timing.rpt && bad="$bad no-input-delay"
if [ -z "$bad" ]; then echo "$1 ok"; else echo "$1 BAD:$bad"; fi
```

Một script tìm được cả bốn lỗi sẽ in ra:

```
import ok
broken1 BAD: unknown-cell
broken2 BAD: floating-input
broken3 BAD: wrong-name-in-sdc no-input-delay
broken4 BAD: no-input-delay
```

</details>

## Cần nhớ

- Innovus vẫn chạy tiếp với đầu vào hỏng. Bạn phải tự xem.
- Sau mỗi lần import, đọc báo cáo kiểm tra netlist và kiểm tra timing, rồi so với lần tốt gần nhất.
- Slack đẹp quá mức có thể nghĩa là không có gì được kiểm tra.
- Mỗi nút là một lệnh, và mọi lệnh đều nằm trong file `.cmd`.

Tiếp theo: [Bài 4, bên trong một cell](04_inside_a_cell.md)
