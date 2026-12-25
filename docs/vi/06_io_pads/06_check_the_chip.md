<!-- en: 717ed58 -->
# Kiểm tra con chip

Học xong bài này, bạn đánh giá được kết quả cho cả một con chip, kể cả những thông báo vẫn còn lại.

Các phép kiểm tra giống như với lõi. Chúng không phụ thuộc vào nhau, nên bạn có thể chạy cùng lúc trong các terminal riêng.

```bash
scripts/chip/run_verify.sh      # DRC and LVS
scripts/chip/run_sim.sh gate    # gate-level simulation
scripts/chip/run_sta.sh         # PrimeTime
```

![Layout đã hoàn chỉnh trong KLayout](../../06_io_pads/images/chip_gds.png)

## DRC: sáu thông báo

```
DRC_TOTAL 6
Final result: Circuits match uniquely.
```

Các pad là những khối đã hoàn chỉnh như RAM, và Magic đọc một bản đơn giản hóa của cả hai.

Sáu thông báo không phải là 0, nên bạn phải giải thích chúng. Chúng tôi đã làm như sau:

1. Quy tắc nào? Cả sáu đều là `nwell.4`, thiếu một contact trong N-well.
2. Ở đâu? Vị trí nằm trong `work/chip_verify/drc.rpt`. Cả sáu nằm ở mép trong của bốn pad nguồn 3.3 V.
3. Có phải lỗi của ta không? Chúng tôi nạp riêng một trong các pad này vào Magic, không có con chip của ta. Cũng thông báo đó xuất hiện.

Vậy layout của ta không gây ra nó. Nhiều khả năng bản đơn giản hóa đã bỏ các contact đi. Nếu bạn thấy thông báo thứ bảy, hoặc một quy tắc khác, hãy bắt đầu lại từ câu hỏi 1.

## LVS phủ cả vòng pad

LVS kiểm tra xem mỗi nguồn có đến được mọi pad, spacer và góc không, và 12 chân của chip có nằm trên đúng pad không. Ở [bài về vòng pad](04_close_the_ring.md), bạn đã thấy nó tìm ra một khe hở. Để thử phần các chân, chúng tôi tráo tên của một pad `VCCD` và một pad `VSSD` trong netlist, và LVS báo `Top level cell failed pin matching`.

Hai dây analog, `AMUXBUS_A` và `AMUXBUS_B`, cũng chạy quanh vòng pad. Innovus không gắn được chúng vào các spacer cell, nên `join_buses.py` thêm chúng vào netlist trước khi so sánh. Ta không dùng chúng.

## Mô phỏng với các chân nguồn

Trong mô phỏng ở mức cổng, testbench cấp điện cho các pad nguồn, và các model truyền điện tiếp đến vòng pad và lõi. Nó phải đạt với 173 byte trả lời. Giờ hãy bỏ 3.3 V đi:

```bash
scripts/chip/run_sim.sh gate +no_vddio
```

Lần này kết quả phải là `FAIL`. Nếu nó đạt thì mô phỏng hoàn toàn không kiểm tra các nguồn.

## Timing

```
SLACK ff_n40C_1v95 setup 8.578279 hold 0.144110
SLACK ss_100C_1v60 setup 4.127119 hold 0.654204
```

Đường chậm nhất ở corner chậm nằm trong `work/chip_sta/rpt/setup_ss_100C_1v60.rpt`. Nó đi từ chân clock đến `txd`:

| Phần | Thời gian (ns) |
|---|---|
| pad clock | 2.18 |
| cây clock | 0.44 |
| thanh ghi `txd_reg` | 1.75 |
| pad đầu ra, với 10 pF | 7.25 |
| **tổng** | **11.62** |

Hai cái pad chiếm 81% thời gian. Lõi có nhanh hơn cũng chẳng giúp gì cho đường này.

![Đường từ chân clock đến txd](../../06_io_pads/images/chip_path.svg)

*Hình 1. Đường từ chân clock đến `txd`, tính bằng nano giây. Hai phần tô xám là pad và mất 9.43 ns, tức 81%.*

Pad clock làm clock của mọi thanh ghi trễ đi như nhau, nên các đường giữa chúng giữ nguyên slack. Đường từ RAM là ngoại lệ. Nó bắt đầu ở cạnh xuống, cạnh này đi qua pad mất 2.48 ns, và kết thúc ở cạnh lên, mất 2.18 ns. Nó mất 0.30 ns này, và slack của nó là 7.53 ns.

Innovus báo 3.734 ns cho cũng đường đó. Thư viện có độ trễ khác nhau cho từng drive mode. PrimeTime dùng đúng chế độ mà ta đã đặt cho pad, còn Innovus lấy chế độ chậm nhất trong tất cả. Phần còn lại của đường khớp nhau trong vòng 0.03 ns.

PrimeTime liệt kê 138 phép kiểm tra setup chưa được làm. 124 trong số đó nằm giữa các chân điều khiển của pad, vốn không bao giờ thay đổi ở đây. 14 cái còn lại chính là những cái bạn đã biết từ [bài về coverage](../05_timing_power/02_is_everything_checked.md).

## Để thành một con chip thật thì còn thiếu gì

- một mạch power-on reset, để các pad tắt cho đến khi mọi nguồn đã lên
- một lần rà soát ESD cho vòng pad. Chúng tôi dùng các pad nguồn có sẵn mạch kẹp, nhưng ở đây không có gì kiểm tra chúng.
- phân tích IR drop cho các nguồn
- một seal ring quanh chip, và metal fill
- một lần chạy DRC với chính quy tắc của nhà máy, kể cả bên trong các pad và RAM
- dữ liệu về dây từ một phép trích xuất đàng hoàng. Dữ liệu của ta lấy từ file LEF.
- thư viện timing của RAM ở corner chậm và corner nhanh

## Bài tập

1. Dây trên bo mạch dài hơn làm `txd` chậm đi. Đổi tải trong `design/constraints/uart_sram_chip.sdc` từ 10 thành 30 pF rồi chạy `scripts/chip/run_sta.sh`. Slack còn bao nhiêu? Xong thì trở về bản gốc bằng `git checkout design/constraints`.
2. Output delay 4 ns ứng với bộ nhận trên bo mạch. Một chiếc PC đọc `txd` ở 115200 baud. Đường này quan trọng đến đâu?
3. Giờ bạn đã có cả quy trình. Không nhìn lại, hãy ghi ra công cụ nào tìm được từng lỗi sau: hai dây chập nhau, một đường quá chậm, một cổng sai, thiếu một spacer, một thuật toán sai.

<details>
<summary>Lời giải</summary>

1. 2.063 ns thay vì 4.127 ns. Thêm 20 pF tốn khoảng 2 ns.
2. Không quan trọng chút nào. Một bit dài 8680 ns, nên `txd` có trễ thêm vài nano giây cũng không sao. Chúng tôi giữ constraint này, vì một con chip có giao tiếp nhanh hơn sẽ cần đến nó.
3. DRC hoặc LVS cho chỗ chập mạch (LVS thì lúc nào cũng tìm ra, DRC chỉ tìm ra nếu các dây vi phạm một quy tắc nào đó), PrimeTime, LVS hoặc mô phỏng ở mức cổng, LVS, và mô phỏng RTL.

</details>

Khóa học kết thúc ở đây. Muốn thử với thiết kế của riêng bạn, hãy bắt đầu từ [phần constraint](../02_synthesis/02_constraints.md) rồi đi tiếp từ đó.
