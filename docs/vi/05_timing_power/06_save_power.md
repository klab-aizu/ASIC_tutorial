<!-- en: 717ed58 -->
# Thực hành: tiết kiệm công suất

Trong bài thực hành này, bạn dừng clock ở những chỗ không cần đến nó, và đo xem mỗi bước tiết kiệm được bao nhiêu. Cuối cùng con chip chỉ còn dùng một phần mười công suất.

## Clock gate

Một thanh ghi giữ nguyên giá trị vẫn nhận một cạnh clock trong mỗi chu kỳ. Bình thường Genus dựng việc này bằng một multiplexer đặt trước thanh ghi, đưa giá trị cũ quay trở lại. Không có gì thay đổi, nhưng chân clock vẫn cứ tốn công suất.

Clock gate chặn chính cạnh clock đó. Chỉ dùng một cổng AND thì không an toàn: nếu tín hiệu enable thay đổi trong lúc clock ở mức cao, thanh ghi sẽ thấy thêm một xung ngắn. Vì vậy SKY130 có một cell riêng cho việc này, `sky130_fd_sc_hd__dlclkp`. Bên trong có một latch, chỉ cho tín hiệu enable đi qua khi clock ở mức thấp, và phía sau là một cổng AND.

![Cùng một thanh ghi, với multiplexer và với clock gate](../../05_timing_power/images/clock_gate.svg)

*Hình 1. Một thanh ghi giữ giá trị của nó (a) bằng multiplexer, clock chạy trong mọi chu kỳ, và (b) bằng clock gate, gồm một latch và một cổng AND trong cùng một cell.*

![Chỉ một cổng AND thì tạo ra xung ngắn, clock gate thì không](../../05_timing_power/images/gate_glitch.svg)

*Hình 2. Tín hiệu enable thay đổi trong lúc clock ở mức cao. Chỉ một cổng AND thì tạo ra hai xung ngắn (vòng tròn). Clock gate cho một xung trọn vẹn.*

## Bước 1: để Genus làm

Với các thanh ghi, chỉ cần thêm một dòng trước `elaborate`:

```tcl
set_db lp_insert_clock_gating true
```

Genus tìm những thanh ghi dùng chung một tín hiệu enable và đặt một clock gate trước mỗi nhóm.

## Bước 2: RAM

Với RAM thì Genus không làm được, vì nó không biết bên trong có gì. Khi cần RAM, bộ điều khiển đặt `ram_csb` xuống 0, nên ta dùng nó làm tín hiệu enable. Hãy so hai file:

```bash
diff design/rtl/uart_sram.v design/low_power/uart_sram.v
```

```verilog
  wire ram_clk;
  sky130_fd_sc_hd__dlclkp_4 u_ram_cg (.CLK(clk), .GATE(!ram_csb), .GCLK(ram_clk));
```

RAM nhận `ram_clk` thay cho `clk`.

## Dựng và đo

Script đưa ba phiên bản đi qua cả quy trình: tổng hợp, place and route, mô phỏng, và công suất.

| Tên | Chặn clock của cái gì |
|---|---|
| `regs` | các thanh ghi |
| `ram` | RAM |
| `both` | cả hai |

```bash
scripts/low_power/run.sh regs ram both
```

Chúng chạy cùng lúc và mất hơn năm phút một chút. Như vậy cần ba licence cho Genus và Innovus cùng một lúc. Nếu bạn dùng chung server với người khác, hãy chạy lần lượt từng cái: `scripts/low_power/run.sh regs`, rồi các cái sau. Hãy ghi dự đoán của bạn ra trước khi xem kết quả.

```
                              power in uW
version  setup ns hold ns    clock register      logic      RAM    total
normal      7.800   0.158    401.9      3.9        4.2    968.5   1379.0
regs        8.776   0.120    120.8      3.9        4.7    968.5   1098.0
ram         7.862   0.133    386.3      4.1        4.2      9.6    404.2
both        8.788   0.159    118.8      3.9        4.2      9.6    136.4
```

Dòng `normal` chỉ xuất hiện nếu bạn đã làm [bài trước](05_power.md).

![Công suất của bốn phiên bản](../../05_timing_power/images/power_results.svg)

