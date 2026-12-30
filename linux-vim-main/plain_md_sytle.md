0 Contents
    - 1 Quy tắc viết note .md dạng TEXT THUẦN
        - 1.1 Mục đích
        - 1.2 Tên file
    - 2 Định dạng bắt buộc
        - 2.1 Contents — mục 0
        - 2.2 Đề mục
        - 2.3 Thụt lề và nội dung
        - 2.4 Bullet
        - 2.5 Dòng trống
        - 2.6 Bảng
        - 2.7 Code
        - 2.8 Link và ảnh
        - 2.9 Canvas (nếu chuyển từ Obsidian canvas)
    - 3 Ví dụ ngắn
    - 4 Checklist trước khi báo xong

1 Quy tắc viết note .md dạng TEXT THUẦN
    Bản 2026-12-15. Dùng để dạy một Claude khác hoặc một người khác viết note cùng khuôn.
    File ví dụ kèm theo: plain_md_sample.md (cùng thư mục).

    1.1 Mục đích
        - Note để đọc bằng VS Code và dán sang OneNote, gập được trong Vim.
        - File vẫn đuôi .md nhưng KHÔNG chứa cú pháp markdown nào.

    1.2 Tên file
        - Dạng: <project>-<IP>-<tên_note>.md, không dấu cách.
        - Ví dụ: RL7129-PARSER-specs_recap.md.

2 Định dạng bắt buộc

    2.1 Contents — mục 0
        - Dòng đầu file luôn là đề mục số 0: 0 Contents (cột 0).
        - Liệt kê TOÀN BỘ đề mục của file theo đúng số và tên của chúng, mỗi mục là
          một bullet "- <số> <tên>".
        - Bullet thụt theo cấp của đề mục: cấp 1 → 4 space, cấp 2 → 8, cấp 3 → 12,
          cấp 4 → 16 (công thức: 4 + (cấp - 1) * 4).
        - Không có dòng trống giữa 0 Contents và các bullet của nó; sau bullet cuối
          là một dòng trống rồi tới đề mục 1.
        - Số thứ tự đề mục trong file bắt đầu từ 1 (sau mục 0 Contents).

    2.2 Đề mục
        - Đánh số phân cấp: 1, 1.1, 1.1.1, 1.1.1.1 (riêng mục đầu là 0 Contents).
        - Mỗi cấp thêm một đoạn số; không nhảy cấp; không có đề mục không số.
        - Dòng đề mục: thut + số + space + tên mục.
        - Thụt lề đề mục cấp n = (n - 1) * 4 dấu cách: cấp 1 → 0, cấp 2 → 4,
          cấp 3 → 8, cấp 4 → 12.
        - Không có dòng tiêu đề riêng ở đầu file, không dùng mục lục kiểu anchor.

    2.3 Thụt lề và nội dung
        - Nội dung dưới một đề mục thụt = thụt đề mục + 4.
        - Không dùng ký hiệu định dạng: không dấu thăng, không dấu sao, không
          backtick, không ngoặc vuông cho link.
        - Tên register, field, bit, số hex giữ nguyên như spec (Header_i,
          L3FE_PP_DOS_ATK_0..8, 0x88a88100).

    2.4 Bullet
        - Bullet bắt đầu bằng gạch ngang và một space, ở cột nội dung.
        - Bullet lồng thêm 4 dấu cách mỗi cấp.
        - Mục đánh số trong nội dung cũng viết thành bullet gạch ngang.
        - Bullet dài xuống dòng: dòng sau viết tiếp thẳng cột với chữ đầu tiên.
        - Đây cũng là khuôn của các bullet trong mục 0 Contents.

    2.5 Dòng trống
        - Chỉ một dòng trống trước mỗi đề mục (trừ 0 Contents ở dòng đầu file).
        - Một dòng trống trước và sau mỗi bảng, mỗi khối code.
        - Không có dòng trống giữa các dòng nội dung hoặc bullet liền nhau,
          kể cả giữa 0 Contents và các bullet của nó.
        - Không có dòng trống sau đề mục; không có dòng trống ở cuối file;
          không bao giờ hai dòng trống liền nhau.

    2.6 Bảng
        - Văn bản thuần: các cột canh bằng khoảng trắng cho thẳng cột.
        - Các ô nối nhau bằng space, sổ đứng, space.
        - Cột đầu là STT, ghi 1., 2., ...
        - Dưới dòng tiêu đề là dòng kẻ làm bằng dấu trừ, nối với nhau bằng
          dấu trừ, dấu cộng, dấu trừ.
        - Cả bảng thụt đúng cột nội dung của đề mục chứa nó.
        - Đo độ rộng cột bằng display width (chữ Hán rộng 2 cột), không dùng
          độ dài ký tự.

    2.7 Code
        - Code viết trong khối hàng rào ba backtick: dòng mở là ba backtick kèm
          tên ngôn ngữ (tuỳ chọn, vd systemverilog hoặc text), dòng đóng là ba
          backtick; đây là cú pháp markdown DUY NHẤT còn dùng và CHỈ cho code.
        - Hàng rào mở/đóng thụt đúng cột nội dung của đề mục chứa nó; code bên
          trong giữ thụt tương đối gốc.
        - Trong khối hàng rào không kiểm cú pháp markdown nào khác.
        - Code không rào (dòng thụt sâu hơn cột nội dung) vẫn hợp lệ nhưng chỉ
          là chữ trắng, không tô màu theo ngôn ngữ.
        - Trước và sau khối code có một dòng trống.

    2.8 Link và ảnh
        - Không dùng link nội bộ dạng anchor, không dùng wikilink hai ngoặc vuông.
        - Link ngoài viết thành: chữ (url).
        - Ảnh viết thành một dòng riêng: [image: tên_ảnh.png].

    2.9 Canvas (nếu chuyển từ Obsidian canvas)
        - Nhóm canvas thành đề mục đánh số 1, 1.1, 1.1.1 theo cấp lồng nhau.
        - Mỗi text node là một bullet gạch ngang; dòng tiếp theo thụt 2 space.
        - Node file hoặc ảnh: gạch ngang, [file], đường dẫn.
        - Thụt lề nhóm = độ sâu * 4; cũng có mục 0 Contents liệt kê các nhóm.

