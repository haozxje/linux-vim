<img width="1080" height="814" alt="21aa18861a4d8eb121b3fd8be771292e39ad188bffcf3bc3dbf0baa51d039ec9" src="https://github.com/user-attachments/assets/5de8e43e-07ad-4046-8fd5-050551ee8279" />

# Vim / GVim config — Hướng dẫn sử dụng

Bộ cấu hình Vim & GVim cá nhân, chạy tốt trên **Linux/X11** (đã dùng hằng ngày trên máy VNC). Mục tiêu: đọc/ghi chú nhanh, ít bấm nhầm, và **không lag** khi mở nhiều tab.

> Trong GVim bấm **`F1`** để xem manual đầy đủ (bản trong file này là bản rút gọn cho > người mới). 

---

## 1. Cài đặt

### Cấu trúc file

```
.vimrc                 -> ~/.vimrc            (cấu hình chính)
.gvimrc                -> ~/.gvimrc           (phần riêng của GVim)
.vim/                  -> ~/.vim/             (plugin + màu + syntax + font)
.cshrc                 -> ~/.cshrc            (không liên quan Vim)
```

### Các bước

```bash
cp .vimrc  ~/.vimrc
cp .gvimrc ~/.gvimrc
mkdir -p ~/.vim && cp -r .vim/* ~/.vim/
```

Sau đó mở **GVim**. Nếu mở bằng `vim` trong terminal thì `.gvimrc` không được nạp — một số phím tắt riêng của GVim sẽ không có.

### Yêu cầu

| Thành phần | Ghi chú |
|---|---|
| Vim/GVim **8.2+** | có `popup_menu` (menu chèn câu); thiếu thì tự dùng `inputlist` |
| `wmctrl` | phím `F11` (full màn hình ⇄ 1600×900) và tự maximize lúc khởi động |
| `xclip` hoặc `xsel` | chỉ cần khi Vim **không** có `+clipboard` (GVim thường có sẵn) |
| `xrandr` / `xprop` | để `F11` biết độ phân giải & trạng thái full màn hình |
| Font mono có dấu Việt | xem mục 9 |

---

## 2. Cheat sheet — phím hay dùng + TOÀN BỘ phím tắt

| Phím | Việc |
|---|---|
| `wl` | bật/tắt panel **WinList** cho **riêng tab hiện tại** (v7.305; mặc định **bật** từ v7.306) — đi đôi với panel termlist (v7.241): tắt là tắt cả hai |
| `Ctrl-B` | bật/tắt **NERDTree** |
| `Ctrl-Shift-T` | khôi phục tab/cửa sổ vừa đóng (như browser) |
| `Ctrl-W` | đóng cửa sổ hiện tại (đẩy vào stack để khôi phục) |
| `Ctrl-\` | chia dọc + nhảy sang cửa sổ mới |
| `1..9`, `0` | nhảy thẳng tới tab N (`0` = tab 10) |
| `Ctrl-Up/Down` | tab trước / tab sau |
| `Alt-Left/Right` | chuyển giữa các cửa sổ code (bỏ qua panel) |
| `Ctrl-Enter` | **chỉ phóng to** cửa sổ hiện tại (các split khác thu về 1 cột, panel WinList/NERDTree vẫn hiện, không ẩn tab) |
| `Enter Enter` | **chỉ căn đều** các cửa sổ (`wincmd =`), panel về đúng cỡ; đang phóng to thì đây là đường thu về |
| `za` | đóng/mở fold đang đứng |
| `zo` | mở hết ⇄ gập về mức mặc định |
| `cc` | bật/tắt comment (Normal: 1 dòng, Visual: vùng chọn; dòng trống trong vùng được bỏ qua — v7.360) |
| `hh` / `ch` | thêm tag `[haozxje][YYYYMMDD]` ở cuối / đầu dòng |
| `mh` / `ml` | đánh dấu (highlight) từ / vùng chọn · xoá hết mark |
| `dd` / `dm` | chèn câu mẫu (GVim) / mở menu chọn câu |
| `Ctrl-C` / `Ctrl-V` / `Ctrl-X` | copy / paste / cut qua clipboard hệ thống |
| `Ctrl-P` | ẩn/hiện **terminal tích hợp** (một shell duy nhất, ngay lập tức) |
| `F1` | manual đầy đủ |
| `F7` | bật/tắt vạch highlight **cột con trỏ** (`cursorcolumn`, mặc định **TẮT**) |
| `F11` | full màn hình ⇄ cửa sổ 1600×900 ở giữa |
| `F12` | copy đường dẫn đầy đủ của file đang mở |
| `:R a --- b` / `:D x` | thay thế / xoá **toàn bộ** chuỗi trong file |

**Terminal tích hợp — `Ctrl-P` (v7.181)** — **một shell duy nhất** (ẩn/hiện, giữ nguyên history + thư mục):
`Ctrl-P` mở shell trong split dưới (cao 1/4 màn hình, vào Insert mode ngay);
bấm lần nữa là **ẨN** — thay buffer rỗng vào cửa sổ đó rồi `:close`, nên job vẫn
chạy mà không còn cửa sổ nào hiện terminal (trước đây dùng `:hide` nên Vim vẫn
coi đó là một split, WinList liệt kê `tcsh [+]` và buffer bị `[Modified]`). Bấm
tiếp là **hiện lại đúng shell đó**, giữ nguyên history, biến môi trường và thư
mục đang đứng.

`Ctrl-P` có **chống bấm đúp 0,15 s** (`s:term_last_toggle`): nếu phím bị xử lý hai
lần trong cùng một lần bấm (ẩn rồi mở lại ngay) thì lần thứ hai bị bỏ qua — đây
là nguyên nhân trước đó thấy 3 cửa sổ. Gỡ rối: `:let g:haoz_term_log = 1` rồi
xem `~/.haoz_term.log`

Hiện lại terminal: `s:TermWake()` gọi `term_wait()` + `redraw` + `startinsert`.
Thiếu `term_wait()` thì pty đã có dữ liệu nhưng Vim **không đọc** cho tới khi có
phím bấm → terminal trông như "đơ" sau lần toggle thứ hai (mode lúc đó là
Normal, không phải Terminal-Job).

Ẩn xong, con trỏ được đưa về **cửa sổ code** (không để lại ở buffer rỗng vừa tạo
hay ở panel WinList/NERDTree): ưu tiên buffer đang làm việc
(`g:winlist_last_active`), nếu không có thì cửa sổ nội dung đầu tiên. (`toggle: wins=… termwin=…`, `-> an: 2 -> 1`, …).
`Ctrl-P` = ẩn/hiện terminal **ngay lập tức** (không tiền tố, không chờ).
Terminal cũng hiện trong **WinList** dưới tên `[terminal]` (dòng dưới là
`(shell)`) — `Enter`/double-click để nhảy vào cửa sổ terminal.

Chuột trong terminal (v7.196): **không map gì cả** — Vim tự xử lý. Bấm **một
lần** là chuyển ngay sang cửa sổ/tab khác; bấm vào chính cửa sổ terminal thì
autocmd `WinEnter` tự đưa về Terminal-Job sau 20 ms (gõ được ngay, không cần
`i`). Các mapping chuột trước đây (`<LeftMouse>` → thoát Job, `<LeftRelease>`/
`<LeftDrag>` → `<Nop>`) đã bị bỏ vì chúng nuốt cú bấm đầu tiên.

**`F8` = đảo focus terminal ⇄ cửa sổ code (v7.227)** — ở Terminal-Job mode Vim
đưa **chuột cho shell**, nên lăn chuột / kéo thanh trượt không tác dụng lên Vim;
mà muốn gõ lệnh shell thì buộc phải ở Job mode. `F8` đảo qua lại **hai trạng thái
đó** (KHÔNG ẩn cửa sổ, khác `Ctrl-P`): đang đứng trong cửa sổ terminal bấm `F8` →
nhảy về **cửa sổ code đang làm việc** (lăn chuột, kéo thanh trượt, gõ Vim bình
thường); bấm `F8` lần nữa → nhảy vào cửa sổ terminal và bật **Terminal-Job** ngay,
không phải bấm `i`. Hàm `HaozTermFocusToggle()`; map ở **Normal / Insert /
Terminal** mode nên bấm ở đâu cũng được. Chưa có terminal thì `F8` mở luôn.

**Panel terminal riêng + nhiều terminal (v7.229, đặt lại chỗ ở v7.230)** — panel
**Dải terminal** (v7.247): cửa sổ terminal là **một HÀNG NGANG** (`botright N split`)
nằm **dưới TẤT CẢ cột split** → `:vs` (Ctrl-\ ) chỉ tách vùng code ở trên, dải
terminal không bị chia nhỏ. Panel `__TermList__` là **ô TRÁI của chính dải đó**
(`vertical leftabove new` ngay trong cửa sổ terminal — KHÔNG dùng `vertical
topleft` vì `topleft` chèn ở mép trái màn hình, đè lên cột WinList). Panel liệt kê **mọi terminal** đang mở (giống WinList
nhưng chỉ của terminal). **`F9`** (ở mọi mode)
hoặc **`n`** trong panel = **terminal mới** (shell mới, nhảy vào gõ luôn); trong
panel: **`Enter` / double-click** = hiện terminal ở dòng đó trong cửa sổ terminal
(**không** sinh split mới — mỗi terminal chỉ là 1 buffer `:terminal`, cửa sổ
terminal hiện 1 cái tại một thời điểm), **`r`** = **đặt tên** cho terminal ở dòng
đó (lưu ở `b:haoz_term_name`, sống qua ẩn/hiện; để trống rồi `Enter` = bỏ tên,
quay lại title shell tự đặt; tên hiện cả ở statusline cửa sổ terminal),
**`d`** = đóng hẳn (kill job),
**`q`** = **đóng riêng panel termlist** (v7.242; ẩn/hiện cả vùng đã có `Ctrl-P`; `d` = kill hẳn terminal, không in trên statusline). Panel đặt `buftype=nofile` nên **WinList
chính không liệt kê nó** (v7.233: `WinListIsWinList()` / `WinListIsSpecial()` /
`s:IsPanelBuf()` đều coi `__TermList__` là panel); ẩn/hiện vùng terminal
(`Ctrl-P`) thì panel đi kèm.

**Cao bằng nhau (v7.235, còn 1/4 từ v7.240)** — panel và cửa sổ terminal **cùng cao 1/4 màn hình**
(`max([8, lines/4])`); bấm **`Enter` `Enter`** (căn đều) thì `wincmd =` xong
`s:TermAreaFixHeights()` đưa **cả hai về lại đúng 1/4** đó (panel lấy đúng chiều
cao của cửa sổ terminal đang có). Thân panel **không in dòng gợi ý phím** nữa —
statusline panel đã ghi `[termlist] n:new r:name q:quit`, còn
statusline của panel WinList chính giờ có nhãn `[winlist]` trước `Tabs …`.

**Statusline panel/terminal = y hệt cửa sổ code (v7.251)** — statusline của
**panel WinList**, **panel termlist** và **cửa sổ terminal** KHÔNG nhúng
`%#nhóm#` nữa: Vim tự tô `StatusLine` cho cửa sổ **đang focus** và
`StatusLineNC` (xám) cho cửa sổ khác, đúng như cửa sổ code. (Trước đó nhúng
nhóm riêng `HaozTermSL` nên Vim luôn vẽ màu đó kể cả khi không focus — đổi màu
theo focus phải dựa vào `g:statusline_winid`, biến này không có trên Vim cũ.)
Nội dung: `[winlist] Tabs [1] … 1/1`, `[termlist] n:new r:name q:quit`,
`[terminal] Ctrl P: toggle termlist+terminal` (đặt tên bằng `r` thì thành `[terminal · tên] Ctrl P: …`).

