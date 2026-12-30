" ╔══════════════════════════════════════════════════════════════════════════╗
" ║  Author   : haozxje                                                      ║
" ║  Version  : 1.12                                                         ║
" ║  Modified : 2026-12-30                                                   ║
" ║  Desc     : Phần RIÊNG của GVim, nạp SAU .vimrc (nên thắng mọi mapping   ║
" ║             trùng trong .vimrc).  Nội dung: disable các phím Normal /    ║
" ║             Visual dễ bấm nhầm (a h j k l s c v p d x o <Del>) để một    ║
" ║             lần gõ lệch không xoá mất chữ hoặc tạo dòng rác.             ║
" ║                                                                          ║
" ║  Điều hướng thay thế : phím mũi tên, chuột, hoặc <C-Left/Right>…         ║
" ║  Xoá / sửa           : <S-Del> (xoá dòng = dd), cc (toggle comment)      ║
" ║  Mở dòng mới         : O (phía trên) / :call append(line('.'), '')       ║
" ║  Chèn câu mẫu        : dd (chèn ngay câu đầu tiên) / dm (menu chọn câu)  ║
" ║  Xem đầy đủ phím     : F1 trong GVim (manual nằm trong .vimrc)           ║
" ║                                                                          ║
" ║  Lưu ý: file này CHỈ có hiệu lực với GVim (gvim).  Chạy vim trong        ║
" ║  terminal thì KHÔNG nạp file này — các phím dưới đây vẫn hoạt động       ║
" ║  bình thường (trừ x / <Del> / o đã bị disable sẵn trong .vimrc).         ║
" ╚══════════════════════════════════════════════════════════════════════════╝

" ── FONT (JetBrains Mono, đóng gói trong ~/.vim) ────────────────────────────
" Có 2 kiểu đóng gói, dùng cái nào có trước:
"   • ~/.vim/fonts/*.ttf      — copy nguyên file nhị phân (scp/git clone)
"   • ~/.vim/fonts.b64        — MỘT file TEXT base64 (cách duy nhất nếu chỉ
"                               copy-paste qua clipboard được)
" Cài MỘT LẦN vào fontconfig của user; sau đó PHẢI MỞ LẠI GVim mới thấy font
" (fontconfig chỉ đọc lúc tiến trình khởi động).
let s:font_dest = expand('~/.local/share/fonts/haoz-vim')
if has('gui_running') && !isdirectory(s:font_dest) && !has('win32')
    if isdirectory(expand('~/.vim/fonts'))
                \ && !empty(glob(expand('~/.vim/fonts') . '/*.ttf', 0, 1))
        call mkdir(s:font_dest, 'p')
        for s:ff in glob(expand('~/.vim/fonts') . '/*.ttf', 0, 1)
            call system('cp -f ' . shellescape(s:ff) . ' ' . shellescape(s:font_dest))
        endfor
        call system('fc-cache -f ' . shellescape(s:font_dest))
        unlet! s:ff
    elseif filereadable(expand('~/.vim/fonts.b64'))
        call mkdir(s:font_dest, 'p')
        call system('base64 -d ' . shellescape(expand('~/.vim/fonts.b64'))
            \ . ' | tar -xz -C ' . shellescape(s:font_dest)
            \ . ' && fc-cache -f ' . shellescape(s:font_dest))
    endif
endif
unlet! s:font_dest

