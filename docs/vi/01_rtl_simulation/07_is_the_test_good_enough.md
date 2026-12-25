<!-- en: 717ed58 -->
# Bài test đã đủ tốt chưa

Học xong bài này, bạn đo được một testbench đã kiểm tra những gì, và biết con số đó không nói cho bạn điều gì.

## Đo coverage

ModelSim ghi lại được những phần nào của thiết kế đã được dùng đến:

```bash
cd $TUT_ROOT
scripts/sim/run_coverage.sh
```

`work/sim_cov/summary.txt` có một bảng cho mỗi module. Đây là bảng của `mem_ctrl`:

```
    Enabled Coverage              Bins      Hits    Misses  Coverage
    Branches                        33        31         2    93.93%
    Conditions                       8         6         2    75.00%
    FSM States                       8         8         0   100.00%
    FSM Transitions                 21        11        10    52.38%
    Statements                      43        43         0   100.00%
    Toggles                        162       162         0   100.00%
```

| Loại | Trả lời câu hỏi |
|---|---|
| Statements | Dòng nào cũng đã được thực hiện chưa? |
| Branches | Mỗi `if` và `case` đã đi hết mọi ngả chưa? |
| Conditions | Mỗi phần của một điều kiện đã ít nhất một lần quyết định kết quả chưa? |
| FSM | Đã qua mọi trạng thái, và mọi lần chuyển giữa các trạng thái chưa? |
| Toggles | Bit nào cũng đã đi từ 0 lên 1 rồi trở lại chưa? |

100% statement trông thật đẹp, nhưng mới chỉ có một nửa số lần chuyển trạng thái được kiểm tra.

## Xem còn thiếu gì

`missed.txt` liệt kê mọi chỗ bị bỏ sót. Bạn cũng có thể mở kết quả trong ModelSim:

```bash
scripts/sim/run_coverage.sh gui
```

ModelSim vẽ được các trạng thái của bộ điều khiển:

```tcl
fsm view cov:/tb_uart_sram/dut/u_ctrl/state
```

![Các trạng thái của mem_ctrl, những lần chuyển chưa kiểm tra có màu đỏ](../../01_rtl_simulation/images/coverage.png)

Con số sau mỗi trạng thái cho biết nó đã được đi qua bao nhiêu lần, các con số trên mũi tên cho biết mỗi lần chuyển đã xảy ra bao nhiêu lần. Các mũi tên đỏ có số đếm bằng 0. Bạn có thể phóng to để đọc. Với các module khác, hãy bấm đúp vào một mục trong cửa sổ FSM List (`view fsmlist`).

Với mỗi chỗ sót, hãy quyết định xem bài test còn yếu hay trường hợp đó không thể xảy ra:

`cnt[9]` không bao giờ thay đổi trong `uart_rx` và `uart_tx`. Bộ đếm có 10 bit nhưng dừng ở 433, mà 9 bit đã đếm được đến 511. Vậy bit trên cùng không thể thay đổi. Bài test thì ổn, còn ta đã tìm ra trong mỗi module một flip-flop không cần đến.

"All False" bị thiếu trong các lệnh `case`. Đó sẽ là một trạng thái không có trong danh sách, mà mọi trạng thái đều đã có ở đó. Chuyện này không thể xảy ra.

`WDATA -> SEND` trong `mem_ctrl` là một lỗ hổng thật. Bộ điều khiển đi sang đó khi một byte hỏng đến giữa chừng một lần ghi. Bài test của ta chỉ làm hỏng byte đầu của một lệnh. `ADDR -> SEND` cũng vậy.

`ACCESS -> SEND` và `WAIT -> SEND` không thể xảy ra. Chúng cần một byte hỏng đến đúng vào chu kỳ này, nhưng byte cuối vừa mới kết thúc, và byte tiếp theo phải mất hàng nghìn chu kỳ.

Hai điều kiện còn thiếu nằm ở dòng 54, `if (!tx_busy && !tx_start)`. Lần nào bộ điều khiển đến đó thì bộ phát cũng đang rảnh, nên nó không bao giờ phải chờ. Phép kiểm tra này chỉ là phòng xa.

Vài lần chuyển về `IDLE` cũng bị thiếu. Chúng ứng với một lần reset giữa chừng một lệnh, điều mà ta cũng chưa kiểm tra.

