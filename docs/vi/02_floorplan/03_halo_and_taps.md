<!-- en: d4c3920 -->
# Bài 7: Khoảng trống quanh RAM, và những cell không có chức năng

Học xong bài này, bạn biết cách giữ cho một vùng được trống, và biết hai loại cell chẳng làm gì cả nhưng không thể bỏ đi.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Vì sao cần khoảng trống?

Mép của RAM là chỗ đông đúc. RAM của ta có 74 chân tín hiệu xếp thành hàng ở cạnh dưới (70 chân của cổng 0 và 4 chân của cổng 1), và chân nào cũng có một sợi dây đi đến. Nếu các cổng đứng ngay trước mặt chân, dây của chính chúng cũng cần đúng chỗ đó.

![Vùng trước mặt một RAM](../../02_floorplan/images/halo.svg)

*Hình 1. Halo không cho cell nào đến gần. Ở vùng mềm phía sau nó, chỉ được lấp một phần diện tích.*

Có ba công cụ cho việc này:

| Công cụ | Làm gì | Khi nào |
|---|---|---|
| halo | không cell nào được đứng trong khoảng cách này | luôn dùng quanh RAM |
| soft blockage | chỉ được lấp một số phần trăm nhất định của vùng | trước mặt nhiều chân, trong các kênh hẹp |
| hard blockage | không cell nào được vào vùng này | cho những vùng mà người khác cần |

Quy trình của ta đặt halo 8 um bằng lệnh này:

```tcl
addHaloToBlock 8 8 8 8 u_ram_w
```

Bốn số là trái, dưới, phải và trên. Halo thuộc về RAM và di chuyển theo nó. Blockage là một cái khung nằm ở chỗ cố định.

## 2. Những cell chẳng làm gì

Mở lại floorplan rồi phóng to đầu bên trái của vài hàng:

```bash
pnr.sh run size to=2
pnr.sh open size
```

![Tap cell trong các hàng](../../02_floorplan/images/taps.png)

*Hình 2. Mép dưới của kênh. Các tap cell đứng thành cột đều đặn. Các end cap nằm xa hơn về hai bên.*

Chưa có cổng nào, vậy mà đã có 3370 cell.

![Tap cell](../../02_floorplan/images/tap_cells.svg)

*Hình 3. (a) Tap cell lệch nhau từ hàng này sang hàng kia. (b) Bên trong: một contact xuống tấm wafer và một contact xuống N-well.*

**Tap cell** chỉ chứa mối nối giữa tấm wafer, N-well và nguồn. Ở bài 4, bạn đã thấy các cổng không có mối nối này. Quy tắc của nhà máy nói rằng mọi transistor phải có một tap trong vòng 15 um. Nếu xa quá, điện áp của tấm wafer bên dưới transistor có thể trôi đi, và trong trường hợp xấu, một dòng điện lớn bắt đầu chạy mà không bao giờ dừng. Hiện tượng này gọi là *latch-up*, và nó phá hỏng con chip.

**End cap** khép lại một hàng. Nhà máy không muốn có transistor nằm sát mép N-well, nơi các hình không đều đặn như ở giữa. Ta dùng một cell nhỏ chỉ chứa một tụ điện.

```tcl
addEndCap -preCap sky130_fd_sc_hd__decap_3 -postCap sky130_fd_sc_hd__decap_3 -prefix ENDCAP
addWellTap -cell sky130_fd_sc_hd__tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
```

> **Đoán trước:** hai tap trong cùng một hàng cách nhau 26 um, nên một cổng ở giữa cách mỗi tap 13 um. Vì sao ta còn dịch chúng đi ở mỗi hàng thứ hai (`-checkerBoard`)?

<details>
<summary>Trả lời</summary>

Hai hàng cạnh nhau dùng chung N-well hoặc chung một phần tấm wafer. Nhờ dịch đi, một cổng nằm xa tap trong hàng của mình lại có một tap ở gần trong hàng bên cạnh. Vậy là cùng số tap mà phủ được diện tích tốt hơn.

</details>

Hãy đếm chúng bằng lệnh trong Innovus, rồi đóng lại:

```tcl
llength [dbGet -e top.insts.name WELLTAP* -p]
llength [dbGet -e top.insts.name ENDCAP* -p]
exit
```

