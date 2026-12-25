<!-- en: 6813ce7 -->
# Đặt cell

Học xong bài này, bạn đánh giá được một cách đặt cell có tốt không, trước khi tốn thời gian cho clock và dây.

```tcl
place_opt_design
```

Lệnh này mất khoảng một phút. Trước hết Innovus rải các cell sao cho những cell nối với nhau ở gần nhau. Rồi nó dời chúng vào các hàng, và cải thiện timing bằng cách đổi kích thước cell và thêm buffer.

Các stripe nguồn che mất các cell. Bỏ chọn ô `V` của Net và Power ở bên phải để ẩn chúng, rồi phóng to vùng bên dưới RAM.

![Các cell đã được đặt](../../03_place_and_route/images/placed.png)

Gần như mọi cell đều nằm ngay bên dưới RAM, gần các chân dữ liệu của nó. Không ai bảo Innovus làm vậy. Mục tiêu là dây ngắn, còn các chân RAM thì cố định.

Bấm vào một cell rồi nhấn `q` để xem tên. Muốn xem một module nằm ở đâu, hãy chọn nó theo tên:

```tcl
deselectAll
selectInst u_tx/*
```

![Các cell của bộ phát, màu trắng](../../03_place_and_route/images/placed_tx.png)

Các đường màu xanh cho thấy những cell được chọn nối đến đâu. Bó dây bên trái đi đến các chân `clk` và `rst_n`, những tín hiệu mà flip-flop nào cũng cần.

Bộ phát không nói chuyện với RAM, nên nó nằm thấp hơn. Giờ hãy chọn bộ điều khiển, `u_ctrl/*`, có 74 dây nối đến RAM:

![Bộ điều khiển lấp đầy khoảng trống ngay dưới RAM](../../03_place_and_route/images/placed_ctrl.png)

Các cell của nó chiếm những hàng gần chân RAM nhất.

## Hằng số

```tcl
setTieHiLoMode -cell ${CELL}conb_1 -maxFanout 10
addTieHiLo
```

Các đầu vào không dùng của RAM cần một hằng số 0 hoặc 1. Một tie cell cung cấp nó. Người ta tránh nối thẳng gate của transistor với nguồn, vì một xung điện áp ở đó có thể làm hỏng nó.

## Đã tốt chưa

Hãy kiểm tra ba điều. Thứ nhất, mọi cell có đứng đúng chỗ, nằm trên các hàng và không chồng lên nhau không?

```tcl
checkPlace
```

Thứ hai, dây có đi vừa không? Innovus chia con chip thành những ô nhỏ, ước lượng xem có bao nhiêu dây muốn băng qua mỗi ô, rồi so với số track:

```tcl
reportCongestion -overflow
```

![Một ví dụ: các ô với số dây và số track](../../03_place_and_route/images/congestion.svg)

*Hình 1. Các ô đi dây với số dây muốn băng qua và số track (ví dụ). Ô có 12 dây bị tràn 2.*

Ta được overflow 0.01%, tức là chỉ 3 chỗ trên cả con chip. Những dấu trắng bên dưới RAM trong các bức ảnh chính là chúng. Chuyện này không đáng lo. Nếu lên đến vài phần trăm, bước đi dây sẽ chậm và để lại lỗi. Khi đó bạn quay lại floorplan và cho các cell thêm chỗ.

Thứ ba, nó vẫn đủ nhanh chứ?

```tcl
timeDesign -preCTS -outDir rpt -prefix place
```

Hãy tìm `WNS`, viết tắt của worst negative slack. Tên là vậy nhưng nó có thể dương. Ta được 7.801 ns. Sau bước tổng hợp, nó là 7.856. Chênh lệch nhỏ vì Genus đã ước lượng dây từ trước, mà dây của ta thì ngắn.

```tcl
saveDesign db/3_place.enc
```

## Bài tập

1. Chọn `u_ctrl/ram_din_reg*` và giải thích vì sao các flip-flop này nằm ở đó.
2. Ở bước này không kiểm tra hold. Vì sao?
3. Innovus đã thêm những cell nào? So số cell với bước tổng hợp: `llength [dbGet [dbGet top.insts.isPhysOnly 0 -p] -e]`.

<details>
<summary>Lời giải</summary>

1. Chúng kéo các đầu vào dữ liệu của RAM, nên nằm gần cạnh dưới của nó.
2. Hold so thời điểm clock đến hai flip-flop. Lúc này chưa có cây clock, nên clock vẫn đến mọi nơi cùng một lúc, và kết quả sẽ không có ý nghĩa gì.
3. Giờ có 489 cell, tính cả RAM, còn Genus kết thúc với 448. Phần lớn cell mới là buffer có tên bắt đầu bằng `FE_`. Chúng kéo các đầu vào của RAM và tín hiệu reset. `LTIE` là tie cell.

</details>

Tiếp theo: [cây clock](05_clock_tree.md)
