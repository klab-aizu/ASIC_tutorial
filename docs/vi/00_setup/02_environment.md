<!-- en: 717ed58 -->
# Cho các công cụ chạy được

Học xong bài này, mọi công cụ đều khởi động được trong terminal của bạn, và bạn biết phải xem ở đâu khi có cái không chạy.

## Bạn cần gì

| Công cụ | Phiên bản chúng tôi dùng | Chương |
|---|---|---|
| ModelSim | SE 2020.2 | 1, 4, 5, 6 |
| Genus | 23.14 | 2, 5, 6 |
| Innovus | 23.14 | 3, 5, 6 |
| PrimeTime và Library Compiler | 2019.12 | 5, 6 |
| Magic, Netgen, KLayout | 8.3.465, từ conda, 0.30.14 | 4, 6 |

Bốn công cụ đầu là phần mềm thương mại, và phòng lab của bạn phải có licence. Ba công cụ cuối miễn phí, [chương 4](../04_verification/02_inside_the_gds.md) hướng dẫn cách cài. Máy của chúng tôi chạy CentOS 7.9.

Bạn cũng cần một màn hình để hiện các cửa sổ. Nếu công cụ nằm trên server, hãy dùng VNC, hoặc đăng nhập bằng `ssh -X`. Với layout, VNC nhanh hơn nhiều, và nó vẫn chạy tiếp khi mạng bị ngắt.

## Lấy các file về

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b sky130-in-depth https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
```

| Thư mục | Có gì bên trong |
|---|---|
| `docs/` | các bài hướng dẫn |
| `design/` | code Verilog, testbench và constraint |
| `scripts/` | mỗi công cụ một thư mục |
| `work/` | mọi thứ các công cụ ghi ra. Bạn xóa nó lúc nào cũng được. |

## Terminal tìm một chương trình thế nào

Khi bạn gõ `innovus`, shell tìm trong một danh sách thư mục. Danh sách này là một biến tên là `PATH`:

```bash
echo $PATH
which innovus
```

`which` in ra chỗ nó tìm thấy chương trình. Nếu không thấy gì thì thư mục của công cụ chưa có trong danh sách.

Mỗi lần khởi động, công cụ còn xin phép một licence server. Một biến khác cho nó biết server đó ở đâu, ví dụ `CDS_LIC_FILE=port@server` cho Cadence.

## Thiết lập của bạn

Cả hai thứ trên ở phòng lab nào cũng khác nhau, nên chúng nằm trong một file của riêng bạn. Hãy chép file mẫu rồi mở nó ra:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

Nếu phòng lab của bạn có một script thiết lập sẵn mọi công cụ EDA, `site.sh` chỉ cần một dòng:

```bash
source /path/to/cad_setup.sh
```

Người quản lý server sẽ cho bạn biết đường dẫn. Nếu không có script như vậy, hãy tự đặt đường dẫn và licence server như trong file mẫu.

Git bỏ qua `site.sh`. Repository này là công khai, mà địa chỉ của licence server thì không nên nằm trên internet.

## Nạp thiết lập

```bash
source scripts/setup/env.sh
```

Hãy làm việc này trong mỗi terminal mới. `source` chạy file ngay trong shell hiện tại của bạn, nên các biến được giữ lại. Nếu dùng `bash scripts/setup/env.sh`, chúng sẽ mất ngay khi script kết thúc.

**Mọi lệnh trong các bài đều bắt đầu ở thư mục gốc của repository.** Trong vài bài, bạn vào một thư mục bên dưới `work/`. Nếu sau đó một script báo `No such file or directory`, hãy gõ `cd $TUT_ROOT` để quay lại.

`env.sh` nạp `site.sh` của bạn và đặt vài biến mà mọi script khác đều dùng:

![site.sh và env.sh chuẩn bị terminal cho các công cụ](../../00_setup/images/environment.svg)

*Hình 1. `site.sh` giữ thiết lập của phòng lab bạn, `env.sh` thì ai cũng dùng như nhau. Cả hai cùng đặt các biến mà các script cần.*

| Biến | Trỏ đến |
|---|---|
| `TUT_ROOT` | repository này |
| `PDK` | các file của công nghệ, xem bài sau |
| `SC`, `SRAM`, `IO` | các cell chuẩn, RAM và pad bên trong PDK |

## Kiểm tra tất cả

```bash
scripts/setup/check.sh
```

Nó in một dòng cho mỗi thứ mà khóa học cần. Lúc này có bốn thư viện bị đánh dấu `MISS`. Bạn sẽ [tải chúng ở bài sau](03_pdk.md). Magic, Netgen và KLayout có thể ghi `later`, như vậy vẫn ổn cho đến chương 4.

Một công cụ có thể đã cài mà vẫn không khởi động được, vì không lấy được licence. Lệnh sau mất khoảng 20 giây và khởi động thử từng công cụ:

```bash
scripts/setup/check.sh licence
```

## Nếu có gì không chạy

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| `command not found` | thư mục chưa có trong `PATH` | xem lại đường dẫn trong `site.sh`, rồi source `env.sh` lần nữa |
| `Run: source scripts/setup/env.sh` | terminal mới | làm như nó nói |
| một thông báo về licence | sai server, hoặc mọi licence đang có người dùng | xem lại biến, hoặc hỏi xem ai đang dùng công cụ |
| `cannot open display` | không có màn hình | dùng VNC hoặc `ssh -X`, rồi xem `echo $DISPLAY` |
| `Permission denied` với một script | nó chưa có quyền chạy | `chmod +x` kèm tên script |
| một script dừng lại và nêu tên một file log | công cụ thất bại | chạy `grep -i error` trên log đó, và bắt đầu từ lỗi đầu tiên |

Dòng cuối là thói quen hữu ích nhất trong cả khóa học. Một sai lầm thường kéo theo cả trăm thông báo, và chỉ thông báo đầu tiên cho biết chuyện gì đã xảy ra.

Trên một server dùng chung, hãy đóng cửa sổ ModelSim, Genus và Innovus khi bạn nghỉ. Một cửa sổ để không vẫn giữ một licence.

## Bài tập

1. Chạy `source scripts/setup/env.sh`, rồi `echo $PDK`. Mở terminal thứ hai và chỉ chạy lệnh `echo`. Bạn thấy gì, và vì sao?
2. `which genus` và `which python` tìm ra những chương trình nào? Chúng có đến từ cùng một chỗ không?

<details>
<summary>Lời giải</summary>

1. Terminal thứ hai in ra một dòng trống. Mỗi terminal có các biến của riêng nó.
2. `genus` nằm trong thư mục công cụ của phòng lab, còn `python` là một phần của Linux, thường ở `/usr/bin`. Nếu `python` ở chỗ khác thì một trong các script thiết lập đã đặt phiên bản của nó lên trước. Điều đó có thể làm hỏng những chương trình khác.

</details>

Tiếp theo: [PDK](03_pdk.md)
