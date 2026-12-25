<!-- en: 998f108 -->
# Bài 10: tìm lỗi

Học xong bài này, bạn có một phương pháp để tìm lỗi, và đã dùng nó cho năm lỗi khác nhau.

> **Trước khi bắt đầu:** mở terminal, gõ `cd ~/WORKSPACE/rtl_design`, rồi gõ `source scripts/setup/env.sh`. Tất cả lệnh trong bài đều chạy từ thư mục này. Code của bài nằm trong `labs/10_debugging/`, bạn nên mở sẵn trong trình soạn thảo để vừa đọc vừa xem.

Bạn sẽ mất nhiều thời gian tìm lỗi hơn là viết code. Chuyện đó bình thường. Người mới và kỹ sư lâu năm khác nhau chủ yếu ở chỗ: người mới sửa đại một chỗ rồi hy vọng, còn người kỹ sư đặt hết câu hỏi này đến câu hỏi khác, cho đến khi chỉ còn một câu trả lời.

## Thiết kế

`packet` nhận các byte và kiểm tra chúng. Byte đầu tiên cho biết phía sau có bao nhiêu byte dữ liệu, và byte cuối cùng là checksum (tổng kiểm tra):

![Độ dài, dữ liệu, checksum](../../02_time_and_state/images/packet_format.svg)

*Hình 1. Một gói. Checksum là tổng của các byte dữ liệu, cắt lấy tám bit.*

Mạch có ba trạng thái `LENGTH`, `DATA` và `CHECK`, một bộ đếm `left` cho biết còn thiếu bao nhiêu byte, và một tổng `sum`. Sau byte cuối cùng, `done` bằng 1 trong một chu kỳ, và `ok` cho biết checksum có đúng không.

Trong `labs/10_debugging/` có năm phiên bản, từ `packet_bug1.sv` đến `packet_bug5.sv`. Mỗi phiên bản có một lỗi. Chúng dùng chung testbench `tb_packet.sv`. Ta cùng làm phiên bản đầu tiên.

## 1. Đọc thông báo

Bạn chạy bài kiểm tra cho phiên bản đầu:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv
```

```
packet 2, from 91 to 151 ns, 2 data bytes, pauses up to 0: done came 1 times, ok = 0, expected 1
packet 4, from 231 to 281 ns, 1 data bytes, pauses up to 0: done came 1 times, ok = 0, expected 1
packet 5, from 281 to 401 ns, 5 data bytes, pauses up to 2: done came 1 times, ok = 0, expected 1
208 packets, 108 wrong
RESULT: FAIL
```

Khoan mở cửa sổ nào cả, bạn dừng lại một chút đã. Cái gì đang chạy đúng? Gói 1 ổn, gói 3 cũng ổn. `done` đến đúng lúc, vậy phần đếm đúng, và vấn đề nằm ở tổng. Gói 3 được cố ý gửi với checksum sai, nên kết quả mong đợi là `ok = 0`, và có thể nó chỉ đúng do tình cờ.

Tóm lại, gói đầu tiên đúng còn các gói sau sai. Có lẽ bạn đã đoán ra điều gì đó. Cứ giữ lấy ý nghĩ ấy, rồi kiểm tra xem có đúng không.

## 2. Đến chỗ sai đầu tiên

Lúc nào cũng xem lỗi đầu tiên, vì các lỗi sau có thể chỉ là hậu quả. Ở đây là gói 2, từ 91 đến 151 ns. Bạn chạy lại lệnh trên kèm `gui`:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv gui
```

Các tín hiệu cần xem đã có sẵn trong cửa sổ, vì thư mục bài học có kèm danh sách. Bạn làm như sau:

1. Bấm tab `Wave`.
2. Gõ `wave zoom range 0ns 160ns` vào `Transcript` rồi nhấn Enter.
3. Bấm vào `sum`, rồi nhấn Tab vài lần. Con trỏ nhảy từ lần thay đổi này sang lần kế tiếp, và cột `Msgs` hiện các giá trị.

(Với công cụ miễn phí, lệnh này mở GTKWave. Bạn kéo các tín hiệu từ danh sách vào cửa sổ.)

![Hai gói trong ModelSim](../../02_time_and_state/images/sum_not_cleared.png)

*Hình 2. Gói 1 và gói 2.*

## 3. Đi ngược lại

Ở 125 ns, `ok` thành 0, trong khi đáng ra phải là 1. Những tín hiệu nào quyết định điều đó? Trong code có dòng `ok <= (sum == in)`. Ở chu kỳ này, `in` là 252 còn `sum` là 148.

