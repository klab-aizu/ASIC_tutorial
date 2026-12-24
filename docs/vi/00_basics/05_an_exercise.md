<!-- en: f80bd4f -->
# Cơ bản 5: cách làm một bài tập

Trong bài này, ta sẽ cùng làm trọn một bài tập từ đầu đến cuối. Mọi bài tập khác trong khóa học đều theo cùng một kiểu.

| | |
|---|---|
| Cần chuẩn bị | đã học [Cơ bản 1 đến 4](01_first_circuit.md) |
| Sẽ sửa | file `labs/00_basics/ex/stairs.sv` |
| Công cụ | ModelSim và Genus, thông qua các script |

## Một bài tập gồm những gì

Bài tập nào trong khóa học cũng có các phần sau:

- **Yêu cầu**: mô tả mạch cần làm, thường kèm một ví dụ.
- **File**: file bạn cần sửa. File này đã có sẵn, các chân đã đúng, và chỗ cần viết code được đánh dấu bằng `TODO`.
- **Chạy**: lệnh để kiểm tra bài làm.
- **Hoàn thành khi**: những gì bạn sẽ thấy nếu làm đúng.
- **Gợi ý** và **Lời giải**: được gập lại, bấm vào hình tam giác để mở.

Một số bài làm trên giấy. Những bài đó đều có ghi rõ.

## Đề bài

**Yêu cầu.** Đèn cầu thang có hai công tắc, `bottom` ở dưới và `top` ở trên. Gạt công tắc nào thì đèn cũng đổi trạng thái. Nói cách khác, đèn sáng khi có đúng một trong hai công tắc bằng 1.

| `bottom` | `top` | `light` |
|---|---|---|
| 0 | 0 | 0 |
| 1 | 0 | 1 |
| 0 | 1 | 1 |
| 1 | 1 | 0 |

**File:** `labs/00_basics/ex/stairs.sv`

**Chạy:** `scripts/sim.sh labs/00_basics/ex/stairs.sv`

**Hoàn thành khi** dòng cuối cùng là `RESULT: PASS`.

Ta làm từng bước.

## Bước 1: xem file

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
gedit labs/00_basics/ex/stairs.sv &
```

```systemverilog
module stairs (
  input  logic bottom,
  input  logic top,
  output logic light
);
  assign light = 0;   // TODO: replace the 0 by the right expression
endmodule
```

Các chân đã được cho sẵn. Bạn đừng đổi tên chúng, vì testbench dùng đúng những tên này. Việc của bạn nằm ở dòng có chữ `TODO`.

## Bước 2: chạy kiểm tra trước khi sửa

```bash
scripts/sim.sh labs/00_basics/ex/stairs.sv
```

```
ok     bottom 0  top 0  light 0
WRONG  bottom 1  top 0  light 0, expected 1
WRONG  bottom 0  top 1  light 0, expected 1
ok     bottom 1  top 1  light 0
RESULT: FAIL, 2 errors
```

Kết quả là sai, và đúng ra phải thế, vì ta đã làm gì đâu. Nhưng nhờ chạy thử, bạn biết chắc là lệnh hoạt động, và cũng thấy một bài kiểm tra bị trượt trông ra sao. Mỗi dòng cho biết đầu vào nào bị sai, mạch của bạn cho ra giá trị gì, và giá trị đúng là bao nhiêu.

## Bước 3: suy nghĩ rồi viết

Bạn so bảng chân trị với các phép toán trong [Cơ bản 3](03_the_language.md). Phép nào cho ra 1 khi hai bit khác nhau? Sửa lại dòng đó, lưu file rồi chạy lại đúng lệnh vừa rồi.

Nếu thấy dòng có chữ `Error` thì bạn đã gõ sai ở đâu đó, hãy xem số dòng. Nếu thấy `WRONG` thì code đúng cú pháp nhưng mạch làm sai việc. Bạn sửa và chạy lại cho đến khi dòng cuối là:

```
RESULT: PASS
```

<details>
<summary>Gợi ý</summary>

Đó là phép XOR.

</details>

<details>
<summary>Lời giải</summary>

```systemverilog
// labs/00_basics/ex/stairs.sv
module stairs (
  input  logic bottom,
  input  logic top,
  output logic light
);
  assign light = bottom ^ top;
endmodule
```

Viết `bottom != top` cũng ra đúng mạch này.

</details>

## Bước 4: tổng hợp

Không phải bài nào cũng yêu cầu bước này, nhưng làm thử lúc nào cũng có cái hay:

```bash
scripts/synth.sh labs/00_basics/ex/stairs.sv
```

Bạn sẽ nhận được bảng diện tích và độ trễ. Cột `FFs` phải bằng 0, vì mạch này không cần nhớ gì.

Một số bài có đặt giới hạn về diện tích và độ trễ, gọi là budget. Khi đó script in thêm một dòng `BUDGET: PASS` hoặc `BUDGET: FAIL`. Bài làm của bạn phải vừa chạy đúng, vừa nằm trong giới hạn.

## Bước 5: lưu bài làm

```bash
git add labs/00_basics/ex/stairs.sv
git commit -m "Basics 5: stairs"
```

Nếu Git trả lời `Please tell me who you are` thì nó đang cần một cái tên để ghi vào commit. Bạn khai báo một lần cho mỗi máy, rồi commit lại:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

Commit lưu file vào branch `my-work` của riêng bạn, chỉ nằm trên máy bạn. Sau này nếu lỡ làm hỏng và muốn quay về bản đã lưu gần nhất, bạn dùng:

```bash
git checkout labs/00_basics/ex/stairs.sv
```

Hãy cẩn thận, lệnh này xóa hết những thay đổi bạn chưa commit.

## Khi bị bí

1. Đọc lại thật chậm thông báo lỗi đầu tiên.
2. Xem dạng sóng: chạy lại lệnh `sim.sh` với `gui` ở cuối, bấm tab `Wave` rồi nhấn `f`.
3. Mở phần gợi ý.
4. Sau nửa tiếng vẫn chưa ra thì mở lời giải. Đọc xong hãy đóng lại, rồi tự viết theo trí nhớ.

Vậy là bạn đã sẵn sàng vào khóa học chính.

Tiếp theo: [Bài 1, không gian và thời gian](../01_hardware_thinking/01_space_and_time.md)
