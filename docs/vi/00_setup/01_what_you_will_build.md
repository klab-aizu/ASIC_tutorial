<!-- en: 717ed58 -->
# Bạn sẽ làm gì

Học xong bài này, bạn biết toàn bộ con đường từ Verilog đến layout của một con chip, và mỗi chương góp phần gì vào đó.

## Con chip

Đó là một bộ nhớ nhỏ mà bạn truy cập qua cáp nối tiếp. PC gửi một địa chỉ và bốn byte, con chip lưu chúng lại. Sau này PC chỉ gửi địa chỉ, và nhận lại bốn byte đó. Bên trong có một UART, một bộ điều khiển và 1 KB RAM.

Phần logic có chưa đến 500 cell, nên công cụ nào cũng chạy xong trong vài giây hoặc vài phút. Bạn cứ thoải mái làm hỏng rồi làm lại. RAM khiến nó giống thật: đó là một khối có sẵn mà bạn phải đặt chỗ, cấp nguồn, và đi dây vòng quanh.

## Con đường

![Các bước từ Verilog đến layout đã kiểm tra, và công cụ cho từng bước](../../00_setup/images/flow.svg)

*Hình 1. Quy trình thiết kế của khóa học này. Các ô bên trái là thiết kế, các ô bên phải là các phép kiểm tra. Nếu một phép kiểm tra thất bại, bạn quay lại sửa thiết kế.*

Cả quá trình này gọi là RTL to GDSII. RTL là kiểu Verilog mà bạn viết, còn GDSII là định dạng file mà nhà máy cần.

| Chương | Bạn bắt đầu với | Bạn có được | Thời gian cho công cụ |
|---|---|---|---|
| [1. Mô phỏng RTL](../01_rtl_simulation/01_design.md) | Verilog | sự chắc chắn rằng nó chạy đúng | vài giây |
| [2. Tổng hợp](../02_synthesis/01_what_synthesis_does.md) | Verilog, constraint | một netlist | nửa phút |
| [3. Place and route](../03_place_and_route/01_import.md) | netlist | một layout | 4 phút |
| [4. Kiểm chứng](../04_verification/01_gate_simulation.md) | layout | bằng chứng rằng nó khớp với netlist và đúng quy tắc | 2 phút |
| [5. Timing và công suất](../05_timing_power/01_first_session.md) | layout | timing cuối cùng, một lần sửa lỗi, và công suất chỉ còn một phần mười | 1 phút, và 6 phút cho phần thực hành công suất |
| [6. I/O pad](../06_io_pads/01_what_a_pad_does.md) | phần lõi | một con chip có vòng pad | 5 phút |

Các công cụ chạy nhanh. Thứ tốn thời gian là đọc báo cáo và suy nghĩ về chúng, khoảng nửa ngày cho mỗi chương.

## Cách học các bài này

Bước nào bạn cũng tự làm bằng tay trước, phần lớn là trong cửa sổ của công cụ. Sau đó một script làm lại đúng việc ấy một mạch. Các chương sau cần kết quả của script, nên hãy chạy nó kể cả khi bạn tự làm đã thành công.

Các con số trong bài lấy từ những lần chạy của chính chúng tôi. Số của bạn sẽ giống hoặc rất gần, vì với cùng đầu vào, công cụ cho cùng kết quả. Nếu một con số lệch hẳn, hãy dừng lại tìm hiểu vì sao rồi mới đi tiếp.

Cuối mỗi bài có bài tập. Lời giải được giấu đi để bạn tự làm trước. Vài bài là bài thực hành với những lỗi được cài sẵn. Nếu chỉ đọc những bài đó, bạn sẽ bỏ lỡ phần hay nhất.

## Bạn nên biết trước những gì

- Một ít Verilog. Bạn nên đọc được một khối `always @(posedge clk)`.
- Flip-flop là gì, và thời gian setup nghĩa là gì. Chương tổng hợp sẽ nhắc lại.
- Vài lệnh Linux:

| Lệnh | Làm gì |
|---|---|
| `cd folder`, `cd ..` | vào một thư mục, trở ra |
| `ls` | liệt kê các file |
| `less file` | đọc một file. `/word` để tìm, `q` để thoát |
| `grep word file` | in mọi dòng có từ đó |
| `tail -20 file` | in 20 dòng cuối, tiện khi xem log |
| Ctrl+C | dừng chương trình đang chạy |
| Tab | gõ nốt tên file |

Lệnh trong Genus, Innovus và PrimeTime được viết bằng một ngôn ngữ tên là Tcl. Bạn sẽ quen dần khi học. Lúc đầu chỉ cần biết: `set x 5` lưu một giá trị, `$x` đọc nó ra, còn `[command]` lấy kết quả của một lệnh đặt vào trong một lệnh khác.

Tiếp theo: [cho các công cụ chạy được](02_environment.md)