**Không còn message khi mở terminal (v7.257)** — chuyển sang buffer terminal
giờ dùng `silent! buffer` (không in `"!/bin/tcsh" [Modified] --No lines in
buffer--`), và `s:TermWake()` gọi `echo ''` để xoá dòng thông báo còn sót ở đáy
màn hình.

**Màu thân panel termlist = y hệt nội dung WinList (v7.261–7.266)** — dòng đang
chọn dùng marker **`>`** như WinList: nền `#003366`, chữ trắng bold
(`TermListActive` → `WinListActive`), **dấu `>` ĐỎ `#E06C75`**
(`TermListActiveMark` → `WinListActiveMark`, v7.266 — trước đó `>` không có nhóm
riêng nên rơi về màu trắng, nhìn khác WinList), **số thứ tự xanh lá trên nền xanh**
(`TermListActiveNum` → `WinListActiveNum`); dòng thường: số xanh lá
(`TermListHead` → `WinListNumber`), **tên terminal màu chữ thường — đúng màu tên
file trong WinList** (`TermListName` → `Normal`, v7.264; trước đây link sang
`WinListHeader` nên xanh `#61afef`); chữ **`TERMINAL` ở dòng tiêu đề xanh**
`#61afef` như chữ `Tab`, số lượng `(n)` **vàng** `#e5c07b` (`TermListHeader` →
`WinListHeader`, `TermListHeaderNum` → `WinListSplitCnt` — đúng nhóm `[N splits]`);
dòng gợi ý `(chưa có terminal)` hồng mờ (`TermListHint` → `WinListTerminalDim`,
đúng vai trò dòng `(shell)`).
Khớp bằng chữ `TERMINAL` chứ không dựa ký tự `▸/▶` (tránh lệch charset), và
`s:TermBufs()` bổ sung buffer terminal mà `term_list()` bỏ sót (job đã thoát) để
dòng active luôn có marker + nền xanh.

**Tên terminal trong termlist = xanh (v7.256)** — dòng thường: số thứ tự xanh lá
(`TermListHead` → `WinListNumber`) + **tên terminal xanh** `#61afef`
(`TermListName` → `WinListHeader`, đúng màu chữ `Tab` trong WinList). Dùng
`nextgroup=` vì `\zs` không hoạt động trong `:syntax match`; dòng đang chọn vẫn
giữ nguyên nền xanh `WinListActive`.

**Dòng active của termlist có nền xanh (v7.254)** — nhóm `TermListActive` phải
**LINK** sang `WinListActive` (nền `#003366`); link này từng bị xoá khi dọn code
nên dòng đang chọn không có màu. Nay `s:TermListColors()` nối lại 3 link
(`TermListActive`/`TermListHeader`/`TermListHint`) và tự nối lại sau mỗi
`ColorScheme`.

**Kích thước panel termlist (v7.253)** — panel **cao đúng bằng cửa sổ terminal**
(1/4 màn hình) và **rộng đúng bằng cột WinList**; bấm **`Enter` `Enter`** (căn
đều) thì `s:TermAreaFixHeights()` canh lại cả cao lẫn rộng, nên panel không bị
lệch cỡ sau khi kéo vạch chia.

**Dòng active không bị xám (v7.244)** — panel termlist TẮT `cursorline`: `CursorLine` (`#363636`) đè lên nền xanh `WinListActive` (`#003366`) của dòng đang chọn, nên sau khi bấm chuột chọn terminal dòng đó bị xám. Focus đã được hiện bằng statusline sakura/xám nên không cần cursorline.

**Tên terminal trong WinList = hồng sakura (v7.230)** — dòng `[terminal]` (và
dòng `(shell)` ngay dưới) trong **WinList chính** đổi từ chữ xám/trắng sang
**hồng sakura** `#ffb7c5` (cterm `218`), dòng đang active giữ nguyên nền xanh
`#003366` của `WinListActive` chỉ đổi màu chữ; dòng `(shell)` dùng sắc nhạt hơn
`#c78d99` (cterm `175`) + italic. Nhóm màu: `WinListTerminal`,
`WinListTermActive`, `WinListTerminalDim` (khai báo trong `WinListSetupHighlight()`,
rule `syntax match` nằm cuối `WinListApplySyntax()` để thắng ở cùng cột bắt đầu).

**Backspace trong terminal (v7.228)** — GVim gửi phím Backspace cho job dưới
dạng `0x08` (`^H`); shell readline nhận cả `^H` lẫn `^?` nhưng app chạy **raw
mode** (`claude`, `fzf`, `less`, node/ink) thường **chỉ hiểu `0x7f`** → bấm
Backspace như không bấm. Vá bằng `tnoremap <expr> <BS> nr2char(127)`: chỉ áp dụng
khi đang gõ **trong** terminal, Normal/Insert mode của Vim không đổi. App nào lại
cần `^H` thì `:let g:haoz_term_bs_ctrl_h = 1`. Kiểm tra nhanh: chạy `cat -v` trong
terminal rồi bấm Backspace — ra `^?` = `0x7f` (đúng), ra `^H` = `0x08`.

**Độ trễ (v7.177)**: ẩn **7 ms**, hiện lại **16 ms**; lần mở ĐẦU TIÊN ~280 ms là
thời gian shell khởi động (`.cshrc` của bạn dựng prompt màu rất nặng) — các lần
sau dùng lại đúng shell đó nên không phải trả giá này. Đã bỏ `redraw` cưỡng bức
(Vim tự vẽ lại sau mapping; `redraw` tốn thêm 50–100 ms trên VNC) và giảm
`term_wait` từ 100 ms mặc định xuống 15 ms. Nếu từng bật `:let g:haoz_term_log = 1`
thì tắt đi — mỗi lần toggle sẽ ghi file `~/.haoz_term.log`. Cần Vim có `+terminal` (`:echo has('terminal')` = 1,
Vim ≥ 8.0.1795); bản cũ hơn thì chỉ báo lỗi, không treo. Muốn **đóng hẳn** (kill job): `<C-\><C-N>` rồi `:bwipeout!`, hoặc gõ `exit` trong shell.

### 2.1 Toàn bộ phím tắt — sinh từ `maplist()` của chính config

Danh sách dưới đây **sinh tự động từ mapping đang sống** (v7.267, 2026-12-03): bỏ mapping `<buffer>` của panel / cửa sổ F1 / terminal và `<Plug>` nội bộ của plugin. Trong GVim, **`F1`** (mục `▶ TOÀN BỘ PHÍM TẮT`) và **`:HaozKeys`** in lại y nguyên danh sách này — sửa phím trong `.vimrc` thì hai chỗ đó tự đúng, không phải chép tay. Bảng ở đây chỉ để đọc offline.

Tổng **127 mapping**: NORMAL 72 · VISUAL / SELECT 22 · INSERT 20 · CMD-LINE 1 · TERMINAL 12.

#### NORMAL (72 phím)

