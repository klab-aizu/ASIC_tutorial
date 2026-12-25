<!-- en: d86d935 -->
# Bài 3: đưa thiết kế lên board

Học xong bài này, đèn LED sẽ nhấp nháy. Bạn chỉ phải cài đặt KV260 một lần. Từ đó về sau, bạn nạp một thiết kế bằng ba dòng Python ngay trong trình duyệt.

> **Trước khi bắt đầu:** bạn có hai file từ [bài 2](02_first_bitstream.md) là `top.bit` và `ps.hwh`. Nếu muốn thấy ánh sáng, đèn LED của bạn cũng đã sẵn sàng. Ngoài ra bạn cần:
>
> - KV260 cùng bộ nguồn (12 V, 3 A)
> - thẻ microSD từ 16 GB trở lên, và đầu đọc thẻ
> - cáp micro-USB truyền được dữ liệu (có loại chỉ sạc được)
> - cáp mạng, và khi cài đặt thì cần mạng có internet

## Thiết kế vào FPGA bằng cách nào

FPGA quên hết mọi thứ khi tắt điện. Lần nào bật lên cũng phải có ai đó nạp lại bitstream. Trên KV260, các bộ xử lý ARM làm được việc này. Chúng chạy Linux từ thẻ SD, giống như một máy tính nhỏ không có màn hình.

![Từ trình duyệt đến FPGA](../../01_getting_started/images/load.svg)

*Hình 1. Bạn gõ lệnh trong trình duyệt. Mọi việc còn lại diễn ra trên board.*

Trên board có hai chương trình giúp ta. **PYNQ** là thư viện Python biết nạp bitstream và nói chuyện với FPGA. **Jupyter** đưa Python lên một trang web, nên bạn không phải cài gì thêm trên máy tính.

## Bước 1: ghi thẻ SD

Đã có người cài board cho bạn rồi? Vậy hãy sang bước 4 và thử xem Jupyter có mở được không.

