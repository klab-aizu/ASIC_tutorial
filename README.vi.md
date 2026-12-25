<!-- en: 5e9b2e5 -->
# Hướng dẫn thiết kế ASIC: từ RTL đến GDSII trên SKY130

Cách đưa một con chip nhỏ từ code Verilog đến file layout, với PDK mở SkyWater SKY130.

Con chip là một UART, phía sau có 1 KB SRAM. Một chiếc PC gửi cho nó vài byte, và nó lưu lại hoặc đọc ra. Phần logic không nhiều, nên các công cụ chạy xong rất nhanh, và làm lại từ đầu cũng chẳng tốn mấy. SRAM là một khối có sẵn của OpenRAM. Bạn phải tự tay đặt nó, nối nguồn cho nó, và dây phải đi vòng quanh nó.

## Bắt đầu từ đâu

0. Cài đặt: [bạn sẽ làm gì](docs/vi/00_setup/01_what_you_will_build.md), [cho các công cụ chạy được](docs/vi/00_setup/02_environment.md), [PDK](docs/vi/00_setup/03_pdk.md), [một cell trong mọi loại file](docs/vi/00_setup/04_one_cell.md)
1. Mô phỏng RTL: [thiết kế](docs/vi/01_rtl_simulation/01_design.md), [chương trình mô phỏng hoạt động thế nào](docs/vi/01_rtl_simulation/02_how_simulation_works.md), [lần chạy đầu tiên trong ModelSim](docs/vi/01_rtl_simulation/03_first_run.md), [dạng sóng](docs/vi/01_rtl_simulation/04_waveforms.md), [tìm một lỗi](docs/vi/01_rtl_simulation/05_debugging.md), [viết testbench](docs/vi/01_rtl_simulation/06_write_a_testbench.md), [bài test đã đủ tốt chưa](docs/vi/01_rtl_simulation/07_is_the_test_good_enough.md)
2. Tổng hợp: [nó làm gì](docs/vi/02_synthesis/01_what_synthesis_does.md), [các constraint](docs/vi/02_synthesis/02_constraints.md), [từng bước một](docs/vi/02_synthesis/03_step_by_step.md), [đọc báo cáo timing](docs/vi/02_synthesis/04_read_timing.md), [chạy nhanh được đến đâu](docs/vi/02_synthesis/05_clock_speed.md), [những lỗi hay gặp](docs/vi/02_synthesis/06_mistakes.md)
3. Place and route: [đọc thiết kế vào](docs/vi/03_place_and_route/01_import.md), [floorplan](docs/vi/03_place_and_route/02_floorplan.md), [nguồn](docs/vi/03_place_and_route/03_power.md), [đặt cell](docs/vi/03_place_and_route/04_placement.md), [cây clock](docs/vi/03_place_and_route/05_clock_tree.md), [đi dây](docs/vi/03_place_and_route/06_routing.md), [kiểm tra kết quả](docs/vi/03_place_and_route/07_check.md), [các thí nghiệm](docs/vi/03_place_and_route/08_experiments.md)
4. Kiểm chứng: [mô phỏng ở mức cổng](docs/vi/04_verification/01_gate_simulation.md), [bên trong file GDS](docs/vi/04_verification/02_inside_the_gds.md), [quy tắc thiết kế](docs/vi/04_verification/03_drc.md), [thực hành: lỗi DRC](docs/vi/04_verification/04_drc_lab.md), [LVS](docs/vi/04_verification/05_lvs.md), [thực hành: lỗi LVS](docs/vi/04_verification/06_lvs_lab.md)
5. Timing và công suất: [buổi đầu với PrimeTime](docs/vi/05_timing_power/01_first_session.md), [mọi thứ đã được kiểm tra chưa](docs/vi/05_timing_power/02_is_everything_checked.md), [corner và khoảng dự phòng](docs/vi/05_timing_power/03_corners_and_margins.md), [thực hành: sửa một lỗi timing](docs/vi/05_timing_power/04_fix_a_violation.md), [công suất đi đâu](docs/vi/05_timing_power/05_power.md), [thực hành: tiết kiệm công suất](docs/vi/05_timing_power/06_save_power.md)
6. I/O pad: [pad làm gì](docs/vi/06_io_pads/01_what_a_pad_does.md), [dùng một pad](docs/vi/06_io_pads/02_use_a_pad.md), [thực hành: dựng một cạnh của vòng pad](docs/vi/06_io_pads/03_build_one_side.md), [khép kín vòng pad](docs/vi/06_io_pads/04_close_the_ring.md), [nối với lõi](docs/vi/06_io_pads/05_connect_the_core.md), [kiểm tra con chip](docs/vi/06_io_pads/06_check_the_chip.md)

Những từ chuyên môn giữ nguyên tiếng Anh được giải thích trong [bảng thuật ngữ](docs/vi/GLOSSARY.md).

## Chạy thử nhanh

```bash
git clone -b sky130-in-depth https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
cp scripts/setup/site.example.sh scripts/setup/site.sh   # edit this one, see the setup guide
scripts/setup/get_pdk.sh
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

Gần cuối phải hiện ra `RESULT: PASS`.

Code Verilog nằm trong `design/`, các bài hướng dẫn nằm trong `docs/`, còn `scripts/` có một thư mục cho mỗi công cụ. Các công cụ ghi kết quả vào `work/`. Git bỏ qua thư mục này, và bạn xóa nó lúc nào cũng được.

## Đóng góp

Các hình vẽ và các nhãn trên ảnh chụp màn hình được tạo bằng script. [docs/figures](docs/figures/README.md) giải thích cách sửa hoặc dịch chúng.

Bản tiếng Việt nằm trong `docs/vi`. Sửa nội dung thì sửa bản tiếng Anh trước, rồi chạy `python scripts/lib/check_translation.py` để biết bài dịch nào không còn khớp.

Repository này là công khai. Đừng đưa file PDK, log của công cụ và thiết lập licence vào đây. `.gitignore` chặn được phần lớn, nhưng hãy xem `git status` trước khi commit.