" ── FONT Windows: tự cài per-user 1 lần từ ~/.vim/fonts/*.ttf ───────────────
" Chép 4 file .ttf vào %LOCALAPPDATA%\Microsoft\Windows\Fonts, ghi registry
" HKCU (Fonts), AddFontResourceEx cho phiên hiện tại + broadcast WM_FONTCHANGE.
" Xong thì tạo marker ~/.vim/.fonts-installed để các lần sau bỏ qua (lần
" mở ĐẦU TIÊN nếu font chưa kịp nhận thì mở lại gvim 1 lần nữa là chắc).
if (has('gui_running') || get(g:, 'haoz_font_force', 0)) && has('win32')
    let s:wfonts = expand('~/.vim/fonts')
    let s:wmark  = expand('~/.vim/.fonts-installed')
    if !filereadable(s:wmark) && !empty(glob(s:wfonts . '/*.ttf', 0, 1))
        let s:ps = "New-Item -ItemType Directory -Force -Path ($env:LOCALAPPDATA + '\\Microsoft\\Windows\\Fonts') | Out-Null;"
            \ . "$d = $env:LOCALAPPDATA + '\\Microsoft\\Windows\\Fonts\\';"
            \ . "$r = 'HKCU:\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts';"
            \ . "Copy-Item -Path '" . s:wfonts . "\\*.ttf' -Destination $d -Force;"
            \ . "New-ItemProperty -Path $r -Name 'JetBrains Mono NL Regular (TrueType)' -Value ($d + 'JetBrainsMonoNL-Regular.ttf') -PropertyType String -Force | Out-Null;"
            \ . "New-ItemProperty -Path $r -Name 'JetBrains Mono NL Bold (TrueType)' -Value ($d + 'JetBrainsMonoNL-Bold.ttf') -PropertyType String -Force | Out-Null;"
            \ . "New-ItemProperty -Path $r -Name 'JetBrains Mono NL Italic (TrueType)' -Value ($d + 'JetBrainsMonoNL-Italic.ttf') -PropertyType String -Force | Out-Null;"
            \ . "New-ItemProperty -Path $r -Name 'JetBrains Mono NL Bold Italic (TrueType)' -Value ($d + 'JetBrainsMonoNL-BoldItalic.ttf') -PropertyType String -Force | Out-Null;"
            \ . "Add-Type -Namespace H -Name F -MemberDefinition ('[DllImport(' + [char]34 + 'gdi32.dll' + [char]34 + ')] public static extern int AddFontResourceEx(string f,uint fl,IntPtr p);[DllImport(' + [char]34 + 'user32.dll' + [char]34 + ')] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,IntPtr l,uint f,uint t,out IntPtr r);');"
            \ . "[void][H.F]::AddFontResourceEx($d + 'JetBrainsMonoNL-Regular.ttf',0,[IntPtr]::Zero);"
            \ . "[void][H.F]::AddFontResourceEx($d + 'JetBrainsMonoNL-Bold.ttf',0,[IntPtr]::Zero);"
            \ . "[void][H.F]::AddFontResourceEx($d + 'JetBrainsMonoNL-Italic.ttf',0,[IntPtr]::Zero);"
            \ . "[void][H.F]::AddFontResourceEx($d + 'JetBrainsMonoNL-BoldItalic.ttf',0,[IntPtr]::Zero);"
            \ . "$z = [IntPtr]::Zero; [void][H.F]::SendMessageTimeout([IntPtr]0xffff,0x001D,[IntPtr]::Zero,[IntPtr]::Zero,2,1000,[ref]$z);"
            \ . "Write-Output 'HAOZ_FONT_OK'"
        let s:wout = exists('*HaozRunPs') ? HaozRunPs(s:ps) : ''
        if get(g:, 'haoz_win_debug', 0)
            let g:haoz_win_font_out = s:wout
        endif
        if s:wout =~# 'HAOZ_FONT_OK$'
            call writefile(['installed ' . strftime('%Y-%m-%d %H:%M:%S')], s:wmark)
        else
            call writefile([s:wout], expand('~/.vim/.fonts-install.log'))
        endif
        unlet! s:ps s:wout
    endif
    unlet! s:wfonts s:wmark
endif

" (v7.365) FONT theo nền:
"   • Win32: `Name:h9` (font cài per-user vào %LOCALAPPDATA%\Microsoft\Windows\Fonts).
"   • GTK/Linux: PHẢI `Name 9` (khoảng trắng) — GTK coi `:h9` là phần tên font
"     nên chọn font sai/thiếu dấu tiếng Việt (lỗi font máy ảo 2026-12-30).
if has('win32')
    silent! set guifont=JetBrains\ Mono\ NL:h9
    silent! set guifontwide=JetBrains\ Mono\ NL:h9
else
    silent! set guifont=JetBrains\ Mono\ NL\ 9
    silent! set guifontwide=JetBrains\ Mono\ NL\ 9
endif

" ── Phím di chuyển / thao tác bị disable ở Normal mode ──────────────────────
nnoremap a <Nop>
nnoremap h <Nop>
nnoremap j <Nop>
nnoremap k <Nop>
nnoremap l <Nop>
nnoremap s <Nop>
nnoremap c <Nop>
nnoremap v <Nop>
nnoremap d <Nop>
nnoremap e <Nop>

" ── Xoá / dán: disable cả Visual mode (dễ mất đoạn text khi bấm nhầm) ───────
nnoremap x     <Nop>
nnoremap p     <Nop>
vnoremap p     <Nop>
vnoremap d     <Nop>
nnoremap <Del> <Nop>

" ── Tạo dòng mới: disable ở Normal mode (xem cách thay thế ở header) ────────
nnoremap o <Nop>

" ── CHÈN CÂU MẪU (hàm nằm trong .vimrc) ─────────────────────────────────────
" Ở GVim 'd' đã bị disable nên dd/dm KHÔNG giành mất lệnh nào của Vim.
"   dd  chèn NGAY câu đầu tiên của g:haoz_sentences vào DÒNG MỚI dưới con trỏ
"   dm  hiện menu chọn câu (↑↓ hoặc click chuột, Enter = chèn, Esc = huỷ)
" Sau khi chèn, con trỏ nằm ở dòng vừa chèn; 'u' = undo 1 bước.
" <S-Del> vẫn xoá dòng: mapping đó dùng 'nnoremap' nên 'dd' trong RHS chạy
" đúng lệnh gốc của Vim, không bị 2 mapping dưới đây bắt.
nnoremap <silent> dd :call HaozInsertSentenceLine(get(g:haoz_sentences, 0, ''))<CR>
nnoremap <silent> dm :call HaozSentenceMenu()<CR>

" (dòng dưới là ghi chú cũ, giữ lại để tham khảo)
" nnoremap i a
