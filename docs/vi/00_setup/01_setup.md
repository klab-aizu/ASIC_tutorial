<!-- en: f80bd4f -->
# Cài đặt và làm quen

Xong bài này, bạn có thể mô phỏng hoặc tổng hợp một thiết kế chỉ bằng một lệnh.

Bạn sẽ cần hai loại công cụ. Chương trình mô phỏng cho bạn thấy mạch hoạt động thế nào. Công cụ tổng hợp biến code thành cổng thật và cho biết mạch lớn bao nhiêu, nhanh đến mức nào. Khóa học dùng ModelSim và Genus. Từ bài 17 có thêm PrimeTime của Synopsys để đo timing và công suất, đến lúc đó cài cũng chưa muộn. Nếu không có license, bạn vẫn chạy được cùng các lệnh này bằng công cụ miễn phí: hãy làm theo [hướng dẫn dùng công cụ miễn phí](../appendix/free_tools.md) rồi quay lại đây.

Bạn chỉ cần biết lập trình một chút, ngôn ngữ nào cũng được, và hiểu số nhị phân. Chưa biết Verilog, ModelSim hay Genus cũng không sao, vì năm bài Cơ bản ngay sau đây sẽ dạy từ đầu.

## Tải khóa học về máy

Mở terminal rồi gõ lần lượt các dòng sau:

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b rtl-design-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git rtl_design
cd rtl_design
git checkout -b my-work
```

Dòng cuối tạo một branch riêng để bạn lưu bài làm của mình. Trên branch này, bạn muốn commit bao nhiêu lần cũng được.

## Khai báo nơi cài công cụ

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

Bạn mở file `site.sh` ra. Nếu lab của bạn có sẵn script thiết lập công cụ thì `source` script đó ở đây. Nếu không, hãy đặt `PATH` và các biến license theo hướng dẫn trong phần chú thích. File này được Git bỏ qua, nên thông tin license chỉ nằm trên máy bạn.

Sau đó nạp toàn bộ thiết lập. Mỗi lần mở terminal mới, bạn cần chạy lại dòng này:

```bash
source scripts/setup/env.sh
```

## Tải thư viện cell

Khi tổng hợp, mạch của bạn được ghép từ những cell mà nhà máy sản xuất được. Khóa học dùng thư viện mã nguồn mở SKY130, dành cho công nghệ 130 nm:

```bash
scripts/setup/get_pdk.sh
scripts/setup/check.sh
```

Nếu bạn đã học [tutorial SKY130](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) trên máy này thì thư viện đã có sẵn, và lệnh đầu tiên sẽ báo như vậy. Lệnh `check.sh` phải kết thúc bằng dòng `Everything is ready.`

## Hai lệnh dùng nhiều nhất

Mỗi bài có một thư mục riêng trong `labs/`. Muốn mô phỏng thiết kế nào, bạn chỉ cần đưa tên file của nó:

```bash
scripts/sim.sh labs/01_space_and_time/swap.sv
```

```
loaded:        a = 3, b = 7
1 cycle later: a = 7, b = 3
RESULT: PASS
```

Script biên dịch `swap.sv` cùng với `tb_swap.sv` trong cùng thư mục. File có tên bắt đầu bằng `tb_` là testbench, có nhiệm vụ đưa tín hiệu vào thiết kế rồi kiểm tra kết quả. Muốn xem dạng sóng, bạn thêm `gui` vào cuối lệnh.

Bây giờ thử tổng hợp:

```bash
scripts/synth.sh labs/02_combinational/mux4.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
mux4               -              10        173       1.45      20      0
```

Lệnh này mất khoảng nửa phút, phần lớn là thời gian khởi động Genus. Kết quả gồm diện tích tính bằng micromet vuông, độ trễ của đường chậm nhất, số cell, và số flip-flop trong đó. Nếu thấy cả hai bảng như trên là mọi thứ đã chạy tốt. Chưa hiểu các con số cũng không sao, [phần Cơ bản](../00_basics/01_first_circuit.md) sẽ giải thích.

Bạn có thể đưa vào nhiều thiết kế và nhiều giới hạn thời gian cùng lúc rồi so sánh các dòng trong bảng. Ta sẽ dùng cách này rất thường xuyên. Báo cáo chi tiết nằm trong `work/synth/`, mỗi lần chạy có một thư mục riêng.

## Cách học mỗi bài

Khi bài học bảo bạn đoán một con số, hãy viết ra giấy trước khi chạy công cụ. Đoán sai không hề vô ích. Tìm hiểu vì sao mình sai chính là cách để bạn dần nhìn ra phần cứng đằng sau đoạn code.

Cuối mỗi bài đều có bài tập. Bài tập nào cũng ghi rõ cần làm mạch gì, sửa file nào, chạy lệnh nào, và khi đúng thì màn hình hiện ra sao. [Cơ bản 5](../00_basics/05_an_exercise.md) sẽ cùng bạn làm trọn một bài tập từ đầu đến cuối.

Gợi ý và lời giải được gập lại bên dưới từng bài tập. Bạn chỉ nên mở lời giải khi bài của mình đã chạy đúng, hoặc khi đã bí quá nửa tiếng.

## Khi gặp trục trặc

| Màn hình báo | Cách xử lý |
|---|---|
| `Run: source scripts/setup/env.sh` | bạn đang ở terminal mới, hãy nạp lại thiết lập |
| `There is no testbench ...` | thiết kế này không dùng để mô phỏng riêng, hãy tìm file `tb_` trong cùng thư mục |
| `zstd not found` | `get_pdk.sh` cần chương trình này để giải nén thư viện cell. Bạn cài bằng `conda install zstd` hoặc bằng trình quản lý gói của máy. |
| `Synthesis failed` | đọc dòng `Error` đầu tiên trong `work/synth/run_0.log` |
| một thông báo về license | license đã bị dùng hết, hoặc `site.sh` trỏ sai server |
| `Another synthesis is still running` | chờ lần chạy kia xong, hoặc xem có cửa sổ Genus nào quên đóng không |

Tiếp theo: [Cơ bản 1, mạch đầu tiên của bạn](../00_basics/01_first_circuit.md)
