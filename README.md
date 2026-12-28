# NRO Chibi iOS (v1.0)

Phiên bản v1.0 siêu gọn (chỉ **11 file**, đẩy thẳng lên GitHub không lo giới hạn file hay chặn spam), tự động đóng gói `.ipa` bằng GitHub Actions.

## Tính năng bản v1.0
- **Màn hình Chọn Nhân Vật** chuẩn 3 hành tinh (**Trái Đất**, **Namek**, **Xayda**) × **9 kiểu đầu gốc** (Gohan, Krillin, Yamcha, Ốc Tiêu, Piccolo, Kami, Cadic, Radic, Kakalot).
- **Tách 3 phần (Head – Body – Leg)** mặc chuẩn đồ sơ sinh 100%: Áo vải 3 lỗ + Quần vải đen, Áo/Quần sợi len, Áo/Quần vải thô + Đuôi khỉ.
- **Bảng Thông số cơ bản & Kỹ năng cơ bản** phân chia tự động theo hành tinh.
- **Nhà khởi đầu** (Nhà ông Gohan / Nhà Moori / Nhà Paragus): Di chuyển D-Pad, Bay/Khinh công, Đấm, Chưởng (Kamejoko / Masenko / Antomic), ăn Đậu thần, nói chuyện NPC nhận nhiệm vụ, mở Rương đồ & Hành trang (chuẩn ID item NRO gốc).

## Cách build file `.ipa` trên GitHub
1. Giải nén `NROChibi-v1.0.zip` và đẩy toàn bộ **11 file** lên repo GitHub (nhánh `main`).
2. Vào tab **Actions** -> chọn workflow **Build Unsigned IPA** (chạy tự động khi push hoặc bấm **Run workflow**).
3. Tải artifact `NROChibi-v1.0-unsigned-ipa` về iPhone và cài trực tiếp qua ESign / SideStore / TrollStore.