Bạn phải được 2052 tap và 1318 end cap.

Cả hai loại đều phải đặt trước các cổng, vì chúng cần chỗ cố định. Hàng nào bị cắt cũng phải có chúng: gặp RAM, một hàng dừng lại rồi bắt đầu tiếp ở phía bên kia, nên hai bên RAM đều có end cap.

## Bài tập 1: không có halo

**Yêu cầu.** Chạy quy trình không có halo, rồi chạy lần nữa với một vùng mềm 50% trước mặt các chân.

**Trước khi chạy, hãy đoán:** có lỗi DRC không? Dây sẽ dài hơn hay ngắn hơn?

**Chạy.**

```bash
pnr.sh run halo0 HALO=0
pnr.sh run soft from=first:1 BLOCKAGE=50
pnr.sh table first halo0 soft
```

`from=first:1` lấy kết quả bước 1 của lần chạy `first` rồi làm tiếp từ đó. Cách này tiết kiệm thời gian khi thiết lập bạn đổi chưa được dùng ở các bước trước.

**Hoàn thành khi** bạn nói được halo của ta có đáng chỗ nó chiếm không.

<details>
<summary>Lời giải</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
halo0                0.064     0.141    77.015  50259.0850    1599      0
soft                 0.059     0.146    77.030  52992.0400    1605      0
```

Cả ba đều sạch, và khi không có halo, dây còn ngắn hơn 6%, vì các cổng đứng được gần chân RAM hơn. Slack chênh nhau nhiều nhất 11 ps, chẳng nói lên điều gì. Vậy với khối này, halo không đáng bao nhiêu. Kênh thì rộng, và các cổng chỉ lấp khoảng một phần tư (bài 5).

Halo là một khoản bảo hiểm. Nó có ích khi kênh đầy, khi có nhiều hơn một tín hiệu cho mỗi chân phải rẽ ở mép RAM, hoặc khi khối bên cạnh có well của mình nằm sát mép. Phần lớn các nhóm dùng nó ở mọi nơi, vì mất vài um vẫn rẻ hơn phải sửa trong tuần cuối cùng.

</details>

## Bài tập 2: quên tap

**Yêu cầu.** Tìm xem ai nhận ra khi không có tap cell.

**Quy tắc.** Chỉ tắt dòng `addWellTap`, và sau đó bật lại. Chạy mọi bước và mọi phép kiểm tra.

**Trước khi làm, hãy đoán:** trong ba thứ này, thứ nào sẽ phàn nàn: Innovus, DRC, hay LVS?

**File:** `scripts/flow/2_floorplan.tcl`. Đặt `#` trước dòng `addWellTap`, và xóa nó đi sau khi làm xong bài tập. (`git diff` cho biết bạn có quên gì không.)

**Chạy.**

```bash
pnr.sh run notap
drc.sh notap
lvs.sh notap
git checkout scripts/flow/2_floorplan.tcl
```

**Hoàn thành khi** bạn biết trong chuyện này có thể tin công cụ nào.

<details>
<summary>Lời giải</summary>

- **Innovus** không nói gì. Không lỗi DRC, không lỗi antenna, timing sạch. Nó không biết là cần có tap.
- **DRC** báo 36,719 dấu lỗi:

  ```
  18565	N-diff distance to P-tap must be < 15.0um (LU.2)
  17794	P-diff distance to N-tap must be < 15.0um (LU.3)
  360	All nwells must contain metal-connected N+ taps (nwell.4)
  DRC_TOTAL 36719
  ```

- **LVS** nói `Netlists do not match`. Layout có 2320 net thay vì 1990. 330 net dôi ra là các well: không có tap thì mỗi mảnh N-well thành một net riêng, không nối với `VPWR`.

Vậy Innovus có thể hoàn toàn hài lòng với một con chip sẽ tự phá hủy chính nó. Đó là lý do người ta kiểm tra bằng những chương trình khác.

</details>

## Cần nhớ

- Đặt halo quanh mọi RAM. Đặt vùng mềm ở nơi nhiều dây cần chỗ.
- Tap cell và end cap được đặt trước tiên và không bao giờ bị dời.
- Có những quy tắc mà chỉ công cụ nhìn vào bên trong cell mới thấy.

Tiếp theo: [Bài 8, lưới nguồn](04_power_grid.md)