`in` có đúng không? Hai byte dữ liệu là 187 và 65, mà 187 + 65 = 252. Vậy đầu vào không có vấn đề, `sum` mới là thứ bị sai.

`sum` sai từ lúc nào? Bạn đi dần sang trái. Sau byte đầu tiên nó là 83, trong khi byte đó là 187. Vậy nó đã sai từ trước nữa: nó bắt đầu từ 152, và 152 + 187 - 256 = 83. Mà 152 chính là tổng của gói 1.

![Từ triệu chứng về nguyên nhân](../../02_time_and_state/images/trace_back.svg)

*Hình 3. Từ đầu ra bị sai, bạn tìm về tín hiệu làm nó sai, rồi lùi dần theo thời gian đến lúc tín hiệu đó còn đúng.*

Giờ thì bạn biết còn thiếu gì: không ai xóa `sum` khi bắt đầu gói mới. Reset đã xóa một lần, nên gói 1 mới đúng.

Cả phương pháp chỉ gồm hai câu hỏi, lặp đi lặp lại:

1. Tín hiệu này sai. Trong những tín hiệu tạo ra nó, tín hiệu nào sai?
2. Sai từ lúc nào?

Bạn dừng lại khi tìm được chỗ mà mọi đầu vào đều đúng nhưng đầu ra lại sai. Lỗi nằm ngay ở dòng đó. Không lúc nào bạn phải đoán mò.

## 4. Sửa lỗi và hiểu lỗi

```systemverilog
LENGTH: begin
  left  <= in;
  sum   <= 0;                              // this line was missing
  state <= (in == 0) ? CHECK : DATA;
end
```

Bạn mở `labs/10_debugging/packet_bug1.sv`, tìm trạng thái `LENGTH`, thêm dòng này vào rồi lưu. Sau đó chạy lại bài kiểm tra:

```bash
scripts/sim.sh labs/10_debugging/packet_bug1.sv
```

Kết quả phải kết thúc bằng `RESULT: PASS`. Nhưng vẫn chưa xong hẳn, bạn hãy hỏi thêm hai câu. Lỗi này có xuất hiện ở chỗ nào khác không? Mọi bộ cộng dồn trong thiết kế đều phải được xóa vào một lúc nào đó. Và vì sao trước đây không ai nhận ra? Ở đây, một bài kiểm tra chỉ có một gói sẽ báo đúng.

Nếu bạn sửa gì đó và lỗi biến mất, nhưng bạn không nói được vì sao, thì lỗi vẫn còn đó. Nó chỉ dời sang chỗ khác.

## Những đường màu đỏ

Với lỗi 5, thông báo trông khác hẳn:

```
packet 1, from 20 to 91 ns, 3 data bytes, pauses up to 0: done came 1 times, ok = x, expected 1
```

`x` nghĩa là chương trình mô phỏng không biết giá trị. ModelSim vẽ nó bằng màu đỏ. Lý do thường gặp là một thanh ghi chưa từng được ghi. Khi đã có một `x`, nó sẽ lan ra: `x + 187` là `x`, và `x == 252` cũng là `x`.

![sum và ok không xác định](../../02_time_and_state/images/unknown_sum.png)

*Hình 4. Lỗi 5. Trong suốt gói đầu tiên, `sum` không có giá trị, và `ok` cũng bị lây theo.*

Phương pháp vẫn như cũ. Bạn lần theo màu đỏ về tín hiệu đầu tiên không xác định trong khi mọi đầu vào của nó đều đã biết. `x` còn có thể đến từ đầu vào mà testbench quên nối, hoặc từ hai nguồn cùng lái một sợi dây.

Thấy `x` là tin tốt. Trên chip thật, ở đó sẽ có một giá trị ngẫu nhiên nào đó, và mạch chạy đúng chín ngày trong mười ngày. Chương trình mô phỏng thì cho bạn thấy vấn đề ngay ngày đầu. Đừng che nó đi bằng cách cho thanh ghi một giá trị ban đầu trong testbench.

## Những thói quen giúp tiết kiệm thời gian

- Rút bài kiểm tra bị sai xuống ngắn nhất có thể. Hai gói dễ đọc hơn 208 gói.
- Đưa trạng thái và các bộ đếm vào cửa sổ sóng trước tiên. Chúng cho biết máy đang nghĩ mình ở đâu.
- Lưu lại danh sách tín hiệu. `wave_packet.do` trong thư mục bài học là một danh sách như vậy, và `sim.sh` tự nạp nó.
- So với một trường hợp chạy đúng. Nếu độ dài 5 đúng mà độ dài 20 sai, hãy xem cả hai và tìm chỗ khác nhau đầu tiên.
- Ghi lại những gì bạn đã loại trừ. Sau một tiếng bạn sẽ không nhớ nổi.
- Kể lại vấn đề cho người khác nghe. Rất hay là đang nói nửa câu thì bạn tự tìm ra đáp án.

