<!-- en: 2ccfd34 -->
# Cơ bản 1: mạch đầu tiên của bạn

Trong bài này, bạn sẽ tự viết một mạch nhỏ có hai đầu vào, một đầu ra, rồi nhờ ModelSim kiểm tra xem có gõ sai chỗ nào không. Chưa biết gì về phần cứng cũng không sao, ta sẽ đi từ đầu.

| | |
|---|---|
| Cần chuẩn bị | terminal, một trình soạn thảo, và đã làm xong phần [cài đặt](../../00_setup/01_setup.md) |
| Làm xong sẽ có | file `my/basics/press.sv` |
| Công cụ | ModelSim, nhưng mới chỉ dùng trình biên dịch `vlog` |

## Thiết kế chip là làm gì

Bên trong một con chip là vô số công tắc điện tử tí hon, nối với nhau bằng dây dẫn. Điện áp trên mỗi dây chỉ có hai mức cao và thấp, ta quy ước gọi là 1 và 0. Số công tắc nhiều đến mức không ai ngồi vẽ từng cái được. Thay vào đó, ta viết ra mạch cần làm gì, còn việc biến những dòng chữ ấy thành mạch thật thì để phần mềm lo.

Thứ ngôn ngữ dùng để viết gọi là ngôn ngữ mô tả phần cứng. Phổ biến nhất hiện nay là Verilog và VHDL. Khóa học này dùng SystemVerilog, phiên bản mới của Verilog. Trong thực tế, nhiều người nói gọn là "Verilog" nhưng ý họ chính là SystemVerilog. File code có đuôi `.sv`.

Trong khóa học, thiết kế nào cũng đi qua ba bước sau:

![Viết, mô phỏng, tổng hợp](../../00_basics/images/flow.svg)

*Hình 1. Đầu tiên bạn viết code (write). Tiếp theo, chương trình mô phỏng (simulate) cho bạn thấy mạch chạy thế nào. Khi mạch đã chạy đúng, công cụ tổng hợp (synthesize) sẽ dựng nó từ các cổng.*

Bài này dành cho bước đầu tiên. Bước mô phỏng nằm ở [Cơ bản 2](../../00_basics/02_modelsim.md), còn bước tổng hợp ở [Cơ bản 4](../../00_basics/04_genus.md).

## Đề bài

Một máy dập kim loại có hai nút bấm đặt cách xa nhau. Máy chỉ được phép chạy khi người thợ nhấn giữ cả hai nút, vì như vậy chắc chắn hai tay họ đều đang ở ngoài vùng nguy hiểm. Ta cần thiết kế một mạch với hai đầu vào là `left` và `right`, đầu ra là `run`.

| `left` | `right` | `run` |
|---|---|---|
| 0 | 0 | 0 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | 1 |

Đây gọi là bảng chân trị. Bảng liệt kê đủ mọi trường hợp của đầu vào, nên nhìn vào là biết chính xác mạch phải làm gì. Mạch có bảng chân trị như trên chính là cổng AND: `run` chỉ bằng 1 khi cả `left` và `right` cùng bằng 1.

## Bước 1: mở terminal và vào đúng thư mục

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
```

Cứ mỗi lần mở terminal mới là bạn cần gõ lại hai dòng này. Dòng đầu đưa bạn vào thư mục của khóa học, dòng sau báo cho terminal biết các công cụ được cài ở đâu. Nếu gõ xong mà màn hình không hiện gì thì tức là đã ổn.

Tiếp theo, bạn tạo một thư mục riêng để chứa file của mình rồi chuyển vào đó:

```bash
mkdir -p my/basics
cd my/basics
```

## Bước 2: viết code

Dùng trình soạn thảo bạn thích để tạo file mới tên là `press.sv`. Nếu chưa quen cái nào thì cứ dùng `gedit`:

```bash
gedit press.sv &
```

Dấu `&` ở cuối giúp bạn vẫn gõ được lệnh trong terminal khi cửa sổ soạn thảo đang mở. Bây giờ, hãy gõ đoạn code dưới đây vào file. Bạn nên tự gõ từng dòng: chép lại thì nhanh hơn thật, nhưng có gõ mới nhớ lâu.

```systemverilog
// A machine that runs only while both buttons are pressed.
module press (
  input  logic left,
  input  logic right,
  output logic run
);
  assign run = left & right;
endmodule
```

Gõ xong, bạn nhớ lưu file.

## Bước 3: hiểu từng dòng

| Dòng code | Ý nghĩa |
|---|---|
| `// A machine ...` | Chú thích cho người đọc. Công cụ bỏ qua mọi thứ nằm sau `//`. |
| `module press (` | Bắt đầu mô tả một mạch tên là `press`. Bạn cứ hình dung mạch như một cái hộp. |
| `input  logic left,` | Hộp có một chân tên là `left` để đưa tín hiệu vào. |
| `input  logic right,` | Thêm một chân đầu vào nữa. |
| `output logic run` | Chân đưa tín hiệu ra ngoài. Đây là chân cuối cùng nên phía sau không có dấu phẩy. |
| `);` | Kết thúc danh sách chân. |
| `assign run = left & right;` | Đưa `left` và `right` vào một cổng AND rồi nối đầu ra của cổng với `run`. Ký hiệu `&` chính là phép AND. |
| `endmodule` | Kết thúc phần mô tả mạch. Riêng dòng này không có dấu chấm phẩy. |