| Phím | Việc |
|---|---|
| `<CR>` | `:call SplitExpandHandleEnter()<CR>` |
| `0` | `:call GoToTab(0)<CR>` |
| `1` | `:call GoToTab(1)<CR>` |
| `2` | `:call GoToTab(2)<CR>` |
| `3` | `:call GoToTab(3)<CR>` |
| `4` | `:call GoToTab(4)<CR>` |
| `5` | `:call GoToTab(5)<CR>` |
| `6` | `:call GoToTab(6)<CR>` |
| `7` | `:call GoToTab(7)<CR>` |
| `8` | `:call GoToTab(8)<CR>` |
| `9` | `:call GoToTab(9)<CR>` |
| `L` | `:nohlsearch<CR>` |
| `N` | `Nzz` |
| `V` | `<C-v>` |
| `\wh` | `:call WinListFixPanelHeights()<CR>` |
| `\wa` | `:call WinListOpenInAllTabs()<CR>` |
| `\W` | `:call WinListFixWidth()<CR>` |
| `\w` | `:call WinListToggle()<CR>` |
| `ch` | `:call ToggleHaozCommentAtBeginning()<CR>` |
| `cc` | `:call ToggleCommentLine()<CR>` |
| `db` | `&diff ? '[c' : 'db'` |
| `dn` | `&diff ? ']c' : 'dn'` |
| `df` | `&diff ? ':<C-U>call DiffPutAndSave()<CR>' : 'df'` |
| `hh` | `:call ToggleCommentSyntaxHaoz()<CR>` |
| `ml` | `:call ClearAllMarks()<CR>` |
| `mh` | `:call ToggleMarkWord()<CR>` |
| `n` | `nzz` |
| `o` | `<Nop>` |
| `wl` | `:call WinListToggle()<CR>` |
| `x` | `<Nop>` |
| `<F1>` | `:call ToggleVimrcManual()<CR>` |
| `<C-P>` | `:call HaozTermToggle()<CR>` |
| `<C-S-T>` | `:call ReopenLastClosed()<CR>` |
| `<C-W>` | `:call SmartClose()<CR>` |
| `<C-O>` | `:call SmartCtrlO()<CR>` |
| `<C-CR>` | `:call SplitExpandCtrlEnter()<CR>` |
| `<C-B>` | `:call NERDTreePanelToggle()<CR>` |
| `<F10>` | `:call ToggleGvimMenuToolbar()<CR>` |
| `<Del>` | `<Nop>` |
| `<M-z>` | `:set wrap!<CR>` |
| `<C-U>` | `:<C-u>call ToggleCase()<CR>` |
| `<S-Del>` | `dd` |
| `<C-Z>` | `u` |
| `<Home>` | `^` |
| `<M-Right>` | `:call WinListNavRight()<CR>` |
| `<M-Left>` | `:call WinListNavLeft()<CR>` |
| `<C-Down>` | `:tabnext<CR>` |
| `<C-Up>` | `:tabprevious<CR>` |
| `<C-S-Left>` | `vb` |
| `<C-S-Right>` | `vew` |
| `<C-Left>` | `b` |
| `<C-Right>` | `w` |
| `<S-End>` | `v<End>` |
| `<S-Home>` | `v<Home>` |
| `<S-Down>` | `v<Down>` |
| `<S-Up>` | `v<Up>` |
| `<S-Right>` | `v<Right>` |
| `<S-Left>` | `v<Left>` |
| `<C-F>` | `:let @/ = '\<'.expand('<cword>').'\>'<CR>:set hlsearch<CR>` |
| `<C-D>` | `:let @/='\<'.expand('<cword>').'\>'<CR>viw` |
| `<C-X>` | `"+dd` |
| `<C-V>` | `"+p` |
| `<C-C>` | `"+yy` |
| `<C-L>` | `V` |
| `<C-A>` | `ggVG` |
| `<F12>` | `:call CopyFullPath()<CR>` |
| `<F5>` | `:edit!<CR>` |
| `<F7>` | `:call HaozToggleCursorColumn()<CR>` |
| `<C-Bslash>` | `:vs<CR><C-w>w` |
| `<C-N>` | `:tabnew<CR>` |

#### VISUAL / SELECT (22 phím)

| Phím | Việc |
|---|---|
| `<Tab>` | `:<C-u>call VisualModeTab()<CR>gv` |
| `ch` | `:<C-u>call ToggleHaozCommentRangeAtBeginning(line("'<"), line("'>"))<CR>` |
| `cc` | `:<C-u>call ToggleCommentRange(line("'<"), line("'>"))<CR>` |
| `hh` | `:call ToggleCommentSyntaxHaoz()<CR>` |
| `mh` | `:<C-u>call ToggleMarkSelection()<CR>` |
| `<C-U>` | `:<C-u>call ToggleCase()<CR>` |
| `<C-Z>` | `<Esc>u` |
| `<S-Tab>` | `:<C-u>call VisualModeShiftTab()<CR>gv` |
| `<C-S-Left>` | `b` |
| `<C-S-Right>` | `e` |
| `<C-Left>` | `b` |
| `<C-Right>` | `e` |
| `<S-End>` | `<End>` |
| `<S-Home>` | `<Home>` |
| `<S-Down>` | `<Down>` |
| `<S-Up>` | `<Up>` |
| `<S-Right>` | `<Right>` |
| `<S-Left>` | `<Left>` |
| `<C-F>` | `"zy:let @/ = escape(@z, '/\')<CR>:set hlsearch<CR>` |
| `<C-X>` | `"+d` |
| `<C-V>` | `"+p` |
| `<C-C>` | `"+y` |

#### INSERT (17 phím)

| Phím | Việc |
|---|---|
| `<C-S-T>` | `<Esc>:call ReopenLastClosed()<CR>` |
| `<C-Z>` | `<C-o>u` |
| `<Home>` | `<C-o>^` |
| `<C-Left>` | `<C-o>b` |
| `<C-Right>` | `<C-o>w` |
| `<C-S-Right>` | `<S-Right><C-Right>` |
| `<C-S-Left>` | `<S-Left><C-Left>` |
| `<S-End>` | `<C-o>v<End>` |
| `<S-Home>` | `<C-o>v<Home>` |
| `<S-Down>` | `<C-o>v<Down><Left>` |
| `<S-Up>` | `<Left><C-o>v<Up><Right>` |
| `<S-Right>` | `<C-o>v` |
| `<S-Left>` | `<Left><C-o>v` |
| `<C-D>` | `<Esc>viw` |
| `<C-V>` | `<C-r>+` |
| `<C-L>` | `<Esc>V` |
| `<F12>` | `<C-o>:call CopyFullPath()<CR>` |

#### CMD-LINE (1 phím)

| Phím | Việc |
|---|---|
| `<C-V>` | `<C-r>+` |

#### TERMINAL (12 phím)

| Phím | Việc |
|---|---|
| `<C-T>` | `<C-\><C-n>:tabnew<CR>` |
| `<C-PageUp>` | `<C-\><C-n>:tabprevious<CR>` |
| `<C-PageDown>` | `<C-\><C-n>:tabnext<CR>` |
| `<C-W>` | `<C-\><C-n><C-w>` |
| `<M-Right>` | `<C-\><C-n>:call WinListNavRight()<CR>` |
| `<M-Left>` | `<C-\><C-n>:call WinListNavLeft()<CR>` |
| `<C-Up>` | `<C-\><C-n>:tabprevious<CR>` |
| `<C-Down>` | `<C-\><C-n>:tabnext<CR>` |
| `<C-P>` | `<C-\><C-n>:call HaozTermToggle()<CR>` |
| `<F8>` | `<C-\><C-n>:call HaozTermFocusToggle()<CR>` |
| `<BS>` | `nr2char(127)` |
| `<F9>` | `<C-\><C-n>:call HaozTermNew()<CR>` |

---

## 3. Điều hướng

| Phím | Việc |
|---|---|
| `Ctrl-Left/Right` | nhảy theo từ (Normal/Visual/Insert) |
| `Ctrl-Shift-Left/Right` | mở rộng vùng chọn theo từ |
| `Shift-Arrow/Home/End` | chọn text kiểu GUI |
| `Home` | về ký tự đầu tiên (không phải cột 1) |
| `n` / `N` | kết quả tìm kế/trước + tự căn giữa màn hình |
| `Ctrl-O` | mở netrw ngay trong cửa sổ hiện tại; bấm lần 2 để quay lại file cũ |

> Các phím `a h j k l s c v d x p o` bị **disable ở Normal mode trong GVim** > (trong `.gvimrc`) để một lần gõ lệch không xoá mất chữ. Điều hướng bằng phím > mũi tên/chuột hoặc các phím ở trên. Chạy `vim` trong terminal thì các phím đó > vẫn bình thường.

---

## 4. Tab & cửa sổ

**Phóng to & căn đều (v7.222)** — hai việc tách hẳn, không việc nào làm thay việc kia.

`Ctrl-Enter` = **CHỈ phóng to**: thu các cửa sổ code khác về 1 cột (đồng thời tắt `number`/`relativenumber`/`signcolumn`/`foldcolumn` của chúng để không còn dải số dòng thừa) → cửa sổ đang xem chiếm hết phần bên phải, panel WinList/NERDTree vẫn hiện và giữ nguyên bề ngang, không tạo tab mới, không ẩn tab nào. Bấm lại **vẫn phóng to**, không thu về.

`Enter` hai lần trong 350 ms = **CHỈ căn đều**: `wincmd =` rồi trả WinList về `s:PanelWidth()`, NERDTree về `s:NERDTreeColumnWidth()` — không phóng to. Nếu đang phóng to thì Enter-Enter là đường thu về: trả lại các option đã tắt rồi `wincmd =`.

Chỉ có 1 cửa sổ code thì `Ctrl-Enter` không làm gì (không còn gì để thu) — panel không bị ẩn.