## Bài tập

Còn bốn phiên bản nữa của `packet`, mỗi phiên bản có một lỗi. Với mỗi cái, bạn làm như sau:

1. Chạy lệnh và đọc thông báo. Gói nào đúng, gói nào sai?
2. Mở dạng sóng bằng cách thêm `gui` vào lệnh. Bấm tab `Wave` và phóng to vào thời gian của gói sai đầu tiên.
3. Đi ngược lại bằng hai câu hỏi, cho đến khi tìm ra dòng có lỗi.
4. Ghi ra ba điều: tín hiệu sai đầu tiên, thời điểm và nguyên nhân.
5. Sửa file rồi chạy lại lệnh.

**Hoàn thành khi** cả bốn đều báo `RESULT: PASS`, và bạn giải thích được mỗi chỗ sửa bằng một câu.

### Bài tập 1: một giá trị không xác định

Bạn đã thấy hình của lỗi này ở Hình 4. `sum` đáng ra phải nhận giá trị đầu tiên ở đâu?

**File:** `labs/10_debugging/packet_bug5.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug5.sv
```

<details>
<summary>Lời giải</summary>

`sum` không có trong phần reset, và được xóa ở cuối gói thay vì ở đầu gói. Từ gói thứ hai trở đi, gói nào cũng có sẵn một tổng sạch, nhưng không ai dọn cho gói đầu tiên. Bạn xóa nó trong `LENGTH` bằng `sum <= 0;`, và cho cả vào phần reset.

</details>

### Bài tập 2: gói số 7

Sáu gói đầu đều đúng, còn từ gói 7 trở đi thì khoảng một nửa bị sai. Gói 7 có gì đặc biệt? Thông báo có cho bạn biết.

**File:** `labs/10_debugging/packet_bug2.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug2.sv
```

<details>
<summary>Gợi ý</summary>

Gói này có 0 byte dữ liệu. Sau byte độ dài, máy đáng ra phải sang trạng thái nào, và thực tế nó sang trạng thái nào? Sau đó bạn theo dõi `left`.

</details>

<details>
<summary>Lời giải</summary>

Gói 7 hoàn toàn không có dữ liệu. Máy vẫn sang `DATA` và tưởng checksum là byte dữ liệu đầu tiên. `left` đi từ 0 xuống thành 255, máy ngồi chờ thêm 255 byte nữa, nên các gói phía sau bị nuốt mất. Sau byte độ dài, máy phải hỏi:

```systemverilog
state <= (in == 0) ? CHECK : DATA;
```

0 là một độ dài hợp lệ, và đó chính là trường hợp người ta hay quên.

</details>

### Bài tập 3: gói ngắn thì đúng

Các gói 1 đến 5 có nhiều nhất 5 byte dữ liệu và đều đúng. Gói 6 là gói dài đầu tiên, và nó sai. (Các gói ngay sau nó sai lây vì máy đã bị lệch nhịp.) Bạn tìm xem gói dài khác gói ngắn ở chỗ nào, rồi dựa vào code để suy ra mạch chạy đúng đến độ dài bao nhiêu.

**File:** `labs/10_debugging/packet_bug3.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug3.sv
```

<details>
<summary>Gợi ý</summary>

Gói 6 có 20 byte dữ liệu. Bạn xem giá trị của `left` ngay sau byte độ dài.

</details>

<details>
<summary>Lời giải</summary>

Gói có tối đa 15 byte thì đúng, dài hơn thì sai. `left` được khai báo là `logic [3:0]`, nên độ dài 20 biến thành 4. Bạn đổi thành `logic [7:0]`.

Công cụ không ngăn bạn nhét tám bit vào bốn bit. Công cụ tổng hợp và công cụ lint có in cảnh báo, và đây là một trong số ít cảnh báo mà lúc nào bạn cũng nên đọc.

</details>

### Bài tập 4: khoảng nghỉ

Từ gói 1 đến gói 4, giữa các byte không có khoảng nghỉ nào, và chúng đều đúng.

**File:** `labs/10_debugging/packet_bug4.sv`

```bash
scripts/sim.sh labs/10_debugging/packet_bug4.sv
```

