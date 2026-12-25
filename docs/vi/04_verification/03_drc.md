<!-- en: 6813ce7 -->
# Quy tắc thiết kế

Học xong bài này, bạn biết các quy tắc thiết kế thường gặp phòng ngừa điều gì, và chạy được DRC rồi đánh giá xem có nên tin kết quả không.

DRC (design rule check) so các hình vẽ với quy tắc của công nghệ. Innovus đã kiểm tra dây của chính nó rồi. Ở đây ta kiểm tra file GDS, kể cả các transistor bên trong cell.

## Vì sao có quy tắc

Nhà máy in các hình lên wafer bằng ánh sáng rồi khắc. Kết quả không bao giờ đúng y như bạn vẽ. Mỗi quy tắc chừa chỗ cho một loại sai lệch:

| Quy tắc | Ví dụ trong SKY130 | Nếu vi phạm |
|---|---|---|
| độ rộng nhỏ nhất | met2: 0.14 µm | dây có thể đứt |
| khoảng cách nhỏ nhất | met3: 0.30 µm | hai dây có thể chạm nhau |
| kim loại bao quanh via | met2 quanh via2: 0.04 µm, và 0.085 µm ở hai phía | via trượt khỏi dây khi các lớp lệch nhau một chút |
| diện tích nhỏ nhất | met2: 0.0676 µm² | mảnh nhỏ có thể bong ra trong lúc khắc |
| khoảng cách giữa các N-well | 1.27 µm | dòng điện có thể chạy từ well này sang well kia |

![Năm quy tắc dưới dạng hình vẽ](../../04_verification/images/drc_rules.svg)

*Hình 1. Năm quy tắc thiết kế, kích thước tính bằng micrometer: (a) độ rộng, (b) khoảng cách, (c) phần kim loại bao quanh một via, (d) diện tích, (e) khoảng cách giữa các N-well.*

Một layout vi phạm quy tắc chưa chắc đã hỏng. Nhưng nhà máy không hứa hẹn gì cho nó, và thường sẽ không nhận.

Danh sách đầy đủ nằm trong [tài liệu của SKY130](https://skywater-pdk.readthedocs.io/en/main/rules/periphery.html). Các quy tắc có tên như `met2.1`, và các công cụ in ra những tên này.

## Chạy thử

```bash
scripts/verify/run_drc.sh
```

```
DRC_TOTAL 0
```

Nó mất khoảng mười giây. Script làm ba việc:

1. `strip_ram.py` làm rỗng RAM trong một bản sao của file GDS.
2. Magic đọc bản sao đó, kiểm tra mọi quy tắc và ghi `work/drc/drc.rpt`.
3. `markers.py` chuyển báo cáo thành `drc.lyrdb`, một danh sách lỗi mà KLayout mở được.

## Vì sao bỏ RAM ra ngoài

Nếu để cả RAM, Magic báo khoảng 2.8 triệu lỗi. Các ô nhớ SRAM được vẽ sát hơn mức quy tắc bình thường cho phép, và nhà máy có quy tắc riêng cho chúng.

Như vậy, kết quả này không nói gì về phần bên trong RAM. Ở chỗ đó ta trông cậy vào những người đã làm ra nó. Khi bạn bỏ thứ gì ra khỏi một phép kiểm tra, lúc nào cũng hãy ghi lại.

## Không có lỗi, hay chẳng kiểm tra gì

DRC đọc một file trống cũng báo 0 lỗi. Trước khi tin một kết quả sạch, hãy chắc chắn rằng công cụ tìm được lỗi trong chính file đó. [Bài sau](04_drc_lab.md) làm việc này với năm lỗi.

## Bài tập

1. Một dây trên met2 rộng 0.14 µm. Nó phải dài ít nhất bao nhiêu để đạt quy tắc diện tích?
2. Bộ đi dây của ta đã đặt hàng nghìn via mà không có lỗi nào. Nó biết các quy tắc từ đâu?
3. DRC có tìm ra một sợi dây dừng lại cách chân cần đến 1 µm không?

<details>
<summary>Lời giải</summary>

1. 0.0676 / 0.14 = 0.483 µm.
2. Từ file LEF công nghệ. Nó chứa các quy tắc về độ rộng, khoảng cách, diện tích và via cho các lớp kim loại. Nó không có quy tắc cho well và transistor, vì bộ đi dây không bao giờ vẽ những thứ đó.
3. Không. Một sợi dây quá ngắn không vi phạm quy tắc nào về hình. Bạn cần LVS cho việc này.

</details>

Tiếp theo: [tìm năm lỗi DRC](04_drc_lab.md)
