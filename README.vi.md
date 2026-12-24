<!-- en: 223d47d -->
# Thiết kế RTL: từ cổng đầu tiên đến một accelerator

[English](README.md)

Đây là khóa học thiết kế số dành cho người đã biết lập trình một chút nhưng chưa từng thiết kế mạch. Đến cuối khóa, bạn có thể cầm một thuật toán trong tay, tự chọn kiến trúc phần cứng phù hợp, viết bằng SystemVerilog, kiểm chứng mạch chạy đúng, rồi tổng hợp thành cổng.

Năm bài đầu hướng dẫn ngôn ngữ và công cụ từ con số không. Từ đó trở đi, thiết kế nào cũng được đo diện tích bằng micromet vuông và độ trễ bằng nano giây. Phần lớn các bài sẽ yêu cầu bạn đoán kết quả trước khi đo, nhờ vậy bạn dần quen với việc nhìn code mà hình dung ra mạch.

Khóa học dùng ModelSim và Genus cùng thư viện cell mã nguồn mở SKY130. Từ bài 17 có thêm PrimeTime để phân tích timing và công suất. Nếu không có license, bạn có thể dùng [bộ công cụ miễn phí](docs/appendix/free_tools.md) gồm Icarus Verilog và Yosys, với cùng các lệnh như trong bài.

**Bản tiếng Việt đang được dịch.** Những bài ghi (tiếng Anh) là chưa dịch, link sẽ dẫn đến bản gốc. Code, thông báo của công cụ và chữ trong hình được giữ nguyên tiếng Anh. Gặp thuật ngữ lạ, bạn có thể tra trong [bảng thuật ngữ](docs/vi/GLOSSARY.md).

## Các bài học

Bạn bắt đầu với phần [cài đặt](docs/00_setup/01_setup.md), rồi học lần lượt từng bài. Nếu đã biết Verilog, ModelSim và Genus, bạn có thể bỏ qua phần Cơ bản, chỉ cần đọc bài số 5 để biết cách làm bài tập.

**Cơ bản: cho người mới hoàn toàn**

1. [Mạch đầu tiên của bạn](docs/vi/00_basics/01_first_circuit.md): viết tám dòng SystemVerilog và biên dịch
2. [Mô phỏng bằng ModelSim](docs/00_basics/02_modelsim.md): testbench, cửa sổ chương trình, dạng sóng (tiếng Anh)
3. [Ngôn ngữ, từng phần nhỏ](docs/00_basics/03_the_language.md): số, toán tử, `always_comb`, `always_ff` (tiếng Anh)
4. [Dùng Genus để tạo ra cổng](docs/00_basics/04_genus.md): tổng hợp từng bước, và cách đọc báo cáo (tiếng Anh)
5. [Cách làm một bài tập](docs/00_basics/05_an_exercise.md): một bài tập từ đầu đến cuối (tiếng Anh)

**Phần A: tư duy phần cứng**

1. [Không gian và thời gian](docs/vi/01_hardware_thinking/01_space_and_time.md): mọi thứ chạy cùng lúc, và clock để làm gì
2. [Mạch tổ hợp](docs/01_hardware_thinking/02_combinational.md): cổng, multiplexer, và những mạch đầu tiên của riêng bạn (tiếng Anh)
3. [Từ code đến cổng](docs/01_hardware_thinking/03_first_synthesis.md): diện tích, độ trễ, và công cụ làm gì cho bạn (tiếng Anh)
4. [Biểu diễn số](docs/01_hardware_thinking/04_numbers.md): độ rộng, dấu, tràn số, dấu phẩy tĩnh (tiếng Anh)
5. [Giá của phép tính](docs/01_hardware_thinking/05_arithmetic.md): bộ cộng, bộ nhân, và một bảng giá (tiếng Anh)

**Phần B: thời gian và trạng thái**

6. [Flip-flop và clock](docs/02_time_and_state/01_flip_flops.md): thanh ghi, reset, và clock chạy được nhanh đến mức nào (tiếng Anh)
7. [Bộ đếm và thanh ghi dịch](docs/02_time_and_state/02_counters.md): chờ, đếm, và gom bit (tiếng Anh)
8. [Máy trạng thái](docs/02_time_and_state/03_state_machines.md): từ lời mô tả đến sơ đồ, rồi đến code (tiếng Anh)
9. [Testbench](docs/02_time_and_state/04_testbenches.md): mô hình, kiểm tra ngẫu nhiên, và kiểm tra chính bài kiểm tra (tiếng Anh)
10. [Debug](docs/02_time_and_state/05_debugging.md): một phương pháp, và năm lỗi để luyện tập (tiếng Anh)

