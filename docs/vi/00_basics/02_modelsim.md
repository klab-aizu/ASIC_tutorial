<!-- en: 998f108 -->
# Cơ bản 2: mô phỏng bằng ModelSim

Trong bài này, bạn đưa tín hiệu vào mạch và quan sát mạch phản ứng, đầu tiên qua các dòng chữ, sau đó qua dạng sóng.

| | |
|---|---|
| Cần chuẩn bị | file `my/basics/press.sv` từ [Cơ bản 1](01_first_circuit.md) |
| Làm xong sẽ có | file `my/basics/tb_press.sv` |
| Công cụ | ModelSim |

## Vì sao cần thêm một file

Để một mình thì mạch `press` chẳng làm được gì, vì không có ai bấm nút. Khi mô phỏng, ta giao việc bấm nút cho một module thứ hai, gọi là testbench. Testbench đưa giá trị vào các đầu vào rồi theo dõi đầu ra.

![Testbench bao quanh mạch](../../00_basics/images/tb_around.svg)

*Hình 1. Testbench `tb_press` chứa một bản của mạch, một phần đưa tín hiệu vào và một phần in kết quả.*

Testbench không bao giờ trở thành phần cứng. Nó chỉ tồn tại trên máy tính của bạn.

## Bước 1: viết testbench

Vào thư mục của bạn. Nếu vừa mở terminal mới, nhớ nạp thiết lập trước:

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
cd my/basics
```

Tạo file `tb_press.sv` với nội dung sau:

```systemverilog
module tb_press;
  logic left, right, run;

  press dut (.left(left), .right(right), .run(run));

  initial begin
    left = 0;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 0;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    $finish;
  end
endmodule
```

Những chỗ mới trong đoạn này:

| Đoạn code | Ý nghĩa |
|---|---|
| `module tb_press;` | Module không có chân nào, vì bên ngoài testbench không còn gì cả. |
| `logic left, right, run;` | Ba sợi dây nằm trong testbench. |
| `press dut (...)` | Đặt một bản của mạch `press` vào đây và gọi nó là `dut`, viết tắt của "device under test" (mạch đang được kiểm tra). |
| `.left(left)` | Nối chân `left` của mạch (sau dấu chấm) với dây `left` của testbench (trong ngoặc). |
| `initial begin ... end` | Thực hiện lần lượt các dòng này đúng một lần, ngay khi bắt đầu mô phỏng. |
| `#10` | Chờ 10 nano giây. |
| `$display("... %b", left)` | In ra một dòng. Mỗi `%b` được thay bằng một giá trị nhị phân, giống `printf` trong C. `%0d` in số thập phân, `%h` in số thập lục phân. |
| `$finish;` | Kết thúc mô phỏng. |

Các dòng bên trong `initial` chạy tuần tự thật sự, giống như một chương trình. Testbench được phép viết như vậy. Còn mạch thì được mô tả theo cách khác, như bạn đã thấy ở Cơ bản 1.

## Bước 2: chạy và xem kết quả dạng chữ

```bash
vlog press.sv tb_press.sv
vsim -c tb_press -do "run -all; quit"
```

Lệnh đầu biên dịch cả hai file. Lệnh sau khởi động chương trình mô phỏng, trong đó `-c` nghĩa là không mở cửa sổ, `tb_press` là module cần mô phỏng, còn phần đứng sau `-do` là các lệnh gửi cho ModelSim. Lệnh `run -all` cho mô phỏng chạy đến khi gặp `$finish`.

Lẫn trong nhiều dòng khác, bạn sẽ thấy bốn dòng này:

```
# left 0  right 0  run 0
# left 1  right 0  run 0
# left 0  right 1  run 0
# left 1  right 1  run 1
```

Hãy đối chiếu với bảng chân trị ở Cơ bản 1. Dòng nào cũng phải khớp.

## Bước 3: chạy và xem dạng sóng

Có bốn dòng thì đọc chữ là đủ. Dài hơn thế, nhìn hình sẽ dễ hơn nhiều. Bước này cần có màn hình đồ họa, nên bạn hãy làm trên desktop của server (qua VNC), không dùng terminal SSH thông thường.

```bash
vsim -voptargs=+acc -onfinish stop tb_press &
```

- `-voptargs=+acc` giúp giữ lại mọi tín hiệu. Nếu thiếu, ModelSim sẽ bỏ bớt tín hiệu để chạy nhanh hơn, và bạn tìm mãi cũng không thấy chúng.
- `-onfinish stop` giúp cửa sổ vẫn mở khi gặp `$finish`. Nếu thiếu, ModelSim sẽ hỏi bạn có muốn thoát không, và chỉ cần lỡ tay chọn đồng ý là mất hết.

![Cửa sổ ModelSim](../../00_basics/images/modelsim_window.png)

*Hình 2. Cửa sổ ModelSim lúc mới mở. Phiên bản của bạn có thể khác vài biểu tượng, nhưng các phần chính thì giống nhau.*

Bây giờ bạn làm lần lượt sáu việc:

