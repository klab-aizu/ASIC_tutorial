<!-- en: d4c3920 -->
# Cài đặt

Làm xong hướng dẫn này, mọi công cụ đều khởi động được từ terminal của bạn, và các file của nhà máy đã nằm trên ổ đĩa. Bạn cần khoảng một giờ, phần lớn là để tải về.

## Bạn cần gì

| Công cụ | Phiên bản chúng tôi dùng | Để làm gì |
|---|---|---|
| Innovus | 23.14 | bài 1 đến 18, 26 đến 28 |
| PrimeTime và Library Compiler | 2019.12 | bài 28 |
| Magic, Netgen, KLayout | 8.3.465, từ conda, 0.30.14 | bài 4 và bài 19 đến 28 |

Innovus, PrimeTime và Library Compiler là phần mềm thương mại, phòng lab của bạn phải có license. Ba công cụ còn lại miễn phí. Nếu bạn chỉ muốn học vẽ layout và kiểm tra nó, các bài 4, 19, 20 và 23 chỉ cần công cụ miễn phí.

Máy của chúng tôi chạy CentOS 7.9. Bạn cũng cần một màn hình để mở các cửa sổ. Nếu công cụ nằm trên server, hãy dùng VNC, hoặc đăng nhập bằng `ssh -X`. Với layout thì VNC nhanh hơn nhiều, và nó vẫn chạy tiếp khi bạn bị mất kết nối.

## 1. Lấy các file của khóa học

Gõ các dòng này vào terminal:

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b backend-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git backend_design
cd backend_design
```

| Thư mục | Bên trong có gì |
|---|---|
| `docs/` | các bài học |
| `design/` | hai mạch mà ta sẽ biến thành layout |
| `labs/` | file cho các bài tập |
| `scripts/` | mọi thứ bạn sẽ chạy |
| `work/` | mọi thứ các công cụ ghi ra. Bạn xóa nó lúc nào cũng được. |

## 2. Cài các công cụ miễn phí

Conda cài được cả ba mà không cần quyền quản trị. Nếu máy bạn chưa có lệnh `conda`, hãy cài [Miniconda](https://docs.conda.io) trước, việc này cũng không cần quyền quản trị. Cài các công cụ mất 5 đến 10 phút:

```bash
conda create -p ~/WORKSPACE/eda_tools/sky130 --override-channels -c litex-hub -c conda-forge magic netgen klayout
```

## 3. Cho các script biết công cụ của bạn ở đâu

Đường dẫn và địa chỉ license server ở mỗi phòng lab một khác, nên chúng nằm trong một file riêng của bạn. Chép file mẫu rồi mở nó bằng trình soạn thảo:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
gedit scripts/setup/site.sh
```

Nếu phòng lab của bạn có một script thiết lập sẵn mọi công cụ EDA, hai dòng là đủ:

```bash
source /path/to/cad_setup.sh
export PATH=$PATH:~/WORKSPACE/eda_tools/sky130/bin
```

Nếu không, hãy làm theo các ghi chú trong file mẫu. Dòng thứ hai đặt các công cụ miễn phí ở cuối `PATH`, để bản Python mà conda cài kèm không thay thế bản Python mà các công cụ khác của bạn đang dùng.

Git bỏ qua `site.sh`. Repository này là công khai, và địa chỉ của license server thì không nên có trên internet.

## 4. Nạp các thiết lập

```bash
source scripts/setup/env.sh
```

Hãy làm việc này trong mỗi terminal mới, từ thư mục `backend_design`. File này đặt vài biến mà mọi script đều dùng:

| Biến | Trỏ đến |
|---|---|
| `TUT_ROOT` | repository này |
| `PDK` | các file của nhà máy |
| `SC`, `SRAM` | các cell chuẩn và các RAM trong đó |

Lúc này nó báo là không tìm thấy PDK. Đó là việc tiếp theo.

## 5. Tải PDK

*PDK* (process design kit) là mọi thứ nhà máy cho khách hàng biết: các cell, độ trễ của chúng, các lớp, và các quy tắc thiết kế. SKY130 là một PDK mở. Nó thuộc về một công nghệ có transistor 130 nm, và ai cũng tải được:

```bash
scripts/setup/get_pdk.sh
```

Nó cần khoảng 2 GB trong `~/WORKSPACE/pdk/sky130`. Nếu bạn đã học khóa RTL hoặc khóa SKY130 thì bạn có nó rồi, và script sẽ báo như vậy.

File timing của RAM có một con số mà không sợi dây thật nào đáp ứng nổi. Script thứ hai ghi một bản đã sửa vào `work/lib`:

```bash
scripts/setup/make_ram_lib.sh
```

Con số đó là thời gian lên dài nhất mà RAM chấp nhận ở đầu vào. File ghi 0.04 ns. Các cell của SKY130 không thể kéo một sợi dây nhanh đến thế, trong khi các bảng trong cùng file đó lại đi xa hơn nhiều, nên ta cho phép 0.5 ns.

## 6. Kiểm tra tất cả

```bash
scripts/setup/check.sh
```

Bạn phải thấy như sau:

```
ok     innovus            place and route
ok     pt_shell           timing, session 28
ok     lc_shell           timing libraries, session 28
ok     magic              layout and DRC
ok     netgen             LVS
ok     klayout            layout
ok     python3            small scripts
ok     sky130_fd_sc_hd    PDK library
ok     sky130_sram_macros PDK library
ok     sky130_fd_pr       PDK library
ok     RAM timing         library prepared
ok     display            windows can open
ok     disk               217 GB free
Everything is ready.
```

Một công cụ có thể có mặt mà vẫn không khởi động được, vì không lấy được license. Lệnh này khởi động thử Innovus và PrimeTime một lần:

```bash
scripts/setup/check.sh licence
```

## Nếu có gì đó không chạy

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `Run: source scripts/setup/env.sh` | bạn mở terminal mới | làm đúng như nó nói |
| `MISS innovus` | thư mục chưa có trong `PATH` | kiểm tra đường dẫn trong `site.sh`, rồi source lại `env.sh` |
| `MISS display` | không có màn hình | dùng VNC hoặc `ssh -X`, rồi xem `echo $DISPLAY` |
| thông báo về license | sai server, hoặc mọi license đều đang được dùng | kiểm tra biến, hoặc hỏi xem ai đang dùng công cụ |
| `Permission denied` với một script | nó chưa có quyền chạy | `chmod +x` cùng tên script |

Trên server dùng chung, hãy đóng Innovus khi bạn nghỉ. Một cửa sổ để không vẫn giữ một license.

Tiếp theo: [Bài 1, từ các cổng đến layout](../01_basics/01_from_gates_to_layout.md)
