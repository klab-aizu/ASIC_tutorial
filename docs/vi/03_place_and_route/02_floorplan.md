<!-- en: 6813ce7 -->
# Floorplan

Trong bài này, bạn chọn kích thước con chip và đặt RAM. Hai quyết định này ảnh hưởng đến mọi thứ về sau, và nếu quyết định sai thì không bước nào sau đó sửa được.

## Phải lớn cỡ nào

Hãy cộng những gì phải nằm vừa bên trong:

- RAM: 479.78 x 397.5 um, khoảng 190,700 micron vuông
- tất cả các cell của ta: khoảng 6,000 micron vuông

RAM lớn gấp 30 lần phần logic, nên hình dạng của nó quyết định kích thước. Ta lấy lõi 560 x 480 um. Như vậy còn một dải khoảng 80 um ở bên trái và bên dưới RAM.

```tcl
floorPlan -site unithd -s 560 480 16 16 16 16
```

Bốn số 16 là khoảng cách từ lõi đến mép chip, và ring nguồn sẽ nằm ở đó. Nhấn `f` trong cửa sổ để xem trọn con chip.

Utilization cho biết đã dùng bao nhiêu phần chỗ trống. Nếu tính tất cả, nó là (190,700 + 6,000) / 268,800 = 73%. Với phần logic, bạn chỉ nên tính vùng mà cell đứng được. Trừ các vùng bị chặn quanh RAM thì còn 61,600 micron vuông, và các cell lấp 10% trong số đó. Thiết kế thông thường nhắm đến 60 đến 80%, vì bộ đi dây cũng cần chỗ. Của ta trống như vậy chỉ vì có RAM.

## Đặt RAM

Trước khi gõ một vị trí, hãy xem các chân của RAM nằm ở đâu. Các bit của `dout0` và `din0` nằm ở cạnh dưới. Phần logic nói chuyện với chúng nên ở gần, nên RAM nằm ở trên và logic nằm bên dưới nó.

```tcl
placeInstance u_ram 80 95 R0 -fixed
addHaloToBlock 8 8 8 8 u_ram
```

`R0` nghĩa là không xoay. `-fixed` ngăn các bước sau dời nó đi. Halo là một viền rộng 8 um mà không cell nào được đứng vào, để dây đến được các chân.

![Floorplan của ta với các kích thước](../../03_place_and_route/images/floorplan_dims.svg)

*Hình 1. Kích thước của floorplan tính bằng micrometer. Halo gạch chéo quanh RAM không có cell nào. Ring nguồn nằm giữa lõi và mép chip.*

```tcl
editPin -pin {clk rst_n rxd txd} -side Left -layer met3 -spreadType center -spacing 20 -fixedPin 1 -snap TRACK
```

Lệnh này đặt bốn chân của ta ở cạnh trái. Chúng nằm trên met3 vì đó là lớp ngang, mà một dây đi vào từ bên trái thì chạy ngang.

![Floorplan với RAM và các hàng cell còn trống](../../03_place_and_route/images/floorplan.png)

Bức ảnh này cho thấy floorplan đã xong. Những ô vuông nhỏ màu vàng ở mép RAM là các chân của nó. Dải màu đỏ là halo, còn các đường xám là các hàng. Dùng các ô chọn ở bên phải để ẩn hiện từng thứ.

Bấm chọn RAM rồi nhấn `q`. Cửa sổ mở ra liệt kê vị trí, hướng và các chân của nó. Bạn làm được như vậy với mọi đối tượng.

## End cap và tap cell

```tcl
addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
```

Các transistor nằm trong các well, và well nào cũng phải được nối với nguồn. Để tiết kiệm chỗ, cell của SKY130 không tự làm việc đó. Tap cell làm thay cho mọi hàng xóm của nó, nên trong mỗi hàng, cứ cách đều một khoảng phải có một cái. Thiếu chúng, một well có thể bị thả nổi, và một xung ngắn có thể mở ra một lối ký sinh từ nguồn xuống đất (latch-up). Nó có thể phá hủy con chip.

![Cách sắp xếp các tap cell, và mặt cắt qua một cái](../../03_place_and_route/images/tap_cells.svg)

*Hình 2. (a) Các tap cell tạo thành bàn cờ, và các end cap khép kín các hàng. (b) Mặt cắt: các contact của tap nối đế với `VGND` và nối N-well với `VPWR`.*

Các end cap khép kín hai đầu của mỗi hàng, để cell thật cuối cùng cũng có một hàng xóm đàng hoàng.

Hãy phóng to vài hàng bên dưới RAM. Các tap cell tạo thành bàn cờ, cứ hai hàng lại lệch nhau một lần.

Sau mỗi bước, hãy lưu lại:

```tcl
saveDesign db/1_floorplan.enc
```

Muốn làm tiếp từ đây vào hôm khác, hãy mở Innovus trong cùng thư mục rồi gõ `restoreDesign db/1_floorplan.enc.dat uart_sram`. Innovus chỉ cho phép làm vậy một lần trong mỗi phiên.

## Bài tập

1. Bạn cũng có thể đặt RAM ở dưới cùng, tại `80 20`. Bạn đoán dây sẽ thế nào?
2. Một thiết kế có 50,000 micron vuông cell và không có RAM. Để utilization là 70% thì một lõi hình vuông phải lớn cỡ nào?
3. Nếu halo bằng 0 thì chuyện gì sẽ hỏng?

<details>
<summary>Lời giải</summary>

1. Các chân sẽ quay về mép dưới của chip, còn phần logic lại nằm ở phía bên kia. Mọi dây sẽ phải đi vòng quanh RAM hoặc băng qua nó. [Bài 8](08_experiments.md) có các con số.
2. 50,000 / 0.7 = 71,400 micron vuông, tức khoảng 267 x 267 um.
3. Các cell có thể đứng ngay sát chân RAM, và bộ đi dây không còn chỗ để đến được các chân.

</details>

Tiếp theo: [nguồn](03_power.md)
