<!-- en: e60cc9f -->
# Bài 22: Mật độ và fill

Học xong bài này, bạn biết vì sao một layout có thể có quá ít kim loại, và biết lấp những chỗ trống mà không làm mạch chậm đi.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Quá ít kim loại cũng là lỗi

Sau mỗi lớp kim loại, nhà máy đánh bóng bề mặt wafer cho đến khi phẳng. Kim loại và oxide không cứng như nhau. Chỗ nhiều kim loại bị mài đi một lượng khác với chỗ không có kim loại.

![Đánh bóng khi có và không có fill](../../05_drc/images/density.svg)

*Hình 1. (a) Không có fill, bề mặt lõm xuống giữa các dây. (b) Có những mảnh kim loại nhỏ ở giữa, bề mặt vẫn phẳng.*

Nếu bề mặt không phẳng thì lớp tiếp theo cũng không phẳng, và sau năm lớp các sai lệch cộng dồn lại. Vì vậy có một quy tắc: trong SKY130, `li1` và `met1` đến `met4` nên phủ 35 đến 60% diện tích, còn `met5` thì 45 đến 76%.

Người ta không chỉ kiểm tra điều này cho cả con chip. Một khung cửa sổ trượt trên layout theo từng bước nhỏ, và vị trí nào cũng được đo:

![Một khung cửa sổ trượt trên layout](../../05_drc/images/windows.svg)

*Hình 2. Giá trị trung bình có thể ổn trong khi một phần của layout lại trống.*

## 2. Đo thử

```bash
density.sh first
```

```
block 567 x 982 um
layer   all %  lowest % highest %   rule (whole block)
li1      13.8       3.0      45.8   35 to 60: too little
met1     16.8       3.0      53.3   35 to 60: too little
met2     12.9       0.3      56.8   35 to 60: too little
met3      4.7       0.0      13.1   35 to 60: too little
met4      6.5       0.0      13.3   35 to 60: too little
met5      9.0       5.9      12.4   45 to 76: too little
```

Cột thứ hai là cả khối. Hai cột tiếp theo là khung trống nhất và khung đầy nhất.

> **Đoán trước:** `drc.sh first` báo 0. Vì sao không ai phàn nàn gì?

<details>
<summary>Trả lời</summary>

Script chỉ kiểm tra các quy tắc về hình. Mật độ là quy tắc cho cả con chip, mà khối của ta chỉ là một phần của chip. Khi khối được đặt lên một con chip, các hàng xóm cũng được tính vào. Vì vậy phép kiểm tra này thường làm ở tận cuối cùng, với một bộ quy tắc riêng.

</details>

## 3. Lấp những chỗ trống

Thiết lập `FILL=yes` thêm các mảnh kim loại ở bước 7. Chúng không nối với gì cả.

```bash
pnr.sh run fill from=first:6 FILL=yes
density.sh fill
```

```
block 572 x 991 um
layer   all %  lowest % highest %   rule (whole block)
li1      13.6       2.4      45.7   35 to 60: too little
met1     24.1       3.3      53.3   35 to 60: too little
met2     27.5       0.5      56.8   35 to 60: too little
met3     19.3       0.0      41.4   35 to 60: too little
met4     17.9       0.0      39.8   35 to 60: too little
met5     45.3      42.5      48.1   45 to 76: ok
```

Các lệnh nằm trong `scripts/flow/7_finish.tcl`:

```tcl
setMetalFill -layer met1 -windowSize 100 100 -windowStep 50 50 -minDensity 40 -preferredDensity 45 -maxDensity 60 \
  -minWidth 1.0 -maxWidth 5 -minLength 1.0 -maxLength 10 -gapSpacing 0.3 -activeSpacing 0.6
addMetalFill -layer {met1 met2 met3 met4 met5} -timingAware sta -slackThreshold 0.2
```

`activeSpacing` là khoảng cách đến một dây thật. Nó lớn gấp đôi khoảng cách giữa hai mảnh fill, vì mảnh nào nằm cạnh dây cũng làm tăng điện dung. `timingAware` giữ fill tránh xa các net của những đường chậm.

Hãy xem thử:

```bash
pnr.sh open fill
```

![Fill giữa các dây](../../05_drc/images/fill.png)

*Hình 3. Fill trong kênh. Những hình chữ nhật không nối với gì là fill. Tên các cell là do Innovus đặt.*

So cả timing nữa:

```bash
pnr.sh table first fill
```

Slack setup đi từ 0.070 xuống 0.064 ns, slack hold từ 0.118 lên 0.122 ns. Chẳng đáng gì. Hãy chạy cả `drc.sh fill`: fill cũng phải theo những quy tắc như dây. Chúng tôi được 0.

## 4. Vì sao vẫn quá ít?

Giờ `met5` đã ổn. Các lớp khác có nhiều hơn trước, nhưng vẫn chưa đủ.

> **Đoán trước:** phần nào của khối không nhận được chút fill nào?

<details>
<summary>Trả lời</summary>

Các RAM. Chúng chiếm ba phần tư diện tích, và file LEF của RAM nói rằng `met1` đến `met4` ở đó bị chặn. Innovus không được thêm gì vào bên trong. Phía trên chúng, `met5` thì trống, và vì vậy chỉ có `met5` đạt mục tiêu.

Tuy vậy không phải con số thấp nào cũng là thật. Bên trong RAM có những lớp ít kim loại hơn mức quy tắc muốn. Những người thiết kế RAM phải lo việc này, và nhà máy thường có quy tắc mật độ riêng cho bộ nhớ.

</details>

## Bài tập: fill tốn cái gì?

**Yêu cầu.** Tìm xem chuyện gì xảy ra nếu fill đến gần dây hơn và không để ý đến timing.

**Quy tắc.** Trong `7_finish.tcl`, đặt `-activeSpacing` bằng đúng giá trị của `-gapSpacing` và bỏ `-timingAware sta -slackThreshold 0.2`. Không đổi gì khác.

**Trước khi chạy, hãy đoán:** slack thay đổi bao nhiêu ps? Xem lại bảng điện dung ở bài 16.

**File:** `scripts/flow/7_finish.tcl`. Làm xong, khôi phục nó bằng `git checkout scripts/flow/7_finish.tcl`.

**Chạy.**

```bash
pnr.sh run fillnear from=first:6 FILL=yes
pnr.sh table first fill fillnear
density.sh fillnear
```

**Hoàn thành khi** bạn nói được mình sẽ dùng cách nào trong hai cách, và vì sao.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
fill                 0.064     0.122    77.045  53475.3600    1619      0
fillnear             0.033     0.122    77.045  53475.3600    1619      0
```

So với layout không có fill, slack mất 37 ps thay vì 6 ps. Còn `met1` tăng từ 24.1 lên 27.9%, `met2` từ 27.5 lên 28.4%, các lớp khác tăng khoảng 1% hoặc ít hơn. Vậy bạn trả giá gấp sáu lần để được thêm rất ít kim loại. Phiên bản đầu tốt hơn.

</details>

## Cần nhớ

- Quá ít kim loại gây khó cho việc đánh bóng, nên có cả giới hạn dưới.
- Fill được thêm vào cuối cùng. Nó làm tăng điện dung, vậy hãy để nó xa các net nguy cấp.
- Thêm fill xong, hãy kiểm tra lại timing và DRC.

Tiếp theo: [Bài 23, LVS cho một cell nhỏ](../06_lvs/01_lvs_small.md)