**Phần C: các khối cơ bản**

11. [Datapath và bộ điều khiển](docs/03_building_blocks/01_datapath_control.md): từ một vòng lặp đến một mạch (tiếng Anh)
12. [Handshake](docs/03_building_blocks/02_handshakes.md): valid và ready, và cái giá của chúng (tiếng Anh)
13. [FIFO](docs/03_building_blocks/03_fifo.md): hàng đợi, và cần sâu bao nhiêu (tiếng Anh)
14. [Bộ nhớ](docs/03_building_blocks/04_memories.md): register file, SRAM, và dữ liệu đến chậm một nhịp (tiếng Anh)
15. [Arbiter (bộ phân xử)](docs/03_building_blocks/05_arbiters.md): nhiều người dùng, một khối (tiếng Anh)
16. [Miền clock](docs/03_building_blocks/06_clock_domains.md): tín hiệu đi từ clock này sang clock khác thế nào (tiếng Anh)

**Phần D: cân nhắc và đánh đổi**

17. [Throughput, latency, diện tích và công suất](docs/04_trade_offs/01_trade_offs.md): bốn con số cho mọi thiết kế, và cách đo (tiếng Anh)
18. [Pipeline](docs/04_trade_offs/02_pipelining.md): clock nhanh hơn, và cái giá phải trả (tiếng Anh)
19. [Một bộ lọc, bốn cách làm](docs/04_trade_offs/03_filter.md): cùng một công thức, bốn mạch khác nhau (tiếng Anh)

**Phần E: từ thuật toán đến RTL**

20. [Phương pháp](docs/05_algorithm_to_rtl/01_method.md): bảy bước từ công thức đến mạch (tiếng Anh)
21. [Căn bậc hai và góc](docs/05_algorithm_to_rtl/02_roots_and_angles.md): tìm kết quả từng bit một, và trải vòng lặp ra (tiếng Anh)
22. [Nhân ma trận](docs/05_algorithm_to_rtl/03_matrix.md): một bộ nhân, bốn bộ nhân, và systolic array (tiếng Anh)
23. [Tích chập ảnh](docs/05_algorithm_to_rtl/04_convolution.md): xử lý ảnh ngay trong lúc nó chạy qua (tiếng Anh)

**Phần F: accelerator**

24. [Một mạng nơ-ron đọc chữ số](docs/06_accelerator/01_network.md): mạng nơ-ron tính những gì, và cần bao nhiêu bit (tiếng Anh)
25. [Kiến trúc](docs/06_accelerator/02_architecture.md): từ giới hạn thời gian đến bản kế hoạch gồm các khối (tiếng Anh)
26. [Con chip hoàn chỉnh](docs/06_accelerator/03_chip.md): nối các khối, đọc chữ số của chính bạn, tìm bốn lỗi (tiếng Anh)
27. [Cải tiến con chip](docs/06_accelerator/04_better.md): cân bằng, dữ liệu dồn dập, số nhỏ hơn, và năng lượng (tiếng Anh)

**Phần G: bàn giao**

28. [Bàn giao](docs/07_hand_off/01_hand_off.md): constraint, tổng hợp đầy đủ, bốn corner, và mô phỏng các cổng cuối cùng (tiếng Anh)

Sau bài cuối, bạn có thể đem kết quả sang [tutorial SKY130](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) và biến nó thành layout.

## Bắt đầu nhanh

```bash
git clone -b rtl-design-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git rtl_design
cd rtl_design
cp scripts/setup/site.example.sh scripts/setup/site.sh   # edit this one, see the setup guide
source scripts/setup/env.sh
scripts/setup/get_pdk.sh
scripts/sim.sh labs/01_space_and_time/swap.sv
```

Thiết kế và bài tập nằm trong `labs/`, bài học nằm trong `docs/vi/`. Các công cụ ghi kết quả vào `work/`. Git bỏ qua thư mục này, và bạn xóa nó lúc nào cũng được.

## Đóng góp

Sau mỗi lần sửa bài, hãy chạy `python3 scripts/lib/test_solutions.py --synth` để thử mọi lời giải, và `python3 scripts/lib/check_translation.py` để so bản dịch với bản tiếng Anh. Sửa nội dung thì sửa bản tiếng Anh trước. [docs/figures](docs/figures/README.md) giải thích cách làm các hình.

Repository này là công khai. Đừng đưa vào đây file PDK, log của công cụ hay cấu hình license, và hãy xem `git status` trước khi commit.
