<!-- en: 717ed58 -->
# PDK

Học xong bài này, trên ổ đĩa của bạn có các file của một công nghệ sản xuất thật, và bạn biết công cụ nào dùng file nào.

PDK là viết tắt của process design kit. Đó là bản mô tả công nghệ của nhà máy: các transistor, các cell làm sẵn, và những quy tắc cho layout. Với phần lớn công nghệ, bạn phải ký hợp đồng thì mới được xem. SKY130 là mã nguồn mở, nên một script tải được nó về:

```bash
scripts/setup/get_pdk.sh
```

Phần tải về khoảng 280 MB, giải nén ra 1.9 GB trong `~/WORKSPACE/pdk/sky130`. Muốn để nó ở ổ đĩa khác, hãy đặt `PDK_ROOT` trong `site.sh` trước. Nếu script dừng vì thiếu `zstd`, lệnh `conda install zstd` chạy được mà không cần quyền admin.

Source lại môi trường rồi kiểm tra:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/setup/check.sh
```

Giờ bốn thư viện phải ghi `ok`.

## Bên trong có gì

```bash
ls $PDK $PDK/libs.ref $PDK/libs.tech
```

`libs.ref` chứa các thư viện, tức là những thứ bạn dùng để xây dựng:

| Thư viện | Có gì bên trong |
|---|---|
| `sky130_fd_sc_hd` | 428 cell chuẩn. `hd` là viết tắt của high density (mật độ cao). |
| `sky130_sram_macros` | các khối RAM làm sẵn |
| `sky130_fd_io` | các pad cho chương 6 |
| `sky130_fd_pr` | các transistor tạo nên tất cả những thứ trên |

`libs.tech` chứa thiết lập và quy tắc cho từng công cụ, ví dụ quy tắc DRC cho Magic và màu các lớp cho KLayout.

Cái tên `sky130` ghép từ công ty SkyWater và 130 nm, xấp xỉ chiều dài của transistor nhỏ nhất. Đây là một công nghệ cũ, được dùng lần đầu khoảng năm 2001. Nhiều con chip đến nay vẫn được làm bằng những công nghệ như vậy, vì chúng rẻ và người ta đã hiểu rất rõ.

## Cùng một cell trong nhiều file

```bash
ls $PDK/libs.ref/sky130_fd_sc_hd
```

Mỗi thư mục mô tả cùng 428 cell đó, nhưng cho một công cụ khác:

![Một cell, sáu file, và các công cụ đọc chúng](../../00_setup/images/pdk_files.svg)

*Hình 1. Cùng một cell được mô tả trong sáu file, mỗi file cho một mục đích.*

| Thư mục | Nói gì về cell | Ai đọc |
|---|---|---|
| `lib` | độ trễ, công suất, kích thước | Genus, Innovus, PrimeTime |
| `lef` | đường viền và vị trí các chân | Genus, Innovus |
| `techlef` | các lớp kim loại và quy tắc của chúng | Genus, Innovus |
| `verilog` | cell làm gì | ModelSim |
| `gds` | mọi hình vẽ | layout cuối cùng, DRC |
| `spice` | các transistor | LVS |

Bài sau xem một cell trong tất cả các file này.

## Các corner

```bash
ls $PDK/libs.ref/sky130_fd_sc_hd/lib
```

Có 18 file, tất cả đều cho cùng những cell đó. Một con chip chạy nhanh hơn hay chậm hơn tùy vào chất lượng wafer, nhiệt độ và điện áp nguồn. Một tổ hợp của ba thứ này là một corner, và nhìn tên là biết đó là corner nào:

![Ba corner ta dùng](../../00_setup/images/corners.svg)

*Hình 2. Ba corner trên mặt phẳng nhiệt độ và điện áp. Từ góc trên trái xuống góc dưới phải, cell nào cũng chậm dần.*

`sky130_fd_sc_hd__ss_100C_1v60.lib` là transistor chậm, 100 °C, 1.60 V.

| Corner | Dùng cho |
|---|---|
| `ss_100C_1v60` | kiểm tra setup: nó có còn đủ nhanh không? |
| `ff_n40C_1v95` | kiểm tra hold: nó có quá nhanh không? |
| `tt_025C_1v80` | công suất, và những gì bạn đo được trên bàn |

Dấu trừ được viết là `n`, nên `n40C` là -40 °C.

## Một chỗ thiếu trong dữ liệu của ta

RAM `sky130_sram_1kbyte_1rw1r_32x256_8` chỉ có một corner: điển hình, 1.8 V, 25 °C. (Trong thư mục còn có những file có chữ `FF` và `SS` trong tên. Chúng thuộc về một RAM khác, `sram_1rw1r_32_256_8_sky130`.) Khi ta kiểm tra corner chậm, phần logic chậm đi còn RAM thì không, nên kết quả đẹp hơn sự thật. Trước khi đem sản xuất thật, phải có người đo và mô tả RAM ở các corner còn lại.

Bạn sẽ gặp lại chỗ thiếu này ở chương 2 và chương 5. Khi bắt đầu làm việc với một thư viện mới, lúc nào cũng hãy xem nó có những corner nào.

## Bài tập

1. `sky130_fd_sc_hd__ff_100C_1v95.lib` nghĩa là gì? Đây là corner có dòng rò lớn nhất. Vì sao?
2. Trong các thư mục ở trên, Genus không cần những cái nào, và vì sao?
3. Có bao nhiêu cell chuẩn có chữ "nand" trong tên? Dùng `grep -c "^MACRO.*nand"` trên file trong `lef`.

<details>
<summary>Lời giải</summary>

1. Transistor nhanh, 100 °C, 1.95 V. Transistor nhanh không bao giờ tắt hẳn, và nhiệt làm chuyện này tệ hơn.
2. `gds`, `spice` và `verilog`. Genus chọn cell theo chức năng, độ trễ và kích thước, mà tất cả đều có trong file `.lib`. Nó còn đọc `lef` và `techlef` để ước lượng chiều dài dây.
3. 22, có 2, 3 hoặc 4 đầu vào, với vài độ khỏe khác nhau, và một số có một đầu vào bị đảo.

</details>

Tiếp theo: [một cell trong mọi loại file](04_one_cell.md)
