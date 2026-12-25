<!-- en: 73158c4 -->
# Thiết kế backend chuyên sâu: từ netlist đến layout

Khóa học dành cho người đã viết được Verilog nhưng chưa từng làm layout. Bạn lấy một netlist, biến nó thành layout bằng Cadence Innovus, rồi kiểm tra cho đến khi nó có thể gửi đi nhà máy. Bạn còn tự tay vẽ hai cổng, từng transistor một, vì sau đó bạn mới thật sự hiểu các công cụ kiểm tra đang nói gì.

Khóa này tiếp nối nhánh [`rtl-design-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth). Bạn không cần các file của khóa đó: cả hai netlist đều có sẵn ở đây.

Công nghệ là SKY130, một công nghệ 130 nm mở. Mọi thứ bạn cần từ nhà máy đều miễn phí.

## Bạn sẽ làm được gì

- định kích thước một khối, đặt RAM, và dựng lưới nguồn
- chạy từng bước đặt cell, dựng cây clock và đi dây, biết rõ mỗi lệnh làm gì
- đọc báo cáo timing và sửa lỗi setup, hold
- tự tay vẽ một cell chuẩn rồi kiểm tra nó
- tìm và sửa lỗi DRC, và tìm ra nguyên nhân khi LVS không khớp
- kiểm tra layout hoàn chỉnh ở nhiều corner bằng PrimeTime

## Các bài học diễn ra thế nào

Mỗi bài mất 1 đến 2 giờ. Bạn chạy một thứ, nhìn kết quả, rồi giải thích nó. Có ba điều lặp đi lặp lại:

- **Đoán trước.** Hãy viết dự đoán ra trước khi chạy lệnh. Đoán sai dạy bạn nhiều hơn đoán đúng.
- **Làm hỏng nó.** Nhiều bài tập đưa cho bạn một layout có lỗi, hoặc bảo bạn tự tạo ra lỗi. Đọc báo cáo là kỹ năng quan trọng nhất của nghề này.
- **Lời giải được gập lại.** Hãy thử trước rồi mới bấm mở ra.

Mọi con số trong bài đều lấy từ những lần chạy của chúng tôi. Số của bạn có thể hơi khác, vì chỉ một thay đổi nhỏ trong công cụ cũng dẫn đến cách đặt cell khác.

## Bắt đầu

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b backend-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git backend_design
```

Sau đó làm theo [hướng dẫn cài đặt](docs/vi/00_setup/01_setup.md). Bài đó chỉ cách cài các công cụ miễn phí, và cách cho các script biết công cụ Cadence và Synopsys của bạn nằm ở đâu.

## Các bài học

### A. Cơ bản

1. [Từ các cổng đến layout](docs/vi/01_basics/01_from_gates_to_layout.md): chạy cả quy trình một lần rồi xem kết quả
2. [Các file](docs/vi/01_basics/02_the_files.md): LEF, Liberty, SDC, và bên trong chúng có gì
3. [Innovus](docs/vi/01_basics/03_innovus.md): cửa sổ, cơ sở dữ liệu, và bốn bộ đầu vào bị hỏng
4. [Bên trong một cell](docs/vi/01_basics/04_inside_a_cell.md): tìm các transistor trong một cổng đảo

### B. Floorplan và nguồn

5. [Kích thước và chân](docs/vi/02_floorplan/01_size.md): khối nhỏ được đến đâu?
6. [Đặt RAM](docs/vi/02_floorplan/02_placing_the_rams.md): xoay sai một lần, dây dài gấp ba
7. [Halo và tap](docs/vi/02_floorplan/03_halo_and_taps.md): khoảng trống quanh RAM, và những cell không có chức năng
8. [Lưới nguồn](docs/vi/02_floorplan/04_power_grid.md): ring, stripe và rail
9. [Sụt áp](docs/vi/02_floorplan/05_voltage_drop.md): lưới có đủ khỏe không?

### C. Đặt cell và clock

10. [Đặt cell](docs/vi/03_place_and_clock/01_placement.md): dây ngắn và những chỗ đông đúc
11. [Timing](docs/vi/03_place_and_clock/02_timing.md): đọc báo cáo và tìm cổng yếu
12. [Cây clock](docs/vi/03_place_and_clock/03_clock_tree.md): có cây và không có cây
13. [Skew có ích](docs/vi/03_place_and_clock/04_useful_skew.md): mượn thời gian của hàng xóm
14. [Hold](docs/vi/03_place_and_clock/05_hold.md): lỗi mà clock chậm hơn cũng không sửa được

### D. Đi dây

15. [Đi dây](docs/vi/04_routing/01_routing.md): theo một sợi dây, làm đứt nó, rồi sửa lại
16. [Nhiễu xuyên âm](docs/vi/04_routing/02_crosstalk.md): những sợi dây làm phiền nhau
17. [Hiệu ứng antenna](docs/vi/04_routing/03_antenna.md): một sợi dây có thể phá hỏng transistor thế nào
18. [Sửa nhỏ vào phút cuối](docs/vi/04_routing/04_eco.md): sửa một layout đã hoàn chỉnh

### E. Vẽ và quy tắc thiết kế

19. [Vẽ một cổng đảo](docs/vi/05_drc/01_draw_a_cell.md): vẽ bằng tay, sau đó tự vẽ một cổng NAND
20. [Các quy tắc](docs/vi/05_drc/02_rules.md): tám họ quy tắc, và một bản vẽ có sáu lỗi
21. [DRC cho cả chip](docs/vi/05_drc/03_drc_chip.md): tìm tám lỗi được giấu sẵn
22. [Mật độ và fill](docs/vi/05_drc/04_density.md): quá ít kim loại cũng là lỗi

### F. LVS

23. [LVS cho một cell nhỏ](docs/vi/06_lvs/01_lvs_small.md): năm cổng đảo bị lỗi
24. [LVS cho cả chip](docs/vi/06_lvs/02_lvs_chip.md): netlist, hộp đen, và những cái bẫy hay gặp
25. [Năm con chip bị lỗi](docs/vi/06_lvs/03_lvs_labs.md): hở mạch, chập mạch, và ba lỗi khác

### G. Dự án

26. [Khối của riêng bạn](docs/vi/07_project/01_your_block.md): bộ đọc chữ số của khóa RTL, bắt đầu từ netlist
27. [Làm đến khi sạch lỗi](docs/vi/07_project/02_until_clean.md): sửa timing và chạy mọi phép kiểm tra
28. [Lần kiểm tra timing cuối cùng](docs/vi/07_project/03_signoff.md): PrimeTime ở ba corner, và danh sách phải xem trước khi bàn giao

## Bạn cần gì

| Công cụ | Dùng cho |
|---|---|
| Cadence Innovus | phần lớn các bài |
| Magic, Netgen, KLayout | vẽ, DRC, LVS. Chúng miễn phí. |
| Synopsys PrimeTime và Library Compiler | bài 28 |

Không có license nào, bạn vẫn học được các bài 4, 19, 20 và 23, vì chúng chỉ dùng công cụ miễn phí.

Khóa này kiểm tra quy tắc thiết kế bằng Magic. Các công ty dùng Calibre hoặc một chương trình tương tự, cùng file quy tắc của nhà máy. Cách làm việc thì giống nhau, và các lỗi cũng vậy.

I/O pad không nằm trong khóa này. Chương 6 của nhánh [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) chỉ cách dựng một vòng pad.

## Các thư mục

| Thư mục | Bên trong có gì |
|---|---|
| `docs/` | các bài học, hình ảnh, và mã nguồn của các [hình vẽ](docs/figures/README.md) |
| `design/` | hai netlist `dot4` và `reader` cùng các constraint |
| `labs/` | file cho các bài tập |
| `scripts/` | các lệnh của khóa học, và các bước của quy trình trong `scripts/flow` |
| `work/` | kết quả của các công cụ. Git bỏ qua thư mục này. |

Bản tiếng Việt nằm trong `docs/vi`. Sửa nội dung thì sửa bản tiếng Anh trước, rồi chạy `python scripts/lib/check_translation.py` để biết bài dịch nào không còn khớp.
