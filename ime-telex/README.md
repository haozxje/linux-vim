# ibus-telex-setup — bộ gõ tiếng Việt Telex, cài 1 file, không cần root

Script cài **engine IBus Telex** vào `$HOME` cho máy Linux **không có sudo** và **không có internet**.
Toàn bộ engine nằm sẵn trong script — chỉ cần dán 1 file text sang máy đích rồi chạy.

Gõ được Telex ở mọi app dùng IBus: GVim, VS Code, terminal (GNOME Terminal, Konsole…), và `xterm`
qua XIM (`ibus-daemon -x`).

## Yêu cầu

| STT | Thành phần | Kiểm bằng |
|---|---|---|
| 1. | `python3` | `python3 --version` |
| 2. | PyGObject + typelib IBus (gói `python3-gi`, `gir1.2-ibus-1.0`) | `python3 -c "import gi; gi.require_version('IBus','1.0'); from gi.repository import IBus"` |
| 3. | `ibus-daemon` | `which ibus-daemon` |

Thiếu mục 2 thì engine không chạy được (script sẽ dừng và báo). Không có sudo thì đành dùng
keymap có sẵn của Vim: `:set keymap=vietnamese-telex` + `:set iminsert=2` (chỉ gõ trong buffer Vim).

## Cài đặt

```sh
# 1. chép ime-telex-setup.sh sang máy đích (hoặc dán nội dung file vào ~/ime-telex-setup.sh)
# 2. chạy
sh ~/ime-telex-setup.sh
```

Script sẽ:

1. kiểm tra `python3` + `python3-gi` + typelib `IBus-1.0` + `ibus-daemon`;
2. ghi engine vào `~/.local/bin/ibus-engine-telex`;
3. ghi khai báo vào `~/.local/share/ibus/component/telex.xml` (đường dẫn `$HOME` tự bung);
4. chạy `ibus write-cache`;
5. in ra các dòng cần thêm vào file rc và cách bật.

## Cấu hình sau khi cài

### 1. Biến môi trường

Thêm vào `~/.cshrc` (tcsh):

```csh
setenv GTK_IM_MODULE ibus
setenv QT_IM_MODULE ibus
setenv XMODIFIERS @im=ibus
setenv IBUS_COMPONENT_PATH $HOME/.local/share/ibus/component
set path = ($HOME/.local/bin $path)
```

hoặc `~/.bashrc` / `~/.profile` (bash/zsh):

```sh
export GTK_IM_MODULE=ibus
export QT_IM_MODULE=ibus
export XMODIFIERS=@im=ibus
export IBUS_COMPONENT_PATH="$HOME/.local/share/ibus/component"
export PATH="$HOME/.local/bin:$PATH"
```

`IBUS_COMPONENT_PATH` là thứ giúp ibus thấy engine cài trong home mà không cần root.

### 2. Mỗi phiên đồ hoạ (X11 / VNC)

```sh
ibus-daemon -drx        # -d daemon, -r thay instance cũ, -x bật XIM server (cho xterm…)
```

Có thể thêm dòng trên vào `~/.xsession` / autostart của desktop để tự chạy.

### 3. Chọn bộ gõ

```sh
ibus-setup              # Input Method > Add > "Vietnamese Telex"
```

Chuyển bộ gõ bằng **Ctrl+Space** (đổi được trong `ibus-setup > General`).

## Kiểm tra

| STT | Việc | Kết quả mong đợi |
|---|---|---|
| 1. | `ibus list-engine \| grep -i telex` | có dòng `telex` / `Vietnamese Telex` |
| 2. | Mở gvim, vào insert mode, gõ `vieetj nam` | `việt nam` |
| 3. | Gõ `aa aw ee oo ow uw dd as af ar ax aj` | `â ă ê ô ơ ư đ á à ả ã ạ` |
| 4. | Gõ `uowng` | `ương`, `nguwowif` → `người` |
| 5. | Gõ `ss` (2 lần phím dấu) | ra 1 chữ `s` (thoát dấu) |

## Gỡ cài đặt

```sh
rm -f ~/.local/bin/ibus-engine-telex \
      ~/.local/share/ibus/component/telex.xml
ibus-daemon -drx
```

Rồi xoá 5 dòng đã thêm trong `~/.cshrc` / `~/.bashrc`.

## Xử lý sự cố

| STT | Triệu chứng | Cách xử lý |
|---|---|---|
| 1. | Script dừng ở bước 1 | thiếu `python3-gi` hoặc typelib `IBus-1.0` → cần gói hệ thống (cần root), hoặc dùng keymap Vim |
| 2. | `ibus list-engine` không có telex | kiểm `echo $IBUS_COMPONENT_PATH`, chạy lại `ibus write-cache`, rồi `ibus-daemon -drx` |
| 3. | Đã thấy engine nhưng gõ không ra dấu | kiểm `echo $GTK_IM_MODULE` = `ibus`; phải mở lại app sau khi đặt biến; kiểm đang bật Ctrl+Space |
| 4. | Gõ được trong gvim nhưng không trong xterm | daemon thiếu `-x` (XIM) hoặc `XMODIFIERS` chưa đúng |
| 5. | Gõ ra chữ "lạ" trong terminal | đang bật nhầm bộ gõ khác (fcitx/unikey) — `ibus-setup` chỉ để 1 bộ gõ tiếng Việt |

## Giới hạn

- Engine Telex **tối giản**: đủ các phím dấu `s f r x j`, phím biến dạng `a e o w d` và `uow → ươ`.
- Không có: `z` bỏ dấu, gõ tắt (`vn → việt`), `[` `]` cho ơ/ư, khôi phục nhanh kiểu Unikey.
- Chỉ có 1 bộ gõ tên `telex`; preedit hiện trong ô nhập của app (không phải ô nổi).

## File trong repo

| STT | File | Vai trò |
|---|---|---|
| 1. | `ime-telex-setup.sh` | Script cài đặt, tự chứa engine |
| 2. | `README.md` | File này |