*Hình 3. Công suất của bốn phiên bản, lấy từ bảng ở trên.*

Khi đọc cột RAM, hãy nhớ lời cảnh báo về thư viện của RAM. Một RAM thật khi không được chọn dùng ít hơn 968 µW, nên phần tiết kiệm thật nhỏ hơn. Phần tiết kiệm ở cột clock thì không phụ thuộc vào điều đó.

## Xem nó hoạt động

Cả ba phiên bản đều vượt qua mô phỏng, và bạn xem được clock gate trên dạng sóng:

```bash
scripts/low_power/run.sh wave both
```

Script thêm các tín hiệu của clock gate và phóng to lần đọc đầu tiên:

![RAM nhận một xung clock](../../05_timing_power/images/gated_clock.png)

`ram_csb` xuống trong một chu kỳ. Lúc `clk` còn ở mức cao, `gate` thay đổi mà không có gì xảy ra. Đó là công của latch. Xung clock kế tiếp đi qua đến `ram_clk`, và RAM đọc. Trong phần còn lại của bức ảnh, `ram_clk` đứng yên.

## Genus đã làm gì

```bash
less work/low_power/regs/syn/rpt/clock_gating.rpt
```

Giờ có 10 clock gate điều khiển 108 trong số 140 flip-flop. Lý do của 32 cái còn lại có trong báo cáo:

- 24 cái nằm trong những nhóm quá nhỏ. Bản thân clock gate cũng tốn công suất, và với một hai thanh ghi thì không đáng.
- 8 cái có tín hiệu enable luôn bật. Chu kỳ nào chúng cũng thay đổi, hoặc có thể thay đổi.

Có hai hệ quả có lẽ bạn không ngờ tới. Các cell của phần logic chỉ còn chiếm 5202 µm² thay vì 6028, vì những multiplexer trước các thanh ghi đã biến mất. Và slack setup tốt hơn 1 ns: đường chậm nhất, từ RAM đến `out_reg`, giờ có hai cổng thay vì bốn.

## Cái giá

- Cây clock khó dựng hơn, vì các clock gate nằm ngay giữa cây. Hãy xem `rpt/skew.rpt`: skew giờ là 0.31 ns, trước đó là 0.04 ns.
- Tín hiệu enable phải đến trước khi clock lên. PrimeTime kiểm tra điều này trong một nhóm riêng, `clock_gating_default`.
- Để kiểm tra sau khi sản xuất, con chip cần một cách để bật mọi clock gate. Các cell `sdlclkp` mà Genus đã chọn có thêm một chân cho việc này, và ta không dùng đến nó.

## Bài tập

1. RAM vẫn tốn 9.6 µW, dù gần như không nhận clock. Đó là gì?
2. Ở `both`, bạn sẽ xem nhóm nào tiếp theo, và làm được gì?
3. Viên pin cúc áo ở bài trước giờ dùng được bao lâu?
4. Netlist đã thay đổi thì phải làm lại mọi phép kiểm tra. Hãy chạy LVS cho `both`. `NETLIST`, `GDS` và `DIR` cho `run_lvs.sh` biết phải so cái gì và ghi vào đâu.

<details>
<summary>Lời giải</summary>

1. Dòng rò. Nó là 9.5 µW, và clock gate không chặn được. Bạn sẽ phải ngắt nguồn, mà khi đó RAM quên hết nội dung.
2. Clock, với 119 trong tổng số 136 µW. Các bộ đếm trong `u_rx` và `u_tx` chạy suốt trong lúc một byte đang được truyền. Bạn có thể cho chúng một clock chậm hơn, vì một UART ở 115200 baud không cần đến 50 MHz.
3. 136.4 µW là 0.0758 mA, tức được 2900 giờ, khoảng 4 tháng thay vì 12 ngày.
4. Nó phải kết thúc bằng `Circuits match uniquely`:

   ```bash
   P=$PWD/work/low_power/both
   NETLIST=$P/pnr/out/uart_sram_pg.v GDS=$P/pnr/out/uart_sram.gds DIR=$P/lvs scripts/verify/run_lvs.sh
   ```

</details>

Tiếp theo: [các I/O pad](../06_io_pads/01_what_a_pad_does.md)
