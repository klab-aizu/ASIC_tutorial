<!-- en: 8cae7b1 -->
# Bài 17: Hiệu ứng antenna

Học xong bài này, bạn biết vì sao một sợi dây dài có thể phá hỏng transistor ngay khi con chip còn chưa làm xong, và biết hai cách sửa.

> **Trước khi bắt đầu:** trong một terminal mới, gõ `cd ~/WORKSPACE/backend_design` và `source scripts/setup/env.sh`. Bạn cần lần chạy `first` ở bài 1.

## 1. Vấn đề

Nhà máy làm các lớp từ dưới lên trên. Khi khắc `met2` thì `met3` chưa tồn tại. Việc khắc dùng plasma, một loại khí đầy điện tích, và mảnh kim loại nào cũng thu lấy một ít, y như một cái ăng ten.

![Một antenna và hai cách sửa](../../04_routing/images/antenna.svg)

*Hình 1. (a) Điện tích trên một dây dài chỉ có thể thoát qua gate. (b) Một cây cầu ở lớp cao hơn: trong lúc làm `met2`, phần dài chưa nối với gate. (c) Một diode dẫn điện tích xuống silicon.*

Nếu sợi dây chỉ nối với gate của một transistor, điện tích không còn đường nào khác ngoài xuyên qua lớp oxide mỏng dưới gate. Quá nhiều điện tích sẽ đánh thủng nó. Transistor chết trước cả khi con chip rời nhà máy.

Nếu sợi dây còn nối với đầu ra của một cổng thì không sao, vì drain của transistor là một diode và để điện tích chảy đi. Nhưng trong lúc sản xuất, mối nối đến đầu ra có thể chưa tồn tại, nếu nó đi qua một lớp cao hơn.

Vì vậy quy tắc so hai diện tích: phần kim loại thu điện tích, và phần gate phải chịu nó. Với `met1` đến `met4` của SKY130, nếu không có diode, các mặt bên của dây được phép có diện tích tối đa gấp 400 lần diện tích gate.

> **Đoán trước:** một net đi từ một đầu ra đến một đầu vào ở xa. Dây dài 1 mm, nhưng nằm trên `met5`, trừ hai đầu ngắn. Đó có phải là vấn đề antenna không?

<details>
<summary>Trả lời</summary>

Không. Khi làm đoạn dài trên `met5`, mọi thứ bên dưới đã có rồi, nên dây đã nối với đầu ra của cổng kéo nó. Điện tích thoát đi ở đó. Chỉ những dây dài ở lớp thấp mới nguy hiểm, khi đường về cổng kéo phải vòng lên một lớp cao hơn trước.

</details>

## 2. Bộ đi dây tự sửa

Hãy xem log của lần đi dây đầu tiên:

```bash
grep -E "process antenna violations" work/pnr/first/run.out | head -3
```

Vòng đầu có 40 lỗi antenna. Bộ đi dây xóa chúng bằng các cây cầu, chẳng tốn gì ngoài vài via. Cuối cùng còn lại hai lỗi, và nó sửa bằng diode:

```bash
grep DIODE work/pnr/first/out/dot4.v
```

```
sky130_fd_sc_hd__diode_2 DIODE_2 (.DIODE(wr_data[5]));
sky130_fd_sc_hd__diode_2 DIODE_1 (.DIODE(wr_data[3]));
```

`diode_2` là một cell có một chân và không có chức năng gì. Cả hai đều nằm ở chân đầu vào của khối, `wr_data[5]` và `wr_data[3]`. Chân của khối không có cổng kéo ở bên trong, nên công cụ không biết được ở phía bên kia là gì.

Các lệnh trong bước 6 là:

```tcl
setNanoRouteMode -routeAntennaCellName sky130_fd_sc_hd__diode_2 -routeInsertAntennaDiode true
```

còn phép kiểm tra trong bước 7 là `verifyProcessAntenna`. Báo cáo của nó là `rpt/antenna.rpt`.

## 3. Một lỗi còn sót lại

Ở bài 6, bạn đã làm một lần chạy với các RAM lộn ngược, `wrong`. Dòng cuối của nó nói rằng còn một lỗi antenna. (Nếu bạn chưa có nó: `pnr.sh run wrong MACROS=wrong`.)

```bash
cat work/pnr/wrong/rpt/antenna.rpt
```

```
FE_OFN249_dx_27 (2)
  qx_reg[27]  (sky130_fd_sc_hd__dfxtp_2) D
[1]      met2:  Area: 80.9448  S.Area:404.4880  G.Area:  0.1260  D.Area:  0.7952
                Fact:  1.0000     PAR:3.2102e+03   Ratio:2.9181e+03       (S.Area)
```

Đọc từ trái sang phải: tên net, rồi đầu vào ở cuối net. Trên `met2`, các mặt bên của dây có 404 um vuông (`S.Area`). Gate ở cuối có 0.126 (`G.Area`). Tỉ lệ là 3210 (`PAR`), mà chỉ được phép 2918 (`Ratio`). Giới hạn này cao hơn 400 nhiều, vì trên net đã có sẵn một diode (`D.Area`). Một diode chưa đủ.