3 Ví dụ ngắn

    STT | Thành phần        | Cột | Ý nghĩa
    ----+-------------------+-----+---------------------------
    1.  | 0 Contents        | 0   | mục lục, dòng đầu file
    2.  | 1 Overview        | 0   | đề mục cấp 1
    3.  |     - 1 Overview  | 4   | bullet mục lục cấp 1
    4.  | 1.1 Mục           | 4   | đề mục cấp 2
    5.  | nội dung          | 8   | dưới đề mục 1.1
    6.  | - bullet          | 8   | cùng cột nội dung
    7.  |   - lồng          | 12  | thêm 4 space

4 Checklist trước khi báo xong

    STT | Việc kiểm                                    | Cách kiểm
    ----+----------------------------------------------+---------------------------
    1.  | Dòng 1 là "0 Contents", liệt kê đủ mọi đề mục | so số mục với heading
    2.  | Không còn ký hiệu markdown (trừ hàng rào ``` của khối code) | grep dấu thăng, sao, backtick
    3.  | Mọi đề mục có số, thụt đúng (cấp - 1) * 4    | regex số ở đầu dòng
    4.  | Không nhảy cấp số                             | 1.1 xong phải 1.2, không 1.3
    5.  | Một dòng trống trước đề mục, quanh bảng/code | không trống sau đề mục
    6.  | Không trống kép, không trống cuối file        | đọc thô cuối file
    7.  | Bảng thẳng cột, cột đầu STT có dấu chấm       | nhìn cột sổ đứng
    8.  | Gập được trong Vim                            | foldmethod=indent, sw=4
