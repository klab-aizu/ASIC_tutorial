<!-- en: 04c1910 -->
# Thiết kế FPGA với Vivado và KV260

[English](README.md)

Khóa học này dành cho người đã viết được RTL đơn giản nhưng chưa từng dùng FPGA. Bạn làm việc ngay trong cửa sổ Vivado, từng bước một, bước nào cũng có hình.

Nếu bạn chưa biết SystemVerilog, hãy học [khóa thiết kế RTL](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth) trước. Chỉ cần phần Cơ bản và các phần A đến C là đủ.

Code, thông báo của công cụ và chữ trong hình được giữ nguyên tiếng Anh. Gặp thuật ngữ lạ, bạn có thể tra trong [bảng thuật ngữ](docs/vi/GLOSSARY.md).

## Bạn cần gì

- Vivado 2022.1 trên Windows hoặc Linux. Phiên bản khác vẫn dùng được, chỉ có vài cửa sổ trông hơi khác.
- Board Kria KV260, từ bài 3 trở đi. Bài 1 và bài 2 chỉ cần máy tính.

Tải các file của khóa học về:

```bash
git clone --branch fpga-kv260 --single-branch https://github.com/klab-aizu/ASIC_tutorial.git fpga_kv260
```

Nên dùng đường dẫn ngắn và không có dấu cách, ví dụ `D:/fpga_kv260`. Trong đó, bạn tạo thêm một thư mục trống tên là `work` để chứa các project Vivado. Git sẽ bỏ qua thư mục này.

## Các bài học

**Phần A: bắt đầu**

1. [Bên trong FPGA](docs/vi/01_getting_started/01_inside_the_fpga.md): LUT là gì, và năm cổng của bạn nằm ở đâu trên chip
2. [Từ RTL đến bitstream](docs/vi/01_getting_started/02_first_bitstream.md): đèn LED nhấp nháy, có mô phỏng, clock lấy từ bộ xử lý, và một chân ra
3. [Đưa thiết kế lên board](docs/vi/01_getting_started/03_the_board.md): Linux và PYNQ trên KV260, cùng vài dòng Python để nạp bitstream
4. [Nút bấm và đèn LED trên màn hình](docs/vi/01_getting_started/04_vio.md): nhìn vào mạch đang chạy từ Vivado, và vì sao một nút bấm khó hơn ta tưởng

**Phần B: viết RTL cho FPGA** (không cần board)

5. [Code của bạn thành LUT như thế nào](docs/vi/02_rtl_for_fpgas/05_code_to_luts.md): biết trước kích thước mạch khi Vivado chưa kịp trả lời, và cái giá của tín hiệu reset
6. [Nhân bằng DSP](docs/vi/02_rtl_for_fpgas/06_dsp.md): khi nào Vivado dùng DSP, và làm sao để phép tính chạy ở 500 MHz
7. [Bộ nhớ](docs/vi/02_rtl_for_fpgas/07_memories.md): LUT, block RAM hay UltraRAM, và những lỗi khiến bạn mất hàng nghìn flip-flop
8. [Một bộ lọc, cho ASIC và cho FPGA](docs/vi/02_rtl_for_fpgas/08_filter.md): vẫn bộ lọc ấy nhưng nhanh gấp 8 lần, chỉ nhờ đổi hình dạng

**Phần C: timing và debug**

9. [Clock và báo cáo timing](docs/vi/03_timing_and_debug/09_timing_reports.md): cho Vivado biết clock của bạn, rồi đọc đường chậm nhất theo từng dòng
10. [Sửa những đường chậm](docs/vi/03_timing_and_debug/10_faster.md): từ 100 lên hơn 400 MHz, và đường nào thì dùng thuốc nào
11. [Nhiều hơn một clock](docs/vi/03_timing_and_debug/11_clocks.md): tạo clock mới, và đưa tín hiệu từ clock này sang clock kia một cách an toàn
12. [Tìm lỗi trên chip đang chạy](docs/vi/03_timing_and_debug/12_ila.md): một lỗi mà mô phỏng không thấy, bị ILA bắt quả tang (cần board)

**Phần D: làm việc cùng bộ xử lý ARM** (cần board)

13. [Mạch của bạn là một đối tượng Python](docs/vi/04_with_the_arm/13_axi_lite.md): thanh ghi qua AXI-Lite, và mạch gcd của khóa RTL được gọi từ Python
14. [Dòng dữ liệu](docs/vi/04_with_the_arm/14_axi_stream.md): AXI-Stream, và chuyện gì xảy ra nếu bạn lờ `ready` đi (trong mô phỏng)
15. [Để DMA chở dữ liệu](docs/vi/04_with_the_arm/15_dma.md): gửi cả một bức ảnh qua mạch của bạn
16. [Nhanh đến mức nào?](docs/vi/04_with_the_arm/16_performance.md): từ 400 lên hơn 3600 MB/s, và vì sao những lần truyền nhỏ lại chậm

**Phần E: đọc chữ số** (cần board)

17. [Bộ đọc chữ số trên chip](docs/vi/05_digit_reader/17_reader.md): mạng nơ-ron của khóa RTL đọc 200 chữ số viết tay
18. [Tìm xem cái gì chậm](docs/vi/05_digit_reader/18_faster.md): các bộ đếm chỉ ra nút thắt, và một cấu trúc mới chạy nhanh gấp 24 lần
19. [Mười sáu bộ đọc](docs/vi/05_digit_reader/19_many_readers.md): dùng nửa con chip để đọc 19,5 triệu chữ số mỗi giây
20. [Có đáng công không?](docs/vi/05_digit_reader/20_compare.md): cuộc đua sòng phẳng với bốn nhân ARM, về tốc độ, năng lượng và thời gian trả lời

## Các thư mục

| Thư mục | Nội dung |
|---|---|
| `docs` | các bài học, bản tiếng Việt nằm trong `docs/vi` |
| `labs` | code của từng bài, bài tập nằm trong `ex` |
| `docs/figures` | mã nguồn của các hình vẽ |

Sửa nội dung thì sửa bản tiếng Anh trước, rồi chạy `python scripts/lib/check_translation.py` để biết bài dịch nào không còn khớp.