1. Ở khung `Sim` bên trái, bấm vào `tb_press`. Khung `Objects` sẽ hiện các tín hiệu `left`, `right` và `run`. Tất cả đang là `x`, nghĩa là "chưa có giá trị", vì mô phỏng chưa chạy.
2. Trong `Objects`, bấm vào `left`, giữ phím Shift rồi bấm vào `run`. Cả ba tín hiệu sẽ được chọn.
3. Bấm chuột phải lên chúng và chọn `Add Wave`. Tên các tín hiệu xuất hiện trong khung `Wave`.
4. Bấm vào khung `Transcript` ở phía dưới, gõ `run -all` rồi nhấn Enter.
5. ModelSim sẽ nhảy sang file code, có mũi tên chỉ vào `$finish`. Ai gặp lần đầu cũng bối rối. Bạn chỉ cần bấm tab `Wave` ở phía dưới cửa sổ để quay lại dạng sóng.
6. Đưa chuột vào vùng dạng sóng rồi nhấn phím `f` để xem toàn bộ từ đầu đến cuối.

![Dạng sóng của bốn trường hợp](../../00_basics/images/press_wave.png)

*Hình 3. Mỗi hàng là một tín hiệu, thời gian chạy từ trái sang phải. Đường nằm cao là 1, đường nằm thấp là 0.*

Từ 0 đến 10 ns, cả hai đầu vào đều bằng 0. Đến 10 ns, `left` lên 1 nhưng `run` vẫn bằng 0. Từ 30 ns trở đi, cả hai đầu vào đều bằng 1 nên `run` cũng bằng 1.

## Bước 4: đọc giá trị tại một thời điểm

Bạn bấm vào một chỗ bất kỳ trên dạng sóng. Một vạch vàng gọi là con trỏ sẽ hiện ra, và cột `Msgs` cho biết giá trị của từng tín hiệu tại thời điểm đó. Thử bấm vào khoảng 15 ns, bạn sẽ đọc được ba giá trị 1, 0, 0.

Một số thao tác bạn sẽ dùng thường xuyên:

| Bạn muốn | Cách làm |
|---|---|
| xem toàn bộ | nhấn `f` |
| phóng to, thu nhỏ | nhấn `i`, nhấn `o` |
| nhảy đến lần thay đổi kế tiếp của một tín hiệu | bấm vào tên tín hiệu rồi nhấn Tab |
| xem số ở hệ thập phân | bấm chuột phải lên tên, chọn `Radix`, `Unsigned` |
| bỏ một tín hiệu | bấm vào tên rồi nhấn Delete |

## Bước 5: sửa code và chạy lại

Cứ để cửa sổ mở. Trong `tb_press.sv`, bạn thêm hai dòng sau vào trước `$finish;` rồi lưu lại:

```systemverilog
    left = 0;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
```

Sau đó gõ vào `Transcript`:

```tcl
vlog press.sv tb_press.sv
restart -f
run -all
```

Lệnh `restart -f` đưa mô phỏng về thời điểm 0 mà vẫn giữ các tín hiệu trong cửa sổ sóng. Bạn bấm tab `Wave` và nhấn `f`. Dạng sóng giờ dài 50 ns, và ở đoạn cuối `run` trở về 0.

Muốn thoát ModelSim, bạn gõ `quit -f`.

## Cách làm nhanh

Từ bài 1 trở đi, bạn không phải gõ từng ấy lệnh nữa. Một script sẽ làm thay bạn:

```bash
cd ~/WORKSPACE/rtl_design
scripts/sim.sh labs/00_basics/press.sv
```

```
left 0  right 0  run 0
left 1  right 0  run 0
left 0  right 1  run 0
left 1  right 1  run 1
```

Script tự tìm `tb_press.sv` nằm cạnh `press.sv`, tạo thư viện trong `work/sim/`, biên dịch, chạy, rồi chỉ hiện những dòng do testbench in ra. Nếu thêm `gui` vào cuối, script sẽ mở cửa sổ, thêm sẵn tín hiệu và chạy mô phỏng:

```bash
scripts/sim.sh labs/00_basics/press.sv gui
```

Việc còn lại của bạn chỉ là bấm vào tab `Wave`. Lưu ý là mọi script đều phải chạy từ thư mục `rtl_design`, không chạy từ bên trong `labs`.

## Tóm lại

- Testbench đưa tín hiệu vào thiết kế và theo dõi kết quả.
- `vlog` để biên dịch, `vsim` để mô phỏng, `run -all` để cho thời gian chạy.
- `scripts/sim.sh` gộp tất cả vào một dòng lệnh.

<details>
<summary>Máy bạn không có ModelSim? Hãy dùng công cụ miễn phí</summary>

```bash
iverilog -g2012 -o press.out press.sv tb_press.sv
vvp press.out
```

Để xem dạng sóng, bạn chạy `scripts/sim.sh labs/00_basics/press.sv gui`. Lệnh này mở GTKWave. Bạn bấm vào `tb_press` ở góc trên bên trái, chọn các tín hiệu bên dưới rồi bấm `Append`.

</details>

Tiếp theo: [Cơ bản 3, ngôn ngữ SystemVerilog](03_the_language.md)