## Bịt một lỗ hổng

Thêm đoạn này vào `design/tb/tb_uart_sram.v`, bên dưới dòng `send("R", 0); expect_byte("?");` ở gần cuối:

```verilog
    send("W", 1); send(8'h10, 1); send(8'hAA, 0); expect_byte("?");   // damaged byte inside a write
```

Chạy lại coverage. Bài test phải đạt với 174 byte, và `WDATA -> SEND` đã biến mất khỏi `missed.txt`. Để trở về bản gốc, gõ `git checkout design/tb`.

## Coverage không cho thấy điều gì

Coverage đếm những gì đã được thực hiện. Nó không biết có ai kiểm tra kết quả hay không. Bộ nhận ở [bài tìm lỗi](05_debugging.md) cũng đạt đủ statement coverage, còn lỗi của nó thì phụ thuộc vào tốc độ của PC, thứ không nằm trong dòng code nào.

Vậy hãy hỏi cả câu ngược lại: bài test có nhận ra một lỗi không? Script sau cài từng lỗi một vào thiết kế rồi chạy bài test:

![Làm hỏng thiết kế, chạy bài test, và chờ nó thất bại](../../01_rtl_simulation/images/mutation.svg)

*Hình 1. Một bài test tốt thì đạt với thiết kế đúng và thất bại khi có lỗi. Nếu có lỗi mà nó vẫn đạt thì bài test có lỗ hổng.*

```bash
scripts/sim/run_mutation.sh
```

```
never_writes: RESULT: FAIL (152 errors)
no_stop_check: RESULT: FAIL (1 errors)
byte_order: RESULT: FAIL (114 errors)
address_bit: RESULT: FAIL (1 errors)
```

Cả bốn đều phải thất bại. Thứ tự có thể thay đổi, vì chúng chạy cùng lúc.

`address_bit` để hở bit địa chỉ cao nhất của RAM, nên địa chỉ `00` và `80` là cùng một từ. Phiên bản đầu của testbench chúng tôi đã in `PASS` cho lỗi này. Nó có dùng cả hai địa chỉ, nhưng lần nào cũng đọc lại một địa chỉ rồi mới ghi địa chỉ kia. Chúng tôi sửa bằng cách đọc lại mọi từ một lần nữa ở cuối:

```verilog
for (i = 0; i < 256; i = i + 1) if (used[i]) read(i[7:0]);
```

Đến lúc đó, một trong hai từ đã đè lên từ kia, và 1 trong 173 byte trả về bị sai.

## Danh sách kiểm tra cho bài test của bạn

1. Bài test tự quyết định xem nó có đạt không.
2. Nó thất bại khi bạn làm hỏng thiết kế.
3. Statement và branch gần 100%, và bạn giải thích được mọi chỗ sót.
4. Các giới hạn đã được kiểm tra: địa chỉ đầu và cuối, toàn số 0, toàn số 1.
5. Đầu vào sai cũng được kiểm tra, và thiết kế hồi phục được sau đó.
6. Timing từ bên ngoài có thay đổi, như trong thực tế.

## Bài tập

1. Thêm một bài test cho `ADDR -> SEND`.
2. Thêm một lần reset giữa chừng một lần ghi. Con chip phải làm gì với lệnh tiếp theo?
3. Nghĩ ra một lỗi mà bài test của ta không tìm thấy, cài nó vào, rồi cải thiện bài test cho đến khi tìm ra. Nếu bạn tìm được một lỗi mà chúng tôi nên sửa, xin hãy mở một issue.

<details>
<summary>Lời giải</summary>

1. `send("R", 1); send(8'h10, 0); expect_byte("?");`
2. Con chip phải quên lần ghi dở dang và trả lời lệnh tiếp theo như bình thường. Lưu ý rằng `rxd` phải bằng 1 khi reset kết thúc, nếu không bộ nhận sẽ tưởng đó là một start bit.

   ```verilog
   send("W", 1); send(8'h20, 1); send(8'hAA, 1);        // an unfinished write
   rst_n = 0; #(5*TCK) rst_n = 1; #(5*TCK);
   read(8'h00);                                         // works as usual
   ```

</details>

Tiếp theo: [bước tổng hợp làm gì](../02_synthesis/01_what_synthesis_does.md)