| Phím | Việc |
|---|---|
| `Ctrl-\` | chia dọc, focus cửa sổ mới |
| `Ctrl-W` | đóng cửa sổ → đẩy vào stack (nhớ file + tab + vị trí + bề rộng) |
| `Ctrl-Shift-T` | mỗi lần bấm khôi phục **đúng một** thứ, theo đúng thứ tự đã đóng (LIFO thật): cái nào đóng sau cùng thì trả lại trước, không phân biệt tab hay cửa sổ; tab về lại đúng vị trí cũ giữa các tab, cửa sổ về đúng chỗ và đúng bề rộng |
| `Ctrl-Enter` | chỉ phóng to cửa sổ hiện tại |
| `Enter Enter` | chỉ căn đều các cửa sổ (`wincmd =`) |
| `1..9,0` / `Ctrl-Up/Down` | chuyển tab |

`:ClosedInfo` in ra 2 ngăn xếp (tab / file) + danh sách Tab-ID để chẩn đoán.

**Rời Insert khi đổi tab / split (v7.265)** — đang Insert trong cửa sổ code mà bấm chuột sang **tab khác** (thanh tab) hay sang **split khác** thì tự về Normal mode, không gõ nhầm vào file khác (trước đây Vim giữ nguyên Insert ở cửa sổ mới). Cài bằng autocmd `TabEnter` + `WinEnter` → `:stopinsert`, đúng lệnh Vim dành cho việc này (`:h :stopinsert` — "works like typing `Esc` in Insert mode", ví dụ trong help cũng là `au BufEnter scratch stopinsert`); không phải Insert thì lệnh không làm gì nên Normal / Terminal-Job / cửa sổ panel không bị đụng. Thoát Insert cũng là lúc autosave ghi buffer vừa rời. Các chỗ nội bộ tự nhảy cửa sổ đều dùng `noautocmd` nên panel refresh / autosave không kích hoạt 2 event này.

**`gvim -p` mở được 30 tab (v7.267)** — `-p` mở **mỗi file một tab**, nhưng Vim chặn ở option `'tabpagemax'` — **mặc định của Vim là 10**, nên trước đây `gvim -p` với 11 file trở lên thì các file sau "biến mất" (thực ra vẫn nằm trong **argument list**, chỉ không có tab riêng). Config đặt `set tabpagemax=30`. Vượt 30 file: `s:TabPageMaxWarn()` in **một dòng** lúc `VimEnter` (hẹn 400 ms để message khác không đè mất):

```
[tabpagemax] 35 file nhung chi mo 30 tab. 5 file con lai khong co tab rieng
(van trong arg list: :args / :n hoac :b <ten>). Muon mo het: :set tabpagemax=35 roi :tab all
```

Mở **≤ 30** file thì **im lặng**; mở nhiều file mà **không** dùng `-p` (tất cả trong 1 tab) cũng im lặng — không thiếu tab nào. File thừa vẫn mở được bằng `:args`, `:n`, `:b <tên>`. `'tabpagemax'` chỉ giới hạn `-p` và `:tab all`, **không** giới hạn tab tạo tay (`:tabnew`, `Ctrl-\`, NERDTree `T`) — cũng không liên quan mapping `1..9,0` (0 = tab 10). Panel WinList chỉ dựng ở tab đang đứng lúc khởi động, các tab còn lại dựng khi bạn `TabEnter` vào, nên 30 tab không làm chậm lúc mở.

**Nhãn tab có `[M]` NGAY KHI ĐANG INSERT (v7.225)** — nhãn tab (`guitablabel` → `GuiTabLabel()`) dùng cache `s:tablabel_cache`; trước đây cache chỉ được làm mới bởi `TextChanged` (Normal), `InsertLeave`, `BufWritePost` nên **đang gõ trong Insert thì tab chưa có `[M]`** (chậm hơn cả panel WinList). Giờ `s:UpdateCurrentTabLabel()` chạy thêm ở **`TextChangedI`**: vừa gõ ký tự đầu là nhãn tab đổi, và vì chỉ tính lại **đúng tab đang đứng** nên gần như không tốn gì. Panel WinList vẫn gộp theo `g:winlist_patch_insert_ms` (250 ms) nên hai chỗ không còn lệch nhau lâu.

**`[M]` còn sót sau khi thoát Insert (v7.226)** — bẫy của Vim: **autocmd mặc định KHÔNG `nested`**, nên `:write` chạy bên trong autocmd (autosave ở `InsertLeave`, `BufLeave`, `TabLeave`, `FocusLost`…) **bị chặn `BufWritePost`**. Hệ quả: panel WinList đúng (nó đọc trạng thái sống) nhưng nhãn tab vẫn `[M]` dù file đã ghi xong, cho tới sự kiện tab/buffer kế tiếp. Vá 2 lớp:

- `GuiTabLabel()` **luôn tính lại tab đang vẽ** (`v:lnum`) thay vì trả cache — nhãn tab hiện tại không bao giờ lệch với đĩa; tính lại một tab là rẻ.
- Sau mỗi `silent! write` trong `s:AutoSaveWrite()` gọi `s:TabLabelDirty()` → các tab **khác** cũng được dựng lại ở lần redraw sau.

Đừng "sửa" bằng cách thêm cờ `nested` cho autocmd autosave — dễ thành vòng lặp.

---

## 5. Panel trái — WinList + NERDTree

- **WinList** (v7.306) **mặc định BẬT** trở lại (`g:winlist_default_on = 1`): mở panel lúc khởi động, tab mới cũng ON; vẫn bật/tắt **riêng từng tab** bằng `wl` (trạng thái `t:winlist_on` của tab): bật ở tab này không làm tab khác bật, tắt ở tab này không tắt tab khác và không tự mở lại khi quay lại tab đó. Muốn quay lại mặc định đóng (như v7.305): `let g:winlist_default_on = 0`. Khi bật, panel hiện ở cột trái, rộng mặc định **50 cột** (`g:winlist_width`, 15–60; v7.307 từng giảm còn 36, v7.356 đổi lại 50). Nội dung (v7.309/v7.310): **danh sách phẳng** mọi file đang mở ở mọi tab/split, **gom theo thư mục chung** (heading đường dẫn rồi các file `[x] tên [+]` — `x` = số thứ tự tab, đã bỏ số thứ tự file; không còn header Tab, không hiện terminal, không còn dấu `>` — file đang active chỉ được tô nền xanh). Statusline panel: `[winlist] x files x tabs` (tổng file · tổng tab).
- **NERDTree** mở ở nửa dưới cột trái; khi NERDTree mở, cả cột rộng **78 cột** (chừa ≥ 20 cột cho cửa sổ code).
- Dưới mỗi tên file có dòng **đường dẫn**. Mặc định rút gọn còn 5 thành phần cuối (`…/trunk/verification/switch/tests/phase_soc`). Muốn hiện **đầy đủ** (cả tên file, `~` thay cho `$HOME`): `let g:winlist_full_path = 1` (mặc định `0`). Panel có wrap nên đường dẫn dài tự xuống dòng, không bị cắt.
- **Terminal không hiện trong WinList (v7.308)** — WinList chỉ liệt kê file, gom theo thư mục chung (mỗi thư mục 1 dòng heading, các file của nó bên dưới, file active có `>`); terminal không có dòng trong panel và không tính vào `[N splits]`. Statusline panel hiện tổng số file đang mở ngay sau nhãn: `[winlist] <N> files  Tabs … tab/total`.
- **Panel KHÔNG vào được Insert mode (v7.264)** — WinList và termlist là buffer `nofile` chỉ để xem; vào Insert ở đó chỉ sinh `E21: Cannot make changes, 'modifiable' is off`. `s:PanelLockInsert()` map `<buffer>` các phím **mở Insert** (`i I a A o O R gR s S c C gi gI`) sang `<Nop>` — phạm vi buffer nên mạnh hơn `<Nop>` toàn cục của `.gvimrc`, và chạy cả trong `vim`. `<CR>`, `<LeftMouse>`, `<2-LeftMouse>` (và `n r d q` của termlist) **không bị đụng** → double-click / `Enter` vẫn nhảy đích. Lưới an toàn cho đường khác (`:startinsert`, plugin): autocmd `InsertEnter` → `:stopinsert`.

| Phím | Việc |
|---|---|
| `wl` | bật/tắt WinList **riêng tab đang đứng** (v7.305; mặc định bật, tab mới ON, không ảnh hưởng tab khác) |
| `Ctrl-B` | bật/tắt NERDTree (không tự bật WinList; nếu tab đang bật WinList thì giữ nguyên) |
| `Enter` / double-click (trong panel) | mở file / nhảy tới entry (**click đơn chỉ dời con trỏ**) |
| `q` / `r` | đóng panel / refresh |
| `<leader>W` | đồng bộ lại bề rộng panel |
| `<leader>wa` | mở panel ở mọi tab |
| `<leader>wh` | chia lại chiều cao panel (50/50 khi có NERDTree) |

**Cập nhật trạng thái tức thì (v7.221)**: `TextChanged`, `TextChangedI` và `InsertLeave` gọi `s:WinListStatusSoon()` — hẹn 120 ms rồi chạy `WinListRefreshStatus()`, đường này **chỉ dựng lại nội dung** panel (không sửa bề ngang, không refresh NERDTree, không đổi cửa sổ hiện tại) nên dấu `[+]`, cờ `[M]` trên tab, số split và dòng active hiện ra ngay sau khi sửa. Nội dung không đổi thì bỏ qua hẳn (so với `b:winlist_rendered`) — không nháy panel.

**Dấu `[+]` hiện NGAY KHI ĐANG INSERT (v7.224)** — trước đây đang Insert/Replace thì phải hoãn tới `InsertLeave` mới thấy `[+]`, vì đường refresh thường phải `wincmd` sang panel rồi quay lại (làm vậy giữa phiên gõ là mất chữ). Giờ: `TextChangedI` → `s:WinListPatchInInsert()`, hẹn `g:winlist_patch_insert_ms` (**mặc định 250 ms**, dài hơn 120 ms vì đường này dựng lại cả danh sách) rồi ghi **thẳng vào buffer panel** bằng `setbufline()`:

- **không** `wincmd`, không đổi buffer hiện tại, con trỏ không nhảy, không phá phiên gõ;
- chỉ ghi **những dòng thật sự khác** và **chỉ khi số dòng panel không đổi** (mở/đóng buffer thì để đường refresh đầy đủ lo);
- không đụng bề ngang panel, không refresh NERDTree;
- Visual/Select vẫn hoãn tới `InsertLeave`; **Vim < 8.1** (không có `setbufline()`) giữ hành vi cũ — không lỗi.

Tắt: `let g:winlist_patch_insert = 0`. Đổi nhịp: `let g:winlist_patch_insert_ms = 400`.

Nhãn tab (`[M]`) thì **không phải chờ** 250 ms đó: nó cập nhật ngay ở `TextChangedI` (xem §4).

**Nhảy file: đúng SPLIT, và con trỏ không nằm lại panel (v7.141)**

- `s:WinListWindowInTab()` chọn cửa sổ có **số hiển thị trùng dòng entry** trong tab ghi trên header (không phải "cửa sổ đầu tiên chứa file đó"), rồi mới fallback tab hiện tại.
- `s:WinListRefocusTick()` — nếu bạn chỉ click vào panel mà không double-click, sau `g:winlist_refocus_ms` (mặc định **1500 ms**) con trỏ tự về cửa sổ nội dung. Không cần double-click lần thứ hai để "thoát" panel.
- `s:WinListReassertTick()` bám lại buffer đích 4 nhịp (~750 ms) sau cú nhảy, và panel của tab đích bị **hoãn 500 ms** (`s:EnsureWinListInTab`) để `topleft split` không chen ngang đúng lúc nhảy — trước đây chính nó làm con trỏ dừng ở file khác (b.c thay vì a.c).
- `CombinedPanelOpen()` trả con trỏ về **đúng cửa sổ cũ** (`prev_win + 1`, vì panel luôn chèn ở vị trí đầu), không dùng "first content window".

**Layout cột trái (v7.153)** — khi bật NERDTree, ba cột nằm SONG SONG:

```
NERDTree | WinList | code
```

- `Ctrl-B` **không đóng** WinList: `:NERDTree` chèn cột trái ngoài cùng, WinList
  giữ nguyên cột giữa, cửa sổ code bên phải. Có bảo hiểm: nếu `:NERDTree` chiếm
  mất cửa sổ code thì buffer cũ được mở lại ở split phải.
- Mỗi cột một bề ngang **riêng**: WinList = `g:winlist_width` (50),
  NERDTree = `g:NERDTreeWinSize` (78) — `s:ColumnWidth()` và
  `s:NERDTreeColumnWidth()`. `s:WinListEnforceWidth()` **chỉ** quản WinList,
  không bao giờ resize NERDTree, nên kéo cột nào cũng không bị giành nhau.
- Tắt NERDTree → còn `WinList | code`, WinList vẫn 50.
- Ép lại bằng tay: `<leader>W` (`:WinListFix`).

**Không còn tự resize bề ngang (v7.154)** — bạn **kéo vạch chia bao nhiêu thì giữ đúng bấy nhiêu**: đã bỏ hết autocmd tự `vertical resize` (`WinEnter`/`TabEnter`/`VimResized`/`CursorHold`). Đồng bộ chỉ xảy ra khi: `<leader>W` (`:WinListFix`), hoặc lúc **bật/tắt NERDTree** (`SyncNERDTreeWidth()` đặt NERDTree = 78, `WinListFixWidth()` đặt WinList = 50).

Panel **chỉ refresh khi con trỏ đang ở cửa sổ code** (v7.156): `s:RefreshPanelsSoon()`
gọi cả `WinListRefreshSoon()` **và** `:NERDTreeRefreshRoot` — tối đa 1 lần/300 ms.
Đứng ở panel (vừa kéo vạch chia) thì bỏ qua, nên không có lần dựng lại panel nào
chen vào lúc bạn đang chỉnh layout.

**Khi con trỏ vào cửa sổ code (v7.157)**: `s:RefreshPanelsSoon()` refresh nội dung
**và** trả 2 panel về cỡ cấu hình — `WinListFixWidth()` (WinList = `g:winlist_width`,
50) + `SyncNERDTreeWidth()` (NERDTree = `g:NERDTreeWinSize`, 78). Nên: kéo vạch
chia thoải mái khi còn ở panel, bấm sang code là layout tự về chuẩn. Header dài hơn bề ngang panel được **cắt
bớt** thay vì xuống dòng (trước đây kéo panel hẹp là header wrap thành 2 dòng).

**Toggle theo từng tab — mặc định BẬT (v7.306)**

- Khởi động: WinList **bật** (`g:winlist_default_on = 1`; `g:winlist_always = 0`) — `s:StartupWinList()` mở panel lúc VimEnter; tab mới (`:tabnew`, `gf` mở tab, `T` của NERDTree…) cũng ON.
- `wl` / `<leader>w` / `:WinList` tắt panel cho **tab hiện tại** (`t:winlist_on = 0`) và không tự mở lại khi quay lại tab; `wl` lần nữa / `:WinList` bật lại. Bật/tắt ở tab này **không ảnh hưởng tab khác**.
- `TabEnter` → `s:EnsureWinListInTab()` dựng/refresh panel cho tab đang ON; NERDTree (`Ctrl-B`) mở kèm WinList khi tab đang ON, tab đã tắt thì NERDTree mở một mình.
- `let g:winlist_default_on = 0` = mặc định đóng như v7.305; `let g:winlist_always = 1` = kiểu cũ bỏ qua toggle; `let g:winlist_enabled = 0` vẫn tắt hẳn mọi tính năng WinList.

Lệnh: `:WinList`, `:WinListClose`, `:WinListFix`, `:WinListRefresh`, `:WinListAllTabs`, `:WinListFixH`.

**Double-click trong panel** không còn phụ thuộc vào `<2-LeftMouse>` của Vim mà **tự phát hiện**: `<LeftMouse>` map sang chính nó rồi gọi `s:WinListClick()`; hai click trên cùng một dòng trong khoảng `g:winlist_dblclick_ms` (**mặc định 1200 ms**, cố ý không dùng `&mousetime` 500 ms vì VNC/NFS làm 2 click tới chậm hơn ngưỡng của Vim) thì nhảy. Click vào **dòng path** cũng nhảy — hàm tự lùi lên dòng entry gần nhất (≤ 3 dòng). `s:WinListJumpEntry()` chặn nhảy hai lần trong 0.25 s nên `<2-LeftMouse>` (nếu Vim vẫn bắn) không làm nhảy đúp.

**Panel không có Select/Visual bằng chuột** (v7.123): `setlocal selectmode=` + `<LeftDrag>`/`<LeftRelease>`/`<C-LeftMouse>` và `x<LeftMouse>` đều map `<Nop>` → kéo chuột không tạo vùng chọn, Ctrl-click không mở file oan. Chỉ **double-click** hoặc **`Enter`** mới mở file; click đơn chỉ dời con trỏ trong panel.

**Nhảy file: nhanh và đúng cửa sổ (v7.125)**

- Tìm cửa sổ đích bằng cách **quét buffer theo tên file + đuôi đường dẫn** (`s:WinListBestBuffer()`), rồi `bufwinnr()` trong tab hiện tại → tab in trên header → các tab còn lại. Không dùng `win_gotoid()`/`getbufinfo()` nên chạy được cả trên Vim 8.0 cũ (trước đây thiếu 2 hàm đó là cửa sổ đích bị bỏ qua, tab nhảy mà con trỏ vẫn nằm ở panel).
- Nhảy xong **giữ yên panel 0,2 s** (`s:WinListGoQuiet()`), rồi hẹn **một lần dựng lại panel sau 300 ms** bằng timer (`s:WinListAfterJumpRefresh()`) để cập nhật dấu `>` / `◀` active. Trước đây chặn 0,8 s nên panel **không cập nhật**; còn dựng lại ngay lập tức thì lag trên NFS. Đo thực tế: **0,6 ms** cho cú nhảy, panel vẫn đúng dấu active sau 500 ms.
- Dòng entry **đang active** được đệm space cho kín nền xanh (`> 1: b.c␣␣␣…`); `s:WinListEntryName()` cắt khoảng trắng đuôi + ` [+]` trước khi so tên file — không cắt thì `fnamemodify(':t')` ra `'b.c      '` và **không khớp buffer nào**, nên click vào chính dòng active sẽ không nhảy.

Không nhảy được thì đứng trong panel chạy `:WinListDiag` — in ra `filetype`, mapping `<LeftMouse>`/`<2-LeftMouse>` có tồn tại không, dòng đang đứng, **tên file + thư mục parse được**, **buffer khớp được (`best buffer`)**, `bufwinnr`, `b:winlist_hdr_tids`, và số click đã đếm.

**Bug đã sửa (v7.121)** — `Enter`/double-click trong panel không nhảy dù mapping vẫn bắn: `WinListJump()` cần `b:winlist_hdr_tids` để biết dòng header thuộc tab nào, nhưng biến đó **chỉ** được set trong `s:WinListRefresh()`; panel thật lại được dựng bằng `WinListRefreshAllTabs()` (đường chạy ở gần như mọi event) → map rỗng → `real_tab = -1` → hàm thoát ngay. Vá: set `b:winlist_hdr_tids` ở **cả hai** đường render, và fallback lấy số tab in trên header (`=== Tab N`) khi map rỗng.

---

## 6. Comment / Mark / Câu mẫu

| Phím / lệnh | Việc |
|---|---|
| `cc` | toggle comment (leader tự nhận theo filetype: `//` `#` `%` `"` `;` `>`) |
| `hh` | thêm tag haozxje ở **cuối** dòng |
| `ch` | thêm tag haozxje ở **đầu** code |
| `mh` | mark từ dưới con trỏ (Normal) / vùng chọn (Visual) |
| `ml` | xoá toàn bộ mark trong buffer |
| `dd` / `dm` (GVim) | chèn câu mẫu / menu chọn câu — chèn **dòng mới dưới** con trỏ, giữ đúng lề |
| `:SentenceAdd`, `:SentenceList` | thêm / xem danh sách câu mẫu |