Từ khóa `logic` cho biết đây là một sợi dây mang giá trị 0 hoặc 1. Bạn sẽ gặp từ này ở gần như mọi tín hiệu.

![Mạch press nhìn như một cái hộp](../../00_basics/images/press_box.svg)

*Hình 2. Tám dòng code ở trên mô tả đúng mạch này.*

Nhìn qua, dòng `assign` khá giống một câu lệnh trong lập trình. Điểm khác là câu lệnh chạy một lần rồi thôi, còn `assign` tạo ra một cái cổng nằm cố định trong mạch và luôn hoạt động. Bất cứ lúc nào `left` thay đổi, `run` cũng thay đổi theo gần như ngay lập tức.

## Bước 4: nhờ ModelSim kiểm tra

ModelSim cất các thiết kế đã biên dịch vào một thư mục gọi là library (thư viện), và mọi người thường đặt tên thư mục này là `work`. Ở mỗi nơi làm việc, bạn chỉ cần tạo thư viện một lần:

```bash
vlib work
```

Giờ thì biên dịch file vừa viết:

```bash
vlog press.sv
```

```
-- Compiling module press

Top level modules:
	press
Errors: 0, Warnings: 0
```

(Trên máy bạn sẽ có thêm vài dòng về phiên bản và thời gian.) Thấy `Errors: 0` là code đã đúng cú pháp. Còn mạch có chạy đúng ý mình hay không thì phải mô phỏng mới biết, và ta sẽ làm việc đó ở bài sau.

Nếu terminal báo `vlog: command not found`, nhiều khả năng bạn đã quên gõ dòng `source` ở bước 1.

## Bước 5: thử làm sai

Khi làm việc thật, ngày nào bạn cũng sẽ gặp thông báo lỗi. Vậy ta hãy làm quen với chúng ngay từ bây giờ, lúc bạn còn biết rõ mình sai ở đâu.

1. Mở `press.sv`, xóa dấu chấm phẩy ở cuối dòng `assign`, lưu lại rồi chạy `vlog press.sv` thêm lần nữa:

```
** Error: (vlog-13069) press.sv(8): near "endmodule": syntax error, unexpected endmodule, expecting ';' or ','.
```

Số trong ngoặc là số dòng. Bạn để ý sẽ thấy ModelSim báo dòng 8, trong khi chỗ sai nằm ở dòng 7. Lý do là phải đọc sang từ tiếp theo, công cụ mới phát hiện ra thiếu dấu chấm phẩy. Vì thế, khi xem dòng bị báo lỗi mà không thấy gì sai, bạn hãy kiểm tra dòng ngay phía trên.

2. Thêm lại dấu chấm phẩy, rồi cố tình gõ nhầm `left` thành `lefft` trong dòng `assign`. Lưu và biên dịch lại:

```
** Error: press.sv(7): (vlog-2730) Undefined variable: 'lefft'.
```

Lỗi này thì dễ hiểu hơn nhiều: trong mạch không có tín hiệu nào tên như vậy.

3. Sửa lại cho đúng rồi biên dịch đến khi thấy `Errors: 0`. Bạn nhớ làm bước này, vì bài sau sẽ dùng tiếp file `press.sv`.

Một kinh nghiệm nhỏ: khi màn hình hiện ra cả loạt lỗi, hãy sửa lỗi đầu tiên trước rồi biên dịch lại. Những lỗi phía sau thường do lỗi đầu tiên kéo theo.

## Tóm lại

- Mỗi mạch là một `module`, có các đầu vào và đầu ra.
- `assign` nối đầu ra với một phần logic, và phần logic đó hoạt động liên tục.
- Chạy `vlib work` một lần lúc đầu, sau đó cứ sửa code xong thì chạy `vlog file.sv`.

Nếu muốn đối chiếu, bạn có thể xem file mẫu ở `labs/00_basics/press.sv`.

<details>
<summary>Máy bạn không có ModelSim? Hãy dùng công cụ miễn phí</summary>

Bạn có thể kiểm tra file bằng Icarus Verilog với lệnh dưới đây. Nếu không thấy thông báo nào hiện ra thì code không có lỗi:

```bash
iverilog -g2012 -o press.out press.sv
```

Với Icarus, bạn không cần chạy `vlib`.

</details>

Tiếp theo: [Cơ bản 2, mô phỏng bằng ModelSim](../../00_basics/02_modelsim.md)