1. Tải image *Ubuntu Desktop 22.04 LTS* cho Kria K26 từ [ubuntu.com/download/amd](https://ubuntu.com/download/amd). Hãy lấy đúng bản 22.04, vì phiên bản PYNQ đi với Vivado của ta được làm cho bản này.
2. Cài [Raspberry Pi Imager](https://www.raspberrypi.com/software/). Tên là vậy nhưng nó ghi được mọi loại image.
3. Chọn file vừa tải về, rồi chọn thẻ SD. **Mọi thứ trên thẻ sẽ bị xóa**, nên hãy nhìn kỹ xem đã đúng thẻ chưa.
4. Ghi thẻ, rồi cắm vào khe J11 của board.

## Bước 2: khởi động board

Lần đầu, bạn nói chuyện với board qua cáp USB. Cách này không cần mạng, và bạn thấy được mọi thông báo trong lúc Linux khởi động.

1. Cắm cáp micro-USB vào **J4** và vào máy tính.
2. Cắm cáp mạng vào board và vào router.
3. Cắm nguồn vào **J12**. Board không có công tắc, cắm điện là chạy ngay.
4. Trên Windows, mở *Device Manager* và xem mục *Ports (COM & LPT)*. Board tạo ra vài cổng COM mới. Hãy ghi lại số của chúng.
5. Mở một chương trình terminal, chẳng hạn [PuTTY](https://www.putty.org), với các thiết lập sau:

   | Thiết lập | Giá trị |
   |---|---|
   | Connection type | Serial |
   | Serial line | một trong các cổng COM mới |
   | Speed | 115200 |

6. Nhấn **Enter**. Nếu thấy `kria login:` là bạn đã chọn đúng cổng. Nếu không có gì, đóng cửa sổ và thử cổng tiếp theo. Trên máy của chúng tôi, board có COM11 và COM12, và COM11 là cổng đúng.
7. Đăng nhập. Tên là `ubuntu`, mật khẩu là `ubuntu`. Linux yêu cầu bạn đặt mật khẩu mới. Trong lúc gõ, màn hình không hiện gì cả, chuyện đó là bình thường.

Bây giờ hỏi board địa chỉ của nó:

```bash
ip -4 -br a
```

Dòng có `eth0` cho biết địa chỉ, ví dụ `192.168.137.50/24`. Phần đứng trước dấu `/` là địa chỉ. Hãy ghi lại, vì lần nào bạn cũng cần. Các hình bên dưới dùng địa chỉ này, còn của bạn sẽ khác.

> **Khi muốn tắt:** gõ `sudo shutdown -h now`, chờ một lát rồi mới rút điện. Thẻ SD có thể hỏng nếu Linux vẫn đang ghi dữ liệu.

## Bước 3: cài PYNQ

Bước này cần internet và khoảng 25 phút. Gõ vào vẫn cửa sổ đó:

```bash
git clone https://github.com/Xilinx/Kria-PYNQ.git
cd Kria-PYNQ/
sudo bash install.sh -b KV260
```

Khi xong, nó bảo bạn dùng trình duyệt kết nối vào cổng 9090.

Script này tải về khá nhiều. Trên board của chúng tôi, nó từng dừng giữa chừng với `Read timed out` vì mạng chậm. Nếu bạn gặp chuyện này, hãy chạy lại dòng cuối. Lần thứ hai có thể nó hỏi có ghi đè cấu hình Jupyter không. Bạn nên ngồi gần bàn phím để trả lời.

## Bước 4: mở Jupyter

1. Mở `http://192.168.137.50:9090/tree` trong trình duyệt, thay bằng địa chỉ của bạn. Máy tính và board phải ở cùng một mạng.
2. Mật khẩu là `xilinx`.

> Ai ở trong mạng của bạn cũng mở được trang này với cùng mật khẩu, và Python trong đó được phép thay đổi mọi thứ trên board. Dùng tại bàn làm việc thì không sao. Đừng nối board thẳng ra internet.

## Bước 5: đưa file lên board

PYNQ cần cả hai file, và nó tìm file thứ hai theo tên. Nếu bitstream là `blink.bit`, nó tìm `blink.hwh` trong cùng thư mục. Vivado lại đặt cho hai file hai tên khác nhau, nên trước hết ta phải sửa chuyện đó.

1. Trên máy tính, tạo một thư mục rồi chép hai file vào:

   | Từ `work/blink` | Tên mới |
   |---|---|
   | `blink.runs/impl_1/top.bit` | `blink.bit` |
   | `blink.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `blink.hwh` |

2. Trong Jupyter, bấm **New** rồi chọn **Folder**.

   ![Tạo thư mục](../../01_getting_started/images/new_menu.png)

3. Thư mục mới có tên là *Untitled Folder*. Đánh dấu nó, bấm **Rename** rồi gõ `blink`.

   ![Đổi tên thư mục](../../01_getting_started/images/rename.png)

4. Bấm vào thư mục để mở. Sau đó bấm **Upload** ở bên phải và chọn cả hai file. Mỗi file hiện thành một dòng riêng, có nút **Upload** màu xanh. Bấm cả hai nút.
5. Khi hai file đã lên, bấm **New** rồi chọn **Python 3 (ipykernel)**. Một notebook mở ra trong tab mới. Bấm vào tên *Untitled* ở trên cùng và đổi thành `blink`.

Thư mục của bạn phải trông như thế này:

![Ba file trong thư mục](../../01_getting_started/images/files.png)

*Hình 2. Bitstream nặng 7.8 MB, giống như trên máy tính.*

## Bước 6: nạp thiết kế

Nối đèn LED khi board đang tắt, như ở bài 2. Bật board lại và mở notebook.

Notebook gồm nhiều ô. Bạn gõ Python vào một ô rồi chạy bằng **Shift** và **Enter**. Kết quả hiện ngay bên dưới.

Gõ đoạn này vào ô đầu tiên rồi chạy:

```python
from pynq import Overlay, Clocks
ol = Overlay('blink.bit')
ol.is_loaded()
```

![Thiết kế đã được nạp](../../01_getting_started/images/loaded.png)

Lần đầu mất vài giây, chủ yếu là để nạp thư viện. Sau đó đèn đổi trạng thái mỗi nửa giây. Đây chính là bộ đếm của bạn ở bài 2, giờ đang chạy trên phần cứng thật.

PYNQ gọi một thiết kế là **overlay**. `Overlay(...)` đọc file `.hwh`, đặt clock đúng như bạn đã chọn trong block design, rồi nạp bitstream.

Có phải Python làm cho đèn nhấp nháy không? Hãy kiểm tra: bấm **Kernel > Shutdown** trong menu để dừng Python. **Đoán trước:** đèn sẽ thế nào?

Đèn vẫn nhấp nháy. Python chỉ nạp mạch vào, còn bộ đếm chẳng liên quan gì đến nó.

## Bước 7: đổi clock

Clock đến từ hệ thống xử lý, và Linux đổi được nó ngay khi mạch đang chạy. Nếu ở bước trước bạn đã dừng Python, hãy bấm **Kernel > Restart** và chạy lại ô đầu tiên.

Chạy lần lượt ba ô sau. **Đoán trước:** đèn sẽ thế nào sau ô thứ hai?

```python
print(Clocks.fclk0_mhz)
```

```python
Clocks.fclk0_mhz = 50
print(Clocks.fclk0_mhz)
```

```python
ol.download()
print(Clocks.fclk0_mhz)
```

![Ba thí nghiệm với clock](../../01_getting_started/images/clock.png)

*Hình 3. Mạch không thay đổi, chỉ có clock thay đổi.*

Bộ đếm vẫn đếm đến 50 triệu, nhưng mỗi chu kỳ dài gấp đôi. Vì vậy đèn đổi mỗi giây một lần. `ol.download()` nạp lại thiết kế và đưa clock về 100 MHz.

> **Chậm hơn thì an toàn, nhanh hơn thì không.** Vivado đã kiểm tra timing cho 100 MHz. Với clock chậm hơn, đường nào cũng có thêm thời gian. Với clock nhanh hơn thì chưa ai kiểm tra gì cả, và mạch có thể cho kết quả sai mà không báo một lời. PYNQ cũng không cảnh báo bạn.

## Khi có gì đó không ổn

| Bạn thấy | Lý do | Cách xử lý |
|---|---|---|
| terminal không có chữ nào | nhầm cổng COM, hoặc cáp chỉ sạc được | thử các cổng khác, rồi thử cáp khác |
| board không khởi động từ thẻ | image ghi chưa đúng, hoặc firmware khởi động quá cũ | ghi lại thẻ, sau đó đọc phần [Firmware Update](https://xilinx.github.io/kria-apps-docs/kv260/2022.1/linux_boot/ubuntu_22_04/build/html/docs/fwupdate.html) trong hướng dẫn của AMD |
| trình duyệt không mở được trang | sai địa chỉ, hoặc khác mạng | xem lại địa chỉ bằng `ip -4 -br a` |
| `Bitstream file blnk.bit does not exist.` | gõ nhầm, hoặc file nằm ở thư mục khác | so với danh sách file |
| `Unable to find metadata for bitstream` | thiếu file `.hwh`, hoặc nó mang tên khác | đặt cho hai file cùng một tên |
| `True`, nhưng đèn không sáng | đèn LED bị ngược, hoặc sai chân | tắt điện, đảo đầu đèn, kiểm tra chân 1 và 5 |

## Bài tập

### Bài tập 1: tính toán (trên giấy)

**Yêu cầu.** Trả lời mà không dùng board.

1. Clock là 25 MHz. Đèn của `blink` đổi trạng thái bao lâu một lần?
2. Bạn muốn đèn đổi 5 lần mỗi giây mà không tạo bitstream mới. Cần clock bao nhiêu? Đó có phải ý hay không?
3. Ở bài 2, đường chậm nhất còn dư 7.589 ns với clock 10 ns. Nếu chỉ xét điều này, mạch có thể chạy với clock nhanh đến đâu?
4. Bạn rút điện rồi cắm lại. Sau khi Linux khởi động xong, đèn có nhấp nháy không?

**Hoàn thành khi** mỗi câu đều có đáp án.

<details>
<summary>Lời giải</summary>

1. 25 triệu / 50 triệu = 0.5 lần mỗi giây, tức 2 giây một lần.
2. 5 x 50 triệu = 250 MHz. Đây không phải ý hay, vì timing chỉ được kiểm tra cho 100 MHz. Cách đúng là sửa `HALF` rồi tạo bitstream mới, hoặc cho Vivado biết clock mới để nó kiểm tra.
3. Đường chậm nhất cần 10 - 7.589 = 2.411 ns, tức khoảng 415 MHz. Đây chỉ là con số ước lượng. Nếu thật sự muốn clock nhanh hơn, hãy đổi nó trong block design rồi xem lại timing.
4. Không. FPGA đã quên thiết kế, và chưa ai nạp lại. Bạn phải chạy lại ô đầu tiên.

</details>

### Bài tập 2: một hàm chỉnh tốc độ

**Yêu cầu.** Viết hàm Python `speed(changes)`. Hàm này đặt clock sao cho đèn đổi trạng thái `changes` lần mỗi giây.

| Lời gọi | Clock | Đèn làm gì |
|---|---|---|
| `speed(2)` | 100 MHz | đổi hai lần mỗi giây |
| `speed(1)` | 50 MHz | đổi mỗi giây một lần |
| `speed(0.1)` | 5 MHz | đổi 10 giây một lần |
| `speed(4)` | giữ như cũ | giữ như cũ |

**Quy tắc.**

- Clock phải nằm trong khoảng từ 1 đến 100 MHz. Ngoài khoảng đó, in ra `not possible` và không thay đổi gì.
- Cuối cùng, in ra clock thật sự nhận được, và số lần đổi mỗi giây tính theo clock đó.

**Trước khi viết**, hãy tìm công thức tính clock trên giấy.

**Ở đâu:** một ô mới trong notebook `blink`.

**Chạy:** ô chứa hàm, rồi một ô với `speed(1)`. Thử hết các dòng trong bảng, sau đó thử `speed(1.5)`.

**Hoàn thành khi** kết quả đúng như bảng, và bạn giải thích được những gì mình thấy với `speed(1.5)`.

<details>
<summary>Gợi ý</summary>

Một lần đổi cần 50 triệu chu kỳ. Muốn đổi `changes` lần mỗi giây, bạn cần `changes * 50` triệu chu kỳ mỗi giây.

</details>

<details>
<summary>Lời giải</summary>

```python
def speed(changes):
    mhz = changes * 50
    if not 1 <= mhz <= 100:
        print('not possible')
        return
    Clocks.fclk0_mhz = mhz
    print(Clocks.fclk0_mhz, 'MHz,', Clocks.fclk0_mhz / 50, 'changes in a second')
```

Với `speed(1.5)`, bạn muốn 75 MHz nhưng lại nhận được 76.92 MHz, kèm cảnh báo về *the closest possible value* (giá trị gần nhất có thể). Clock này được tạo bằng cách chia một clock nhanh hơn cho số nguyên, nên chỉ có một số giá trị nhất định. Cũng vì vậy mà 100 MHz thật ra là 99.999 MHz.

</details>

### Bài tập 3: hai thiết kế

**Yêu cầu.** Làm thêm một thiết kế có đèn nhấp nháy nhanh hơn, và một chương trình cứ 5 giây lại đổi qua đổi lại giữa hai thiết kế.

1. Mở project Vivado `blink` và sửa `HALF` trong `blink.sv` thành `10_000_000`.
2. Bấm **Generate Bitstream**, khi xong thì kiểm tra timing.
3. Chép lại hai file, lần này đặt tên là `fast.bit` và `fast.hwh`, rồi đưa lên cùng thư mục.
4. Viết một ô nạp `blink.bit`, chờ 5 giây, nạp `fast.bit`, chờ 5 giây, và lặp lại tất cả ba lần. Ở mỗi bước, in ra tên thiết kế.

**Trước khi viết**, hãy nghĩ điều này: `Overlay('blink.bit')` vừa đọc file `.hwh` vừa nạp thiết kế. Có cần đọc file lại mỗi lần không?

**Hoàn thành khi** bạn thấy đèn đổi tốc độ cứ 5 giây một lần. Sau đó, sửa `HALF` về `50_000_000`, vì các bài sau còn dùng `blink.sv`.

<details>
<summary>Gợi ý</summary>

`Overlay('blink.bit', download=False)` chỉ đọc file. Sau đó, `download()` mới nạp thiết kế. Để chờ, dùng `time.sleep(5)`.

</details>

<details>
<summary>Lời giải</summary>

```python
import time

slow = Overlay('blink.bit', download=False)
fast = Overlay('fast.bit', download=False)

for i in range(3):
    slow.download()
    print('blink', slow.is_loaded(), fast.is_loaded())
    time.sleep(5)
    fast.download()
    print('fast ', slow.is_loaded(), fast.is_loaded())
    time.sleep(5)
```

Mỗi lúc chỉ có một trong hai thiết kế được nạp. Bitstream mới thay thế toàn bộ phần FPGA, kể cả khi thiết kế rất nhỏ. Linux và notebook của bạn vẫn chạy tiếp, vì chúng nằm trong hệ thống xử lý.

</details>

## Cần nhớ

- Sau mỗi lần khởi động, FPGA trống rỗng. Một chương trình trên bộ xử lý ARM sẽ nạp thiết kế vào.
- PYNQ cần một file `.bit` và một file `.hwh` cùng tên.
- Khi đã nạp xong, mạch chạy mà không cần Python.
- Bạn được phép làm clock chậm đi. Muốn clock nhanh hơn, Vivado phải kiểm tra lại timing.

Ở [bài 4](04_vio.md), bạn sẽ nhìn vào mạch đang chạy ngay từ máy tính, với nút bấm và đèn trên màn hình.