---

## 7. Fold

| | `.md` | `.sv` `.v` `.svh` `.svt` `.svti` |
|---|---|---|
| Cách tính cấp | `foldmethod=indent`, **4 space = 1 cấp** | `foldmethod=indent` |
| Mở file | mở **hết** (`foldlevel=99`) | `foldlevel=3` |
| `za` | đóng/mở fold đang đứng | giống |
| `zo` | mở hết ⇄ gập về mức 2 | mở hết ⇄ gập về mức 3 |
| `zA` | — (dùng `za`) | toggle fold hiện tại + **toàn bộ node con** |
| Dòng fold hiện | `▸ <tiêu đề>  ⋯ N dòng` | `▸ <dòng đầu>  ⋯ N dòng` |

`zc` `zC` `zO` `zM` `zR` vẫn là lệnh gốc của Vim. `:MdRefold` áp lại cấu hình fold cho buffer markdown đang mở.

---

## 8. Markdown (`.md`)

- Chỉ dùng **syntax tô màu** + fold + nowrap. Toàn bộ formatter của plugin **đã tắt** (`g:md_ftplugin_enable = 0`); muốn bật lại thì đặt biến đó = 1.
- Màu: `` `code` `` xanh lá, `` `path/có/slash` `` xanh biển, dấu fence (3 backtick) **cam**, dòng `| --- |` (và dòng `---  ---  ----` của bảng viết tay) xanh biển.
- Trong fence có ghi ngôn ngữ (```` ```systemverilog ````, ```` ```verilog ````, ```` ```c ````…) thì nội dung được tô theo ngôn ngữ đó (`g:md_fenced_languages`).
- **Hai chế độ theo dòng đầu file** (v7.301, 2026-12-15): dòng 1 là `0 Contents` → **note text thuần** (khuôn §16): đề mục số+space thụt `(cấp−1)×4` (số vàng `mdHeaderNum`, chữ theo cấp `mdHeader`…`mdHeader6`), vùng `0 Contents` (`mdContents`/`mdTocNum`/`mdTocBullet`), bullet `- ` thụt 4–7 / 8–11 / ≥12 (đỏ / vàng / cyan), bảng text ` | ` (dấu `|` xám `mdTableBorder`, dòng kẻ `-+-` xanh biển `mdTableHead`), `[image: …]` (`mdImg`), link `(http…)` (`mdLinkUrl`), dòng `---` (`mdSeparator`); code thụt sâu chỉ chữ trắng thường; **khối code trong hàng rào ```[ngôn ngữ] … ``` (chỉ code mới dùng fence, v7.304) được tô như chế độ markdown**: dòng fence CAM `mdFence`, bên trong theo ngôn ngữ (`g:md_fenced_languages`) hoặc trắng nếu không ghi ngôn ngữ; buffer có ``` tự dùng sync 120/360, không có ``` giữ `minlines=1`. Note markdown cũ (dòng đầu `# Contents` / front-matter) vẫn tô y như các gạch đầu dòng trên. Ép chế độ: `let g:md_plain_text = 0` hoặc `1`.
- **Theo link nội bộ**: đặt con trỏ lên `[chữ](#anchor)` rồi `<C-]>` hoặc **double-click** → nhảy tới tiêu đề khớp slug; nhảy xong tự về Normal mode.
- Các lệnh format **chỉ có khi bật ftplugin** (`let g:md_ftplugin_enable = 1`): `:MdFormat` (format cả file: căn bảng, sửa tiêu đề, đệm space trong fence…), `:MdFormatTable`, `:MdAutoFormat`. Mặc định chúng **không tồn tại**.
- `.md` mở ra là **nowrap** (mọi file khác cũng nowrap; `<M-z>` để bật lại).

---

## 9. Statusline

```
[12:431-4sp-md-V7.236] ~/.vimrc
```

Khối `[…]` đứng **trước tên file** (v7.236 — đồng bộ với `[winlist] Tabs …` của
panel WinList và `【termlist】 …` của panel terminal; trước đây khối bị căn phải).

Bốn mục nằm trong **một cặp ngoặc**, cách nhau bằng dấu `-` (v7.229; trước đây là 4 khối rời sát nhau `[CL12:TL431][4sp][md][V7.226]`):

| Mục | Nghĩa |
|---|---|
| `<dòng>:<tổng>` | dòng hiện tại / tổng số dòng buffer (chỉ số, không ghi `CL`/`TL`) |
| `<cỡ><tb\|sp>` | indent dò từ nội dung: `4sp` = 4 dấu cách, `8tb` = tab, `mix` = trộn |
| `<filetype>` | filetype/syntax (`none` nếu buffer rỗng) |
| `Vx` | version của `.vimrc`, đọc từ header lúc khởi động |

Cửa sổ **đang focus** (`StatusLine`): nền `#001933` — đúng nền statusline của panel WinList (`WinListSLLabel`), chữ `#00ffff` — đúng màu `CursorLineNr` (số hàng của dòng con trỏ đang đứng). Cửa sổ **không focus** (`StatusLineNC`): chữ xám `#6c6c6c` trên nền `#1c1c1c` — mờ hẳn, nhìn là biết cửa sổ nào đang làm việc.

Nền đổi theo mode: `#001933` (Normal), cam `#661900` (Insert), xanh lá `#006619` (Replace) — **chữ giữ nguyên `#00ffff` cho cả 3 mode** (`s:haoz_sl_insbg` / `s:haoz_sl_repbg` chỉ đổi nền). Màu được đặt trong `s:StatusLineColors()` và gắn với autocmd `ColorScheme`, nên `colors/haoz.vim` (đặt `StatusLine`/`StatusLineNC` màu xanh) không ghi đè được.

---

## 10. Tự động hoá

| Tính năng | Mặc định | Tắt bằng |
|---|---|---|
| **Auto-save** (ghi sau **1 s** ngừng sửa ở Normal; **nhấn `Esc` thoát Insert là ghi ngay** (`InsertLeavePre`), rời buffer / rời cửa sổ / rời tab / mất focus / thoát Vim cũng ghi **ngay** — kể cả khi đang `diffsplit`/`gdiff`; trong lúc đang gõ ở Insert thì **chưa** ghi) | bật | `let g:autosave_enable = 0`* |
| **Auto-detect indent** kiểu VSCode (quét ≤ 1000 dòng — `g:haoz_autoindent_maxlines`, v7.303; trước 5000 — đặt `shiftwidth`/`expandtab` theo file) | bật | `let g:haoz_autoindent = 0` |
| **Tự nạp lại file** khi file bị ghi từ ngoài (chỉ khi buffer không có sửa chưa ghi) | bật | `let g:haoz_checktime_safe = 0` |
| **Auto-format markdown** | **tắt** | bật: `let g:md_autoformat = 1` |
| `autoread` của Vim | **tắt** | (để tránh reload liên tục trên NFS) |

**Đo bề rộng thụt (v7.219)** — `.editorconfig` → auto-detect (thiên về **space**) → mặc định 4 space khi không đo được gì. `s:HaozAutoIndent()` (đặt `tabstop`/`shiftwidth` thật) và `s:DetectIndent()` (statusline `[Nsp]`) gọi **chung một hàm** `s:DetectIndentInfo()`.

1. **`.editorconfig` thắng tất cả**: tìm ngược lên từ thư mục file tới `/`, ghép các section khớp tên file (section sau đè section trước), đọc `indent_style`, `indent_size`, `tab_width`. `indent_size = tab` thì dùng `tab_width`.
2. **Thiên về SPACE**: TAB chỉ được chọn khi số dòng thụt TAB **≥ 2 lần** số dòng thụt space (`g:haoz_indent_tab_ratio`, đặt `1` để quay lại "đa số đơn thuần"). File 50/50 hay 70/30 TAB đều ra space.
3. **Quét trải đều cả file**, tối đa `g:haoz_autoindent_maxlines` dòng (mặc định **1000** từ v7.303; trước là 5000); file dài hơn thì lấy mẫu bước nhảy `stride`.
4. Với mỗi cặp dòng liên tiếp có thụt **tăng**, ghi nhận delta (2–8); bề rộng = delta **xuất hiện nhiều nhất**; hoà thì lấy số nhỏ. Dòng trống **không** cắt mạch so sánh.
5. **Không có delta nào** → **GCD** của mọi bề rộng thụt (quy tắc cổ điển của Vim), không dùng "bề rộng nhỏ nhất".
6. **File không có dòng nào thụt** → dùng `g:haoz_indent_default` = **`'4sp'`** (thói quen của bạn).
7. File **trộn** hai kiểu vẫn áp theo đa số; statusline thêm dấu `*` (`[2sp*]`, `[4tb*]`).

Ép cứng mọi file: `let g:haoz_indent_force = '4sp'` (mặc định rỗng = không ép). Ép tay một buffer: `:IndentSet 4sp` (không gõ gì cũng là 4sp), `:IndentSet 2sp`, `:IndentSet 4tb`.

Chẩn đoán khi nghi ngờ: `:HaozIndent` — in số dòng thụt TAB / space, kết quả bộ dò (`kind`, `unit`, `mixed`), `.editorconfig` đọc được, và các option buffer đang dùng (`expandtab tabstop shiftwidth softtabstop`, `b:haoz_indent_*`).

**File `.md` và autoread (v7.125)**: mặc định của md (`nowrap`, `shiftwidth=4`) chỉ được đặt **lần đầu** buffer được nạp (`s:MdBufferDefaults()` + cờ `b:haoz_md_defaults`). Trước đây autocmd chạy ở **mọi** `BufReadPost`/`WinEnter` nên sau mỗi lần file bị ghi lại từ ngoài (Claude sửa file chẳng hạn), `wrap` bạn tự bật bị đè về 0. Giờ bật wrap là giữ nguyên qua reload.

\* `g:autosave_enable = 0` tắt hẳn auto-save; `g:autosave_delay` là số ms chờ sau thay đổi cuối (mặc định `1000`; đặt `0` cũng tắt). Tắt rồi thì chỉ ghi khi bạn tự `:w`.

**File lớn + auto-save (v7.303)**: buffer ≥ `g:autosave_big_bytes` (mặc định **1 MB**) hoặc ≥ `g:autosave_big_lines` (**5000** dòng) **không ghi đồng bộ ngay** khi `Esc`/rời buffer/`CursorHold` — chỉ hẹn giờ `g:autosave_big_delay` (**1500 ms**) rồi mới ghi (ghi 3-4 MB qua NFS làm treo hẳn sau mỗi lần Esc). `TextChanged` cũng hẹn `big_delay`; `VimLeavePre` ghi nốt mọi buffer lớn đang chờ trước khi thoát; `:w` vẫn như cũ. Về hành vi cũ: `let g:autosave_big_bytes = 0` và `let g:autosave_big_lines = 0`.

**Tối ưu file lớn khác (v7.303)**: md dùng `b:haoz_indent_unit=4` điền sẵn từ `s:MdBufferDefaults()` nên statusline `[4sp]` không quét lại 5000 dòng sau mỗi lần sửa (111 ms → 0.03 ms/lần đo trên file 35k dòng); chế độ syntax text thuần (`0 Contents`) bỏ region, `syn sync minlines=1 maxlines=10`; `s:HaozIndentLineRefresh()` bỏ qua `IndentLinesReset` khi cửa sổ đã có vạch và `shiftwidth` không đổi.

**Chế độ diff (`:diffsplit`, `gdiff`, `vim -d`)**: bạn sửa bên trái rồi nhảy sang bên phải/cửa sổ khác — file vẫn được ghi ngay, **không cần focus lại tab đã sửa**. Lý do: mọi event rời (`BufLeave`, `WinLeave`, `TabLeave`, `BufWinLeave`) đều truyền buffer vừa rời vào `s:AutoSaveNow(<abuf>)`, và timer có fallback `s:AutoSaveWrite()`: nếu buffer đó không còn là buffer hiện tại thì nó tự `noautocmd` nhảy sang cửa sổ/tab đang hiển thị buffer (kể cả tab khác), ghi, rồi trả lại đúng tab/cửa sổ cũ.

**`df` ghi luôn file đích (v7.223)**: `:diffput` sửa buffer **bên kia** nên Vim không phát event nào cho buffer đó (`TextChanged` chỉ bắn cho buffer hiện tại) → autosave không thấy, trước đây phải click sang cửa sổ đích mới lưu. Giờ `df` gọi `DiffPutAndSave()`: chạy `dp` rồi sau 20 ms ghi mọi buffer đang modified bằng `s:AutoSaveWrite()`. `df`/`dn`/`db` là mapping `<expr>` — ngoài diff chúng chạy đúng lệnh gốc nên `dfa`, `dn`… vẫn bình thường.

**Tương thích Vim**: danh sách event đó được đăng ký bằng vòng lặp + `exists('##Event')`, nên Vim cũ thiếu `InsertLeavePre` (chỉ có từ Vim 8.2) **không** báo `E216` và **không** bị cắt phần còn lại của `.vimrc`. Trên Vim 9.1 mọi event đều có → ghi sớm nhất có thể.

---

## 11. Font & tiếng Việt (GVim)

Thứ tự font (tự lùi nếu thiếu): **JetBrains Mono NL → JetBrains Mono → Noto Sans Mono → DejaVu Sans Mono**, cỡ **5pt**. Sửa trong `.vimrc` (dòng `guifont`) hoặc `.gvimrc`.

**Thanh cuộn ngang (v7.125)**: `set guioptions+=b` trong khối `has('gui_running')` → GVim có thêm scrollbar ngang ở đáy cửa sổ (thanh dọc vẫn giữ nguyên). Thanh ngang chỉ chạy khi buffer ở `nowrap` **và** dòng dài hơn bề ngang cửa sổ; file đang `wrap` thì thanh này không có gì để cuộn.

### Cài font đóng gói sẵn
Repo có `.vim/fonts.b64` (554 KB) — **một file text** chứa 4 nét **JetBrains Mono NL** (bản **KHÔNG ligature**: `->`, `!=`, `>=` hiện đúng từng ký tự), dùng khi chỉ copy-paste được qua clipboard.

**Cách 1 (khuyên — chỉ mở GVim 1 lần):** chạy trong terminal, **trước khi** mở GVim:
```bash
mkdir -p ~/.local/share/fonts && base64 -d ~/.vim/fonts.b64 | \
  tar -xz -C ~/.local/share/fonts && fc-cache -f
fc-list | grep -i jetbrains       # thấy 4 dòng là xong
```

**Cách 2 (lưới an toàn):** cứ để `.gvimrc` tự giải nén khi mở GVim lần đầu; nếu lần đó chưa nhận font thì **mở lại GVim đúng 1 lần** nữa (fontconfig chỉ đọc danh sách font lúc tiến trình khởi động; sau đó không bao giờ lặp lại).

**Cách 3:** cài bằng gói: `sudo apt install fonts-jetbrains-mono` (hoặc `sudo dnf install jetbrains-mono-fonts`).

Kiểm tra bằng mắt:
```vim
:echo 'Tiếng Việt: ắ ằ ẳ ẵ ặ ế ề ể ễ ệ ố ồ ổ ỗ ộ ớ ờ ở ỡ ợ ứ ừ ử ữ ự ỳ ỵ ỷ ỹ đ Đ'
```

---

## 12. Xử lý sự cố

| Triệu chứng | Nguyên nhân / cách xử |
|---|---|
| `.md` không có màu, không fold | thiếu `~/.vim/syntax/md.vim`; kiểm tra `:set ft?` phải ra `md` (nếu ra `markdown` là thiếu ftplugin/dòng `au … *.md setlocal ft=md`) |
| GVim báo `E596: Invalid font(s)` | font chưa cài → làm mục 11, hoặc đổi `guifont` sang font có sẵn |
| Dấu tiếng Việt bị rơi/lệch | file ở dạng **NFD** → chuẩn hoá NFC (`python3` + `unicodedata.normalize`), không phải lỗi font |
| File tự reload, mất dòng đang sửa | đã tắt `autoread`; file có sửa chưa ghi sẽ **không** bị nạp đè (dùng `:e!` nếu muốn nạp đè) |
| `F11` không làm gì | thiếu `wmctrl` (và `xrandr`/`xprop` để căn giữa) |
| Panel trái hẹp quá / rộng quá | `let g:winlist_width = 50` (15–60) · NERDTree: `let g:NERDTreeWinSize = 78` |
| Đang gõ ở Insert mà tên file trong WinList **chưa** có `[+]` | đó là thiết kế cũ; bản này có (`s:WinListPatchInInsert()`, 250 ms). Nếu vẫn chậm: kiểm tra Vim ≥ 8.1 (`:echo exists('*setbufline')`) và `:echo g:winlist_patch_insert` (phải khác 0) |
| Muốn xem Vim đang nạp những file nào | `:scriptnames` |

---

## 13. Tùy chọn hay dùng

```vim
let g:winlist_width      = 50     " bề ngang panel WinList
let g:winlist_status_ms  = 120    " trễ cập nhật trạng thái panel (Normal)
let g:winlist_patch_insert_ms = 250  " trễ cập nhật [+] KHI ĐANG INSERT
let g:winlist_patch_insert = 0    " tắt hẳn đường cập nhật [+] trong Insert
let g:NERDTreeWinSize    = 78     " bề ngang cột trái khi NERDTree mở
let g:haoz_win_w         = 1600   " kích thước khi bấm F11 (thu nhỏ)
let g:haoz_win_h         = 900
let g:autosave_delay     = 1000   " ms
let g:autosave_big_bytes = 1048576  " file >= 1MB: auto-save hẹn giờ thay vì ghi ngay
let g:autosave_big_lines = 5000     " buffer >= 5000 dòng: như trên (0 = tắt)
let g:autosave_big_delay = 1500     " ms chờ trước khi ghi file lớn
let g:haoz_autoindent_maxlines = 1000 " số dòng quét dò indent (v7.303, trước 5000)
let g:haoz_autoindent    = 0      " tắt auto-detect indent
let g:haoz_checktime_safe= 0      " tắt tự nạp lại file
let g:md_autoformat      = 1      " bật lại auto-format markdown
let g:md_ftplugin_enable = 1      " bật lại toàn bộ ftplugin md
let g:md_fence_bg        = '#363636'  " nền khối ``` (mặc định 'NONE' = tắt)
let g:md_fenced_languages = [...] " ngôn ngữ được tô trong fence
```

---

## 14. Cấu trúc repo

```
.vimrc                 cấu hình chính (có comment tiếng Việt; manual đầy đủ ở F1)
.gvimrc                phần GVim-only (disable phím nguy hiểm, dd/dm)
.vim/plugin/           NERDTree, indentLine, sleuth, bookmark, verilog_systemverilog…
.vim/colors/haoz.vim   colorscheme
.vim/syntax/md.vim     syntax markdown + note text thuần (2 chế độ theo dòng đầu; text thuần: không region, sync minlines=1 — v7.303)
.vim/ftplugin/md.vim   ftplugin markdown (mặc định TẮT — xem mục 8)
.vim/fonts.b64         JetBrains Mono **NL** (base64, 4 nét, không ligature)
.vim/fonts/*.ttf       JetBrains Mono NL (bản nhị phân, nếu có)
```

---

## 15. Ghi chú khi sửa cấu hình

- `.vimrc` có comment tiếng Việt ngay tại chỗ; giải thích dài vẫn nên đưa vào **manual F1** (hàm `s:VimrcManualContent()`, các dòng `call add(l:L, …)`).
- Mỗi lần sửa phải **bump `Version`** trong header box (statusline đọc từ đó) và cập nhật mục tương ứng trong F1.
- **Danh sách phím trong F1 KHÔNG chép tay**: `s:MappingLines()` sinh từ `maplist()` lúc mở F1 (`:HaozKeys` dùng chung hàm này), nên không phải sửa gì khi thêm/đổi mapping. Bảng ở §2.1 của README là bản chép để đọc offline — lệch thì lấy F1 làm chuẩn.
- Khung header phải rộng đúng **78 ký tự**.
- File trong `.vim/` dùng **LF**; `.vimrc`/`.gvimrc` có thể CRLF.

---

## 16. Cách viết file `.md` — NOTE TEXT THUẦN (2026-12-15)

Đây là **toàn bộ** quy ước viết note. Từ 2026-12-13 note `.md` là **text thuần**: file vẫn đuôi
`.md` nhưng **không chứa cú pháp markdown nào** (đọc bằng VS Code, dán sang OneNote, gập được
trong Vim bằng `foldmethod=indent` + `shiftwidth=4`). Khuôn cũ (heading `##`, bảng `| … |`,
fence ```` ``` ````, thụt 4 space theo heading) **không dùng nữa**.

Bản đầy đủ để dạy lại cho người/Claude khác + file mẫu + script:
`C:\Users\nguyenanhhao\claude-workspace\style\plain_md_style.md`,
`...\style\plain_md_sample.md`, `...\scripts\vault2txt.py` (converter), `...\scripts\plain_md_check.py`.

### 16.1 Contents — mục 0

- Dòng đầu file luôn là đề mục số 0: `0 Contents` (cột 0).
- Liệt kê TOÀN BỘ đề mục của file theo đúng số và tên, mỗi mục là một bullet `- <số> <tên>`.
- Bullet thụt theo cấp của đề mục: `4 + (cấp − 1) × 4` space — cấp 1 → 4, cấp 2 → 8, cấp 3 → 12, cấp 4 → 16.
- Không có dòng trống giữa `0 Contents` và các bullet; sau bullet cuối là 1 dòng trống rồi tới đề mục 1.
- Số đề mục trong thân file bắt đầu từ `1` (mục 0 chỉ là mục lục).

````text
0 Contents
    - 1 Overview
        - 1.1 Scope of the sample
        - 1.2 Reading tip
    - 2 Header format
        - 2.1 Packet layout
            - 2.1.1 VLAN tag
            - 2.1.2 Length field
                - 2.1.2.1 Detail
    - 3 Config example
        - 3.1 Register snippet
        - 3.2 Picture
    - 4 Open issues

1 Overview
````

### 16.2 Đề mục — đánh số phân cấp

- Đánh số `1`, `1.1`, `1.1.1`, `1.1.1.1` (riêng mục đầu là `0 Contents`); mỗi cấp thêm một đoạn
  số; **không nhảy cấp**, **không** có đề mục không số; không có dòng tiêu đề riêng.
- Thụt lề đề mục cấp n = **`(n − 1) × 4`** space: cấp 1 → 0, cấp 2 → 4, cấp 3 → 8, cấp 4 → 12.

| STT | Cấp | Ví dụ | Thụt | Nội dung dưới nó |
|---|---|---|---|---|
| 1. | 1 | `1 Overview` | 0 | 4 |
| 2. | 2 | `    1.1 Scope` | 4 | 8 |
| 3. | 3 | `        2.1.1 VLAN tag` | 8 | 12 |
| 4. | 4 | `            2.1.2.1 Detail` | 12 | 16 |

### 16.3 Nội dung và bullet

- Nội dung dưới một đề mục thụt = thụt đề mục **+ 4**.
- Không dùng ký hiệu định dạng: không `#`, không `**`, không `*`, không `` ` ``, không `~~`,
  không `[[…]]`, không `[…](#anchor)`.
- Tên register/field/bit giữ nguyên như spec (`Header_i`, `L3FE_PP_DOS_ATK_0..8`, `0x88a88100`).
- Bullet bắt đầu bằng `- ` (gạch + 1 space) ở cột nội dung; bullet lồng thêm **4 space** mỗi cấp.
- Mục đánh số trong nội dung cũng viết thành bullet `- `. Bullet dài xuống dòng thì dòng sau viết
  thẳng cột với chữ đầu tiên (cột bullet + 2). Khuôn này cũng là khuôn của bullet trong `0 Contents`.

### 16.4 Dòng trống

| STT | Vị trí | Dòng trống? |
|---|---|---|
| 1. | Trước mỗi đề mục (trừ `0 Contents` ở dòng đầu file) | Có 1 |
| 2. | Trước và sau mỗi bảng, mỗi khối code | Có 1 |
| 3. | Giữa `0 Contents` và các bullet của nó | **KHÔNG** |
| 4. | Giữa các dòng nội dung / bullet liền nhau | **KHÔNG** |
| 5. | Đầu file, cuối file | **KHÔNG** |
| 6. | Hai dòng trống liền nhau | **KHÔNG** |

### 16.5 Bảng

- Văn bản thuần, các cột canh bằng khoảng trắng; ô nối nhau bằng `space | space`.
- Cột đầu là **STT** ghi `1.`, `2.`; dưới dòng tiêu đề là dòng kẻ bằng `-`, nối bằng `-+-`.
- Cả bảng thụt đúng cột nội dung; cột canh theo **display width** (chữ Hán rộng 2 cột).

````text
STT | Field  | Size | Note
----+--------+------+--------------------------------
1.  | DMAC   | 6 B  | destination MAC address
2.  | SMAC   | 6 B  | source MAC address
````

### 16.6 Code

- Code viết trong khối hàng rào ba backtick: dòng mở ```` ``` ```` + tên ngôn ngữ (tuỳ chọn, vd
  ```` ```systemverilog ````, ```` ```text ````), dòng đóng ```` ``` ````. Đây là cú pháp markdown
  **duy nhất** còn dùng và **chỉ cho code**.
- Hàng rào mở/đóng thụt đúng **cột nội dung** của đề mục chứa nó; code bên trong giữ thụt tương
  đối gốc; trong khối không kiểm cú pháp markdown nào khác.
- Code không rào (dòng thụt sâu hơn cột nội dung) vẫn hợp lệ nhưng chỉ là chữ trắng, không tô màu
  theo ngôn ngữ. Trước và sau khối code có một dòng trống.

````text
```text
cfg = 0
cfg[0] = 1          parser enable
```
````

### 16.7 Link và ảnh

- Link ngoài viết `chữ (url)`; ảnh viết một dòng riêng: `[image: tên_ảnh.png]`; không dùng link
  anchor nội bộ hay wikilink.

### 16.8 Canvas → outline

- Nhóm canvas thành đề mục `1`, `1.1`, `1.1.1` theo cấp lồng nhau, thụt `độ sâu × 4`.
- Mỗi text node là một bullet `- `; dòng tiếp theo thụt 2 space; node file/ảnh:
  `- [file] đường_dẫn`.
- Canvas cũng có `0 Contents` liệt kê các nhóm.

### 16.9 Checklist trước khi báo xong

| STT | Việc kiểm | Cách kiểm |
|---|---|---|
| 1. | Dòng 1 là `0 Contents`, liệt kê đủ mọi đề mục (số + tên) | `python plain_md_check.py <file>` |
| 2. | Không còn ký hiệu markdown (`#`, `**`, backtick, `|` đầu dòng) — trừ hàng rào ``` của khối code | như trên |
| 3. | Đề mục có số, thụt `(cấp − 1) × 4`, không nhảy cấp | như trên |
| 4. | Một dòng trống trước đề mục, quanh bảng/code; không trống kép, không trống cuối file | như trên |
| 5. | Bảng thẳng cột, cột đầu STT có dấu chấm | nhìn cột `|` |
| 6. | Gập được trong Vim | `foldmethod=indent`, `shiftwidth=4` |