<details>
<summary>Gợi ý</summary>

Trong khoảng nghỉ, `in_valid` bằng 0, và testbench đặt số 238 lên `in`, một con số không mang ý nghĩa gì. Bạn xem thời điểm `ok` được quyết định trong gói 5. Lúc đó `in` bằng bao nhiêu?

</details>

<details>
<summary>Lời giải</summary>

Ở trạng thái `CHECK`, máy không chờ `in_valid` mà so luôn `sum` với bất cứ thứ gì đang có trên dây. Khi không có khoảng nghỉ thì checksum luôn có mặt sẵn, nên vẫn đúng. Điều kiện phải là `if (in_valid)`, không thêm gì khác.

</details>

### Đã sửa hết?

Bạn so các file của mình với phiên bản đúng:

<details>
<summary>Thiết kế đúng</summary>

```systemverilog
// labs/10_debugging/packet.sv
// Receives packets of bytes and checks them. The first byte is the number of data bytes, 0 to 255.
// Then the data bytes come, and then a checksum: the sum of all data bytes, without the carries.
// A byte counts when in_valid is 1. There can be pauses anywhere.
// done is 1 for one cycle after the checksum. In this cycle, ok says whether it was right.
module packet (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] in,
  output logic       done, ok
);
  typedef enum logic [1:0] {LENGTH, DATA, CHECK} state_t;
  state_t     state;
  logic [7:0] left;          // data bytes still to come
  logic [7:0] sum;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= LENGTH;
      left  <= 0;
      sum   <= 0;
      done  <= 0;
      ok    <= 0;
    end else begin
      done <= 0;
      if (in_valid)
        case (state)
          LENGTH: begin
            left  <= in;
            sum   <= 0;
            state <= (in == 0) ? CHECK : DATA;
          end
          DATA: begin
            sum  <= sum + in;
            left <= left - 1;
            if (left == 1) state <= CHECK;
          end
          default: begin
            done  <= 1;
            ok    <= (sum == in);
            state <= LENGTH;
          end
        endcase
    end
endmodule
```

</details>

## Ôn tập thiết kế: phần B

1. Một đồng nghiệp muốn tiết kiệm công suất nên dùng bộ đếm để tạo clock thứ hai cho nửa chạy chậm của thiết kế. Bạn nói gì? (7)
2. Phần logic giữa hai thanh ghi mất 3 ns. Clock có thể là 3 ns không? (6)
3. Một máy trạng thái cứ mỗi tuần lại treo một lần trong phòng lab, nhưng mô phỏng thì không bao giờ. Nêu hai thứ bạn sẽ xem xét. (8, 9)
4. Một testbench đã chạy một triệu phép thử ngẫu nhiên mà không có lỗi. Bạn hỏi thêm điều gì? (9)
5. Trong ba chu kỳ đầu, mô phỏng hiện `x` ở một đầu ra. Đó có phải là vấn đề không? (10)

<details>
<summary>Câu trả lời của chúng tôi</summary>

1. Dùng cùng một clock kèm tín hiệu cho phép. Clock lấy ra từ flip-flop sẽ đến lệch giờ so với clock chính, và mọi tín hiệu đi giữa hai nửa đều gặp nguy hiểm. Nếu mục đích là tiết kiệm công suất thì công cụ tổng hợp có thể tắt clock của những thanh ghi có tín hiệu cho phép, và làm việc này một cách an toàn.
2. Không. Flip-flop cần thêm khoảng 0.8 ns, và bạn cũng nên chừa một ít cho dây nối.
3. Thứ nhất là một đầu vào không theo nhịp clock, ví dụ nút bấm hoặc tín hiệu từ chip khác, đi thẳng vào logic trạng thái. Thứ hai là một trạng thái không ai nghĩ đến mà lại thiếu `default`. Cả hai đều không lộ ra khi mô phỏng, vì ở đó mọi đầu vào đều thay đổi gọn gàng ở cạnh xuống.
4. Hỏi xem nó kiểm tra những gì, có chủ động đi đến các trường hợp biên không, và có khả năng tìm ra những lỗi nào. Hãy thử vài mutant.
5. Còn tùy ai đọc đầu ra đó. Nếu có tín hiệu valid bằng 0 trong những chu kỳ này thì không sao. Nếu đó là tín hiệu điều khiển như `done` thì nó cần reset.

</details>

Tiếp theo: [Bài 11, datapath và bộ điều khiển](../03_building_blocks/01_datapath_control.md), bài đầu tiên của phần C