Nguyên nhân là một sợi dây dài hơn 500 um trên cùng một lớp. Cách sửa đúng gốc nằm ở floorplan: đặt RAM đúng hướng thì không có sợi dây nào như vậy.

## Bài tập 1: không sửa gì cả

**Yêu cầu.** Tắt mọi cách sửa antenna rồi đếm.

**Trước khi chạy, hãy đoán:** nhiều hơn hay ít hơn con số 40 mà log nhắc đến?

**Chạy.**

```bash
pnr.sh run noant from=first:5 ANTENNA=no
tail -4 work/pnr/noant/rpt/antenna.rpt
pnr.sh table first noant
```

**Hoàn thành khi** bạn biết có bao nhiêu lỗi và ở những lớp nào. Tên lớp nằm trong các dòng bắt đầu bằng `[1]`:

```bash
grep -oE "^\[1\] +[a-z0-9]+" work/pnr/noant/rpt/antenna.rpt | sort | uniq -c
```

<details>
<summary>Lời giải</summary>

Có 21 lỗi: 2 trên `met2`, 7 trên `met3`, 10 trên `met4` và 2 trên `met5`. Con số trong log là 40, vì lúc đó bộ đi dây còn đang làm, và về sau vài dây đã thay đổi.

Phần còn lại của bảng gần như không đổi, 2 cell và 74 um dây. Vậy những chỗ sửa của bộ đi dây gần như không tốn gì.

Phần lớn lỗi nằm ở các lớp trên. Điều đó khớp với hình dung của ta: những net leo lên `met3` và `met4` là những net dài, từ các chân của khối và từ các RAM.

</details>

## Bài tập 2: sửa bằng tay

**Yêu cầu.** Lấy lần chạy `wrong` rồi tự tay sửa lỗi antenna cuối cùng của nó.

**Quy tắc.** Dùng thêm một diode thứ hai, đặt cạnh đầu vào mà báo cáo nêu tên.

**Trước khi viết:** bạn cần những lệnh nào? Bạn phải thêm một cell, nối nó, tìm chỗ cho nó, rồi đi dây. Hai trong số đó đến bài sau mới học, nên bạn cũng có thể quay lại đây sau.

**Chạy.** Mở lần chạy ở cuối bước 6, khi chưa có filler:

```bash
pnr.sh open wrong 6
```

**Hoàn thành khi** `verifyProcessAntenna` không báo lỗi nào, và diode của chính bạn vẫn còn trong layout.

<details>
<summary>Gợi ý</summary>

`addInst` tạo một cell, `attachTerm` nối một chân với một net. `ecoPlace` tìm một chỗ trống gần đó, `ecoRoute` đi dây. Bộ đi dây cũng biết thêm diode. Nếu nó làm vậy thì bạn không biết ai đã sửa, nên hãy tắt điều đó đi.

</details>

<details>
<summary>Lời giải</summary>

Xem báo cáo trước: nó nêu tên net `FE_OFN249_dx_27` và flip-flop `qx_reg[27]`. (Sau bước 6, báo cáo có thể có hai lỗi. Lệnh `ecoRoute` cuối cùng trong bước 7 tự xóa được một lỗi.)

```tcl
setNanoRouteMode -routeInsertAntennaDiode false
setEcoMode -batchMode false -updateTiming false -refinePlace false
set p [lindex [dbGet [dbGet top.insts.name {qx_reg[27]} -p].pt] 0]
addInst -cell sky130_fd_sc_hd__diode_2 -inst MY_DIODE -loc $p
attachTerm MY_DIODE DIODE FE_OFN249_dx_27
ecoPlace
dbSet [dbGet top.insts.name MY_DIODE -p].pStatus fixed
ecoRoute
verifyProcessAntenna
```

`p` là vị trí của flip-flop, và `ecoPlace` tìm một chỗ trống cạnh nó. Trong lần chạy của chúng tôi, diode nằm ở (353.28, 456.62), ngay sát flip-flop ở (354.20, 456.62). Sau đó: `Verification Complete: 0 Violations`.

Có hai dòng rất dễ quên. Thiếu dòng đầu, bộ đi dây tự thêm diode của nó, và lỗi biến mất bất kể bạn làm gì. Thiếu `fixed`, `ecoRoute` sẽ xóa diode của bạn.

</details>

## Cần nhớ

- Một dây dài ở lớp thấp mà chỉ nối với gate có thể phá hỏng gate đó trong lúc sản xuất.
- Cầu thì tốn via, diode thì tốn diện tích và điện dung.
- Nhiều lỗi antenna là dấu hiệu của dây dài, còn dây dài là dấu hiệu của floorplan.

Tiếp theo: [Bài 18, sửa nhỏ vào phút cuối](04_eco.md)
