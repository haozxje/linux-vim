" ╔══════════════════════════════════════════════════════════════════════════╗
" ║  Author   : haozxje                                                      ║
" ║  Version  : 7.366                                                        ║
" ║  Modified : 2026-12-30                                                   ║
" ║  Desc     : Personal GVIM configuration — themes, keymaps, WinList       ║
" ║             (always-on) + on-demand NERDTree, statusline with            ║
" ║             [TL], panel-aware tab label & window title, diff,            ║
" ║             folding, auto-save, quick replace/delete, mark highlight.    ║
" ║             v7.361: bản Windows (Win32) — giữ nguyên hành vi bản Linux. ║
" ║             v7.362: HaozRunPs() public (dùng chung với _gvimrc).         ║
" ║             v7.363: GỘP 1 bản dùng chung Windows + Linux:                ║
" ║               ~/.vimrc + ~/.gvimrc + ~/.vim/ trên CẢ HAI máy;            ║
" ║               trên Win32 tự thêm ~/.vim vào 'runtimepath'.               ║
" ║             v7.364: statusline bỏ dòng hiện tại (chỉ còn tổng `%L`);     ║
" ║               WinListPath nhận cả path ổ đĩa `C:\…`; md.vim nhận note    ║
" ║               text thuần mở đầu bằng số (`1 …`); :R/:D highlight bằng    ║
" ║               matchaddpos (không phụ thuộc hlsearch); lăn chuột terminal ║
" ║               trên Windows mặc định chế độ 2 (chỉ về Job khi tới đáy).   ║
" ║             v7.365: font theo nền — Win32 `Name:h9`, GTK/Linux `Name 9`  ║
" ║               (sửa lỗi font trên gvim máy ảo).                           ║
" ║             v7.366: WinListPath sửa regex `\.*` (khớp dấu chấm thật nên  ║
" ║               chỉ tô được `C:\` / `/` đầu dòng) → `.*` cả dòng.          ║
" ╚══════════════════════════════════════════════════════════════════════════╝

" (v7.363) LAYOUT CHUNG: Windows chỉ tự thêm ~/vimfiles vào 'runtimepath',
" KHÔNG thêm ~/.vim — nên (1) bỏ ~/vimfiles (bản cài cũ, nếu còn) khỏi rtp
" để không nạp trùng plugin, (2) thêm ~/.vim (+ after) khi thư mục tồn tại.
" Kết quả: máy Windows lẫn máy ảo Linux dùng chung .vimrc/.gvimrc/.vim/.
if has('win32')
    let s:oldvf = substitute(expand('~/vimfiles'), '\\', '/', 'g')
    let s:newrtp = []
    for s:p in split(&runtimepath, ',')
        let s:pn = substitute(substitute(s:p, '\\', '/', 'g'), '/\+$', '', '')
        if s:pn !=# s:oldvf && s:pn !=# s:oldvf . '/after'
            call add(s:newrtp, s:p)
        endif
    endfor
    let &runtimepath = join(s:newrtp, ',')
    for s:haoz_rtp in [expand('~/.vim'), expand('~/.vim/after')]
        if isdirectory(s:haoz_rtp)
            if s:haoz_rtp =~# '[/\\]after$'
                let &runtimepath = &runtimepath . ',' . s:haoz_rtp
            else
                let &runtimepath = s:haoz_rtp . ',' . &runtimepath
            endif
        endif
    endfor
    unlet! s:oldvf s:newrtp s:p s:pn s:haoz_rtp
endif

if has('gui_running')
    if has('unix')
        autocmd GUIEnter * silent! call system("wmctrl -ir " . v:windowid . " -b add,maximized_vert,maximized_horz")
    elseif has('win32')
        autocmd GUIEnter * silent! call timer_start(10, {-> HaozWin32Maximize()})
    endif
    " (v7.365) FONT theo nền: Win32 `Name:h9`; GTK/Linux phải `Name 9` (khoảng
    " trắng) — GTK coi `:h9` là một phần TÊN font nên chọn ra font sai/thiếu
    " dấu tiếng Việt (lỗi font bạn haozxje báo trên máy ảo 2026-12-30).
    if has('win32')
        silent! let &guifont     = 'JetBrains Mono NL:h9'
        silent! let &guifontwide = 'JetBrains Mono NL:h9'
    else
        silent! let &guifont     = 'JetBrains Mono NL 9'
        silent! let &guifontwide = 'JetBrains Mono NL 9'
    endif
endif

let g:haoz_win_w = get(g:, 'haoz_win_w', 1600)
let g:haoz_win_h = get(g:, 'haoz_win_h', 900)
let s:haoz_screen = []

" ── Win32 (Vim bản Windows) ─────────────────────────────────────────────────
" Cùng chức năng với wmctrl/xprop/xrandr bên dưới nhưng gọi user32.dll qua
" PowerShell -Command: v:windowid là HWND. Không dùng -ExecutionPolicy Bypass
" (chạy được với policy mặc định Restricted). Code PS không chứa dấu " —
" dấu " của C# DllImport dựng bằng [char]34.
let s:haoz_ps_type = "Add-Type -Namespace H -Name W -MemberDefinition ('[DllImport(' + [char]34 + 'user32.dll' + [char]34 + ')] public static extern bool ShowWindow(IntPtr h,int c);[DllImport(' + [char]34 + 'user32.dll' + [char]34 + ')] public static extern bool IsZoomed(IntPtr h);[DllImport(' + [char]34 + 'user32.dll' + [char]34 + ')] public static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int w,int hh,uint f);')"

" Chạy 1 đoạn PowerShell (a:code) bằng cmd.exe, trả stdout đã cắt newline
" ('' nếu lỗi). Public để _gvimrc dùng chung (cài font Win32).
function! HaozRunPs(code) abort
    let l:cmd = 'powershell -NoProfile -Command "' . a:code . '"'
    " Luôn gọi qua cmd.exe (kể cả khi gvim mở từ bash: SHELL=bash -> 'shell'
    " bị Vim lấy làm shell, shellxquote='"' sẽ phá dấu " của -Command).
    let l:save = [&shell, &shellcmdflag, &shellxquote, &shellxescape]
    try
        let &shell = 'cmd.exe'
        let &shellcmdflag = '/c'
        " shellxquote rỗng + shellxescape rỗng: mọi ký tự đặc biệt của cmd nằm
        " trong dấu " của -Command; để '(' thì Vim chèn ^ vào cả trong ngoặc kép.
        let &shellxquote = ''
        let &shellxescape = ''
        let l:res = substitute(system(l:cmd), '[\r\n]\+$', '', '')
        if get(g:, 'haoz_win_debug', 0)
            let g:haoz_win_debug_last = l:res
            let g:haoz_win_debug_cmd = l:cmd
        endif
        return l:res
    catch
        return ''
    finally
        " (gán từng cái — an toàn cả trên Vim 8.0 của máy ảo)
        let &shell        = l:save[0]
        let &shellcmdflag = l:save[1]
        let &shellxquote  = l:save[2]
        let &shellxescape = l:save[3]
    endtry
endfunction

" Trả output của PowerShell (iszoom -> '1'/'0', screen -> 'WxH'), '' nếu lỗi.
" action: max | restore [, x, y, w, h] | iszoom | screen
function! s:HaozWin32Ps(action, ...) abort
    let l:hwnd = string(v:windowid)
    if a:action ==# 'max'
        let l:code = s:haoz_ps_type . ';[H.W]::ShowWindow([IntPtr]' . l:hwnd . ',3)'
    elseif a:action ==# 'restore'
        let l:code = s:haoz_ps_type . ';[H.W]::ShowWindow([IntPtr]' . l:hwnd . ',9)'
        if a:0 >= 4
            let l:code .= ';[H.W]::SetWindowPos([IntPtr]' . l:hwnd
                \ . ',[IntPtr]::Zero,' . a:1 . ',' . a:2 . ',' . a:3 . ',' . a:4 . ',20)'
        endif
    elseif a:action ==# 'iszoom'
        let l:code = s:haoz_ps_type . ';[int][H.W]::IsZoomed([IntPtr]' . l:hwnd . ')'
    elseif a:action ==# 'screen'
        let l:code = "Add-Type -AssemblyName System.Windows.Forms;[System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width.ToString()+'x'+[System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height.ToString()"
    else
        return ''
    endif
    return HaozRunPs(l:code)
endfunction

function! s:HaozWin32IsZoomed() abort
    return s:HaozWin32Ps('iszoom') ==# '1'
endfunction

function! HaozWin32Maximize() abort
    call s:HaozWin32Ps('max')
endfunction

function! s:HaozScreenSize() abort
    if !empty(s:haoz_screen)
        return s:haoz_screen
    endif
    if has('win32')
        let l:m = matchlist(s:HaozWin32Ps('screen'), '\(\d\+\)x\(\d\+\)')
        if !empty(l:m)
            let s:haoz_screen = [str2nr(l:m[1]), str2nr(l:m[2])]
            return s:haoz_screen
        endif
    endif
    for l:cmd in ['xrandr --current', 'xdpyinfo']
        let l:out = ''
        try
            let l:out = system(l:cmd)
        catch
            let l:out = ''
        endtry
        for l:line in split(l:out, "\n")
            if l:line =~# '\*' || l:line =~# 'dimensions'
                let l:m = matchlist(l:line, '\(\d\+\)x\(\d\+\)')
                if !empty(l:m)
                    let s:haoz_screen = [str2nr(l:m[1]), str2nr(l:m[2])]
                    return s:haoz_screen
                endif
            endif
        endfor
    endfor
    let s:haoz_screen = [1920, 1080]
    return s:haoz_screen
endfunction

function! s:HaozIsMaximized() abort
    if has('win32')
        return s:HaozWin32IsZoomed()
    endif
    let l:out = ''
    try
        let l:out = system('xprop -id ' . v:windowid . ' _NET_WM_STATE')
    catch
        let l:out = ''
    endtry
    return (l:out =~# '_NET_WM_STATE_MAXIMIZED_VERT'
        \ && l:out =~# '_NET_WM_STATE_MAXIMIZED_HORZ')
endfunction

function! HaozToggleFullscreen() abort
    if has('win32')
        if s:HaozWin32IsZoomed()
            let [l:sw, l:sh] = s:HaozScreenSize()
            let l:x = max([0, (l:sw - g:haoz_win_w) / 2])
            let l:y = max([0, (l:sh - g:haoz_win_h) / 2])
            call s:HaozWin32Ps('restore', l:x, l:y, g:haoz_win_w, g:haoz_win_h)
        else
            call s:HaozWin32Ps('max')
        endif
        return
    endif
    if s:HaozIsMaximized()
        let [l:sw, l:sh] = s:HaozScreenSize()
        let l:x = max([0, (l:sw - g:haoz_win_w) / 2])
        let l:y = max([0, (l:sh - g:haoz_win_h) / 2])
        silent! call system('wmctrl -ir ' . v:windowid
            \ . ' -b remove,maximized_vert,maximized_horz ; wmctrl -ir '
            \ . v:windowid . printf(' -e 0,%d,%d,%d,%d',
            \ l:x, l:y, g:haoz_win_w, g:haoz_win_h))
    else
        silent! call system('wmctrl -ir ' . v:windowid
            \ . ' -b add,maximized_vert,maximized_horz')
    endif
endfunction

if has('gui_running')
    map <silent> <F11> :call HaozToggleFullscreen()<CR>
endif

set hlsearch
set encoding=utf-8
set fileencoding=utf-8
set termencoding=utf-8
if has('win32')
    set guifont=JetBrains\ Mono\ NL:h9
else
    set guifont=JetBrains\ Mono\ NL\ 9
endif
set ignorecase
set smartcase
set noautoread
set shortmess+=A

if has('win32')
    let s:haoz_swp = expand('~/.vim/swp')
    if !isdirectory(s:haoz_swp)
        silent! call mkdir(s:haoz_swp, 'p')
    endif
    let &directory = escape(s:haoz_swp, ' ,') . '//,' . escape(expand('$TEMP'), ' ,') . '//'
else
    if !isdirectory(expand('~/.vim/swp'))
        silent! call mkdir(expand('~/.vim/swp'), 'p')
    endif
    set directory=~/.vim/swp//,/tmp//
endif
set nowritebackup
set number
set mouse=a
set showtabline=2
set guitablabel=%{GuiTabLabel()}
set tabstop=4
set shiftwidth=4
set expandtab
set autoindent
let g:sleuth_automatic = 0
let g:haoz_autoindent = get(g:, 'haoz_autoindent', 1)
let g:haoz_autoindent_maxlines = get(g:, 'haoz_autoindent_maxlines', 1000)
" (v7.303) mặc định 5000 -> 1000: quét trải đều cả file (stride) nên 1000 mẫu
" vẫn phủ toàn file mà nhanh gấp ~5 lần khi mở file lớn (5000 dòng tốn ~70-110ms
" Vimscript trên máy nhanh, gấp nhiều lần trên VM).
" Ép CỨNG một kiểu cho mọi buffer, đè cả .editorconfig: '4sp', '2sp', '4tb'…
" Mặc định '' = KHÔNG ép, vẫn auto-detect (nhưng thiên về space, xem dưới).
let g:haoz_indent_force = get(g:, 'haoz_indent_force', '')
" Kiểu dùng khi file KHÔNG có dòng nào thụt (không đo được gì) — thói quen của
" bạn là 4 space. Đặt '2sp' / '4tb'… nếu muốn khác.
let g:haoz_indent_default = get(g:, 'haoz_indent_default', '4sp')
" Thiên về SPACE: TAB chỉ được chọn khi số dòng thụt TAB >= 2 lần số dòng thụt
" space (tức >= 2/3). Đặt 1 để quay lại "đa số đơn thuần".
let g:haoz_indent_tab_ratio = get(g:, 'haoz_indent_tab_ratio', 2)

" ── DÒ BỀ RỘNG THỤT — MỘT quy tắc duy nhất cho cả autoindent và statusline ──
" Trả về {'kind': 'sp' | 'tb' | '', 'unit': <cột>, 'mixed': 0|1, 'tabs': n, 'spaces': n}
"  • QUÉT TRẢI ĐỀU CẢ FILE (tối đa `g:haoz_autoindent_maxlines` dòng, mặc định
"    5000; file dài hơn thì lấy mẫu bước nhảy `stride`). Trước đây chỉ đọc 400
"    dòng ĐẦU nên file mà nửa sau mới là kiểu thụt chính bị đoán sai.
"  • KIỂU THỤT = bên nào NHIỀU DÒNG HƠN (đa số): tabs > spaces -> TAB, còn lại
"    -> space. File trộn vẫn áp theo đa số, chỉ thêm cờ `mixed` để statusline
"    in dấu `*`.
"  • unit = DELTA hay gặp nhất giữa 2 dòng liền nhau có thụt TĂNG (2..8); hoà
"    thì lấy số nhỏ (dòng TRỐNG không cắt mạch). Không có delta nào (file ngắn,
"    mới 1–2 dòng thụt) thì lấy bề rộng thụt NHỎ NHẤT đang thấy -> file thụt 2
"    space vẫn ra 2. (Trước đây file có < 4 dòng thụt bị BỎ QUA hoàn toàn nên
"    buffer giữ tabstop = 4 trong khi statusline vẫn báo [2sp] -> lệch nhau.)
function! s:BestRemPct(rem, u, spaces) abort
    if a:spaces <= 0 || !has_key(a:rem, a:u)
        return 0
    endif
    let l:best = 0
    for l:c in values(a:rem[a:u])
        if l:c > l:best
            let l:best = l:c
        endif
    endfor
    return l:best * 100 / a:spaces
endfunction

function! s:DetectIndentInfo() abort
    let l:nlines = line('$')
    let l:cap    = get(g:, 'haoz_autoindent_maxlines', 1000)

    " (v7.333) LẤY MẪU THEO KHỐI LIỀN NHAU thay vì nhảy stride từng dòng:
    " trước đây file > cap dùng range(1,nlines,stride) rồi BỎ delta (stride>1)
    " và chỉ lấy GCD các dòng mẫu — file code 2 space mà mẫu rơi toàn dòng thụt
    " bội 4 (hoặc cấu trúc chẵn/lẻ) -> GCD=4 -> statusline [4sp], vạch vẽ lưới
    " 4 và active lệch cả loạt (ảnh 49). Nay chia ngân sách cap thành 5 khối
    " liền nhau rải đều đầu/giữa/cuối file; trong mỗi khối các dòng vẫn LIỀN
    " NHAU nên delta +2 tăng thụt vẫn đếm được, prev reset ở đầu mỗi khối.
    let l:chunks = []
    if l:nlines <= l:cap
        call add(l:chunks, [1, l:nlines])
    else
        let l:nch  = 5
        let l:clen = l:cap / l:nch
        if l:clen < 1
            let l:clen = 1
        endif
        for l:k in range(l:nch)
            let l:st = 1 + l:k * (l:nlines - l:clen) / (l:nch - 1)
            call add(l:chunks, [l:st, min([l:nlines, l:st + l:clen - 1])])
        endfor
    endif

    let l:tabs   = 0
    let l:spaces = 0
    let l:diff   = {}
    let l:div    = {}
    let l:rem    = {}
    let l:minsp  = 0
    let l:gcd    = 0

    for l:ch in l:chunks
        let l:prev = -1
        for l:lnum in range(l:ch[0], l:ch[1])
            let l:lead = matchstr(getline(l:lnum), '^\s\+')
            if l:lead ==# ''
                continue
            endif
            if strpart(l:lead, 0, 1) ==# "\t"
                let l:tabs += 1
                let l:prev  = -1
                continue
            endif
            let l:spaces += 1
            let l:w = strlen(l:lead)
            if l:minsp == 0 || l:w < l:minsp
                let l:minsp = l:w
            endif
            let l:gcd = s:Gcd(l:gcd, l:w)
            " (v7.329) đếm số dòng thụt chia hết cho từng bề rộng ứng viên
            " (v7.332) + đếm phân bố phần dư w % u để chấp nhận block bị offset
            " (vd. sw=4 nhưng các dòng thụt 3,7,11 -> dư 3 mỗi dòng).
            for l:du in [2, 3, 4, 5, 6, 7, 8]
                if l:w % l:du == 0
                    let l:div[l:du] = get(l:div, l:du, 0) + 1
                endif
                if !has_key(l:rem, l:du)
                    let l:rem[l:du] = {}
                endif
                let l:dr = l:w % l:du
                let l:rem[l:du][l:dr] = get(l:rem[l:du], l:dr, 0) + 1
            endfor
            " delta chỉ có nghĩa khi 2 dòng LIỀN NHAU (trong cùng khối)
            if l:prev >= 0 && l:w > l:prev
                let l:d = l:w - l:prev
                if l:d >= 2 && l:d <= 8
                    let l:diff[l:d] = get(l:diff, l:d, 0) + 1
                endif
            endif
            let l:prev = l:w
        endfor
    endfor

    let l:total = l:tabs + l:spaces
    if l:total == 0
        return {'kind': '', 'unit': 0, 'mixed': 0, 'tabs': 0, 'spaces': 0}
    endif

    " File TRỘN (mỗi kiểu >= 25%): vẫn áp theo đa số, chỉ đánh dấu `*`.
    let l:mixed = (l:tabs > 0 && l:spaces > 0
        \ && l:tabs * 4 >= l:total && l:spaces * 4 >= l:total) ? 1 : 0

    " THIÊN VỀ SPACE: TAB chỉ được chọn khi số dòng thụt TAB >= `ratio` lần số
    " dòng thụt space (mặc định 2 = TAB phải áp đảo >= 2/3). File 50/50 hay
    " 70/30 TAB đều ra space. `let g:haoz_indent_tab_ratio = 1` -> đa số đơn thuần.
    let l:ratio = get(g:, 'haoz_indent_tab_ratio', 2)
    if l:tabs > 0 && l:tabs >= l:spaces * l:ratio
        return {'kind': 'tb', 'unit': &tabstop, 'mixed': l:mixed,
            \ 'tabs': l:tabs, 'spaces': l:spaces}
    endif

    let l:unit  = 0
    let l:bestu = -1
    for l:u in [2, 3, 4, 5, 6, 7, 8]
        let l:c = get(l:diff, l:u, 0)
        if l:c > l:bestu
            let l:bestu = l:c
            let l:unit  = l:u
        endif
    endfor
    if l:bestu <= 0
        " Không có delta nào -> GCD của mọi bề rộng thụt (quy tắc cổ điển của
        " Vim). Bỏ fallback "lấy bề rộng NHỎ NHẤT": file .sv mà dòng đầu tiên có
        " thụt lại là dòng nối dài (6 space) thì min-indent đoán ra 6.
        let l:unit = l:gcd
        if l:unit < 2 || l:unit > 8
            " (v7.329/v7.332) GCD hỏng (vd. có dòng nối dài lẻ / block có offset
            " dư) -> chọn bề rộng u có một lớp phần dư w%u phủ >=90% số dòng thụt
            " (ưu tiên u lớn khi hoà). Ví dụ widths 3,5,7 -> u=2 dư 1 phủ 100%.
            let l:bu = 0
            let l:bc = -1
            for l:u2 in [2, 3, 4, 5, 6, 7, 8]
                let l:p2 = s:BestRemPct(l:rem, l:u2, l:spaces)
                if l:p2 > l:bc || (l:p2 == l:bc && l:u2 > l:bu)
                    let l:bc = l:p2
                    let l:bu = l:u2
                endif
            endfor
            if l:spaces > 0 && l:bc >= 90
                let l:unit = l:bu
            else
                let l:unit = &shiftwidth > 0 ? &shiftwidth : 4
            endif
        endif
    elseif l:spaces >= 5
        " (v7.329/v7.332) Nếu bề rộng chọn theo delta KHÔNG giải thích được phần
        " lớn dòng thụt kể cả khi cho phép offset dư (fit = lớp w%u lớn nhất)
        " thì chuyển sang bề rộng phủ >=90% (ưu tiên số lớn khi hoà).
        let l:fit = s:BestRemPct(l:rem, l:unit, l:spaces)
        if l:fit < 60
            let l:bu = 0
            let l:bc = -1
            for l:u2 in [2, 3, 4, 5, 6, 7, 8]
                let l:p2 = s:BestRemPct(l:rem, l:u2, l:spaces)
                if l:p2 > l:bc || (l:p2 == l:bc && l:u2 > l:bu)
                    let l:bc = l:p2
                    let l:bu = l:u2
                endif
            endfor
            let l:fit2 = l:bc
            if l:fit2 >= 90 && l:fit2 > l:fit + 20
                let l:unit = l:bu
            endif
        endif
    endif
    return {'kind': 'sp', 'unit': l:unit, 'mixed': l:mixed,
        \ 'tabs': l:tabs, 'spaces': l:spaces}
endfunction

" Nhãn statusline: `[4sp]`, `[2tb]`, thêm `*` khi file trộn hai kiểu.
function! s:IndentLabel(info) abort
    let l:star = get(a:info, 'mixed', 0) ? '*' : ''
    if a:info.kind ==# 'tb'
        return printf('[%dtb%s]', a:info.unit > 0 ? a:info.unit : &tabstop, l:star)
    elseif a:info.kind ==# 'sp'
        return printf('[%dsp%s]', a:info.unit, l:star)
    endif
    return &expandtab ? printf('[%dsp]', &shiftwidth)
                      \ : printf('[%dtb]', &tabstop)
endfunction

" GCD của 2 số (fallback khi không đo được delta nào).
function! s:Gcd(a, b) abort
    let [l:a, l:b] = [a:a, a:b]
    while l:b != 0
        let [l:a, l:b] = [l:b, l:a % l:b]
    endwhile
    return l:a
endfunction

" ── .editorconfig — ưu tiên CAO NHẤT, đúng như thứ tự của VS Code ───────────
" Tìm .editorconfig gần nhất ngược lên tới /, ghép các section khớp tên file
" (section SAU đè section TRƯỚC). Chỉ cần indent_style / indent_size / tab_width.
function! s:EcMatch(pat, name) abort
    let l:re = ''
    let l:i  = 0
    let l:n  = strlen(a:pat)
    while l:i < l:n
        let l:c = a:pat[l:i]
        if l:c ==# '*'
            if strpart(a:pat, l:i, 2) ==# '**'
                let l:re .= '.*'
                let l:i += 2
                continue
            endif
            let l:re .= '[^/]*'
        elseif l:c ==# '?'
            let l:re .= '.'
        elseif l:c ==# '{'
            let l:e = stridx(a:pat, '}', l:i)
            if l:e > l:i
                let l:alts = split(strpart(a:pat, l:i + 1, l:e - l:i - 1), ',')
                let l:re .= '\%(' . join(map(l:alts, 'escape(v:val, ".~[]*$^")'), '\|') . '\)'
                let l:i = l:e + 1
                continue
            endif
            let l:re .= '{'
        else
            let l:re .= escape(l:c, '.~[]*$^')
        endif
        let l:i += 1
    endwhile
    return a:name =~# '^' . l:re . '$'
endfunction

function! s:EditorConfigFor(path) abort
    let l:dir = fnamemodify(a:path, ':h')
    let l:cfg = ''
    while 1
        if filereadable(l:dir . '/.editorconfig')
            let l:cfg = l:dir . '/.editorconfig'
            break
        endif
        let l:up = fnamemodify(l:dir, ':h')
        if l:up ==# l:dir
            break
        endif
        let l:dir = l:up
    endwhile
    if l:cfg ==# ''
        return {}
    endif

    let l:name   = fnamemodify(a:path, ':t')
    let l:opts   = {}
    let l:active = 0
    for l:line in readfile(l:cfg)
        let l:line = substitute(l:line, '^\s*[#;].*$', '', '')
        let l:line = substitute(l:line, '\s\+$', '', '')
        if l:line =~# '^\[.*\]$'
            let l:active = s:EcMatch(strpart(l:line, 1, strlen(l:line) - 2), l:name)
            continue
        endif
        let l:m = matchlist(l:line, '^\([A-Za-z_]\w*\)\s*=\s*\(\S.*\)$')
        if !empty(l:m) && l:active
            let l:opts[tolower(l:m[1])] = trim(l:m[2])
        endif
    endfor
    return l:opts
endfunction

" Áp một cặp (unit, kind) cho buffer hiện tại.
function! s:ApplyIndent(unit, kind) abort
    if a:unit <= 0
        return
    endif
    if a:kind ==# 'tb'
        setlocal noexpandtab
        let &l:softtabstop = 0
    else
        setlocal expandtab
        let &l:softtabstop = a:unit
    endif
    let &l:tabstop         = a:unit
    let &l:shiftwidth      = a:unit
    let b:haoz_indent_unit  = a:unit
    let b:haoz_indent_tabs  = a:kind ==# 'tb' ? 1 : 0
    let b:haoz_indent_mixed = 0
endfunction

" '4sp' / '4tb' / '4' -> [unit, kind]; sai cú pháp -> []
function! s:ParseIndentSpec(spec) abort
    let l:m = matchlist(a:spec, '^\s*\(\d\+\)\s*\(sp\|tb\)\?\s*$')
    if empty(l:m) || str2nr(l:m[1]) <= 0
        return []
    endif
    return [str2nr(l:m[1]), l:m[2] ==# 'tb' ? 'tb' : 'sp']
endfunction

" Ép tay cho buffer hiện tại: `:IndentSet 4sp` | `:IndentSet 2sp` | `:IndentSet 4tb`
" Không gõ gì -> 4sp (mặc định quen dùng).
function! s:IndentSet(arg) abort
    let l:spec = a:arg ==# '' ? '4sp' : a:arg
    let l:p = s:ParseIndentSpec(l:spec)
    if empty(l:p)
        echo 'Dùng: :IndentSet 4sp | :IndentSet 2sp | :IndentSet 4tb | :IndentSet 4'
        return
    endif
    call s:ApplyIndent(l:p[0], l:p[1])
    echo 'Indent: ' . StatusIndent()
endfunction
command! -nargs=? IndentSet call s:IndentSet(<q-args>)

function! s:HaozAutoIndent() abort
    if !get(g:, 'haoz_autoindent', 1) || get(b:, 'haoz_indent_done', 0)
        return
    endif
    " (v7.322) chỉ đánh dấu done SAU khi thật sự áp được indent; file mới/ngắn
    " (<2 dòng) hoặc buffer chưa có tên sẽ được thử lại khi có nội dung
    " (BufReadPost/TextChanged/InsertLeave/BufWritePost) — tránh trường hợp
    " statusline dò ra [2sp] nhưng shiftwidth/softtabstop vẫn 4.
    if &buftype !=# ''
        return
    endif
    if &filetype ==# 'md' || &filetype ==# 'markdown'
        return
    endif
    if line('$') < 2
        return
    endif
    let b:haoz_indent_done = 1
    " (v7.326) hẹn 1 nhịp kiểm tra lại sau khi MỌI ftplugin/plugin FileType
    " khác chạy xong (sleuth, verilog_systemverilog...) — tránh chúng đè
    " shiftwidth=4 sau autoindent làm statusline [2sp] nhưng vạch vẽ 4.
    call timer_start(0, {-> s:HaozIndentGuard()})

    " (1) .EDITORCONFIG trước tiên — đúng thứ tự ưu tiên của VS Code: setting
    "     của project thắng mọi suy đoán từ nội dung file.
    let l:ec    = s:EditorConfigFor(expand('%:p'))
    let l:style = tolower(get(l:ec, 'indent_style', ''))
    let l:size  = tolower(get(l:ec, 'indent_size', ''))
    if l:style ==# 'tab' || l:style ==# 'space' || l:size =~# '^\d\+$'
        let l:unit = l:size =~# '^\d\+$' ? str2nr(l:size) : 0
        if l:unit <= 0
            let l:tw   = tolower(get(l:ec, 'tab_width', ''))
            let l:unit = l:tw =~# '^\d\+$' ? str2nr(l:tw)
                \ : (&tabstop > 0 ? &tabstop : 4)
        endif
        if l:style ==# 'tab'
            setlocal noexpandtab
            let &l:softtabstop = 0
            let l:kind = 'tb'
        else
            setlocal expandtab
            let &l:softtabstop = l:unit
            let l:kind = 'sp'
        endif
        let &l:tabstop         = l:unit
        let &l:shiftwidth      = l:unit
        let b:haoz_indent_unit  = l:unit
        let b:haoz_indent_tabs  = l:kind ==# 'tb' ? 1 : 0
        let b:haoz_indent_mixed = 0
        return
    endif

    " (2) ÉP TAY toàn cục — mặc định '' (KHÔNG ép): vẫn auto-detect như thường.
    "     Chỉ đặt khi muốn một kiểu duy nhất cho mọi file, ví dụ '4sp' / '4tb'.
    let l:force = get(g:, 'haoz_indent_force', '')
    if l:force !=# ''
        let l:p = s:ParseIndentSpec(l:force)
        if !empty(l:p)
            call s:ApplyIndent(l:p[0], l:p[1])
            return
        endif
    endif

    " (3) không có .editorconfig, không ép tay -> dò từ nội dung file.
    let l:info = s:DetectIndentInfo()

    " File trộn hai kiểu VẪN áp theo đa số, chỉ ghi cờ để statusline in dấu `*`.
    let b:haoz_indent_mixed = l:info.mixed

    if l:info.kind ==# 'tb'
        setlocal noexpandtab
        let &l:softtabstop = 0
        let l:unit = l:info.unit > 0 ? l:info.unit : &tabstop
    elseif l:info.kind ==# 'sp'
        setlocal expandtab
        let l:unit = l:info.unit
        let &l:softtabstop = l:unit
    else
        " File không có dòng nào thụt -> không đo được gì: dùng kiểu mặc định
        " của bạn (`g:haoz_indent_default`, mặc định '4sp').
        let l:p = s:ParseIndentSpec(get(g:, 'haoz_indent_default', '4sp'))
        if !empty(l:p)
            call s:ApplyIndent(l:p[0], l:p[1])
        else
            let b:haoz_indent_unit = &shiftwidth
            let b:haoz_indent_tabs = &expandtab ? 0 : 1
        endif
        return
    endif

    let &l:tabstop         = l:unit
    let &l:shiftwidth      = l:unit
    let b:haoz_indent_unit  = l:unit
    let b:haoz_indent_tabs  = l:info.kind ==# 'tb' ? 1 : 0
endfunction

function! s:HaozIndentGuard() abort
    " (v7.326) Chạy 1 nhịp sau FileType để khôi phục indent đã dò nếu ftplugin
    " khác (sleuth/verilog...) ghi đè shiftwidth/tabstop/expandtab. Sau đó refresh
    " indentLine theo bề rộng mới.
    if !get(b:, 'haoz_indent_done', 0) || !exists('b:haoz_indent_unit')
        return
    endif
    let l:u    = b:haoz_indent_unit
    let l:tb   = get(b:, 'haoz_indent_tabs', 0)
    let l:exp  = l:tb ? 0 : 1
    let l:sts  = l:tb ? 0 : l:u
    if &l:expandtab != l:exp || &l:shiftwidth != l:u
        \ || &l:tabstop != l:u || &l:softtabstop != l:sts
        if l:exp
            setlocal expandtab
        else
            setlocal noexpandtab
        endif
        let &l:softtabstop = l:sts
        let &l:tabstop     = l:u
        let &l:shiftwidth  = l:u
    endif
    if exists(':IndentLinesReset') == 2
        call timer_start(0, {-> s:HaozIndentLineRefresh()})
    endif
endfunction

" Chẩn đoán: `:HaozIndent` -> đếm dòng thụt TAB / space, quyết định của bộ dò,
" và các option buffer đang dùng. Dùng khi thấy statusline báo `[2tb]` cho file
" mà mắt thường thấy toàn space.
function! HaozIndentInfo() abort
    let l:tabs = 0
    let l:sp   = 0
    let l:last = min([line('$'), get(g:, 'haoz_autoindent_maxlines', 400)])
    for l:lnum in range(1, l:last)
        let l:lead = matchstr(getline(l:lnum), '^\s\+')
        if l:lead ==# ''
            continue
        endif
        if strpart(l:lead, 0, 1) ==# "\t"
            let l:tabs += 1
        else
            let l:sp += 1
        endif
    endfor
    let l:info = s:DetectIndentInfo()
    echo printf('dò: tab-lines=%d space-lines=%d -> kind=%s unit=%d mixed=%d',
        \ l:tabs, l:sp, l:info.kind, l:info.unit, l:info.mixed)
    echo 'editorconfig: ' . string(s:EditorConfigFor(expand('%:p')))
    echo printf('buffer: exp=%d ts=%d sw=%d sts=%d | b:unit=%s b:tabs=%s b:mixed=%s',
        \ &expandtab, &tabstop, &shiftwidth, &softtabstop,
        \ string(get(b:, 'haoz_indent_unit', '-')),
        \ string(get(b:, 'haoz_indent_tabs', '-')),
        \ string(get(b:, 'haoz_indent_mixed', '-')))
endfunction
command! HaozIndent call HaozIndentInfo()

augroup haoz_autoindent
    autocmd!
    autocmd FileType * call s:HaozAutoIndent()
    " (v7.322) retry cho buffer chưa đủ điều kiện lúc FileType (file mới 1 dòng,
    " unnamed scratch được paste code, ...)
    autocmd BufReadPost,BufWinEnter,BufWritePost,InsertLeave,TextChanged *
        \ if !get(b:, 'haoz_indent_done', 0) && get(g:, 'haoz_autoindent', 1)
        \ && &buftype ==# '' && line('$') >= 2
        \ && &filetype !=# 'md' && &filetype !=# 'markdown'
        \ | call s:HaozAutoIndent() | endif
augroup END

function! s:HaozIndentLineRefresh() abort
    if exists(':IndentLinesReset') == 2
        " (v7.303) chỉ dựng lại match khi cửa sổ CHƯA có vạch hoặc shiftwidth đổi;
        " trước đây BufWinEnter (đổi tab/cửa sổ) lần nào cũng xoá + thêm lại
        " ~20 match -> nháy + phí trên file lớn.
        if empty(get(w:, 'indentLine_indentLineId', []))
            \ || get(b:, 'haoz_il_sw', -1) != &l:shiftwidth
            silent! IndentLinesReset
        endif
        let b:haoz_il_sw = &l:shiftwidth
    endif
    if &filetype ==# 'md' || &filetype ==# 'markdown'
        setlocal conceallevel=2 concealcursor=nvic
    endif
endfunction

augroup haoz_indentline_refresh
    autocmd!
    autocmd BufReadPost,FileType,BufWinEnter *
        \ call timer_start(0, {-> s:HaozIndentLineRefresh()})
augroup END

function! s:HaozCheckTimeSafe() abort
    if !get(g:, 'haoz_checktime_safe', 1)
        return
    endif
    " (v7.344) KHÔNG reload khi đang gõ Insert/Replace — CursorHoldI bắn giữa
    " phiên gõ mà checktime reload sẽ phá syntax/indent line.
    if mode() =~# '^[iR]'
        return
    endif
    if &buftype !=# ''
        return
    endif
    let l:f = expand('%')
    if l:f ==# ''
        return
    endif
    let l:ft = getftime(l:f)
    if l:ft <= 0
        return
    endif
    if !exists('b:haoz_ftime')
        let b:haoz_ftime = l:ft
        return
    endif
    if l:ft <= b:haoz_ftime + 2
        return
    endif
    if &modified
        return
    endif
    silent! checktime
    let b:haoz_ftime = getftime(l:f)
endfunction

augroup haoz_autoread_safe
    autocmd!
    autocmd BufReadPost,BufWritePost * let b:haoz_ftime = getftime(expand('%'))
    autocmd CursorHold,CursorHoldI * call s:HaozCheckTimeSafe()
augroup END

set nowrap
set linebreak
set breakindent
let &showbreak = '↪ '
set laststatus=2
set nocursorcolumn
set cursorline

" ── VẠCH HIGHLIGHT CỘT (`cursorcolumn`) — MẶC ĐỊNH TẮT, TOGGLE BẰNG <F4> (v7.314) ──
" (v7.272) từng mặc định BẬT; (v7.294) bỏ F7 khỏi việc lật vì F7 = kéo dải
" terminal; (v7.314) bạn haozxje yêu cầu TẮT vạch dọc mặc định và gắn toggle
" vào <F4> (trước đây F4 trống). KHÔNG lưu giữa các phiên — mở lại gvim là TẮT.
" Vẫn có thể gọi tay: `:call HaozToggleCursorColumn()` / `:set cursorcolumn!`.
function! HaozToggleCursorColumn() abort
    set cursorcolumn!
    " (v7.330) cập nhật lại active indent guide ngay: khi cursorcolumn ON,
    " dòng con trỏ không được đặt active textprop (tránh vệt dọc lệch 1 ô).
    if exists('*HaozIndentActiveRefresh')
        call timer_start(0, {-> HaozIndentActiveRefresh()})
    endif
    echo 'cursorcolumn: ' . (&cursorcolumn ? 'ON' : 'OFF')
endfunction
nnoremap <silent> <F4> :call HaozToggleCursorColumn()<CR>
inoremap <silent> <F4> <Esc>:call HaozToggleCursorColumn()<CR>
set foldlevel=99
set lazyredraw
set synmaxcol=500
set timeoutlen=300
set updatetime=1000

" ── GIỚI HẠN TAB CỦA `gvim -p` (v7.267) ────────────────────────────────────
" `gvim -p f1 f2 …` mở MỖI FILE MỘT TAB, nhưng Vim chặn ở `'tabpagemax'`
" (mặc định 10) — file thứ 31 trở đi VẪN nằm trong argument list nhưng KHÔNG
" có tab riêng, nhìn như "mở thiếu file". Đặt 30; vượt 30 thì báo MỘT dòng,
" mở <= 30 file thì IM LẶNG như mặc định.
set tabpagemax=30

" Báo MỘT dòng khi `-p` bị cắt tab (file thừa không có tab). Hẹn 400ms: lúc
" VimEnter còn bao nhiêu thứ khác echo (panel, autosave, session…), in ngay
" thì bị các message sau đè mất.
function! s:TabPageMaxWarn(...) abort
    if argc() <= &tabpagemax
        return
    endif
    " Chỉ báo khi THẬT SỰ bị cắt: `-p` đã dựng gần đủ `tabpagemax` tab. Mở
    " nhiều file mà KHÔNG dùng `-p` (tất cả trong 1 tab) thì im lặng.
    if tabpagenr('$') < &tabpagemax
        return
    endif
    echomsg printf('[tabpagemax] %d file nhung chi mo %d tab. %d file con lai'
        \ . ' khong co tab rieng (van trong arg list: :args / :n hoac :b <ten>).'
        \ . ' Muon mo het: :set tabpagemax=%d roi :tab all',
        \ argc(), tabpagenr('$'), argc() - tabpagenr('$'), argc())
endfunction

augroup HaozTabPageMax
    autocmd!
    autocmd VimEnter * call timer_start(400, {-> s:TabPageMaxWarn()})
augroup END

function! s:IsPanelBuf(bufnr) abort
    let l:name = bufname(a:bufnr)
    let l:bt   = getbufvar(a:bufnr, '&buftype')
    return l:name =~# '^NERD_tree'
        \ || l:name ==# '__WindowList__'
        \ || l:name ==# '__TermList__'
        \ || l:bt   ==# 'quickfix'
        \ || l:bt   ==# 'help'
        \ || l:bt   ==# 'nofile'
endfunction

" ── PANEL CHỈ ĐỂ XEM: KHÔNG VÀO ĐƯỢC INSERT MODE (v7.264) ─────────────────
" WinList / termlist là buffer `nofile` chỉ để NHÌN: vào Insert ở đó chỉ sinh
" `E21: Cannot make changes, 'modifiable' is off`, còn ở termlist thì làm
" panel nháy + con trỏ nhảy. Chặn mọi phím MỞ INSERT bằng mapping `<buffer>`
" (mạnh hơn `<Nop>` toàn cục của `.gvimrc`, và chạy cả trong `vim`), KHÔNG
" đụng `Enter` / `<LeftMouse>` / `<2-LeftMouse>` -> nhảy đích vẫn nguyên.
" Lưới an toàn cho đường khác (`:startinsert`, plugin): `InsertEnter` ->
" `:stopinsert`, thoát Insert ngay mà không kịp ghi gì vào buffer.
function! s:PanelLockInsert() abort
    for l:k in ['i', 'I', 'a', 'A', 'o', 'O', 'R', 'gR',
        \ 's', 'S', 'c', 'C', 'gi', 'gI']
        execute 'nnoremap <silent> <buffer> ' . l:k . ' <Nop>'
    endfor
endfunction

augroup HaozPanelLockInsert
    autocmd!
    autocmd InsertEnter * if &filetype ==# 'winlist' || &filetype ==# 'termList'
        \ | stopinsert | endif
augroup END

" ── RỜI INSERT KHI FOCUS SANG TAB / SPLIT KHÁC (v7.265) ────────────────────
" Đang Insert trong cửa sổ code rồi bấm chuột sang TAB khác (thanh tab) hay
" sang SPLIT khác: Vim GIỮ nguyên Insert ở cửa sổ mới -> ký tự gõ tiếp rơi
" vào file khác. `:stopinsert` là lệnh Vim làm đúng việc này ("Works like
" typing <Esc> in Insert mode", `:h :stopinsert`; ví dụ trong help cũng là
" `au BufEnter scratch stopinsert`). Không phải Insert thì lệnh này KHÔNG làm
" gì -> Normal mode / Terminal-Job / cửa sổ panel không bị đụng.
"   • `TabEnter` — bấm chuột vào thanh TAB, `gt`, `:tabnext`, mở tab mới
"   • `WinEnter` — bấm chuột sang SPLIT khác trong cùng tab
" (Mọi chỗ nội bộ tự nhảy cửa sổ đều dùng `noautocmd` nên KHÔNG kích hoạt 2
"  event này -> panel refresh / autosave không phá phiên gõ.)
augroup HaozLeaveInsertOnFocusChange
    autocmd!
    autocmd TabEnter * silent! stopinsert
    autocmd WinEnter * silent! stopinsert
augroup END

let s:tablabel_cache = {}
let s:tablabel_dirty = 1

function! s:BuildTabLabel(tnr) abort
    let l:buflist = tabpagebuflist(a:tnr)
    let l:winnr   = tabpagewinnr(a:tnr)
    let l:cur     = get(l:buflist, l:winnr - 1, -1)
    let l:bufnr   = l:cur
    if l:bufnr != -1 && s:IsPanelBuf(l:bufnr)
        for l:bn in l:buflist
            if !s:IsPanelBuf(l:bn)
                let l:bufnr = l:bn
                break
            endif
        endfor
    endif
    if l:bufnr == -1
        return '[No Name]'
    endif
    let l:fname = bufname(l:bufnr)
    let l:name  = l:fname ==# '' ? '[No Name]' : fnamemodify(l:fname, ':t')
    let l:mod   = getbufvar(l:bufnr, '&modified') ? ' [M]' : ''
    let l:ro    = getbufvar(l:bufnr, '&readonly') ? ' [RO]' : ''
    return l:name . l:mod . l:ro
endfunction

function! s:RebuildTabLabels() abort
    let l:cache = {}
    for l:t in range(1, tabpagenr('$'))
        let l:cache[l:t] = s:BuildTabLabel(l:t)
    endfor
    let s:tablabel_cache = l:cache
    let s:tablabel_dirty = 0
endfunction

function! s:TabLabelDirty() abort
    let s:tablabel_dirty = 1
endfunction

function! s:UpdateCurrentTabLabel() abort
    let l:t = tabpagenr()
    let s:tablabel_cache[l:t] = s:BuildTabLabel(l:t)
endfunction

function! GuiTabLabel() abort
    if s:tablabel_dirty
        call s:RebuildTabLabels()
    endif
    " TAB ĐANG ĐỨNG: luôn tính lại ngay tại đây, không trả cache.
    " Lý do (v7.226): `:write` chạy BÊN TRONG autocmd (autosave ở InsertLeave,
    " BufLeave, TabLeave…) nên Vim CHẶN `BufWritePost` (autocmd không có cờ
    " `nested`) -> cache vẫn giữ `[M]` dù file đã ghi xong, cho tới sự kiện
    " tab/buffer kế tiếp. Tính lại MỘT tab là rẻ, và `v:lnum` chính là tab đang
    " được vẽ nên nhãn tab hiện tại không bao giờ lệch với đĩa.
    if v:lnum < 1 || v:lnum > tabpagenr('$')
        return get(s:tablabel_cache, v:lnum, '')
    endif
    let s:tablabel_cache[v:lnum] = s:BuildTabLabel(v:lnum)
    return s:tablabel_cache[v:lnum]
endfunction

" (v7.319) TABLINE VẼ BẰNG VIM (giống Vim 8/terminal) để highlight tab hiện
" tại rõ ràng bằng TabLineSel — GVim 9.1 GTK tab pages tự vẽ nền nên bỏ qua
" guibg của TabLineSel. Trong has('gui_running') ta set `guioptions-=e` để dùng
" non-GUI tabline + option 'tabline' gọi hàm này; nhãn tab vẫn dùng chung
" s:BuildTabLabel() (tên file + [M] + [RO] giống GuiTabLabel cũ).
function! HaozTabLine() abort
    let l:out = ''
    for l:t in range(1, tabpagenr('$'))
        if l:t == tabpagenr()
            let l:out .= '%#TabLineSel#'
        else
            let l:out .= '%#TabLine#'
        endif
        let l:out .= '%' . l:t . 'T '
        let l:label = substitute(s:BuildTabLabel(l:t), '%', '%%', 'g')
        let l:out .= l:label . ' '
    endfor
    let l:out .= '%#TabLineFill#%T'
    return l:out
endfunction

augroup haoz_tablabel
    autocmd!
    autocmd VimEnter,TabEnter,TabNew,TabClosed,WinEnter,BufEnter,BufAdd,BufDelete,BufWipeout,BufWritePost,BufFilePost,SessionLoadPost * call s:TabLabelDirty()
    " TextChangedI: đang gõ trong Insert thì `[M]` trên TAB LABEL cũng phải hiện
    " ngay, không đợi tới `InsertLeave` (trước đây tab chậm hơn WinList).
    autocmd TextChanged,TextChangedI,InsertLeave,BufWritePost *
        \ call s:UpdateCurrentTabLabel()
augroup END

function! s:FileChangedGuard() abort
    if &modified
        let v:fcs_choice = 'no'
        echohl WarningMsg
        echomsg 'File changed on disk — buffer has UNSAVED changes, kept as-is (:e! to reload)'
        echohl NONE
    else
        let v:fcs_choice = 'reload'
    endif
endfunction

augroup haoz_file_changed
    autocmd!
    autocmd FileChangedShell * call s:FileChangedGuard()
augroup END

if !has('gui_running') && has('termguicolors')
    if &term =~# 'tmux\|screen' || $COLORTERM =~# 'truecolor\|24bit'
        let &t_8f = "\<Esc>[38;2;%lu;%lu;%lum"
        let &t_8b = "\<Esc>[48;2;%lu;%lu;%lum"
    endif
    set termguicolors
endif

syntax enable
syntax on
set background=dark
colorscheme haoz

filetype plugin on
au BufNewFile,BufRead *.md setlocal ft=md

function! s:MdBufferDefaults() abort
    if exists('b:haoz_md_defaults')
        return
    endif
    let b:haoz_md_defaults = 1
    setlocal nowrap
    setlocal shiftwidth=4
    " (v7.303) HIỆU NĂNG: md bị HaozAutoIndent bỏ qua nên trước đây statusline
    " gọi StatusIndent() -> DetectIndentInfo() quét lại ~5000 dòng SAU MỖI LẦN
    " SỬA (changedtick đổi) — đo được ~110ms/lần trên file 35k dòng (máy nhanh),
    " còn trên VM thì lâu hơn nhiều: đây là nguyên nhân lag khi gõ/sửa note lớn.
    " md đã GHIM shiftwidth=4 (HaozMdFoldSetup) -> điền sẵn để StatusIndent()
    " dùng nhánh cache nhanh, không bao giờ quét lại.
    let b:haoz_indent_unit  = 4
    let b:haoz_indent_tabs  = 0
    let b:haoz_indent_mixed = 0
endfunction

" CHỈ đặt mặc định LẦN ĐẦU buffer được nạp. Trước đây dòng này chạy ở mọi
" BufReadPost/WinEnter nên sau mỗi lần autoread nó đè `nowrap` lên, xoá mất
" lựa chọn wrap bạn tự bật tay.
au FileType md call s:MdBufferDefaults()
au BufReadPost,BufWinEnter *.md call s:MdBufferDefaults()

function! s:MdLeadCodes(text) abort
    let l:out = []
    for l:c in split(strcharpart(a:text, 0, 8), '\zs')
        if l:c ==# ' '
            call add(l:out, 'sp')
        elseif l:c ==# "\t"
            call add(l:out, 'TAB')
        else
            call add(l:out, printf('U+%04X', char2nr(l:c)))
        endif
    endfor
    return '[' . join(l:out, ' ') . ']'
endfunction

command! -nargs=0 MdSyn call s:MdSynShow()
function! s:MdSynShow() abort
    let l:lnum = line('.')
    let l:col  = col('.')
    let l:txt  = getline(l:lnum)
    echo printf('line %d col %d  ft=%s  b:current_syntax=%s',
          \ l:lnum, l:col, &filetype, get(b:, 'current_syntax', '<none>'))
    echo printf('  char=%-14s syn=%-16s fg=%s',
          \ strtrans(l:txt[l:col - 1]),
          \ synIDattr(synID(l:lnum, l:col, 1), 'name'),
          \ synIDattr(synIDtrans(synID(l:lnum, l:col, 1)), 'fg#'))
    echo printf('  indent()=%d  lead=%s', indent(l:lnum), s:MdLeadCodes(l:txt))
    echo printf('  text=%s', strpart(l:txt, 0, 70))
endfunction

function! s:MdSlug(text) abort
    let l:t = tolower(a:text)
    let l:t = substitute(l:t, '\s*{[^}]*}\s*$', '', '')
    let l:t = substitute(l:t, '^\s*#\+\s*', '', '')
    let l:t = substitute(l:t, '\[\([^]]*\)\]([^)]*)', '\1', 'g')
    let l:t = substitute(l:t, '[`*_~]', '', 'g')
    let l:t = substitute(l:t, '[^[:alnum:]]\+', '-', 'g')
    let l:t = substitute(l:t, '^-*', '', '')
    return substitute(l:t, '-*$', '', '')
endfunction

function! s:MdSlugLoose(text) abort
    return substitute(tolower(s:MdSlug(a:text)), '[^a-z0-9]\+', '', 'g')
endfunction

function! s:MdLinksOnLine(line) abort
    let l:out = []
    let l:start = 0
    while 1
        let [l:m, l:s, l:e] = matchstrpos(a:line, '\[[^]]*\]([^)]\+)', l:start)
        if l:s == -1
            break
        endif
        call add(l:out, [matchstr(l:m, '(\zs[^)]\+\ze)'), l:s, l:e])
        let l:start = l:s + 1
    endwhile
    return l:out
endfunction

function! s:MdGoHeader(lnum) abort
    if mode() =~# "[vV\<C-v>]"
        silent! execute "normal! \<Esc>"
    endif
    call cursor(a:lnum, 1)
    silent! normal! zv
    normal! zz
    silent! call feedkeys("\<Esc>", 'n')
endfunction

function! MdFollowLink() abort
    let l:line = getline('.')
    let l:pos = col('.') - 1
    let l:links = s:MdLinksOnLine(l:line)
    let l:target = ''
    for [l:t, l:s, l:e] in l:links
        if l:pos >= l:s && l:pos < l:e
            let l:target = l:t
            break
        endif
    endfor
    if l:target ==# '' && len(l:links) == 1
        let l:target = l:links[0][0]
    endif
    if l:target ==# ''
        echo 'No link under cursor'
        return
    endif
    if l:target !~# '^#'
        echo 'Only in-file links (#anchor): ' . l:target
        return
    endif

    let l:raw   = substitute(l:target, '^#', '', '')
    let l:raw   = substitute(l:raw, '%\(\x\x\)', '\=nr2char(str2nr(submatch(1), 16))', 'g')
    let l:want  = s:MdSlug(l:raw)
    let l:loose = s:MdSlugLoose(l:raw)
    let l:bare  = substitute(l:loose, '-*[0-9]\+$', '', '')
    let l:found = 0
    let l:n = 1
    while l:n <= line('$')
        let l:l = getline(l:n)
        if l:l =~# '^\s*#\{1,6}\s'
            let l:s1 = s:MdSlug(l:l)
            let l:s2 = s:MdSlugLoose(l:l)
            if l:s1 ==# l:want || l:s2 ==# l:loose
                let l:found = l:n
                break
            endif
            if l:found == 0 && strlen(l:bare) > 2 && strlen(l:s2) > 2
                        \ && (stridx(l:s2, l:bare) == 0 || stridx(l:bare, l:s2) == 0)
                let l:found = l:n
            endif
        endif
        let l:n = l:n + 1
    endwhile
    if l:found > 0
        call s:MdGoHeader(l:found)
        return
    endif
    echo 'No header matches: [' . l:want . ']'
endfunction

command! -nargs=0 MdLink call MdFollowLink()
autocmd FileType md nnoremap <buffer> <silent> <C-]> :<C-U>call MdFollowLink()<CR>
autocmd FileType md nnoremap <buffer> <silent> <2-LeftMouse>
      \ <LeftMouse>:<C-U>call MdFollowLink()<CR><Esc>

let g:md_fenced_languages = [
      \ 'systemverilog', 'sv=systemverilog',
      \ 'verilog',       'v=verilog',
      \ 'c', 'cpp', 'python', 'sh', 'tcl', 'make', 'json', 'yaml', 'vim',
      \ ]

if has('conceal')
  au FileType md setlocal conceallevel=2 concealcursor=nvic
endif

highlight Normal      ctermbg=black guibg=#000000
highlight LineNr      ctermbg=black guibg=#000000
highlight NonText     ctermbg=black guibg=#000000
highlight EndOfBuffer ctermbg=black guibg=#000000
highlight SignColumn  ctermbg=black guibg=#000000
highlight FoldColumn  ctermbg=black guibg=#000000

" (v7.298) VẠCH CON TRỎ NGANG/DỌC = NỀN CỦA STATUS BAR (bạn haozxje yêu cầu
" 2026-12-13): `guibg` = NAVY `#001933` đúng bằng `guibg` của `StatusLine`,
" `ctermbg` = 236 (khớp `StatusLine`), không set `guifg` để chữ giữ màu Normal.
" `gui=NONE cterm=NONE term=NONE` là BẮT BUỘC: `CursorLine` mặc định mang
" `term=underline`, `CursorColumn` mang `term=reverse` — để nguyên thì `cterm`
" ĐẢO fg/bg (bài học v7.293 với `VertSplit`).
" Muốn đậm/rõ hơn: đổi hex Ở CẢ HAI dòng dưới, vd `#003366` (bằng `Visual`) hoặc
" `#244a6d` (navy sáng hơn `#001933`).
highlight CursorLine   guibg=#001933 ctermbg=236 gui=NONE cterm=NONE term=NONE
highlight CursorColumn guibg=#001933 ctermbg=236 gui=NONE cterm=NONE term=NONE
highlight CursorLineNr guifg=#00ffff guibg=#001933
highlight Cursor       guibg=#00ffff

" (v7.327) GIỮ MÀU SYNTAX KHI BÔI ĐEN: Visual KHÔNG được set fg (mặc định
" runtime GUI để guifg=LightGrey -> đè hết màu syntax thành 1 màu xám nhạt).
" guifg=NONE/ctermfg=NONE = trong suốt, chỉ đổi nền #003366 còn chữ giữ màu syntax;
" gui/cterm/term=NONE bỏ reverse mặc định.
highlight Visual       guifg=NONE ctermfg=NONE guibg=#003366 ctermbg=238
    \ gui=NONE cterm=NONE term=NONE
" (v7.328) VisualNOS = Visual nhưng khi cửa sổ mất focus/không sở hữu selection
" (chuyển qua GVim khác rồi quay lại): mặc định runtime chỉ bold+underline,
" không nền -> trông như "mất nền, gạch chân". Đặt giống hệt Visual.
highlight VisualNOS    guifg=NONE ctermfg=NONE guibg=#003366 ctermbg=238
    \ gui=NONE cterm=NONE term=NONE

highlight Folded     ctermfg=White ctermbg=DarkBlue guifg=#ffffff guibg=#003366
highlight Search     guibg=#003366 guifg=NONE gui=NONE ctermbg=DarkBlue ctermfg=NONE
" (v7.293) VẠCH CHIA DỌC: ký tự `|` = XANH MUTED `#2f5d87` (sáng hơn nền MỘT
" chút, không chói như cyan `#00ffff`), nền cột = NAVY `#001933` đúng bằng
" `guibg` của `StatusLine` (bạn haozxje chốt 2026-12-04).
" PHÂN BIỆT hai màu: `guifg` = màu KÝ TỰ `|`, `guibg` = màu CỘT nền — nên
" `guifg` BẮT BUỘC sáng hơn `guibg`, không thì `|` biến mất (đúng lỗi v7.292:
" đặt `guifg=#001933` -> "mất luôn ký hiệu |").
" Muốn đổi độ tương phản: chỉ sửa hex này Ở CẢ HAI chỗ (dòng dưới + augroup
" `HaozVertSplit`). Nhạt hơn: `#244a6d`. Đậm/rõ hơn: `#61AFEF`.
" LỊCH SỬ: v7.291 từng đổi sakura `#ffb7c5` nhưng CHỈ vạch giữa panel termlist
" và cửa sổ terminal đổi màu; vạch giữa WinList và vùng code vẫn xanh -> vạch
" đó KHÔNG do `VertSplit` vẽ (nhóm highlight là TOÀN CỤC, một nhóm không thể ra
" hai màu), đã thôi truy nhóm còn lại theo yêu cầu.
" `gui=NONE cterm=NONE term=NONE` là BẮT BUỘC: nhóm này mặc định mang
" `term=reverse cterm=reverse`, để nguyên thì `cterm` ĐẢO fg/bg.
" (`WinSeparator` chỉ có ở NEOVIM, Vim không có nhóm đó.)
highlight VertSplit  guifg=#2f5d87 guibg=#001933
    \ ctermfg=24 ctermbg=17 gui=NONE cterm=NONE term=NONE
highlight SpecialKey ctermbg=17    guibg=#001933    guifg=#00ffff
" (v7.319) Tab hiện tại nền NAVY #001933 + chữ trắng đậm (giống nền
" statusline/cursorline) để nổi bật hơn hẳn tab thường màu xám trên nền đen.
highlight TabLineSel ctermfg=231  ctermbg=17 guifg=#ffffff guibg=#001933 gui=bold cterm=bold
highlight TabLine     ctermfg=245 ctermbg=0  guifg=#888888 guibg=#000000 cterm=NONE gui=NONE
highlight TabLineFill ctermfg=0   ctermbg=0  guifg=#000000 guibg=#000000 cterm=NONE gui=NONE

" `:colorscheme` (kể cả nạp lại `haoz`) sẽ đặt lại `VertSplit` (colors/haoz.vim
" ghi `guifg=#2c323c`, rồi `s:hi("VertSplit", s:blue, ...)`) -> khai báo lại
" sau MỖI lần đổi màu để vạch chia dọc giữ đúng bảng màu statusline, không
" phải bật tay. Sửa màu thì sửa Ở CẢ HAI chỗ (đây và dòng `highlight VertSplit`
" phía trên).
augroup HaozVertSplit
    autocmd!
    autocmd ColorScheme * highlight VertSplit guifg=#2f5d87 guibg=#001933
        \ ctermfg=24 ctermbg=17 gui=NONE cterm=NONE term=NONE
    " (v7.327) colorscheme (hi clear + bg dark) đặt lại Visual guifg=LightGrey;
    " khai báo lại ngay sau ColorScheme để khi bôi đen vẫn giữ màu syntax.
    autocmd ColorScheme * highlight Visual guifg=NONE ctermfg=NONE
        \ guibg=#003366 ctermbg=238 gui=NONE cterm=NONE term=NONE
    autocmd ColorScheme * highlight VisualNOS guifg=NONE ctermfg=NONE
        \ guibg=#003366 ctermbg=238 gui=NONE cterm=NONE term=NONE
augroup END

let g:netrw_liststyle    = 1
let g:netrw_banner       = 1
let g:netrw_browse_split = 0
let g:netrw_sizestyle    = "H"

function! s:NetrwHighlights() abort
    silent! highlight netrwDir       guifg=#00aaff  guibg=#000000 gui=bold    ctermfg=39  ctermbg=0
    silent! highlight netrwClassify  guifg=#00aaff  guibg=#000000 gui=NONE    ctermfg=39  ctermbg=0
    silent! highlight netrwLink      guifg=#00ffcc  guibg=#000000 gui=italic  ctermfg=43  ctermbg=0
    silent! highlight netrwSymLink   guifg=#00ffcc  guibg=#000000 gui=italic  ctermfg=43  ctermbg=0
    silent! highlight netrwExe       guifg=#98c379  guibg=#000000 gui=bold    ctermfg=114 ctermbg=0
    silent! highlight netrwDateSep   guifg=#555555  guibg=#000000 gui=NONE    ctermfg=240 ctermbg=0
    silent! highlight netrwSizeDate  guifg=#666666  guibg=#000000 gui=NONE    ctermfg=241 ctermbg=0
    silent! highlight netrwHidFile   guifg=#e06c75  guibg=#000000 gui=italic  ctermfg=204 ctermbg=0
    silent! highlight netrwGray      guifg=#5c6370  guibg=#000000 gui=NONE    ctermfg=59  ctermbg=0
    silent! highlight netrwComment   guifg=#5c6370  guibg=#000000 gui=italic  ctermfg=59  ctermbg=0
    silent! highlight netrwCmdSep    guifg=#555555  guibg=#000000 gui=NONE    ctermfg=240 ctermbg=0
    silent! highlight netrwVersion   guifg=#555555  guibg=#000000 gui=NONE    ctermfg=240 ctermbg=0
    silent! highlight netrwList      guifg=#e5c07b  guibg=#000000 gui=NONE    ctermfg=180 ctermbg=0
    silent! highlight netrwHelpCmd   guifg=#61afef  guibg=#000000 gui=bold    ctermfg=75  ctermbg=0
    silent! highlight netrwBanner    guifg=#61afef  guibg=#000000 gui=bold    ctermfg=75  ctermbg=0
    silent! highlight netrwPlain     guifg=#abb2bf  guibg=#000000 gui=NONE    ctermfg=145 ctermbg=0
    silent! highlight netrwNormal    guifg=#abb2bf  guibg=#000000 gui=NONE    ctermfg=145 ctermbg=0
    silent! highlight netrwSpecial   guifg=#c678dd  guibg=#000000 gui=NONE    ctermfg=176 ctermbg=0
    silent! highlight netrwMarkFile  guifg=#000000  guibg=#e5c07b gui=bold    ctermfg=0   ctermbg=180
    silent! highlight link netrwCursorLine CursorLine
endfunction

augroup NetrwColors
    autocmd!
    autocmd FileType netrw call s:NetrwHighlights()
    autocmd FileType netrw setlocal signcolumn=no
    autocmd FileType netrw setlocal statusline=\ 【netrw】\ %{getcwd()}
    autocmd ColorScheme *  call s:NetrwHighlights()
augroup END

if has('gui_running')
    set guicursor=n-v-c:ver25-blinkon0,i:ver25-blinkon500-blinkoff500,r:hor20-blinkon500-blinkoff500
else
    let &t_SI = "\e[6 q"
    let &t_EI = "\e[2 q"
endif

let g:haoz_vimrc_version = 'V?'
let s:haoz_self = expand('<sfile>:p')
if !filereadable(s:haoz_self) && exists('$MYVIMRC')
    let s:haoz_self = $MYVIMRC
endif
if filereadable(s:haoz_self)
    for s:haoz_line in readfile(s:haoz_self, '', 20)
        let s:haoz_v = matchstr(s:haoz_line, 'Version\s*:\s*\zs\d\+\.\d\+')
        if s:haoz_v !=# ''
            let g:haoz_vimrc_version = 'V' . s:haoz_v
            break
        endif
    endfor
    unlet! s:haoz_line s:haoz_v
endif
unlet! s:haoz_self

" MỘT khối duy nhất: [<tổng>-<thụt>-<syntax>-<version>]
" (v7.229 — trước đây là 4 khối rời sát nhau; nay gộp 1 cặp ngoặc, các mục
" cách nhau bằng dấu `-`; số dòng/tổng chỉ in SỐ, không ghi `CL`/`TL`).
" (v7.364) BỎ số dòng hiện tại (`%l`), chỉ còn TỔNG số dòng (`%L`) — bạn
" haozxje yêu cầu 2026-12-30: "lược bỏ phần line hiện tại đi, chỉ cần total
" line là đủ".
" `HaozSLBlock()` chỉ để bỏ 2 ngoặc vuông của khối thụt / khối syntax, vì hai
" hàm đó vẫn trả về dạng `[4sp]` `[vim]` cho chỗ khác dùng (`:echo
" StatusIndent()`, các panel…).
function! HaozSLBlock(text) abort
    return substitute(a:text, '^\[\(.*\)\]$', '\1', '')
endfunction

" ── STATUSLINE: buffer CHƯA CÓ TÊN -> `[<thư mục hiện tại> - No Name]` (v7.273) ─
" `%F` của Vim in ra `[No Name]` trơ trọi cho buffer mới (`:tabnew`, `gvim` không
" tham số) nên không biết mình đang đứng ở đâu (bạn haozxje yêu cầu 2026-12-03).
" Có tên file -> in FULL PATH y như `%F`; chưa có tên -> `[~/VDP - No Name]`
" (thư mục hiện tại của gvim, `~` thay cho $HOME). Chỉ đổi phần TÊN FILE, khối
" `[dòng:tổng-thụt-syntax-version]` phía trước giữ nguyên.
" Thư mục được CACHE (`s:sl_dir`) và làm mới ở VimEnter/BufEnter/TabEnter/WinEnter
" (+ `DirChanged` nếu Vim có, >= 8.1.1218) -> statusline KHÔNG gọi `getcwd()`
" mỗi lần vẽ, vì trên VNC/NFS redraw rất nhiều.
let s:sl_dir = ''

function! s:SlDirRefresh() abort
    let s:sl_dir = fnamemodify(getcwd(), ':~')
endfunction

function! HaozSLName() abort
    let l:name = bufname('%')
    if l:name !=# ''
        return fnamemodify(l:name, ':p')
    endif
    if s:sl_dir ==# ''
        call s:SlDirRefresh()
    endif
    let l:dir = s:sl_dir ==# '' ? '?' : s:sl_dir
    return '[' . l:dir . ' - No Name]'
endfunction

augroup HaozSLNoNameDir
    autocmd!
    autocmd VimEnter,BufEnter,TabEnter,WinEnter * call s:SlDirRefresh()
    if exists('##DirChanged')
        autocmd DirChanged * call s:SlDirRefresh()
    endif
augroup END

" v7.236: khối `[...]` đứng TRƯỚC tên file (đồng bộ với `[winlist] Tabs …` của
" panel WinList và `【termlist】 …` của panel terminal), không còn căn phải.
set statusline=\ [%L-%{HaozSLBlock(StatusIndent())}-%{HaozSLBlock(StatusFiletype())}-%{g:haoz_vimrc_version}]\ %{HaozSLName()}
set statusline+=%=

" Statusline: dùng CHUNG s:DetectIndentInfo() với autoindent nên hai nơi không
" bao giờ báo lệch nhau.
function! s:DetectIndent() abort
    return s:IndentLabel(s:DetectIndentInfo())
endfunction

function! StatusIndent() abort
    if exists('b:haoz_indent_unit')
        let l:star = get(b:, 'haoz_indent_mixed', 0) ? '*' : ''
        return b:haoz_indent_tabs
            \ ? printf('[%dtb%s]', b:haoz_indent_unit, l:star)
            \ : printf('[%dsp%s]', b:haoz_indent_unit, l:star)
    endif
    let l:tick = get(b:, 'changedtick', 0)
    if get(b:, 'indent_cache_tick', -1) == l:tick
        \ && exists('b:indent_cache')
        return b:indent_cache
    endif
    if mode() =~# '^[iR]' && exists('b:indent_cache')
        \ && exists('b:indent_cache_rt')
        \ && reltimefloat(reltime(b:indent_cache_rt)) < 1.0
        return b:indent_cache
    endif
    let b:indent_cache      = s:DetectIndent()
    let b:indent_cache_tick = l:tick
    let b:indent_cache_rt   = reltime()
    return b:indent_cache
endfunction

function! StatusFiletype() abort
    let l:ft = &filetype

    if line('$') == 1 && getline(1) ==# ''
        if l:ft ==# '' || l:ft ==# 'log'
            return '[none]'
        endif
    endif

    if l:ft ==# ''
        let l:ft = exists('b:current_syntax') ? b:current_syntax : 'none'
    endif
    return '[' . l:ft . ']'
endfunction

let s:haoz_sl_fg     = '#00ffff'
let s:haoz_sl_bg     = '#001933'
let s:haoz_sl_insbg  = '#661900'
let s:haoz_sl_repbg  = '#006619'
let s:haoz_sl_pink   = '#ffb7c5'

function! s:StatusLineColors() abort
    silent! execute 'highlight StatusLine   guifg=' . s:haoz_sl_fg . ' guibg=' . s:haoz_sl_bg
    silent! highlight StatusLineNC guifg=#6c6c6c guibg=#1c1c1c
    silent! highlight link StatusLinePos StatusLine

    " (v7.271) Cửa sổ TERMINAL dùng nhóm riêng StatusLineTerm/StatusLineTermNC
    " (GVim cho nó nền xanh lá mặc định). Đang FOCUS -> chữ HỒNG SAKURA
    " #ffb7c5 (yêu cầu 2026-12-03), nền giữ #001933; không focus -> xám y như
    " StatusLineNC. KHÔNG link sang StatusLine/StatusLineNC nữa (bản cũ link
    " nên chữ là xanh #00ffff) — Vim tự chọn nhóm nào theo focus.
    " Khai báo ĐỦ `term=`/`cterm=` để không thừa hưởng thuộc tính mặc định của
    " Vim cho cặp nhóm này (`term=bold,reverse`, `ctermbg=2`) — chỉ ảnh hưởng
    " `vim` chạy trong terminal, GVim dùng guifg/guibg ở trên.
    silent! execute 'highlight StatusLineTerm   guifg=' . s:haoz_sl_pink
        \ . ' guibg=' . s:haoz_sl_bg
        \ . ' term=bold cterm=bold ctermfg=218 ctermbg=17 gui=bold'
    silent! highlight StatusLineTermNC guifg=#6c6c6c guibg=#1c1c1c
        \ term=NONE cterm=NONE ctermfg=59 ctermbg=235 gui=NONE
endfunction
call s:StatusLineColors()

augroup haoz_statusline_colors
    autocmd!
    autocmd ColorScheme * call s:StatusLineColors()
augroup END

function! StatusLineSetNormal() abort
    call s:StatusLineColors()
endfunction

function! StatusLineSetInsert() abort
    silent! execute 'highlight StatusLine guifg=' . s:haoz_sl_fg . ' guibg=' . s:haoz_sl_insbg
endfunction

function! StatusLineSetReplace() abort
    silent! execute 'highlight StatusLine guifg=' . s:haoz_sl_fg . ' guibg=' . s:haoz_sl_repbg
endfunction

augroup DynamicStatusLine
    autocmd!
    autocmd InsertEnter  * if v:insertmode ==# 'r' || v:insertmode ==# 'v'
                         \ | call StatusLineSetReplace()
                         \ | else
                         \ | call StatusLineSetInsert()
                         \ | endif
    autocmd InsertChange * if v:insertmode ==# 'r' || v:insertmode ==# 'v'
                         \ | call StatusLineSetReplace()
                         \ | else
                         \ | call StatusLineSetInsert()
                         \ | endif
    autocmd InsertLeave  * call StatusLineSetNormal()
augroup END

autocmd FileType c,cpp,java,scala                           let b:comment_leader = '\/\/'
autocmd FileType sh,csh,ruby,python,tcsh                    let b:comment_leader = '#'
autocmd FileType conf,fstab                                 let b:comment_leader = '#'
autocmd FileType tex                                        let b:comment_leader = '%'
autocmd FileType mail                                       let b:comment_leader = '>'
autocmd FileType vim                                        let b:comment_leader = '"'
autocmd FileType nasm                                       let b:comment_leader = ';'
autocmd BufReadPre,FileReadPre *.v,*.sv,*.svh,*.svt,*.svti let b:comment_leader = '\/\/'
autocmd BufReadPre,FileReadPre *.csh,*.txt,*.config         let b:comment_leader = '#'

function! CommentLine()
    let line = getline('.')
    if line =~ '\S'
        silent! call setline('.', substitute(line, '^\(\s*\)\(.*\)', '\1' . b:comment_leader . ' \2', ''))
    endif
endfunction

function! UncommentLine()
    if getline('.') =~? '^\s*' . b:comment_leader
        execute 'silent! s/^\(\s*\)' . b:comment_leader . ' \s\?/\1/'
    endif
endfunction

function! CommentRange(start, end)
    " (v7.360) bỏ qua dòng TRỐNG và dòng ĐÃ comment (tránh `// // code`):
    " vùng trộn (có dòng chưa comment) thì chỉ thêm leader cho dòng chưa có.
    let l:cl = exists('b:comment_leader') ? b:comment_leader : '//'
    for lnum in range(a:start, a:end)
        let line = getline(lnum)
        if line =~ '\S' && line !~ '^\s*' . l:cl
            silent! call setline(lnum, substitute(line, '^\(\s*\)\(.*\)', '\1' . l:cl . ' \2', ''))
        endif
    endfor
endfunction

function! UncommentRange(start, end)
    for lnum in range(a:start, a:end)
        let line = getline(lnum)
        if line =~? '^\s*' . b:comment_leader
            silent! call setline(lnum, substitute(line, '^\(\s*\)' . b:comment_leader . ' \?', '\1', ''))
        endif
    endfor
endfunction

function! ToggleCommentLine()
    let cl = exists('b:comment_leader') ? b:comment_leader : '//'
    let line = getline('.')
    if line =~ '^\s*' . cl
        silent! call UncommentLine()
    else
        silent! call CommentLine()
    endif
endfunction

function! ToggleCommentRange(start, end)
    let cl = exists('b:comment_leader') ? b:comment_leader : '//'
    let all_commented = 1
    for lnum in range(a:start, a:end)
        " (v7.360) DÒNG TRỐNG / chỉ có space KHÔNG tính là "chưa comment":
        " trước đây dòng trống làm all_commented = 0 -> không bao giờ bỏ được
        " comment của vùng có dòng trống (còn thêm leader vào vùng đã comment).
        let content = substitute(getline(lnum), '^\s*', '', '')
        if content != '' && content !~ '^' . cl
            let all_commented = 0
            break
        endif
    endfor
    if all_commented
        silent! call UncommentRange(a:start, a:end)
    else
        silent! call CommentRange(a:start, a:end)
    endif
endfunction

nnoremap <silent> cc :call ToggleCommentLine()<CR>
vnoremap <silent> cc :<C-u>call ToggleCommentRange(line("'<"), line("'>"))<CR>

function! HaozTimestamp() abort
    return strftime('%Y%m%d-%H%M')
endfunction

let s:haoz_tag        = 'haozxje'
let s:haoz_tag_legacy = ['haoz']

function! s:HaozTagText() abort
    " (v7.359) format mới theo yêu cầu bạn haozxje 2026-12-28: [haozxje][YYYYMMDD]
    " (bỏ phần giờ HHMM; ngày lấy từ strftime('%Y%m%d')).
    return '[' . s:haoz_tag . '][' . strftime('%Y%m%d') . '] '
endfunction

function! s:HaozTagPattern(cl) abort
    let l:names   = [s:haoz_tag] + s:haoz_tag_legacy
    let l:alt     = join(map(copy(l:names), 'escape(v:val, "/\\.*$^~[]")'), '\|')
    " (v7.359) nhận CẢ format mới `[haozxje][YYYYMMDD]` lẫn format cũ
    " (`[haozxje-YYYYMMDD-HHMM]`, `[haoz-YYYYMMDD-HHMM]`, `haoz: [YYYYMMDD-HHMM]`).
    let l:plain   = '\[\%(' . l:alt . '\)\]\s*\[\d\{8\}\]'
    let l:bracket = '\[\%(' . l:alt . '\)-\d\{8}-\d\{4\}\]'
    let l:colon   = '\%(' . l:alt . '\):\%(\s*\[\d\{8}-\d\{4}\]\)\?'
    return escape(a:cl, '/\.*$^~[]') . '\s*\%(' . l:plain . '\|' . l:bracket . '\|' . l:colon . '\)'
endfunction

function! ToggleCommentSyntaxHaoz() abort
    let l:comment = exists('b:comment_leader') ? b:comment_leader : '//'
    let l:comment = substitute(l:comment, '\\/\\/', '//', 'g')
    let l:pattern = '\s*' . s:HaozTagPattern(l:comment) . '\s*.*$'
    let l:current_line = getline('.')
    if l:current_line =~ l:pattern
        silent! call setline('.', substitute(l:current_line, l:pattern, '', ''))
    else
        silent! call setline('.', l:current_line . ' ' . l:comment
            \ . ' ' . s:HaozTagText())
    endif
endfunction

nnoremap <silent> hh :call ToggleCommentSyntaxHaoz()<CR>
vnoremap <silent> hh :call ToggleCommentSyntaxHaoz()<CR>

function! ToggleHaozCommentAtBeginning() abort
    let cl = exists('b:comment_leader') ? b:comment_leader : '//'
    let cl = substitute(cl, '\\/\\/', '//', 'g')
    let line = getline('.')
    let indent = matchstr(line, '^\s*')
    let content = substitute(line, '^\s*', '', '')
    let pattern = '^' . s:HaozTagPattern(cl) . '\s*'
    if content =~ pattern
        let new_content = substitute(content, pattern, '', '')
        silent! call setline('.', indent . new_content)
    else
        if content != ''
            silent! call setline('.', indent . cl
                \ . ' ' . s:HaozTagText() . content)
        endif
    endif
endfunction

function! ToggleHaozCommentRangeAtBeginning(start, end) abort
    let cl = exists('b:comment_leader') ? b:comment_leader : '//'
    let cl = substitute(cl, '\\/\\/', '//', 'g')
    let tag   = s:HaozTagPattern(cl)
    let strip = '^' . tag . '\s*'
    let all_have_haoz = 1
    for lnum in range(a:start, a:end)
        let content = substitute(getline(lnum), '^\s*', '', '')
        if content != '' && content !~ '^' . tag
            let all_have_haoz = 0
            break
        endif
    endfor
    for lnum in range(a:start, a:end)
        let line = getline(lnum)
        let indent = matchstr(line, '^\s*')
        let content = substitute(line, '^\s*', '', '')
        if content != ''
            if all_have_haoz
                silent! call setline(lnum,
                    \ indent . substitute(content, strip, '', ''))
            elseif content !~ '^' . tag
                silent! call setline(lnum, indent . cl
                    \ . ' ' . s:HaozTagText() . content)
            endif
        endif
    endfor
endfunction

nnoremap <silent> ch :call ToggleHaozCommentAtBeginning()<CR>
vnoremap <silent> ch :<C-u>call ToggleHaozCommentRangeAtBeginning(line("'<"), line("'>"))<CR>

let g:haoz_sentences = get(g:, 'haoz_sentences', [
    \ '$display("[haozxje][%t][%6d][x] - ", $realtime, `__LINE__ );',
    \ ])

function! HaozInsertSentenceLine(text) abort
    if a:text ==# ''
        echo 'Sentence is empty - nothing inserted'
        return
    endif
    if !&modifiable || &readonly
        echo 'Buffer is not writable (readonly / nomodifiable)'
        return
    endif
    let l:indent = matchstr(getline('.'), '^\s*')
    let l:text   = l:indent . substitute(a:text, '^\s\+', '', '')
    try
        call append(line('.'), l:text)
    catch
        echo 'Insert failed: ' . v:exception
        return
    endtry
    call cursor(line('.') + 1, strlen(l:indent) + 1)
    silent! normal! zv
    silent! redraw
    echo 'Sentence inserted (line ' . line('.') . ', press u to undo)'
endfunction

function! HaozSentenceMenu() abort
    if empty(g:haoz_sentences)
        echo 'g:haoz_sentences is empty'
        return
    endif
    if exists('*popup_menu')
        call popup_menu(g:haoz_sentences, {
            \ 'title': ' Insert sentence ',
            \ 'callback': {id, idx -> HaozSentenceMenuPick(idx)},
            \ })
    else
        let l:menu = ['Pick a sentence to insert (Enter = cancel):']
        for l:i in range(len(g:haoz_sentences))
            call add(l:menu, (l:i + 1) . '. ' . g:haoz_sentences[l:i])
        endfor
        let l:pick = inputlist(l:menu)
        if l:pick > 0
            call HaozSentenceMenuPick(l:pick)
        endif
    endif
endfunction

function! HaozSentenceMenuPick(idx) abort
    if a:idx < 1 || a:idx > len(g:haoz_sentences)
        return
    endif
    call HaozInsertSentenceLine(g:haoz_sentences[a:idx - 1])
endfunction

command! -nargs=+ SentenceAdd  call add(g:haoz_sentences, <q-args>)
command! -nargs=0 SentenceList echo join(map(copy(g:haoz_sentences),
    \ 'v:key + 1 . ". " . v:val'), "\n")
command! -nargs=0 SentenceShow echo join(map(copy(g:haoz_sentences),
    \ 'v:key + 1 . ". " . string(v:val)'), "\n")

augroup autosave
    autocmd!
    autocmd BufRead      * if &filetype == "" | setlocal ft=log | endif
    autocmd TextChanged  * call s:AutoSaveSchedule()
    for s:ev in ['InsertLeavePre', 'InsertLeave', 'BufLeave', 'WinLeave',
                \ 'TabLeave', 'BufWinLeave', 'FocusLost', 'VimLeavePre',
                \ 'CursorHold', 'CursorHoldI']
        if exists('##' . s:ev)
            execute "autocmd " . s:ev . " * call s:AutoSaveNow(expand('<abuf>'), '" . s:ev . "')"
        endif
    endfor
    unlet! s:ev
augroup END

let s:autosave_timer = -1
let s:autosave_buf   = -1
" (v7.303) HIỆU NĂNG FILE LỚN: buffer lớn (>= g:autosave_big_bytes byte, hoặc
" >= g:autosave_big_lines dòng) KHÔNG ghi đồng bộ ngay khi Esc/rời buffer/
" CursorHold nữa (ghi 3-4MB qua NFS làm treo hẳn sau mỗi Esc) -> hẹn giờ
" g:autosave_big_delay ms rồi mới ghi; TextChanged / :w / VimLeavePre vẫn ghi
" như cũ. Đặt g:autosave_big_bytes = 0 (và big_lines = 0) để về hành vi cũ.
let g:autosave_big_bytes = get(g:, 'autosave_big_bytes', 1048576)
let g:autosave_big_lines = get(g:, 'autosave_big_lines', 5000)
let g:autosave_big_delay = get(g:, 'autosave_big_delay', 1500)
let s:autosave_big_timers = {}

function! s:AutoSaveEnabled() abort
    return get(g:, 'autosave_enable', 1)
        \ && get(g:, 'autosave_delay', 1000) > 0
endfunction

function! s:AutoSaveBufNr(...) abort
    if a:0 && type(a:1) == type(0)
        return a:1 > 0 ? a:1 : bufnr('%')
    endif
    let l:nr = a:0 ? str2nr(a:1) : 0
    return l:nr > 0 ? l:nr : bufnr('%')
endfunction

function! s:AutoSaveWritable(...) abort
    let l:nr = a:0 ? s:AutoSaveBufNr(a:1) : bufnr('%')
    return getbufvar(l:nr, '&modified')
        \ && !getbufvar(l:nr, '&readonly')
        \ && getbufvar(l:nr, '&modifiable')
        \ && getbufvar(l:nr, '&buftype') ==# ''
        \ && bufname(l:nr) !=# ''
endfunction

function! s:AutoSaveStamp(nr) abort
    " (v7.344) Ghi xong phải cập nhật `b:haoz_ftime`: khi `:write` chạy BÊN TRONG
    " autocmd (InsertLeave/CursorHold...) Vim CHẶN BufWritePost (không `nested`),
    " nên `b:haoz_ftime` cũ -> `s:HaozCheckTimeSafe()` tưởng file đổi trên đĩa và
    " `checktime` RELOAD liên tục sau mỗi lần gõ/phím Esc (ảnh 60/61).
    let l:name = bufname(a:nr)
    if l:name ==# ''
        return
    endif
    let l:ft = getftime(fnamemodify(l:name, ':p'))
    if l:ft > 0
        call setbufvar(a:nr, 'haoz_ftime', l:ft)
    endif
endfunction

function! s:AutoSaveWrite(nr) abort
    if a:nr == bufnr('%')
        silent! write
        call s:AutoSaveStamp(a:nr)
        silent! call s:TabLabelDirty()
        return
    endif

    let l:curtab = tabpagenr()
    let l:curwin = winnr()
    try
        let l:w = bufwinnr(a:nr)
        if l:w != -1
            execute 'noautocmd ' . l:w . 'wincmd w'
            silent! write
            call s:AutoSaveStamp(a:nr)
            silent! call s:TabLabelDirty()
            return
        endif

        for l:t in range(1, tabpagenr('$'))
            if l:t == l:curtab
                continue
            endif
            execute 'noautocmd tabnext ' . l:t
            let l:w = bufwinnr(a:nr)
            if l:w != -1
                execute 'noautocmd ' . l:w . 'wincmd w'
                silent! write
                call s:AutoSaveStamp(a:nr)
                silent! call s:TabLabelDirty()
                break
            endif
        endfor
    catch
    finally
        if tabpagenr() != l:curtab
            execute 'noautocmd tabnext ' . l:curtab
        endif
        if winnr() != l:curwin
            execute 'noautocmd ' . l:curwin . 'wincmd w'
        endif
    endtry
endfunction

function! s:AutoSaveIsBig(nr) abort
    let l:bigbytes = get(g:, 'autosave_big_bytes', 1048576)
    let l:biglines = get(g:, 'autosave_big_lines', 5000)
    if l:bigbytes <= 0 && l:biglines <= 0
        return 0
    endif
    if l:biglines > 0 && a:nr == bufnr('%') && line('$') > l:biglines
        return 1
    endif
    if l:bigbytes <= 0
        return 0
    endif
    let l:name = bufname(a:nr)
    if l:name ==# ''
        return 0
    endif
    let l:sz = getfsize(fnamemodify(l:name, ':p'))
    return l:sz >= l:bigbytes
endfunction

function! s:AutoSaveBigDefer(nr) abort
    if !s:AutoSaveEnabled() || !s:AutoSaveWritable(a:nr)
        return
    endif
    if has_key(s:autosave_big_timers, a:nr)
        return
    endif
    let s:autosave_big_timers[a:nr] = timer_start(get(g:, 'autosave_big_delay', 1500),
        \ {-> s:AutoSaveBigFire(a:nr)})
endfunction

function! s:AutoSaveBigFire(nr) abort
    if has_key(s:autosave_big_timers, a:nr)
        call remove(s:autosave_big_timers, a:nr)
    endif
    if !s:AutoSaveEnabled() || !s:AutoSaveWritable(a:nr)
        return
    endif
    call s:AutoSaveWrite(a:nr)
endfunction

function! s:AutoSaveNow(...) abort
    let l:ev = a:0 > 1 ? a:2 : ''
    let l:nr = a:0 ? s:AutoSaveBufNr(a:1) : bufnr('%')

    " VimLeavePre: ghi nốt mọi buffer lớn đang chờ timer trước khi thoát.
    if l:ev ==# 'VimLeavePre'
        for l:bn in keys(s:autosave_big_timers)
            let l:tid = remove(s:autosave_big_timers, l:bn)
            silent! call timer_stop(l:tid)
            if s:AutoSaveEnabled() && s:AutoSaveWritable(str2nr(l:bn))
                call s:AutoSaveWrite(str2nr(l:bn))
            endif
        endfor
    elseif index(['InsertLeavePre', 'InsertLeave', 'BufLeave', 'WinLeave',
        \ 'TabLeave', 'BufWinLeave', 'FocusLost', 'CursorHold', 'CursorHoldI'], l:ev) >= 0
        \ && s:AutoSaveIsBig(l:nr)
        call s:AutoSaveBigDefer(l:nr)
        return
    endif

    if s:autosave_timer != -1
        call timer_stop(s:autosave_timer)
        let s:autosave_timer = -1
    endif
    if !s:AutoSaveEnabled()
        return
    endif
    if !s:AutoSaveWritable(l:nr)
        return
    endif
    call s:AutoSaveWrite(l:nr)
    if l:nr == s:autosave_buf
        let s:autosave_buf = -1
    endif
endfunction

function! s:AutoSaveSchedule() abort
    if !s:AutoSaveEnabled() || !s:AutoSaveWritable(bufnr('%'))
        return
    endif
    let s:autosave_buf = bufnr('%')
    if s:autosave_timer != -1
        call timer_stop(s:autosave_timer)
    endif
    let l:delay = s:AutoSaveIsBig(bufnr('%'))
        \ ? get(g:, 'autosave_big_delay', 1500)
        \ : get(g:, 'autosave_delay', 1000)
    let s:autosave_timer = timer_start(l:delay,
        \ {-> s:AutoSaveNow(s:autosave_buf)})
endfunction

noremap <C-n> :tabnew<CR>
noremap <C-\> :vs<CR><C-w>w

nnoremap <F5>  :edit!<CR>
function! CopyFullPath() abort
    let l:path = expand('%:p')
    call setreg('"', l:path)
    if has('clipboard')
        call setreg('+', l:path)
    else
        silent! call ClipPush()
    endif
    echo "Copied full path: " . l:path
endfunction

nnoremap <silent> <F12> :call CopyFullPath()<CR>
inoremap <silent> <F12> <C-o>:call CopyFullPath()<CR>

" (v7.337) TRƯỚC KHI DI CHUYỂN DỌC / CLICK CHUỘT: xoá active indent overlay
" đồng bộ để con trỏ không đáp vào ô space bị hide 0-width của dòng đích
" (hết lệch phải/trái 1 ô khi lên/xuống, ảnh 52/53; active tự hiện lại sau
" debounce khi con trỏ dừng).
function! HaozBeforeMove(key) abort
    if exists('*HaozIndentActiveClearNow')
        call HaozIndentActiveClearNow()
    endif
    return a:key
endfunction
nnoremap <silent> <expr> j HaozBeforeMove('j')
nnoremap <silent> <expr> k HaozBeforeMove('k')
nnoremap <silent> <expr> G HaozBeforeMove('G')
nnoremap <silent> <expr> <Down> HaozBeforeMove("\<Down>")
nnoremap <silent> <expr> <Up> HaozBeforeMove("\<Up>")
nnoremap <silent> <expr> <PageDown> HaozBeforeMove("\<PageDown>")
nnoremap <silent> <expr> <PageUp> HaozBeforeMove("\<PageUp>")
nnoremap <silent> <expr> <C-e> HaozBeforeMove("\<C-e>")
nnoremap <silent> <expr> <C-y> HaozBeforeMove("\<C-y>")
inoremap <silent> <expr> <Up> HaozBeforeMove("\<Up>")
inoremap <silent> <expr> <Down> HaozBeforeMove("\<Down>")
inoremap <silent> <expr> <PageUp> HaozBeforeMove("\<PageUp>")
inoremap <silent> <expr> <PageDown> HaozBeforeMove("\<PageDown>")

" (v7.337) BỎ tính năng Ctrl-Insert (bạn haozxje lỡ bấm nhầm, không muốn):
" chặn hẳn phím ở Normal/Visual/Insert/Command/Terminal.
noremap <C-Insert> <Nop>
noremap! <C-Insert> <Nop>
tnoremap <C-Insert> <Nop>

nnoremap <C-a> ggVG
" (v7.335) Giữ trạng thái chọn khi spam Ctrl-A / Ctrl-L:
" - Trong Visual/Select, Ctrl-A chọn lại TOÀN BỘ dạng linewise (<Esc>ggVG vì
"   gõ thẳng V khi đang Visual Line sẽ THOÁT Visual = toggle mất như cũ).
" - Trong Visual/Select, Ctrl-L là <Esc>gv để giữ NGUYÊN vùng chọn + mode +
"   con trỏ/anchor (gõ V trong Visual Line cũng thoát Visual); Ctrl-L ở
"   Normal/Insert vẫn vào V.
xnoremap <C-a> <Esc>ggVG
xnoremap <C-l> <Esc>gv
nnoremap <silent> <S-l> :call HaozQuickClear()<CR>
nnoremap <C-l> V
inoremap <C-l> <Esc>V

" ── MỞ FILE DƯỚI CON TRỎ Ở TAB MỚI (v7.297) ─────────────────────────────────
" `gf` gốc của Vim mở file trong CHÍNH cửa sổ đang đứng. Ở đây (yêu cầu bạn
" haozxje 2026-12-13): `gf` và Ctrl+click 2 lần mở file ở TAB MỚI, CHỈ ở cửa sổ
" thường — đang diff thì `gf` chạy đúng lệnh gốc của Vim.
" File ĐÃ MỞ (buffer đang hiện ở cửa sổ nào đó, kể cả tab khác) thì KHÔNG mở
" thêm tab: nhảy con trỏ qua đúng tab/cửa sổ đó.
" Nhận: path tuyệt đối, path tương đối (thử cwd trước, rồi thư mục của file
" đang mở), `~/...`, `$HOME/...`, path CÓ DẤU CÁCH; bỏ hậu tố dòng/cột
" `:123`, `:12:5`, `#L12` và dấu nháy/nhọn bao quanh.
" Với path CÓ DẤU CÁCH: đặt con trỏ ở KÝ TỰ ĐẦU của path (hàm ghép dần các
" token sau con trỏ; `<cfile>` của Vim cắt ngay tại dấu cách).
" Ctrl+click 2 lần: tự phát hiện bằng mốc thời gian (giống WinList/termlist,
" KHÔNG phụ thuộc `<2-LeftMouse>` của Vim — qua VNC vẫn ăn). Ngưỡng đổi bằng
" `:let g:haoz_openpath_ctrlclick_ms = 800`.
let g:haoz_openpath_ctrlclick_ms = get(g:, 'haoz_openpath_ctrlclick_ms', 800)

" Bỏ ký tự bao/dấu câu dính vào path
function! s:PathClean(raw) abort
    let l:p = substitute(a:raw, '^[`"''(\[<]\+\ze\S', '', '')
    let l:p = substitute(l:p, '[`"'')>\],;.:]\+$', '', '')
    return l:p
endfunction

" -> [danh sách path ứng viên, số dòng đích]
function! s:PathUnderCursor() abort
    let l:out = []
    " (1) ghép dần các token sau con trỏ để bắt path CÓ DẤU CÁCH
    let l:toks = split(strpart(getline('.'), col('.') - 1), '\s\+')
    let l:joined = ''
    for l:i in range(min([len(l:toks), 6]))
        let l:joined = (l:i == 0) ? l:toks[0] : l:joined . ' ' . l:toks[l:i]
        let l:p = s:PathClean(l:joined)
        if !empty(l:p) && index(l:out, l:p) < 0
            call add(l:out, l:p)
        endif
    endfor
    " (2) hai dạng chuẩn của Vim
    for l:raw in [expand('<cfile>'), expand('<cWORD>')]
        let l:p = s:PathClean(l:raw)
        if !empty(l:p) && index(l:out, l:p) < 0
            call add(l:out, l:p)
        endif
    endfor
    " (3) tách hậu tố dòng: path:123 / path:12:5 / path#L12
    let l:line = 0
    for l:i in range(len(l:out))
        let l:m = matchlist(l:out[l:i], '\v^(.{-})[:#][Ll]?(\d+)(:\d+)?$')
        if !empty(l:m)
            let l:line = str2nr(l:m[2])
            let l:out[l:i] = l:m[1]
            break
        endif
    endfor
    return [l:out, l:line]
endfunction

" Trả về path TUYỆT ĐỐI tồn tại trên đĩa, hoặc '' nếu không thấy
function! s:ResolvePath(raw) abort
    if empty(a:raw)
        return ''
    endif
    let l:p = expand(a:raw)                     " ~, $VAR
    let l:cand = []
    if l:p =~# '^/' || l:p =~# '^\a:[/\\]'      " tuyệt đối (unix hoặc C:\)
        call add(l:cand, l:p)
    else
        call add(l:cand, getcwd() . '/' . l:p)
        if expand('%:p') !=# ''
            call add(l:cand, expand('%:p:h') . '/' . l:p)
        endif
    endif
    for l:c in l:cand
        if filereadable(l:c) || isdirectory(l:c)
            " (v7.355) chuẩn hoá đường dẫn thật (symlink/..//dấu thừa) để so
            " khớp buffer chắc chắn — thiếu bước này gf tưởng file chưa mở mà
            " mở thêm tab/buffer trùng cho cùng một file.
            return s:NormPath(l:c)
        endif
    endfor
    return ''
endfunction

function! s:BufNrForPath(path) abort
    " (v7.355) so bằng đường dẫn ĐÃ CHUẨN HOÁ (resolve symlink + simplify +
    " bỏ `/` cuối) chứ không so chuỗi thô: buffer mở bằng tên tương đối/symlink
    " vẫn được nhận ra là CÙNG file → gf nhảy tới tab đó thay vì mở tab/buffer
    " trùng (nguyên nhân WinList hiện 2 dòng `[1] …` `[2] …` cho 1 file).
    let l:want = s:NormPath(a:path)
    if l:want ==# ''
        return -1
    endif
    let l:fallback = -1
    for l:b in getbufinfo()
        if empty(l:b.name)
            continue
        endif
        let l:n = s:NormPath(l:b.name)
        if l:n ==# l:want || (has('win32') && l:n ==? l:want)
            if l:b.loaded
                return l:b.bufnr
            endif
            if l:fallback == -1
                let l:fallback = l:b.bufnr
            endif
        endif
    endfor
    return l:fallback
endfunction

" Nhảy tới cửa sổ đang hiện buffer `a:buf` (tab nào cũng được). 1 = đã nhảy
function! s:JumpToBuf(buf) abort
    " (v7.355) ưu tiên TAB HIỆN TẠI trước (file đang mở ngay trong tab này ở
    " split khác thì nhảy tại chỗ) rồi mới quét các tab còn lại.
    let l:cur = tabpagenr()
    let l:tabs = [l:cur]
    for l:t in range(1, tabpagenr('$'))
        if l:t != l:cur
            call add(l:tabs, l:t)
        endif
    endfor
    for l:t in l:tabs
        let l:wins = tabpagebuflist(l:t)
        let l:i = index(l:wins, a:buf)
        if l:i < 0
            continue
        endif
        execute 'tabnext ' . l:t
        execute (l:i + 1) . 'wincmd w'
        return 1
    endfor
    return 0
endfunction

" Mở path/buffer ở TAB MỚI. Đã hiện ở cửa sổ nào đó thì chỉ nhảy tới.
function! HaozOpenPathTab() abort
    if &diff
        return
    endif
    let [l:raws, l:line] = s:PathUnderCursor()
    let l:path = ''
    for l:raw in l:raws
        let l:path = s:ResolvePath(l:raw)
        if !empty(l:path)
            break
        endif
    endfor
    if empty(l:path)
        if !empty(l:raws)
            echo 'Không mở được: ' . l:raws[0]
        endif
        return
    endif
    let l:buf = s:BufNrForPath(l:path)
    if l:buf > 0 && s:JumpToBuf(l:buf)
        " đã mở ở tab/cửa sổ nào đó -> chỉ nhảy con trỏ qua, không tạo tab mới
    elseif l:buf > 0
        " buffer đã nạp nhưng không hiện ở cửa sổ nào -> tab mới, nạp lại buffer
        tabnew
        execute 'buffer ' . l:buf
    else
        execute 'tabedit ' . fnameescape(l:path)
    endif
    if l:line > 0
        silent! execute 'normal! ' . l:line . 'G'
        silent! normal! ^
    endif
endfunction

" Ctrl + click 2 lần trong cùng một vị trí -> mở/nhảy path dưới con trỏ
function! HaozCtrlClickPath() abort
    if &diff
        return
    endif
    let l:pos = [line('.'), col('.')]
    if !empty(s:openpath_click_time) && l:pos == s:openpath_click_pos
        \ && reltimefloat(reltime(s:openpath_click_time)) * 1000.0
        \    <= g:haoz_openpath_ctrlclick_ms
        let s:openpath_click_time = []
        call HaozOpenPathTab()
        return
    endif
    let s:openpath_click_time = reltime()
    let s:openpath_click_pos  = l:pos
endfunction

nnoremap <expr> <silent> gf &diff ? 'gf' : ':call HaozOpenPathTab()<CR>'
nnoremap <silent> <C-LeftMouse> <LeftMouse>:call HaozCtrlClickPath()<CR>

function! s:ClipTools() abort
    if executable('wl-copy') && executable('wl-paste')
        return ['wl-copy', 'wl-paste --no-newline']
    elseif executable('xclip')
        return ['xclip -selection clipboard -in', 'xclip -selection clipboard -out']
    elseif executable('xsel')
        return ['xsel --clipboard --input', 'xsel --clipboard --output']
    elseif executable('clip.exe') && executable('powershell.exe')
        return ['clip.exe', 'powershell.exe -NoProfile -Command Get-Clipboard -Raw']
    elseif executable('pbcopy')
        return ['pbcopy', 'pbpaste']
    endif
    return []
endfunction

function! ClipPush() abort
    let l:tools = s:ClipTools()
    if empty(l:tools) | return | endif
    if !executable(split(l:tools[0])[0]) | return | endif
    try
        silent call system(l:tools[0], @")
    catch
    endtry
endfunction

function! ClipPull() abort
    " (v7.323) Lấy clipboard TƯƠI mỗi lần dán: ưu tiên công cụ hệ thống
    " (wl-paste/xclip/xsel/powershell/pbpaste) để đồng bộ với VSCode/VDP remote;
    " không có tool thì fallback register + của Vim. Chuẩn hoá CRLF -> LF
    " (VSCode/Windows copy có \r) trước khi set vào register ".
    let l:tools = s:ClipTools()
    let l:text = ''
    let l:ok = 0
    if !empty(l:tools) && executable(split(l:tools[1])[0])
        try
            let l:text = system(l:tools[1])
            if !v:shell_error
                let l:ok = 1
            endif
        catch
        endtry
    endif
    if !l:ok && has('clipboard')
        try
            let l:text = getreg('+')
            let l:ok = 1
        catch
        endtry
    endif
    if l:ok
        call setreg('"', substitute(l:text, '\r', '', 'g'))
    endif
    return ''
endfunction

" (v7.323) Ctrl-V dán qua ClipPull cho CẢ HAI trường hợp có/không +clipboard:
"   Normal: p sau khi nạp register "
"   Insert: <C-r><C-o> = chèn LITERAL, KHÔNG autoindent -> không bị tăng
"           indent liên tục khi dán code nhiều dòng/backslash continuation
"   Visual: gvp (dán đè vùng chọn)
"   Cmdline: <C-r>"
if has('clipboard')
    vnoremap <C-c> "+y
    nnoremap <C-c> "+yy
    vnoremap <C-x> "+d
    nnoremap <C-x> "+dd
else
    vnoremap <silent> <C-c> y:call ClipPush()<CR>
    nnoremap <silent> <C-c> yy:call ClipPush()<CR>
    vnoremap <silent> <C-x> d:call ClipPush()<CR>
    nnoremap <silent> <C-x> dd:call ClipPush()<CR>
endif
nnoremap <silent> <C-v> :call ClipPull()<CR>p
inoremap <silent> <C-v> <C-r>=ClipPull()<CR><C-r><C-o>"
vnoremap <silent> <C-v> :<C-u>call ClipPull()<CR>gvp
cnoremap <C-v> <C-r>=ClipPull()<CR><C-r>"

if !has('gui_running')
    set pastetoggle=<F2>
endif

nnoremap V <C-v>

nnoremap <C-d> :let @/='\<'.expand('<cword>').'\>'<CR>viw
inoremap <C-d> <Esc>viw

nnoremap <C-f> :let @/ = '\<'.expand('<cword>').'\>'<CR>:set hlsearch<CR>
vnoremap <C-f> "zy:let @/ = escape(@z, '/\')<CR>:set hlsearch<CR>

inoremap <S-Left>    <Left><C-o>v
inoremap <S-Right>   <C-o>v
inoremap <S-Up>      <Left><C-o>v<Up><Right>
inoremap <S-Down>    <C-o>v<Down><Left>
inoremap <S-Home>    <C-o>v<Home>
inoremap <S-End>     <C-o>v<End>
imap     <C-S-Left>  <S-Left><C-Left>
imap     <C-S-Right> <S-Right><C-Right>

vnoremap <S-Left>  <Left>
vnoremap <S-Right> <Right>
vnoremap <S-Up>    <Up>
vnoremap <S-Down>  <Down>
vnoremap <S-Home>  <Home>
vnoremap <S-End>   <End>

nnoremap <S-Left>  v<Left>
nnoremap <S-Right> v<Right>
nnoremap <S-Up>    v<Up>
nnoremap <S-Down>  v<Down>
nnoremap <S-Home>  v<Home>
nnoremap <S-End>   v<End>

nnoremap <C-Right>   w
nnoremap <C-Left>    b
vnoremap <C-Right>   e
vnoremap <C-Left>    b
nnoremap <C-S-Right> vew
nnoremap <C-S-Left>  vb
vnoremap <C-S-Right> e
vnoremap <C-S-Left>  b
inoremap <C-Right>   <C-o>w
inoremap <C-Left>    <C-o>b

nnoremap <C-Up>   :tabprevious<CR>
nnoremap <C-Down> :tabnext<CR>

nnoremap <silent> <M-Left>  :call WinListNavLeft()<CR>
nnoremap <silent> <M-Right> :call WinListNavRight()<CR>

function! WinListNavLeft() abort
    let l:cur = winnr()
    wincmd h
    if winnr() == l:cur
        let l:rightmost = -1
        for l:i in range(1, winnr('$'))
            if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
                let l:rightmost = l:i
            endif
        endfor
        if l:rightmost != -1 && l:rightmost != l:cur
            execute l:rightmost . 'wincmd w'
        endif
    endif
    if WinListIsSpecial() || WinListIsNERDTree()
        silent! call WinListNavLeft()
    endif
endfunction

function! WinListNavRight() abort
    let l:cur = winnr()
    wincmd l
    if winnr() == l:cur
        for l:i in range(1, winnr('$'))
            if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
                execute l:i . 'wincmd w'
                break
            endif
        endfor
    endif
    if WinListIsSpecial() || WinListIsNERDTree()
        silent! call WinListNavRight()
    endif
endfunction

function! GoToTab(n) abort
    let l:target = a:n == 0 ? 10 : a:n
    if l:target <= tabpagenr('$')
        execute 'tabnext ' . l:target
    endif
endfunction

nnoremap <silent> 1 :call GoToTab(1)<CR>
nnoremap <silent> 2 :call GoToTab(2)<CR>
nnoremap <silent> 3 :call GoToTab(3)<CR>
nnoremap <silent> 4 :call GoToTab(4)<CR>
nnoremap <silent> 5 :call GoToTab(5)<CR>
nnoremap <silent> 6 :call GoToTab(6)<CR>
nnoremap <silent> 7 :call GoToTab(7)<CR>
nnoremap <silent> 8 :call GoToTab(8)<CR>
nnoremap <silent> 9 :call GoToTab(9)<CR>
nnoremap <silent> 0 :call GoToTab(0)<CR>

inoremap <Home> <C-o>^
nnoremap <Home> ^

function! s:TabIndentLevel(width, sw) abort
    " (v7.312) quy đổi bề rộng thụt lề về CẤP GẦN NHẤT (round to nearest,
    " hoà đúng giữa 2 cấp thì lấy cấp nhỏ): 4sp -> 4=1, 7=2, 8=2, 11=3, 14=3.
    " Nhờ vậy thụt lề lệch (vd. 7 thay vì 8) không bị floor() làm mất cấp khi
    " Tab/Shift-Tab, mà được kéo về đúng cấp 4-space.
    return (a:width + (a:sw - 1) / 2) / a:sw
endfunction

function! s:TabShiftWidth() abort
    return &l:shiftwidth > 0 ? &l:shiftwidth
        \ : (&l:tabstop > 0 ? &l:tabstop : 4)
endfunction

function! NormalModeTab() abort
    let l:sw = s:TabShiftWidth()
    let l:line = getline('.')
    let l:col = col('.') - 1
    let l:lead = matchstr(l:line, '^\s*')
    let l:leadlen = strlen(l:lead)
    let l:w = strdisplaywidth(l:lead)
    let l:lvl = s:TabIndentLevel(l:w, l:sw)
    if l:col <= l:leadlen
        let l:next = (l:lvl + 1) * l:sw
        let l:newline = repeat(' ', l:next) . substitute(l:line, '^\s*', '', '')
        silent! call setline('.', l:newline)
        silent! call cursor(line('.'), l:next + 1)
    else
        execute "normal! i" . repeat(" ", l:sw) . "\<Esc>"
    endif
endfunction

function! NormalModeShiftTab() abort
    let l:sw = s:TabShiftWidth()
    let l:line = getline('.')
    let l:col = col('.') - 1
    let l:lead = matchstr(l:line, '^\s*')
    let l:leadlen = strlen(l:lead)
    let l:w = strdisplaywidth(l:lead)
    let l:lvl = s:TabIndentLevel(l:w, l:sw)
    if l:col <= l:leadlen && l:w > 0
        let l:last = (l:lvl > 0 ? l:lvl - 1 : 0) * l:sw
        let l:newline = repeat(' ', l:last) . substitute(l:line, '^\s*', '', '')
        silent! call setline('.', l:newline)
        silent! call cursor(line('.'), l:last + 1)
    else
        let l:before = matchstr(l:line[:l:col - 1], '\s*$')
        let l:n = min([l:sw, strlen(l:before)])
        if l:n > 0
            execute "normal! " . l:n . "dh"
        endif
    endif
endfunction

function! VisualModeTab() abort
    let l:sw = s:TabShiftWidth()
    let l1 = line("'<")
    let l2 = line("'>")
    if l1 > l2
        let [l1, l2] = [l2, l1]
    endif
    for l:i in range(l1, l2)
        let l:line = getline(l:i)
        if l:line =~# '^\s*$'
            continue
        endif
        let l:lead = matchstr(l:line, '^\s*')
        let l:w = strdisplaywidth(l:lead)
        let l:lvl = s:TabIndentLevel(l:w, l:sw)
        let l:next = (l:lvl + 1) * l:sw
        let l:newline = repeat(' ', l:next) . substitute(l:line, '^\s*', '', '')
        silent! call setline(l:i, l:newline)
    endfor
endfunction

function! VisualModeShiftTab() abort
    let l:sw = s:TabShiftWidth()
    let l1 = line("'<")
    let l2 = line("'>")
    if l1 > l2
        let [l1, l2] = [l2, l1]
    endif
    for l:i in range(l1, l2)
        let l:line = getline(l:i)
        if l:line =~# '^\s*$'
            continue
        endif
        let l:lead = matchstr(l:line, '^\s*')
        let l:w = strdisplaywidth(l:lead)
        let l:lvl = s:TabIndentLevel(l:w, l:sw)
        let l:last = (l:lvl > 0 ? l:lvl - 1 : 0) * l:sw
        let l:newline = repeat(' ', l:last) . substitute(l:line, '^\s*', '', '')
        silent! call setline(l:i, l:newline)
    endfor
endfunction

vnoremap <silent> <Tab>   :<C-u>call VisualModeTab()<CR>gv
vnoremap <silent> <S-Tab> :<C-u>call VisualModeShiftTab()<CR>gv

nnoremap <C-z> u
inoremap <C-z> <C-o>u
vnoremap <C-z> <Esc>u

nnoremap <S-Del> dd

function! ToggleCase()
    if mode() ==# 'v' || mode() ==# 'V' || mode() ==# "\<C-v>"
        normal! g~
    else
        normal! g~iw
    endif
endfunction

vnoremap <C-U> :<C-u>call ToggleCase()<CR>
nnoremap <C-U> :<C-u>call ToggleCase()<CR>

nnoremap n nzz
nnoremap N Nzz

nnoremap <M-z> :set wrap!<CR>

nnoremap x     <Nop>
nnoremap <Del> <Nop>
nnoremap o     <Nop>

augroup filtype_verilog
    autocmd!
    autocmd FileType Verilog,verilog_systemverilog call HaozSvFoldSetup()
    autocmd BufNewFile,BufRead *.v,*.sv,*.svh,*.svt,*.svti call HaozSvFoldSetup()
    autocmd FileType md call HaozMdFoldSetup()
augroup END

function! HaozSvFoldSetup() abort
    setlocal foldmethod=indent
    setlocal foldenable
    setlocal foldtext=HaozSvFoldText()
    if get(b:, 'haoz_fold_lvl', -1) != 3
        setlocal foldlevel=3
        let b:haoz_fold_lvl = 3
    endif
    let b:haoz_fold_home = 3
    nnoremap <buffer> <silent> zo :<C-U>call HaozFoldToggleAll()<CR>
    nnoremap <buffer> <silent> zA :<C-U>call HaozFoldToggleRecursive()<CR>
endfunction

function! HaozMdFoldSetup() abort
    setlocal shiftwidth=4
    setlocal foldmethod=indent
    setlocal foldenable
    setlocal foldtext=HaozMdFoldText()
    if get(b:, 'haoz_fold_lvl', -1) != 99
        setlocal foldlevel=99
        let b:haoz_fold_lvl = 99
    endif
    let b:haoz_fold_home = 2
    nnoremap <buffer> <silent> zo :<C-U>call HaozFoldToggleAll()<CR>
    silent! unlet! b:md_fold_tick
endfunction
command! -nargs=0 MdRefold call HaozMdFoldSetup() | echo 'md fold refreshed'
function! s:HaozMdBuildFoldLevels() abort
    let l:lines = getline(1, '$')
    let l:fm_end = 0
    if !empty(l:lines) && l:lines[0] =~# '^---\s*$'
        let l:i = 1
        while l:i < len(l:lines) && l:i <= 200
            if l:lines[l:i] =~# '^---\s*$'
                let l:fm_end = l:i + 1
                break
            endif
            let l:i += 1
        endwhile
    endif
    let l:out = []
    let l:n = 0
    for l:l in l:lines
        let l:n += 1
        if l:l !~# '\S'
            call add(l:out, '=')
        elseif l:fm_end > 0 && l:n <= l:fm_end + 1
            if l:n == 1
                call add(l:out, '>1')
            elseif l:n <= l:fm_end
                call add(l:out, '1')
            else
                call add(l:out, '0')
            endif
        else
            call add(l:out, '>' . (indent(l:n) / 4 + 1))
        endif
    endfor
    return l:out
endfunction

function! HaozMdFoldLevel(lnum) abort
    if get(b:, 'md_fold_tick', -1) != b:changedtick
        let b:md_fold_cache = s:HaozMdBuildFoldLevels()
        let b:md_fold_tick = b:changedtick
    endif
    return get(b:md_fold_cache, a:lnum - 1, '=')
endfunction

function! HaozSvFoldText() abort
    let l:line = substitute(getline(v:foldstart), '\s\+$', '', '')
    return '▸ ' . l:line . '  ⋯ ' . (v:foldend - v:foldstart + 1) . ' dòng '
endfunction

function! HaozMdFoldText() abort
    let l:line = getline(v:foldstart)
    if l:line =~# '^---\s*$'
        let l:title = '[front-matter]'
    else
        let l:title = substitute(l:line, '^#\+\s*', '', '')
        if empty(l:title)
            let l:title = l:line
        endif
    endif
    return '▸ ' . l:title . '  ⋯ ' . (v:foldend - v:foldstart + 1) . ' dòng '
endfunction

function! HaozFoldToggleRecursive() abort
    if foldlevel('.') == 0
        return
    endif
    if foldclosed('.') != -1
        normal! zO
        return
    endif
    let l:closed = []
    let l:n = 1
    while l:n <= line('$')
        if foldclosed(l:n) == l:n
            call add(l:closed, l:n)
        endif
        let l:n = l:n + 1
    endwhile
    let l:cur = line('.')
    normal! zc
    let l:top = foldclosed(l:cur)
    let l:bot = foldclosedend(l:cur)
    if l:top == -1
        return
    endif
    for l:s in l:closed
        if l:s > l:top && l:s <= l:bot
            normal! zO
            return
        endif
    endfor
endfunction

function! HaozFoldToggleAll() abort
    if !&foldenable
        return
    endif
    let l:home = get(b:, 'haoz_fold_home', 0)

    let l:any_closed = 0
    let l:n = 1
    while l:n <= line('$')
        if foldclosed(l:n) == l:n
            let l:any_closed = 1
            break
        endif
        let l:n = l:n + 1
    endwhile

    if l:any_closed && &l:foldlevel <= l:home
        normal! zR
    else
        let &l:foldlevel = l:home
    endif
endfunction

runtime macros/matchit.vim

augroup markdown_fix
    autocmd!
    autocmd FileType markdown,md hi! link markdownError NONE
augroup END

let g:indentLine_color_gui = '#363636'
" (v7.352) INDENT LINE: mặc định mọi cấp = NÉT LIỀN MẢNH `│` (màu xám #363636).
" Cấp HIỆN TẠI (block con trỏ đang đứng) = VẠCH LIỀN MẢNH `│` MÀU XANH `#2f5d87`
" (g:indentLine_active_color) vẽ bằng POPUP 1 ô đè lên đúng ô space của vạch —
" KHÔNG conceal, KHÔNG virtual text, KHÔNG textprop: không bao giờ che hay làm
" lệch chữ. v7.350 hỗ trợ cả buffer noexpandtab (virtcol2col) + fallback ô xanh
" đặc (IndentLineActiveBar) khi popup không tạo được. Cần bản
" `.vim/plugin/indentLine.vim` v7.351 đi kèm trong repo! (v7.351: popup tạo
" chịu lỗi — thử dict đầy đủ rồi lùi dần về tối thiểu cho Vim 8.1/8.2 cũ.)
" (v7.353) TẮT HIGHLIGHT VẠCH INDENT CẤP HIỆN TẠI (active indent guide) —
" bạn haozxje báo làm LAG gvim (popup 1 ô được tạo/đóng + redraw sau mỗi lần
" con trỏ dừng 30ms). Mặc định giờ = 0: chỉ còn vạch nền `│` xám #363636,
" KHÔNG popup/fallback bar, KHÔNG quét block. Bật lại tạm trong phiên:
"   :let g:indentLine_highlight_active = 1
" (hoặc đổi số 0 -> 1 dưới đây rồi khởi động lại). Cần plugin indentLine.vim
" bản v7.353 (có guard cùng cờ) đi kèm.
let g:indentLine_char = '│'
let g:indentLine_highlight_active = get(g:, 'indentLine_highlight_active', 0)
let g:indentLine_active_char = get(g:, 'indentLine_active_char', '│')
" màu vạch active = màu foreground của thanh chia dọc (VertSplit #2f5d87 / cterm 24)
let g:indentLine_active_color = get(g:, 'indentLine_active_color', ['#2f5d87', 24])
let g:indentLine_active_delay = get(g:, 'indentLine_active_delay', 30)
let g:indentLine_active_max_scan = get(g:, 'indentLine_active_max_scan', 300)

let g:bookmark_highlight_lines = 1
highlight BookmarkLine ctermbg=17 guibg=#001933
highlight BookmarkSign ctermbg=17 guibg=#001933 guifg=#00ffff
let g:bookmark_sign   = '=='
let g:bookmark_center = 1

" (v7.322) GUI options áp SAU khi GUI đã khởi động (GUIEnter) — trước đây
" đặt trong if has('gui_running') lúc source vimrc không ăn trên GVim 9.1 nên
" menu/toolbar vẫn hiện và GUI tab pages không tắt. Ẩn menu (m) + toolbar (T),
" tắt GUI tab pages (e) để dùng tabline Vim vẽ (HaozTabLine), bật scrollbar
" ngang (b). F10 vẫn toggle menu/toolbar nếu đôi khi cần.
function! HaozApplyGuiOptions() abort
    if !exists('+guioptions')
        return
    endif
    set guioptions-=m
    set guioptions-=T
    set guioptions-=e
    set guioptions+=b
    set tabline=%!HaozTabLine()
endfunction
call HaozApplyGuiOptions()
augroup HaozGuiOptions
    autocmd!
    autocmd GUIEnter,VimEnter * call HaozApplyGuiOptions()
augroup END

" ── COPY NGAY KHI BÔI ĐEN — MẶC ĐỊNH TẮT (v7.269, tắt từ v7.274) ───────────
" (v7.274) Bạn haozxje KHÔNG muốn tính năng này: bôi đen chỉ là Select/Visual,
" KHÔNG được ghi đè register `+`. Lý do nó từng gây lỗi thật: `Ctrl-C` copy dòng
" A vào `+`, sau đó kéo chuột (dù chỉ để chọn vài chữ) là `s:SelSyncNow()` đè `+`
" bằng đoạn vừa kéo -> `<C-v>` dán ra nội dung CŨ/SAI.
" Muốn BẬT LẠI hành vi v7.269 ("bôi đen xong là dán được bằng `<C-v>`"):
"     let g:haoz_sel_sync_plus = 1        (đặt TRƯỚC khi file này được source,
"                                          vd. trong ~/.gvimrc dòng đầu)
" Hai đường của bản cũ (giữ nguyên, chỉ bị khoá sau công tắc):
"   • Vim >= 8.2.4602: cờ 'P' = autoselect nhưng ghi vào `+` (đúng cái cần).
"   • Vim cũ hơn (máy đích): `s:SelSyncSoon()` bắt chước — hễ đang bôi đen mà
"     NGỪNG di chuột ~120ms thì chép `*` -> `+` (chỉ chạy khi đang chọn, không
"     poll định kỳ; `getreg('*')`/`setreg('+')` cần `has('clipboard')`).
" Cờ `a` (autoselect) của `guioptions` VẪN để nguyên: kéo chuột vẫn vào
" Select/Visual và vẫn ghi `*` (PRIMARY) như chuẩn X11 — chỉ KHÔNG ghi `+`.
" Muốn tắt luôn PRIMARY: `:set guioptions-=a`.
let g:haoz_sel_sync_plus = get(g:, 'haoz_sel_sync_plus', 0)
if has('gui_running') && g:haoz_sel_sync_plus
    silent! set guioptions+=P
    if &guioptions !~# 'P'
        let s:sel_sync_timer = -1

        function! s:SelSyncSoon() abort
            if !get(g:, 'haoz_sel_sync', 1)
                return
            endif
            " chỉ khi ĐANG bôi đen: Visual (v/V/<C-V>) hoặc Select (s/S — chuột
            " bôi đen trong buffer có 'selectmode' chứa mouse sẽ vào Select mode)
            let l:m = mode()
            if l:m !=# 'v' && l:m !=# 'V' && l:m !=# 's' && l:m !=# 'S'
                \ && l:m !=# nr2char(22)
                return
            endif
            if s:sel_sync_timer != -1
                call timer_stop(s:sel_sync_timer)
            endif
            let s:sel_sync_timer = timer_start(120, {-> s:SelSyncNow()})
        endfunction

        function! s:SelSyncNow(...) abort
            let s:sel_sync_timer = -1
            if !has('clipboard')
                return
            endif
            let l:t = ''
            try
                let l:t = getreg('*')
            catch
                return
            endtry
            if l:t ==# '' || l:t ==# getreg('+')
                return
            endif
            call setreg('+', l:t)
        endfunction

        augroup HaozSelSync
            autocmd!
            autocmd CursorMoved * call s:SelSyncSoon()
        augroup END
    endif
endif

set title
set titleold=
function! GuiTitle() abort
    let l:ntabs = tabpagenr('$')

    let l:bn = bufnr('%')
    if s:IsPanelBuf(l:bn)
        for l:i in range(1, winnr('$'))
            let l:cand = winbufnr(l:i)
            if !s:IsPanelBuf(l:cand)
                let l:bn = l:cand
                break
            endif
        endfor
    endif

    " Cửa sổ TERMINAL: đừng hiện '/bin/tcsh (6) [M]' (tên buffer + số + cờ
    " modified của pty) — hiện đúng số hiệu terminal cho dễ nhận.
    if getbufvar(l:bn, '&buftype') ==# 'terminal'
        let l:tidx = getbufvar(l:bn, 'haoz_term_idx', '')
        let l:title = 'terminal' . (l:tidx ==# '' ? '' : '#' . l:tidx)
        let l:full  = ''
        let l:mod   = ''
        let l:ro    = ''
        let l:tabinfo = l:ntabs > 1 ? printf(' (%d/%d)', tabpagenr(), l:ntabs) : ''
        return l:title . l:tabinfo . ' — GVIM'
    endif

    let l:name = bufname(l:bn)
    let l:title = l:name ==# '' ? '[No Name]' : fnamemodify(l:name, ':t')
    let l:full  = l:name ==# '' ? '' : fnamemodify(l:name, ':p:h:t')

    let l:mod = getbufvar(l:bn, '&modified') ? ' [+]' : ''
    let l:ro  = getbufvar(l:bn, '&readonly') ? ' [RO]' : ''

    let l:tabinfo = l:ntabs > 1
        \ ? printf(' (%d/%d)', tabpagenr(), l:ntabs)
        \ : ''

    return (l:full ==# '' ? '' : l:full . ' — ')
        \ . l:title . l:mod . l:ro . l:tabinfo . ' — GVIM'
endfunction

set titlestring=%{GuiTitle()}

function! ToggleGvimMenuToolbar()
    if has('gui_running')
        let l:opts = &guioptions
        if l:opts =~# 'm' && l:opts =~# 'T'
            set guioptions-=m
            set guioptions-=T
        else
            set guioptions+=mT
        endif
    endif
endfunction

nnoremap <F10> :call ToggleGvimMenuToolbar()<CR>

augroup auto_toggle_gvim_toolbar
    autocmd!
    autocmd GUIEnter * silent! call ToggleGvimMenuToolbar()
augroup END

augroup diffcolors
    autocmd!
    autocmd ColorScheme * silent! call s:DiffHighlights()
augroup END

function! s:DiffHighlights()
    if &background ==# 'dark'
        silent! highlight DiffAdd     guibg=#29762e guifg=NONE gui=NONE
        silent! highlight DiffChange  guibg=#304e75 guifg=NONE gui=NONE
        silent! highlight DiffDelete  guibg=#772e2e guifg=NONE gui=NONE
        silent! highlight DiffText    guibg=#aa3a3a guifg=NONE gui=NONE
        silent! highlight DiffRemoved guibg=#772e2e guifg=NONE gui=NONE
        silent! highlight DiffFile    guibg=#304e75 guifg=NONE gui=NONE
        silent! highlight DiffNewFile guibg=#29762e guifg=NONE gui=NONE
    else
        silent! highlight DiffAdd     guibg=#cce8cc guifg=NONE gui=NONE
        silent! highlight DiffChange  guibg=#cce0fa guifg=NONE gui=NONE
        silent! highlight DiffDelete  guibg=#facccc guifg=NONE gui=NONE
        silent! highlight DiffText    guibg=#ffbaba guifg=NONE gui=NONE
        silent! highlight DiffRemoved guibg=#facccc guifg=NONE gui=NONE
        silent! highlight DiffFile    guibg=#cce0fa guifg=NONE gui=NONE
        silent! highlight DiffNewFile guibg=#cce8cc guifg=NONE gui=NONE
    endif
endfunction

autocmd VimEnter * silent! call s:DiffHighlights()

" ── DIFF: `df` phải GHI LUÔN file đích ──────────────────────────────────────
" `:diffput` sửa buffer BÊN KIA nên Vim KHÔNG phát event nào cho buffer đó
" (TextChanged chỉ bắn cho buffer hiện tại) -> autosave không thấy, phải click
" sang cửa sổ đích mới chịu ghi. Hàm dưới ghi ngay mọi buffer đang modified.
function! s:DiffSaveModified(...) abort
    if !s:AutoSaveEnabled() | return | endif
    let l:n = 0
    for l:nr in range(1, bufnr('$'))
        if bufloaded(l:nr) && s:AutoSaveWritable(l:nr)
            call s:AutoSaveWrite(l:nr)
            let l:n += 1
        endif
    endfor
    if l:n > 0
        silent! call WinListRefreshSoon()
    endif
endfunction

function! DiffPutAndSave() abort
    silent! execute 'normal! dp'
    call timer_start(20, {-> s:DiffSaveModified()})
endfunction

" `df`/`dn`/`db` CHỈ đổi nghĩa khi cửa sổ đang ở diff; ngoài diff thì trả lại
" đúng phím gốc (`<expr>` + noremap -> RHS 'df' chạy lệnh gốc, không đệ quy).
nnoremap <expr> <silent> df &diff ? ':<C-U>call DiffPutAndSave()<CR>' : 'df'
nnoremap <expr> dn &diff ? ']c' : 'dn'
nnoremap <expr> db &diff ? '[c' : 'db'

" `:diffupdate` / thao tác diff khác cũng ghi đích (chỉ khi Vim có event này).
augroup HaozDiffSave
    autocmd!
    if exists('##DiffUpdated')
        autocmd DiffUpdated * call timer_start(20, {-> s:DiffSaveModified()})
    endif
augroup END

function! UnfoldAllDiffWindows()
    let curr_win = win_getid()
    for i in range(1, winnr('$'))
        execute i . 'wincmd w'
        if &diff
            setlocal nofoldenable foldmethod=manual
            silent! normal! zR
        endif
    endfor
    silent! call win_gotoid(curr_win)
endfunction

augroup Difffoldfix
    autocmd!
    autocmd VimEnter * silent! call UnfoldAllDiffWindows()
augroup END

if has("autocmd")
    au BufReadPost * if line("'\"") > 0 && line("'\"") <= line("$") | exe "normal! g`\"" | endif
endif

autocmd FileType * setlocal formatoptions-=c formatoptions-=r formatoptions-=o
" (v7.342) INSERT ENTER = GIỮ NGUYÊN INDENT DÒNG TRƯỚC (không tự tăng 1 level):
" các ftplugin/indent script (SystemVerilog/Verilog...) đặt indentexpr kiểu
" GetVerilog... -> gõ Enter sau `begin` bị tự thụt thêm 1 cấp. Tắt indentexpr/
" cindent/smartindent/indentkeys cho mọi buffer code (trừ md/markdown) để chỉ
" còn `autoindent` thuần: Enter copy đúng khoảng thụt của dòng hiện tại.
function! s:HaozSameIndentOnEnter() abort
    if &filetype ==# 'md' || &filetype ==# 'markdown'
        return
    endif
    setlocal indentexpr=
    setlocal nocindent nosmartindent
    setlocal indentkeys=
endfunction
augroup HaozSameIndentOnEnter
    autocmd!
    autocmd FileType * call timer_start(0, {-> s:HaozSameIndentOnEnter()})
augroup END


let g:winlist_min_width    = 15
let g:winlist_max_width    = 60
let g:winlist_padding      = 2
let g:winlist_width        = 50
let g:winlist_full_path    = get(g:, 'winlist_full_path', 0)

let NERDTreeShowHidden     = 1
let g:NERDTreeWinPos       = "left"
let g:NERDTreeWinSize      = 78

" (v7.305) MỖI TAB có trạng thái bật/tắt WinList RIÊNG (biến tab-local
" `t:winlist_on`); `wl` / <leader>w / :WinList chỉ đổi trạng thái TAB hiện tại,
" không ảnh hưởng tab khác. (v7.306) bạn haozxje không quen thiếu WinList ->
" MẶC ĐỊNH BẬT LẠI: `g:winlist_default_on = 1` (tab chưa có `t:winlist_on` và
" tab mới đều coi là ON; khởi động gvim mở WinList). Toggle tắt ở 1 tab vẫn chỉ
" tắt tab đó (`t:winlist_on = 0`), các tab khác/tab mới vẫn ON. Muốn quay lại
" mặc định đóng như v7.305: `let g:winlist_default_on = 0`. `g:winlist_always`
" (mặc định 0) vẫn là công tắc kiểu cũ: 1 = tab nào cũng mở bất chấp toggle.
let g:winlist_default_on   = get(g:, 'winlist_default_on', 1)
let g:winlist_always       = get(g:, 'winlist_always', 0)
" CÔNG TẮC TỔNG (mặc định 1). Đặt 0 để tắt hẳn mọi tính năng WinList (refresh bỏ
" qua ngay, tab mới không mở). Chế độ mới (winlist_always = 0): `wl` KHÔNG đổi
" biến này nữa — nó chỉ bật/tắt panel của tab hiện tại (`t:winlist_on`).
let g:winlist_enabled      = get(g:, 'winlist_enabled', 1)

let g:netrw_expanding         = 0
let g:netrw_explore_active    = 0
let g:netrw_back_buf          = -1
let g:netrw_back_path         = ''

let g:panel_nerdtree_lines = 0
let g:panel_nerdtree_open  = 0

if !exists('g:winlist_tab_open')
    let g:winlist_tab_open = {}
endif
if !exists('g:winlist_last_active')
    let g:winlist_last_active = {}
endif

let g:winlist_opening      = 0
let g:winlist_file_opening = 0
let g:panel_opening        = 0

function! WinListHalfHeight() abort
    let l:total = &lines - 2
    return max([5, l:total / 2])
endfunction

function! WinListEnsureTabID(...) abort
    let l:t = a:0 > 0 ? a:1 : tabpagenr()
    if gettabvar(l:t, 'winlist_tab_id', '') ==# ''
        call settabvar(l:t, 'winlist_tab_id',
            \ printf('tab_%d_%s', l:t, reltimestr(reltime())))
    endif
endfunction

function! WinListGetTabID(...) abort
    let l:t = a:0 > 0 ? a:1 : tabpagenr()
    return gettabvar(l:t, 'winlist_tab_id', '')
endfunction

function! WinListFindTabByID(tid) abort
    for l:t in range(1, tabpagenr('$'))
        if gettabvar(l:t, 'winlist_tab_id', '') ==# a:tid
            return l:t
        endif
    endfor
    return -1
endfunction

function! s:AssignAllTabIDs() abort
    for l:t in range(1, tabpagenr('$'))
        call WinListEnsureTabID(l:t)
    endfor
endfunction

augroup WinListTabID
    autocmd!
    autocmd VimEnter * call s:AssignAllTabIDs()
    autocmd TabNew   * call WinListEnsureTabID()
    autocmd TabEnter * call WinListEnsureTabID()
augroup END

function! WinListBufName(...) abort
    return '__WindowList__'
endfunction

function! s:PanelWidth() abort
    let l:w = g:winlist_width
    let l:w = max([l:w, g:winlist_min_width])
    let l:w = min([l:w, g:winlist_max_width])
    let l:w = min([l:w, max([g:winlist_min_width, &columns / 2])])
    return l:w
endfunction

" NERDTree và WinList là HAI CỘT RIÊNG (NERDTree | WinList | code) nên mỗi
" cột có bề ngang riêng: WinList = g:winlist_width, NERDTree = NERDTreeWinSize.
function! s:ColumnWidth() abort
    return s:PanelWidth()
endfunction

function! s:NERDTreeColumnWidth() abort
    return max([15, min([get(g:, 'NERDTreeWinSize', 78), max([15, &columns - 20])])])
endfunction

function! s:CurrentContentBuf() abort
    if !WinListIsSpecial()
        return bufnr('%')
    endif

    let l:saved = get(g:winlist_last_active, tabpagenr(), -1)
    if l:saved > 0 && bufexists(l:saved)
        return l:saved
    endif

    let l:w = WinListFindNormalWin()
    return l:w == -1 ? -1 : winbufnr(l:w)
endfunction

function! WinListIsNERDTree(...) abort
    let l:bn = a:0 > 0 ? a:1 : bufnr('%')
    return bufname(l:bn) =~# '^NERD_tree'
endfunction

function! WinListIsWinList(...) abort
    let l:bn = a:0 > 0 ? a:1 : bufnr('%')
    let l:name = bufname(l:bn)
    " `__TermList__` (panel danh sách terminal, v7.229) cũng là PANEL: mọi chỗ
    " đang bỏ qua WinList / NERDTree sẽ bỏ qua nó luôn — KHÔNG hiện thành một
    " dòng trong WinList chính, không bị coi là cửa sổ nội dung, không tính
    " vào `[N splits]`.
    return l:name ==# '__WindowList__' || l:name ==# '__TermList__'
endfunction

function! WinListIsSpecial(...) abort
    let l:bn   = a:0 > 0 ? a:1 : bufnr('%')
    let l:name = bufname(l:bn)
    let l:bt   = getbufvar(l:bn, '&buftype')
    return l:name =~# '^NERD_tree'
        \ || l:name ==# '__WindowList__'
        \ || l:name ==# '__TermList__'
        \ || l:bt   ==# 'quickfix'
        \ || l:bt   ==# 'help'
        \ || l:bt   ==# 'nofile'
endfunction

function! WinListFindNormalWin() abort
    for l:i in range(1, winnr('$'))
        if !WinListIsSpecial(winbufnr(l:i))
            return l:i
        endif
    endfor
    return -1
endfunction

function! WinListFindAnchorWin() abort
    let l:w = WinListFindNormalWin()
    if l:w != -1 | return l:w | endif
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if WinListIsNERDTree(l:bn) || WinListIsWinList(l:bn)
            continue
        endif
        if getbufvar(l:bn, '&filetype') ==# 'netrw'
            return l:i
        endif
    endfor
    return -1
endfunction

function! WinListIsOpen() abort
    return bufwinnr(WinListBufName()) != -1
endfunction

function! WinListIsOpenAnywhere() abort
    let l:bn = bufnr(WinListBufName())
    if l:bn == -1
        return 0
    endif
    for l:t in range(1, tabpagenr('$'))
        if index(tabpagebuflist(l:t), l:bn) >= 0
            return 1
        endif
    endfor
    return 0
endfunction

" (v7.305) TRẠNG THÁI WINLIST THEO TỪNG TAB — lưu ở biến tab-local `t:winlist_on`
" (0/1; tab chưa có biến = 0 = đóng). Dùng tab-local thay vì dict theo số tab
" (`g:winlist_tab_open` cũ) nên tab bị đóng/di chuyển thì trạng thái vẫn đi theo
" đúng tab đó.
function! s:WinListTabState(...) abort
    let l:t = a:0 > 0 ? a:1 : tabpagenr()
    return gettabvar(l:t, 'winlist_on', get(g:, 'winlist_default_on', 1))
endfunction

function! s:WinListTabSet(on, ...) abort
    let l:t = a:0 > 0 ? a:1 : tabpagenr()
    call settabvar(l:t, 'winlist_on', a:on ? 1 : 0)
endfunction

function! NERDTreeIsOpen() abort
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            return 1
        endif
    endfor
    return 0
endfunction

function! CombinedPanelIsOpen() abort
    return WinListIsOpen()
endfunction

function! s:TabHasSessionPicker() abort
    let l:pbuf = get(g:, 'session_picker_buf', '__SessionPicker__')
    for l:i in range(1, winnr('$'))
        if bufname(winbufnr(l:i)) ==# l:pbuf
            return 1
        endif
    endfor
    return 0
endfunction

function! WinListCheckAutoCloseTab() abort
    if g:winlist_opening      | return | endif
    if g:winlist_file_opening | return | endif
    if g:panel_opening        | return | endif
    if get(g:, 'netrw_expanding', 0) | return | endif
    if s:TabHasSessionPicker()        | return | endif

    let l:real = 0
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
            let l:bt = getbufvar(l:bn, '&buftype')
            if l:bt ==# '' || l:bt ==# 'acwrite'
                let l:real += 1
            endif
        endif
    endfor

    if l:real == 0
        call timer_start(200, {-> s:DelayedAutoClose()})
    endif
endfunction

function! s:DelayedAutoClose() abort
    if g:winlist_opening      | return | endif
    if g:winlist_file_opening | return | endif
    if g:panel_opening        | return | endif
    if get(g:, 'netrw_expanding', 0) | return | endif
    if s:TabHasSessionPicker()        | return | endif

    let l:real = 0
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
            let l:bt = getbufvar(l:bn, '&buftype')
            if l:bt ==# '' || l:bt ==# 'acwrite'
                let l:real += 1
            endif
        endif
    endfor

    if l:real == 0
        if tabpagenr('$') <= 1
            qall!
        else
            silent! tabclose
        endif
    endif
endfunction

function! WinListLockSplitWidths() abort
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsSpecial(l:bn) && !WinListIsNERDTree(l:bn)
            silent! call setwinvar(l:i, '&winfixwidth', 1)
        endif
    endfor
endfunction

function! WinListUnlockSplitWidths() abort
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsSpecial(l:bn) && !WinListIsNERDTree(l:bn)
            silent! call setwinvar(l:i, '&winfixwidth', 0)
        endif
    endfor
endfunction

function! SyncNERDTreeWidth() abort
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            let l:want = s:NERDTreeColumnWidth()
            if winwidth(l:i) == l:want
                return
            endif
            let l:cur = winnr()
            execute 'noautocmd ' . l:i . 'wincmd w'
            execute 'vertical resize ' . l:want
            execute 'noautocmd ' . l:cur . 'wincmd w'
            return
        endif
    endfor
endfunction

function! WinListFixWidth() abort
    if g:netrw_expanding  | return | endif
    if !WinListIsOpen()   | return | endif
    let l:wnr = bufwinnr(WinListBufName())
    let l:want = s:ColumnWidth()
    if winwidth(l:wnr) == l:want | return | endif

    let l:cur = winnr()
    silent! call WinListLockSplitWidths()
    execute 'noautocmd ' . l:wnr . 'wincmd w'
    execute 'vertical resize ' . l:want
    execute 'noautocmd ' . l:cur . 'wincmd w'
    silent! call WinListUnlockSplitWidths()
    silent! call SyncNERDTreeWidth()
endfunction

" GIỮ CỨNG bề ngang cột trái: mọi thao tác (mở/thu split, đổi tab, resize cửa
" sổ GVim, bật/tắt NERDTree) đều kéo WinList + NERDTree về cùng một bề ngang.
let s:wl_width_timer = -1
let s:wl_col_width   = -1
let s:wl_col_nt      = -1

function! s:WinListEnforceWidth() abort
    if !get(g:, 'winlist_fix_width', 1) | return | endif
    if g:panel_opening || g:winlist_opening || g:netrw_expanding
        return
    endif
    if !WinListIsOpenAnywhere()           | return | endif
    let l:wnr = bufwinnr(WinListBufName())
    if l:wnr == -1                        | return | endif

    " NERDTree (nếu mở) nằm CHUNG cột trái với WinList -> hai cửa sổ phải cùng
    " bề ngang. Ép theo một hằng số 36/78 sẽ đè lên bề ngang bạn vừa kéo.
    let l:nt = -1
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            let l:nt = l:i
            break
        endif
    endfor

    let l:wl_w = winwidth(l:wnr)
    let l:nt_w = l:nt != -1 ? winwidth(l:nt) : -1

    " NERDTree và WinList là HAI CỘT RIÊNG: enforcement CHỈ lo bề ngang của
    " WinList (g:winlist_width), tuyệt đối không đụng vào NERDTree.
    let l:want = max([15, min([s:ColumnWidth(), max([15, &columns/2])])])
    let s:wl_col_width = l:want

    if l:wl_w != l:want
        let l:cur = winnr()
        silent! call WinListLockSplitWidths()
        execute 'noautocmd ' . l:wnr . 'wincmd w'
        silent! execute 'vertical resize ' . l:want
        execute 'noautocmd ' . l:cur . 'wincmd w'
        silent! call WinListUnlockSplitWidths()
    endif
endfunction

function! s:WinListWidthSoon() abort
    if s:wl_width_timer != -1 | return | endif
    let s:wl_width_timer = timer_start(40, {-> s:WinListWidthTick()})
endfunction

function! s:WinListWidthTick(...) abort
    let s:wl_width_timer = -1
    " Bỏ qua khi đang Insert/Replace/Visual/Select/Terminal (resize lúc đó gây
    " giật); Normal, Operator-pending, Command-line thì cứ chỉnh.
    if mode() =~# '^[iRvVsSt!]' | return | endif
    silent! call s:WinListEnforceWidth()
endfunction

let s:wl_refocus_timer = -1

function! s:WinListContentWindow() abort
    if WinListIsOpenAnywhere()
        let l:bn = get(g:winlist_last_active, tabpagenr(), -1)
        if l:bn > 0
            let l:w = bufwinnr(l:bn)
            if l:w != -1 && l:w != bufwinnr(WinListBufName())
                return l:w
            endif
        endif
    endif
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
            return l:i
        endif
    endfor
    return -1
endfunction

function! s:WinListRefocusSoon() abort
    if s:wl_refocus_timer != -1
        call timer_stop(s:wl_refocus_timer)
    endif
    let s:wl_refocus_timer = timer_start(get(g:, 'winlist_refocus_ms', 1500),
        \ {-> s:WinListRefocusTick()})
endfunction

function! s:WinListRefocusTick(...) abort
    let s:wl_refocus_timer = -1
    " Hết "thời gian ghim": bỏ buffer đích để lần mở panel sau không bị kéo
    " về file cũ.
    let s:wl_last_target_buf = -1
    " còn đang trong panel mới làm gì đó
    if bufnr('%') != bufnr(WinListBufName())
        return
    endif
    if mode() =~# '^[iRvVsSt!]'
        return
    endif
    " đang giữa 2 cú click của double-click -> để yên
    if !empty(s:wl_click_time)
        \ && reltimefloat(reltime(s:wl_click_time)) * 1000.0
        \    < get(g:, 'winlist_dblclick_ms', 1200) + 100
        return
    endif
    let l:w = s:WinListContentWindow()
    if l:w == -1
        return
    endif
    execute 'noautocmd ' . l:w . 'wincmd w'
endfunction

augroup WinListFixedWidth
    autocmd!
    " KHÔNG tự resize bề ngang nữa: bạn kéo vạch chia bao nhiêu thì giữ đúng
    " bấy nhiêu. Chỉ đồng bộ khi bạn yêu cầu: `<leader>W` (:WinListFix) hoặc
    " lúc bật/tắt NERDTree.
    " KHÔNG để con trỏ "ở lại" panel: vào panel bằng chuột mà không làm gì
    " thì sau `g:winlist_refocus_ms` (mặc định 1500ms) con trỏ tự về cửa sổ
    " nội dung của tab hiện tại. Trong lúc chờ, double-click (1200ms) và
    " `Enter` vẫn dùng được bình thường.
    autocmd WinEnter * if &filetype ==# 'winlist' | silent! call s:WinListRefocusSoon() | endif
augroup END

function! WinListFixPanelHeights() abort
    if !WinListIsOpen() | return | endif

    let l:wl_wnr = bufwinnr(WinListBufName())
    let l:nt_wnr = -1
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            let l:nt_wnr = l:i
            break
        endif
    endfor

    if l:wl_wnr == -1 || l:nt_wnr == -1 | return | endif

    let l:half = WinListHalfHeight()
    let l:cur  = winnr()

    execute 'noautocmd ' . l:wl_wnr . 'wincmd w'
    execute 'resize ' . l:half

    execute 'noautocmd ' . l:nt_wnr . 'wincmd w'
    execute 'resize ' . l:half

    execute 'noautocmd ' . l:cur . 'wincmd w'
endfunction

let s:shortpath_cache = {}

function! WinListShortPath(fullpath) abort
    if a:fullpath ==# '' | return '[No Name]' | endif
    let l:hit = get(s:shortpath_cache, a:fullpath, v:null)
    if l:hit isnot v:null
        return l:hit
    endif

    let l:parts = split(a:fullpath, '/')
    if len(l:parts) > 5
        let l:parts = l:parts[-5:]
        let l:res = '…/' . join(l:parts, '/')
    else
        let l:res = (a:fullpath[0] ==# '/' ? '/' : '') . join(l:parts, '/')
    endif

    if len(s:shortpath_cache) > 500
        let s:shortpath_cache = {}
    endif
    let s:shortpath_cache[a:fullpath] = l:res
    return l:res
endfunction

" ── CHUẨN HOÁ ĐƯỜNG DẪN (v7.355) ────────────────────────────────────────────
" So sánh "cùng một file" giữa các nơi (gf: s:ResolvePath/s:BufNrForPath; WinList
" gom nhóm + bỏ entry trùng) phải chịu được: đường dẫn tương đối, `..`,
" symlink, dấu `/` thừa cuối. `resolve()` (Vim 8.0 đã có) đổi symlink về
" đường thật; kết quả CACHE theo chuỗi gốc vì gọi resolve() mỗi lần vẽ panel
" trên NFS rất đắt.
let s:normpath_cache = {}

function! s:NormPath(path) abort
    if a:path ==# ''
        return ''
    endif
    let l:p = expand(a:path)
    let l:p = simplify(fnamemodify(l:p, ':p'))
    if exists('*resolve')
        let l:r = resolve(l:p)
        if l:r !=# ''
            let l:p = l:r
        endif
    endif
    return substitute(l:p, '/\+$', '', '')
endfunction

function! s:NormPathCached(path) abort
    if a:path ==# ''
        return ''
    endif
    let l:hit = get(s:normpath_cache, a:path, v:null)
    if l:hit isnot v:null
        return l:hit
    endif
    let l:res = s:NormPath(a:path)
    if len(s:normpath_cache) > 800
        let s:normpath_cache = {}
    endif
    let s:normpath_cache[a:path] = l:res
    return l:res
endfunction

function! s:WinListTextWidth() abort
    let l:wnr = bufwinnr(WinListBufName())
    if l:wnr == -1
        return max([10, s:PanelWidth() - 1])
    endif
    let l:w = winwidth(l:wnr)
    if getwinvar(l:wnr, '&number')
        let l:w -= str2nr(getwinvar(l:wnr, '&numberwidth')) + 1
    endif
    return max([10, l:w])
endfunction

" a:0 > 0 && a:1 -> KHÔNG chụp snapshot layout (dùng cho đường cập nhật `[+]`
" trong Insert mode: snapshot duyệt mọi tab/cửa sổ, không cần cho việc đó).
function! WinListBuildAllTabLines(...) abort
    " a:0 > 0 && a:1 -> KHÔNG chụp snapshot layout (dùng cho đường cập nhật `[+]`
    " trong Insert mode: snapshot duyệt mọi tab/cửa sổ, không cần cho việc đó).
    let l:nosnap  = a:0 > 0 && a:1
    let l:cur_tab = tabpagenr()
    let l:active_buf = s:CurrentContentBuf()
    let l:lines   = []
    let l:textw   = s:WinListTextWidth()
    let s:winlist_hdr_tids = {}

    " (v7.309/v7.310) NỘI DUNG GỌN: KHÔNG header Tab, KHÔNG số thứ tự file,
    " KHÔNG dấu `>` nhìn thấy, KHÔNG terminal. Mỗi entry chỉ còn
    " `[x] tên_file [+]` với `x` = số thứ tự TAB nơi file đang mở (v7.310).
    " Gom mọi file đang mở (mọi tab/split) theo THƯ MỤC CHUNG: mỗi thư mục 1
    " dòng heading đường dẫn rồi các file của nó bên dưới. File đang active
    " (tab hiện tại) có marker nội bộ `> ` (ẩn bằng conceal -> hiện thành
    " space) + nền xanh WinListActive.
    let l:nopath_lines = []
    let l:grp_order = []
    let l:grp_lines = {}
    let l:grp_disp  = {}
    let l:seen_file = {}

    for l:t in range(1, tabpagenr('$'))
        for l:bn in tabpagebuflist(l:t)
            if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn)
                continue
            endif
            let l:bt = getbufvar(l:bn, '&buftype')
            if l:bt ==# 'terminal' || (l:bt !=# '' && l:bt !=# 'acwrite')
                continue
            endif

            let l:fullpath = bufname(l:bn)
            let l:fname    = l:fullpath ==# '' ? '[No Name]'
                           \ : fnamemodify(l:fullpath, ':t')
            let l:mod      = getbufvar(l:bn, '&modified') ? ' [+]' : ''
            let l:is_active = (l:t == l:cur_tab && l:bn == l:active_buf)
            let l:prefix   = l:is_active ? '> ' : '  '
            let l:tag      = '[' . l:t . '] '

            if l:fullpath ==# ''
                let l:entry = l:prefix . l:tag . l:fname . l:mod
                if l:is_active
                    let l:pad = l:textw - 1 - strwidth(l:entry)
                    if l:pad > 0
                        let l:entry .= repeat(' ', l:pad)
                    endif
                endif
                call add(l:nopath_lines, l:entry)
                continue
            endif

            let l:abspath = fnamemodify(l:fullpath, ':p')
            let l:dirpath = fnamemodify(l:abspath, ':h')
            " (v7.355) gom nhóm + nhận diện TRÙNG theo đường dẫn THẬT đã chuẩn
            " hoá (resolve symlink + simplify): cùng một file mở bằng 2 kiểu tên
            " (tương đối/tuyệt đối/symlink/..) rơi chung 1 nhóm và chỉ hiện MỘT
            " entry — hết cảnh WinList liệt kê 1 file 2 dòng `[1] …` `[2] …`.
            let l:key  = s:NormPathCached(l:dirpath)
            let l:fkey = s:NormPathCached(l:fullpath)
            if has_key(l:seen_file, l:fkey)
                let l:rec = l:seen_file[l:fkey]
                " bản trùng đang ACTIVE thì thay entry cũ bằng bản active
                if l:is_active && !l:rec.active
                    let l:entry = l:prefix . l:tag . l:fname . l:mod
                    let l:pad = l:textw - 1 - strwidth(l:entry)
                    if l:pad > 0
                        let l:entry .= repeat(' ', l:pad)
                    endif
                    let l:grp_lines[l:rec.key][l:rec.idx] = l:entry
                    let l:seen_file[l:fkey].active = 1
                endif
                continue
            endif
            if get(g:, 'winlist_full_path', 0)
                let l:disp = fnamemodify(l:dirpath, ':~')
            else
                let l:disp = WinListShortPath(l:dirpath)
            endif
            if !has_key(l:grp_lines, l:key)
                let l:grp_lines[l:key] = []
                let l:grp_disp[l:key]  = l:disp
                call add(l:grp_order, l:key)
            endif
            let l:entry = l:prefix . l:tag . l:fname . l:mod
            if l:is_active
                let l:pad = l:textw - 1 - strwidth(l:entry)
                if l:pad > 0
                    let l:entry .= repeat(' ', l:pad)
                endif
            endif
            let l:seen_file[l:fkey] = {'active': l:is_active ? 1 : 0,
                \ 'key': l:key, 'idx': len(l:grp_lines[l:key])}
            call add(l:grp_lines[l:key], l:entry)
        endfor
    endfor

    for l:e in l:nopath_lines
        call add(l:lines, l:e)
    endfor
    for l:k in l:grp_order
        call add(l:lines, l:grp_disp[l:k])
        call extend(l:lines, l:grp_lines[l:k])
    endfor

    if !l:nosnap
        silent! call s:SnapshotAllTabLayouts()
    endif

    return l:lines
endfunction

function! s:WinListTotalFiles() abort
    " (v7.308) Tổng số file đang mở (mọi tab + mọi split), KHÔNG tính panel
    " WinList/NERDTree và terminal.
    " (v7.311) đếm FILE DUY NHẤT theo path: cùng một file mở ở nhiều tab/split
    " hoặc mở bằng 2 buffer tên khác nhau (rel/abs) chỉ tính 1 lần. Buffer chưa
    " có tên [No Name] tính theo buffer number (cùng buffer ở nhiều split = 1).
    let l:seen = {}
    for l:t in range(1, tabpagenr('$'))
        for l:bn in tabpagebuflist(l:t)
            if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn)
                continue
            endif
            let l:bt = getbufvar(l:bn, '&buftype')
            if l:bt ==# 'terminal' || (l:bt !=# '' && l:bt !=# 'acwrite')
                continue
            endif
            let l:name = bufname(l:bn)
            " (v7.355) đếm theo đường dẫn THẬT đã chuẩn hoá (resolve symlink)
            let l:key  = l:name ==# '' ? 'buf:' . l:bn
                           \ : s:NormPathCached(l:name)
            let l:seen[l:key] = 1
        endfor
    endfor
    return len(l:seen)
endfunction

function! WinListStatusLine() abort
    " KHÔNG nhúng `%#nhóm#` (v7.251): để Vim tự tô `StatusLine` cho cửa sổ đang
    " focus và `StatusLineNC` cho cửa sổ khác — y hệt statusline của cửa sổ
    " code, không phụ thuộc `g:statusline_winid` (bản Vim cũ không có).
    " (v7.310) theo yêu cầu bạn haozxje: chỉ còn TỔNG số file + TỔNG số tab:
    " `[winlist] x files x tabs` (bỏ danh sách Tabs và vị trí tab/total).
    return ' [winlist] ' . s:WinListTotalFiles() . ' files ' . tabpagenr('$') . ' tabs '
endfunction

function! WinListSetupHighlight() abort
    silent! highlight default WinListHeader     guifg=#61AFEF ctermfg=75  gui=bold
    silent! highlight default WinListHeaderID   guifg=bg      ctermfg=0   gui=NONE
    silent! highlight default WinListHeaderNum  guifg=#98c379 ctermfg=114 gui=bold
    silent! highlight default WinListSplitCnt   guifg=#e5c07b ctermfg=180 gui=bold
    silent! highlight default WinListActivTab   guifg=#e06c75 ctermfg=204 gui=bold
    silent! highlight default WinListNumber     guifg=#98c379 ctermfg=114 gui=bold
    silent! highlight WinListActive     guifg=#ffffff guibg=#003366 ctermfg=231 ctermbg=DarkBlue gui=bold
    silent! highlight WinListActiveNum  guifg=#98c379 guibg=#003366 ctermfg=114 ctermbg=DarkBlue gui=bold
    " (v7.310) `[x]` = tab number: vàng; bản active giữ nền xanh WinListActive
    silent! highlight default WinListTab       guifg=#e5c07b ctermfg=180 gui=bold
    silent! highlight WinListActiveTab  guifg=#e5c07b guibg=#003366 ctermfg=180 ctermbg=DarkBlue gui=bold
    silent! highlight WinListActiveMod  guifg=#E06C75 guibg=#003366 ctermfg=204 ctermbg=DarkBlue gui=bold
    silent! highlight WinListActiveMark guifg=#E06C75 guibg=#003366 ctermfg=204 ctermbg=DarkBlue gui=bold
    silent! highlight default WinListModified   guifg=#E06C75 ctermfg=204 gui=bold
    silent! highlight default WinListSpecial    guifg=#5C6370 ctermfg=59  gui=italic
    " (v7.357) heading đường dẫn thư mục: xám #7a8a9a -> XANH BIỂN #61afef
    " (bạn haozxje yêu cầu 2026-12-28: "đổi màu path của file thành màu xanh biển"),
    " cùng tông `blue` của colors/haoz.vim (mdCodePath, Function, WinListHeader).
    silent! highlight default WinListPath       guifg=#61afef ctermfg=75 gui=NONE
    " Dòng TERMINAL trong WinList: hồng sakura (#ffb7c5). Dòng ĐANG active
    " giữ nguyên nền #003366 của WinListActive, chỉ đổi màu chữ.
    silent! highlight default WinListTerminal    guifg=#ffb7c5 ctermfg=218 gui=bold
    silent! highlight WinListTermActive          guifg=#ffb7c5 guibg=#003366 ctermfg=218 ctermbg=DarkBlue gui=bold
    silent! highlight default WinListTerminalDim guifg=#c78d99 ctermfg=175 gui=italic

    " (v7.245) chữ `[winlist] …` đổi sang HỒNG SAKURA cho đồng bộ với statusline
    " của panel terminal (nền xanh đậm `#001933` giữ nguyên)
    silent! highlight default WinListSLLabel    guifg=#ffb7c5 guibg=#001933 gui=bold   ctermfg=218 ctermbg=17
    silent! highlight default WinListSLActive   guifg=#98c379 guibg=#001933 gui=bold   ctermfg=114 ctermbg=17
    silent! highlight default WinListSLInactive guifg=#5c6370 guibg=#001933 gui=NONE   ctermfg=59  ctermbg=17
    silent! highlight default WinListSLCounter  guifg=#e5c07b guibg=#001933 gui=NONE   ctermfg=180 ctermbg=17
endfunction
silent! call WinListSetupHighlight()

augroup WinListHighlight
    autocmd!
    autocmd ColorScheme * silent! call WinListSetupHighlight()
    augroup WinListBufSettings
        autocmd!
        autocmd FileType winlist setlocal wrap linebreak
                               \ nonumber norelativenumber nolist
                               \ nocursorline buftype=nofile noswapfile nobuflisted
                               \ winfixwidth winfixheight signcolumn=no
                               \ selectmode=
        autocmd FileType winlist silent! call <SID>WinListMappings()
        autocmd FileType winlist silent! call <SID>PanelLockInsert()
    augroup END
augroup END

function! WinListApplySyntax() abort
    " (v7.344) HARD GUARD: chỉ được đụng syntax của ĐÚNG buffer WinList. Trước
    " đây nếu cửa sổ switch hụt thì `syntax clear` + b:current_syntax='winlist'
    " chạy lên buffer code -> MẤT SẠCH MÀU SYNTAX (ảnh 60).
    if bufname('%') !=# WinListBufName()
        return
    endif
    if get(b:, 'winlist_syntax_done', 0) && exists('b:current_syntax')
        return
    endif
    silent! syntax clear

    syntax match WinListHeader   /^=== Tab \d\+.*===/
    syntax match WinListHeaderID /§[^ ]*$/                         conceal
    syntax match WinListHeaderNum /\d\+/
        \ contained containedin=WinListHeader
    syntax match WinListSplitCnt  /\[\d\+ splits\?\]/
        \ contained containedin=WinListHeader
    syntax match WinListActivTab  /◀/
        \ contained containedin=WinListHeader

    setlocal conceallevel=2 concealcursor=nvic

    syntax match WinListActive     /^>.*$/
        \ contains=WinListActiveMark,WinListActiveTab,WinListActiveMod
    " (v7.309) dấu `>` của dòng active chỉ là marker nội bộ -> conceal thành
    " space để hiển thị giống hệt dòng thường, chỉ khác NỀN XANH của WinListActive
    syntax match WinListActiveMark /^>/              contained conceal cchar= 
    " (v7.310) `[x]` = số thứ tự TAB nơi file đang mở (bỏ số thứ tự file)
    syntax match WinListActiveTab  /\[\d\+\]/      contained
    syntax match WinListActiveMod  /\[+\]/           contained
    syntax match WinListModified   /\[+\]/
    syntax match WinListSpecial    /\[[^\]+]\+\]/
    " Khai báo SAU WinListSpecial để thắng (WinListSpecial cũng khớp `[1]`).
    syntax match WinListTab        /^\s\+\zs\[\d\+\]/
    " (v7.308) heading thư mục nằm CỘT 0 (trên các file của nó)
    " (v7.364) nhận cả đường dẫn Windows: ổ đĩa `C:\…`, UNC `\\server\…`
    syntax match WinListPath       /^\%(…\|[\/~]\|[A-Za-z]:[\/\\]\|\\\\\).*/
    " Tên TERMINAL trong WinList = hồng sakura (thay cho màu xám/trắng mặc định).
    " Khai báo SAU các rule trên để thắng ở cùng cột bắt đầu; dòng đang active
    " dùng nhóm riêng để vẫn giữ nền xanh của WinListActive.
    syntax match WinListTermActive  /^>\s*\d\+: \[terminal\].*$/
    syntax match WinListTerminal    /^\s\+\d\+: \[terminal\].*$/
    syntax match WinListTerminalDim /^\s\+(shell)\s*$/

    let b:current_syntax      = 'winlist'
    let b:winlist_syntax_done = 1
endfunction

function! WinListApplyStatusLine() abort
    let l:wl_wnr = bufwinnr(WinListBufName())
    if l:wl_wnr == -1 | return | endif
    " (v7.340) đặt statusline THẲNG vào cửa sổ WinList bằng setwinvar, không
    " switch cửa sổ + setlocal -> tránh rò statusline WinList sang cửa sổ code.
    call setwinvar(l:wl_wnr, '&statusline', '%!WinListStatusLine()')
endfunction

" (v7.344) GHI PANEL KHÔNG BAO GIỜ ĐỔI CỬA SỔ HIỆN TẠI.
" Trước đây `wincmd w` sang panel rồi `setlocal modifiable / nomodifiable` —
" nếu cửa sổ switch hụt/rối (multi-tab, reload, timer...) thì các `setlocal`
" rơi thẳng vào buffer CODE: bị set `nomodifiable` (E21, ảnh 61), bị
" `WinListApplySyntax()` chạy `syntax clear` (mất màu syntax + indent line,
" ảnh 60). Giờ ghi bằng buffer API + `win_execute()` vào đúng cửa sổ WinList,
" kèm kiểm tra buffer đích phải tên `__WindowList__`.
function! s:WinListWriteBuf(buf, lines) abort
    if a:buf <= 0 || !bufexists(a:buf)
        return
    endif
    if getbufvar(a:buf, 'winlist_rendered', []) ==# a:lines
        call setbufvar(a:buf, 'winlist_hdr_tids', get(s:, 'winlist_hdr_tids', {}))
        return
    endif
    if exists('*deletebufline') && exists('*setbufline')
        call setbufvar(a:buf, '&modifiable', 1)
        try
            silent! call deletebufline(a:buf, 1, '$')
            silent! call setbufline(a:buf, 1, a:lines)
        finally
            call setbufvar(a:buf, 'winlist_rendered', a:lines)
            call setbufvar(a:buf, 'winlist_hdr_tids', get(s:, 'winlist_hdr_tids', {}))
            call setbufvar(a:buf, '&modified', 0)
            call setbufvar(a:buf, '&modifiable', 0)
        endtry
        return
    endif
    " Vim cũ không có deletebufline/setbufline: fallback có guard chặt.
    let l:curw = winnr()
    let l:wl_w = bufwinnr(a:buf)
    if l:wl_w == -1
        return
    endif
    execute 'noautocmd ' . l:wl_w . 'wincmd w'
    if bufname('%') ==# WinListBufName()
        setlocal modifiable
        silent! %delete _
        silent! call setline(1, a:lines)
        let b:winlist_rendered = a:lines
        let b:winlist_hdr_tids = get(s:, 'winlist_hdr_tids', {})
        setlocal nomodifiable nomodified
    endif
    execute 'noautocmd ' . l:curw . 'wincmd w'
endfunction

function! s:WinListApplySyntaxSafe(wl_wnr) abort
    if a:wl_wnr < 1 || a:wl_wnr > winnr('$')
        return
    endif
    let l:buf = winbufnr(a:wl_wnr)
    if l:buf <= 0 || bufname(l:buf) !=# WinListBufName()
        return
    endif
    if exists('*win_execute') && exists('*win_getid')
        call win_execute(win_getid(a:wl_wnr), 'silent! call WinListApplySyntax()')
        return
    endif
    let l:curw = winnr()
    execute 'noautocmd ' . a:wl_wnr . 'wincmd w'
    if bufname('%') ==# WinListBufName()
        silent! call WinListApplySyntax()
    endif
    execute 'noautocmd ' . l:curw . 'wincmd w'
endfunction

function! WinListRefresh() abort
    if g:winlist_opening | return | endif
    if g:panel_opening   | return | endif
    if !WinListIsOpen()  | return | endif

    let l:wl_winnr = bufwinnr(WinListBufName())
    if l:wl_winnr == -1 | return | endif
    let l:wl_buf = winbufnr(l:wl_winnr)
    if l:wl_buf <= 0 || bufname(l:wl_buf) !=# WinListBufName() | return | endif
    let l:cur_win  = winnr()

    if l:cur_win != l:wl_winnr
        \ && !WinListIsSpecial()
        \ && !WinListIsNERDTree(winbufnr(l:cur_win))
        let g:winlist_last_active[tabpagenr()] = bufnr('%')
    endif

    let l:lines = WinListBuildAllTabLines()

    call s:WinListWriteBuf(l:wl_buf, l:lines)
    call setwinvar(l:wl_winnr, '&statusline', '%!WinListStatusLine()')
    call s:WinListApplySyntaxSafe(l:wl_winnr)
endfunction

" ── CẬP NHẬT NHANH TRẠNG THÁI (dấu `[+]`, `[M]`, số split, dòng active) ─────
" Trước đây panel chỉ dựng lại khi WinEnter/BufEnter/BufWritePost, nên vừa sửa
" buffer xong thì dấu `[+]` (và cờ `[M]` trên tab) hiện ra CHẬM. Đường này chỉ
" dựng lại NỘI DUNG panel: không đụng bề ngang panel, không refresh NERDTree,
" không đổi cửa sổ hiện tại, và bỏ qua nếu nội dung y hệt (đỡ nháy).
let s:wl_status_timer   = -1
let s:wl_status_pending = 0

function! s:WinListStatusSoon() abort
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if g:winlist_opening || g:panel_opening || g:netrw_expanding | return | endif
    if s:wl_status_timer != -1 | return | endif
    " Đang Insert/Replace: đường cập nhật KHÔNG đổi cửa sổ (setbufline) nhưng tốn
    " hơn đường thường, nên hẹn xa hơn (`g:winlist_patch_insert_ms`).
    let l:delay = mode() =~# '^[iR]'
        \ ? get(g:, 'winlist_patch_insert_ms', 250)
        \ : get(g:, 'winlist_status_ms', 120)
    let s:wl_status_timer = timer_start(l:delay, {-> s:WinListStatusTick()})
endfunction

function! s:WinListStatusTick(...) abort
    let s:wl_status_timer = -1
    " Đang Insert/Replace/Visual: chưa đụng panel (đổi cửa sổ sẽ phá insert).
    " Đánh dấu, InsertLeave sẽ gọi lại.
    if mode() !~# '^\%(n\|no\|c\)$'
        let s:wl_status_pending = 1
        " (v7.224) Đang Insert/Replace: VẪN cập nhật được dấu `[+]` — hàm dưới
        " ghi thẳng vào buffer panel bằng setbufline(), KHÔNG đổi cửa sổ nên
        " không phá phiên gõ. Visual/Select thì vẫn hoãn tới `InsertLeave`.
        if mode() =~# '^[iR]'
            silent! call s:WinListPatchInInsert()
        endif
        return
    endif
    let s:wl_status_pending = 0
    silent! call WinListRefreshStatus()
endfunction

function! WinListRefreshStatus() abort
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if g:winlist_opening || g:panel_opening || g:netrw_expanding | return | endif
    if !WinListIsOpen() | return | endif

    let l:wl_wnr = bufwinnr(WinListBufName())
    if l:wl_wnr == -1 | return | endif
    let l:wl_buf = winbufnr(l:wl_wnr)
    if l:wl_buf <= 0 || bufname(l:wl_buf) !=# WinListBufName() | return | endif

    let l:lines = WinListBuildAllTabLines()
    " (v7.344) ghi thẳng buffer panel, KHÔNG đổi cửa sổ hiện tại.
    call s:WinListWriteBuf(l:wl_buf, l:lines)
endfunction

" ── CẬP NHẬT `[+]` NGAY TRONG INSERT MODE (v7.224) ─────────────────────────
" Đường thường (`WinListRefreshStatus`) phải `wincmd w` sang panel rồi quay lại
" -> chạy lúc đang Insert là CẮT phiên gõ, nên trước đây phải hoãn tới
" `InsertLeave`. Ở đây ghi thẳng vào buffer panel bằng `setbufline()`: không đổi
" cửa sổ, không đụng bề ngang, không refresh NERDTree, không đổi buffer hiện tại.
" CHỈ chạy khi số dòng panel KHÔNG đổi (mở/đóng buffer thì để đường đầy đủ lo);
" chỉ ghi những dòng thật sự khác -> gõ liên tục cũng gần như không tốn gì.
function! s:WinListPatchInInsert() abort
    if !get(g:, 'winlist_patch_insert', 1) | return | endif
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if g:winlist_opening || g:panel_opening || g:netrw_expanding | return | endif
    " Vim < 8.1 không có setbufline/getbufline -> giữ nguyên hành vi cũ (hoãn).
    if !exists('*setbufline') || !exists('*getbufline') | return | endif
    if !WinListIsOpen() | return | endif

    let l:buf = bufnr(WinListBufName())
    if l:buf <= 0 | return | endif

    let l:new = WinListBuildAllTabLines(1)
    let l:old = getbufline(l:buf, 1, '$')
    if len(l:new) != len(l:old) | return | endif

    let l:patched = 0
    try
        for l:i in range(len(l:new))
            if l:new[l:i] ==# l:old[l:i] | continue | endif
            if !l:patched
                call setbufvar(l:buf, '&modifiable', 1)
                let l:patched = 1
            endif
            call setbufline(l:buf, l:i + 1, l:new[l:i])
        endfor
    catch
    finally
        if l:patched
            call setbufvar(l:buf, '&modifiable', 0)
            call setbufvar(l:buf, '&modified', 0)
        endif
    endtry

    if l:patched
        call setbufvar(l:buf, 'winlist_rendered', l:new)
        call setbufvar(l:buf, 'winlist_hdr_tids', get(s:, 'winlist_hdr_tids', {}))
    endif
endfunction

function! WinListRefreshAllTabs() abort
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if g:winlist_opening | return | endif
    if g:panel_opening   | return | endif
    if g:netrw_expanding | return | endif

    let l:save_lz = &lazyredraw
    set lazyredraw

    let l:cur_tab = tabpagenr()
    let l:cur_win = winnr()

    if !WinListIsSpecial() && !WinListIsNERDTree()
        let g:winlist_last_active[l:cur_tab] = bufnr('%')
    endif

    silent! call s:SnapshotAllTabLayouts()

    if WinListIsOpenAnywhere()
        let l:lines  = WinListBuildAllTabLines()
        let l:wl_bufname = WinListBufName()
        let l:wl_wnr = bufwinnr(l:wl_bufname)

        if l:wl_wnr != -1
            let l:wl_buf = winbufnr(l:wl_wnr)
            if l:wl_buf > 0 && bufname(l:wl_buf) ==# l:wl_bufname
                call s:WinListWriteBuf(l:wl_buf, l:lines)
                call setwinvar(l:wl_wnr, '&statusline', '%!WinListStatusLine()')
                call s:WinListApplySyntaxSafe(l:wl_wnr)
            endif
        endif
    endif

    let &lazyredraw = l:save_lz
endfunction

let s:wl_last_refresh  = reltime()
let s:wl_refresh_timer = -1
let s:wl_quiet_until   = []
let s:wl_after_jump_timer = -1
let s:wl_reassert_left   = 0

function! WinListRefreshSoon() abort
    if !get(g:, 'winlist_enabled', 1)
        return
    endif
    if g:winlist_opening || g:panel_opening || g:netrw_expanding
        return
    endif

    " CHỈ refresh khi con trỏ đang thao tác với CỬA SỔ CODE. Đứng ở WinList /
    " NERDTree (ví dụ vừa kéo vạch chia) thì bỏ qua -> không có lần dựng lại
    " panel nào chen vào lúc bạn đang chỉnh layout.
    if WinListIsSpecial() || WinListIsNERDTree()
        return
    endif

    " Sau khi nhảy file: giữ yên 0.8s. Panel dựng lại rất đắt trên NFS và
    " chính nó làm cú nhảy bị lag.
    if !empty(s:wl_quiet_until)
        \ && reltimefloat(reltime(s:wl_quiet_until)) < 0.2
        return
    endif

    if !WinListIsSpecial() && !WinListIsNERDTree()
        let g:winlist_last_active[tabpagenr()] = bufnr('%')
    endif

    if reltimefloat(reltime(s:wl_last_refresh)) >= 0.04
        let s:wl_last_refresh = reltime()
        silent! call WinListRefreshAllTabs()
        return
    endif

    if s:wl_refresh_timer != -1
        return
    endif
    let s:wl_refresh_timer = timer_start(60, {-> s:WinListRefreshTick()})
endfunction

function! s:WinListRefreshTick(...) abort
    let s:wl_refresh_timer = -1
    if mode() !~# '^\%(n\|no\)$'
        let s:wl_refresh_timer = timer_start(120, {-> s:WinListRefreshTick()})
        return
    endif
    if g:winlist_opening || g:panel_opening || g:netrw_expanding
        return
    endif
    if !WinListIsSpecial() && !WinListIsNERDTree()
        let g:winlist_last_active[tabpagenr()] = bufnr('%')
    endif
    let s:wl_last_refresh = reltime()
    silent! call WinListRefreshAllTabs()
endfunction

function! s:WinListMappings() abort
    " CHỈ map đúng 3 phím chuột cần thiết. TUYỆT ĐỐI không map
    " <LeftDrag>/<LeftRelease>/x<LeftMouse> nữa: chặn các sự kiện kéo/nhả
    " chuột làm GUI kẹt ở trạng thái "đang kéo" -> treo khi bôi đen.
    " Chống Select mode bằng option, không bằng mapping: `selectmode=`.
    nnoremap <silent> <buffer> <LeftMouse>   <LeftMouse>:call <SID>WinListClick()<CR>
    nnoremap <silent> <buffer> <2-LeftMouse> :call WinListMouseJump()<CR>

    nnoremap <silent> <nowait> <buffer> <CR> :call WinListJump()<CR>
    nnoremap <silent> <nowait> <buffer> q    :call CombinedPanelClose()<CR>
    nnoremap <silent> <nowait> <buffer> r    :call WinListRefreshAllTabs()<CR>
endfunction

function! s:SetupWinListWindow() abort
    setlocal winfixwidth
    setlocal buftype=nofile bufhidden=hide
    setlocal noswapfile nobuflisted
    setlocal wrap linebreak number norelativenumber
    " (v7.358) TẮT cursorline trong WinList (bạn haozxje: "đừng highlight path,
    " highlight file hiện tại là đẹp rồi") — dòng heading đường dẫn không còn
    " thanh nền #001933; file đang active vẫn tô nền xanh WinListActive.
    setlocal nocursorline filetype=winlist signcolumn=no
    setlocal statusline=%!WinListStatusLine()

    " Không cho chuột biến panel thành vùng chọn (Select/Visual mode).
    setlocal selectmode=
    setlocal virtualedit=

    call s:WinListMappings()
    " Panel chỉ để xem: chặn mọi phím mở Insert (v7.264)
    call s:PanelLockInsert()
endfunction

function! CombinedPanelOpen() abort
    if g:panel_opening   | return | endif
    if g:winlist_opening | return | endif

    if WinListIsOpen()
        call s:WinListTabSet(1)
        call settabvar(tabpagenr(), 'winlist_opened', 1)
        silent! call WinListRefreshAllTabs()
        silent! call WinListFixWidth()
        return
    endif

    let l:safe = WinListFindAnchorWin()
    if l:safe == -1
        call timer_start(100, {-> CombinedPanelOpen()})
        return
    endif

    " Nhớ CỬA SỔ đang đứng trước khi dựng panel. Panel luôn chèn vào vị trí
    " ĐẦU (topleft) nên cửa sổ cũ bị đẩy lùi đúng 1 số -> trả về đúng cửa sổ
    " đó. Trước đây trả về "anchor/first content window" nên con trỏ nhảy
    " sang file khác (b.c thay vì a.c) ngay sau khi double-click ở panel.
    let l:prev_win = winnr()
    let g:panel_opening   = 1
    let g:winlist_opening = 1

    try
        execute 'noautocmd ' . l:safe . 'wincmd w'

        execute 'topleft vertical split ' . WinListBufName()
        execute 'vertical resize ' . s:PanelWidth()
        call s:SetupWinListWindow()

        call s:WinListTabSet(1)
        " (v7.311) nhớ tab này ĐÃ từng có panel -> TabLeave chỉ đồng bộ OFF khi
        " panel đã từng mở rồi bị đóng tay (:q/:close), không phải tab mới chưa kịp mở.
        call settabvar(tabpagenr(), 'winlist_opened', 1)

        let l:back = l:prev_win + 1
        if l:back > winnr('$')
            let l:back = winnr('$')
        endif
        if l:back >= 1 && !WinListIsWinList(winbufnr(l:back))
            execute 'noautocmd ' . l:back . 'wincmd w'
        else
            let l:alt = WinListFindAnchorWin()
            if l:alt != -1
                execute 'noautocmd ' . l:alt . 'wincmd w'
            endif
        endif
    finally
        let g:panel_opening   = 0
        let g:winlist_opening = 0
    endtry

    silent! call WinListRefreshAllTabs()

    " WINLIST + TERMLIST ĐI ĐÔI (v7.241): vùng terminal đang mở thì dựng lại
    " panel termlist ngay dưới WinList, rồi TRẢ FOCUS về cửa sổ như trước
    " (`s:TermListAttach()` kết thúc ở cửa sổ terminal).
    if s:TermWinNr() != -1
        let l:keep = bufnr('%')
        silent! call s:TermListAttach()
        let l:w = l:keep > 0 ? bufwinnr(l:keep) : -1
        if l:w != -1
            execute 'noautocmd ' . l:w . 'wincmd w'
        endif
    endif
endfunction

function! PanelOpenWithNERDTree() abort
    if g:panel_opening | return | endif
    if !exists(':NERDTree')
        echo 'NERDTree is not installed.'
        return
    endif
    if NERDTreeIsOpen() && WinListIsOpen()
        silent! call WinListRefreshAllTabs()
        return
    endif

    " Layout đích:  NERDTree | WinList | code   (NA CỘT RIÊNG, không xếp chồng)
    let l:prev_buf = bufnr('%')

    " (v7.305) CHỈ mở kèm WinList nếu TAB NÀY đang bật WinList (người dùng đã
    " toggle) hoặc chế độ cũ g:winlist_always = 1. Mở NERDTree KHÔNG tự bật WinList.
    let l:want_wl = get(g:, 'winlist_enabled', 1)
        \ && (get(g:, 'winlist_always', 0) || s:WinListTabState())

    let g:panel_opening = 1

    try
        if l:want_wl && !WinListIsOpen()
            silent! call CombinedPanelOpen()
        endif

        if !NERDTreeIsOpen()
            let l:cwd = filereadable(expand('%:p'))
                \ ? fnamemodify(expand('%:p'), ':h')
                \ : getcwd()
            execute 'NERDTree ' . fnameescape(l:cwd)
        endif

        " NERDTree: cột trái ngoài cùng, bề ngang riêng
        silent! call SyncNERDTreeWidth()
        for l:i in range(1, winnr('$'))
            if WinListIsNERDTree(winbufnr(l:i))
                execute 'noautocmd ' . l:i . 'wincmd w'
                setlocal winfixwidth
                break
            endif
        endfor

        " WinList: cột giữa, luôn giữ bề ngang g.winlist_width (36)
        silent! call WinListFixWidth()

        if l:want_wl
            call s:WinListTabSet(1)
        endif
        let g:panel_nerdtree_open = 1

        " Bảo hiểm: luôn còn ít nhất 1 cửa sổ nội dung
        let l:has_content = 0
        for l:i in range(1, winnr('$'))
            let l:bn = winbufnr(l:i)
            if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
                let l:has_content = 1
                break
            endif
        endfor
        if !l:has_content && l:prev_buf > 0 && bufname(l:prev_buf) !=# ''
            execute 'botright vsplit ' . fnameescape(bufname(l:prev_buf))
        endif
    finally
        let g:panel_opening = 0
    endtry

    let l:back = WinListFindNormalWin()
    if l:back != -1
        execute 'noautocmd ' . l:back . 'wincmd w'
    endif

    silent! call WinListRefreshAllTabs()
    let l:wl_buf = bufnr(WinListBufName())
    if l:wl_buf > 0 && empty(getbufline(l:wl_buf, 1, 2))
        silent! call s:WinListRefresh()
    endif
endfunction

function! NERDTreePanelToggle() abort
    if NERDTreeIsOpen()
        silent! NERDTreeClose
        let g:panel_nerdtree_open = 0

        let l:back = WinListFindNormalWin()
        if l:back != -1
            execute 'noautocmd ' . l:back . 'wincmd w'
        endif
        " NERDTree đóng -> cột trái phải trả về cỡ WinList (36), không để dư 78
        let s:wl_col_width = -1
        silent! call WinListFixWidth()
        silent! call WinListRefreshAllTabs()
    else
        silent! call PanelOpenWithNERDTree()
        " Mở xong: đồng bộ bề ngang của CẢ HAI theo `s:ColumnWidth()` (78) và
        " đồng bộ lại lần nữa sau khi Vim ổn định layout (timer 60ms).
        let s:wl_col_width = -1
        silent! call SyncNERDTreeWidth()
        silent! call WinListFixWidth()
        call timer_start(60, {-> s:SyncPanelWidthsLater()})
        call timer_start(80, {-> s:FocusNERDTreeWindow()})
    endif
endfunction

function! s:SyncPanelWidthsLater(...) abort
    let s:wl_col_width = -1
    silent! call SyncNERDTreeWidth()
    silent! call WinListFixWidth()
endfunction

function! CombinedPanelClose() abort
    " (v7.243) NHỚ chiều cao cửa sổ code + terminal trước khi đóng panel, để
    " chúng KHÔNG bị co giãn khi cột trái biến mất.
    let l:tw_before = s:TermWinNr()
    let l:th_before = l:tw_before != -1 ? winheight(l:tw_before) : -1
    let l:aw_before = s:TermAnchorWin()
    let l:ah_before = l:aw_before != -1 ? winheight(l:aw_before) : -1

    call s:WinListTabSet(0)
    if WinListIsOpen()
        let l:wl_wnr = bufwinnr(WinListBufName())
        execute 'noautocmd ' . l:wl_wnr . 'wincmd c'
    endif

    " WINLIST + TERMLIST ĐI ĐÔI (v7.241): ẩn WinList là ẩn LUÔN panel termlist
    silent! call s:TermListHide()

    " trả lại đúng chiều cao cũ cho cửa sổ terminal + code (v7.243)
    if l:th_before > 0
        let l:tw = s:TermWinNr()
        if l:tw != -1
            execute 'noautocmd ' . l:tw . 'wincmd w'
            silent! execute 'resize ' . l:th_before
        endif
    endif
    if l:ah_before > 0
        let l:aw = s:TermAnchorWin()
        if l:aw != -1
            execute 'noautocmd ' . l:aw . 'wincmd w'
            silent! execute 'resize ' . l:ah_before
        endif
    endif

    let l:back = WinListFindNormalWin()
    if l:back != -1
        execute 'noautocmd ' . l:back . 'wincmd w'
    endif
endfunction

function! CombinedPanelToggle() abort
    " (v7.305) Toggle THEO TỪNG TAB: chỉ đổi trạng thái tab hiện tại
    " (`t:winlist_on` do CombinedPanelOpen/Close đặt), KHÔNG đổi g:winlist_enabled
    " -> tắt ở tab này không ảnh hưởng tab khác đang bật WinList.
    if CombinedPanelIsOpen()
        silent! call CombinedPanelClose()
    else
        let g:winlist_enabled = 1
        silent! call CombinedPanelOpen()
        call timer_start(80, {-> s:FocusWinListPanel()})
    endif
endfunction

function! s:FocusWinListPanel() abort
    let l:wl_wnr = bufwinnr(WinListBufName())
    if l:wl_wnr != -1
        execute l:wl_wnr . 'wincmd w'
    endif
endfunction

function! s:FocusNERDTreeWindow() abort
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            execute l:i . 'wincmd w'
            return
        endif
    endfor
endfunction

autocmd BufEnter * if tabpagenr('$') == 1 && winnr('$') == 1
    \ && exists('b:NERDTree') && b:NERDTree.isTabTree()
    \ | call feedkeys(":quit\<CR>:\<BS>") | endif

autocmd VimEnter * silent! call NERDTreeAddKeyMap({
      \ 'key':      '<2-LeftMouse>',
      \ 'scope':    'FileNode',
      \ 'callback': 'OpenSmart',
      \ 'override': 1 })
autocmd VimEnter * silent! call NERDTreeAddKeyMap({
      \ 'key':      '<CR>',
      \ 'scope':    'FileNode',
      \ 'callback': 'OpenSmart',
      \ 'override': 1 })
autocmd VimEnter * silent! call NERDTreeAddKeyMap({
      \ 'key':      'T',
      \ 'scope':    'FileNode',
      \ 'callback': 'OpenInNewTabAtEnd',
      \ 'override': 1 })
autocmd VimEnter * silent! call NERDTreeAddKeyMap({
      \ 'key':      'T',
      \ 'scope':    'DirNode',
      \ 'callback': 'OpenInNewTabAtEnd',
      \ 'override': 1 })
autocmd VimEnter * silent! call NERDTreeAddKeyMap({
      \ 'key':      'T',
      \ 'scope':    'Node',
      \ 'callback': 'OpenInNewTabAtEnd',
      \ 'override': 1 })

function! OpenInNewTabAtEnd(node) abort
    let l:path  = a:node.path.str()
    let l:cur   = tabpagenr()
    let l:ntabs = tabpagenr('$')

    if tabpagenr() != l:ntabs
        silent! execute 'tabnext ' . l:ntabs
    endif

    silent! execute 'tabnew ' . fnameescape(l:path)
    if tabpagenr('$') != l:ntabs + 1
        echo 'T: cannot open a new tab for ' . fnamemodify(l:path, ':t')
        silent! execute 'tabnext ' . l:cur
        return
    endif

    if tabpagenr() != l:cur && l:cur <= tabpagenr('$')
        silent! execute 'tabnext ' . l:cur
    endif

    silent! call WinListRefreshAllTabs()

    echo printf('T: %s -> tab %d/%d (last)',
        \ fnamemodify(l:path, ':t'), l:ntabs + 1, l:ntabs + 1)
endfunction

function! OpenSmart(node)
    let l:path = a:node.path.str()
    let g:winlist_file_opening = 1

    let l:normal_wins = []
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsSpecial(l:bn) && !WinListIsNERDTree(l:bn)
            silent! call add(l:normal_wins, l:i)
        endif
    endfor

    if len(l:normal_wins) == 0
        let l:last_win = winnr('$')
        execute 'noautocmd ' . l:last_win . 'wincmd w'
        execute 'rightbelow vertical split ' . fnameescape(l:path)
        call timer_start(50, {-> s:CloseNERDTreeAfterOpen()})
    else
        let l:rightmost = l:normal_wins[-1]
        execute 'noautocmd ' . l:rightmost . 'wincmd w'
        execute 'rightbelow vertical split ' . fnameescape(l:path)
    endif

    call timer_start(300, {-> s:ClearFileOpening()})
endfunction

function! s:CloseNERDTreeAfterOpen() abort
    for l:i in range(1, winnr('$'))
        if WinListIsNERDTree(winbufnr(l:i))
            execute 'noautocmd ' . l:i . 'wincmd w'
            silent! close
            break
        endif
    endfor
    let g:panel_nerdtree_open = 0
    silent! call WinListRefreshAllTabs()
endfunction

function! s:ClearFileOpening() abort
    let g:winlist_file_opening = 0
endfunction

function! WinListMouseJump() abort
    let l:lnum = 0

    if exists('*getmousepos')
        let l:mpos = getmousepos()
        if l:mpos.winid == win_getid()
            let l:lnum = l:mpos.line
            call cursor(l:lnum, max([1, l:mpos.column]))
        endif
    endif

    if l:lnum == 0
        let l:lnum = line('.')
    endif

    call s:WinListJumpEntry(s:WinListEntryLine(l:lnum))
endfunction

function! s:WinListEntryLine(lnum) abort
    " (v7.308) Layout mới: heading thư mục nằm TRÊN các entry. Click vào dòng
    " entry -> chính nó; click vào heading thư mục -> entry ĐẦU TIÊN bên dưới.
    let l:l = getline(a:lnum)
    if l:l =~# '^[> ]*\[\d\+\] '
        return a:lnum
    endif
    if l:l =~# '^=== Tab ' || l:l =~# '^\s*$'
        return 0
    endif
    if l:l =~# '^[…\/~]'
        let l:n = a:lnum + 1
        while l:n <= line('$') && l:n <= a:lnum + 30
            let l:s = getline(l:n)
            if l:s =~# '^[> ]*\[\d\+\] '
                return l:n
            endif
            if l:s =~# '^=== Tab ' || l:s =~# '^[…\/~]' || l:s =~# '^\s*$'
                break
            endif
            let l:n += 1
        endwhile
        return 0
    endif
    " fallback cũ: dòng entry ngay phía trên (layout cũ)
    let l:n = a:lnum - 1
    while l:n > 0 && getline(l:n) !~# '^[> ]*\[\d\+\] ' && l:n > a:lnum - 3
        let l:n -= 1
    endwhile
    return getline(l:n) =~# '^[> ]*\[\d\+\] ' ? l:n : 0
endfunction

let s:wl_jump_time = []

function! s:WinListJumpEntry(lnum) abort
    if a:lnum <= 0
        return
    endif
    if !empty(s:wl_jump_time)
        \ && reltimefloat(reltime(s:wl_jump_time)) < 0.25
        return
    endif
    let s:wl_jump_time = reltime()
    call cursor(a:lnum, 1)
    silent! call WinListJump()
endfunction

let s:wl_click_time = []
let s:wl_click_line = -1
let s:wl_click_count = 0
let s:wl_click_retry = 0

function! s:WinListClickRecord(lnum) abort
    let l:lnum = s:WinListEntryLine(a:lnum)
    if l:lnum <= 0
        return
    endif

    let l:ms = get(g:, 'winlist_dblclick_ms', 1200)
    let s:wl_click_count += 1

    if !empty(s:wl_click_time) && l:lnum == s:wl_click_line
        \ && reltimefloat(reltime(s:wl_click_time)) * 1000.0 <= l:ms
        let s:wl_click_time = []
        let s:wl_click_line = -1
        call s:WinListJumpEntry(l:lnum)
        return
    endif

    let s:wl_click_time = reltime()
    let s:wl_click_line = l:lnum
endfunction

function! s:WinListClickRetry(...) abort
    let s:wl_click_retry = 0
    if bufnr('%') != bufnr(WinListBufName())
        return
    endif
    if mode() =~# '^[iRvVsSt!]'
        return
    endif
    call s:WinListClickRecord(line('.'))
endfunction

function! s:WinListClick() abort
    let l:lnum = s:WinListEntryLine(line('.'))

    if l:lnum <= 0 && exists('*getmousepos')
        let l:mpos = getmousepos()
        if get(l:mpos, 'winid', 0) == win_getid() && get(l:mpos, 'line', 0) > 0
            let l:lnum = s:WinListEntryLine(l:mpos.line)
        endif
    endif

    if l:lnum > 0
        call s:WinListClickRecord(l:lnum)
        return
    endif

    " Cú click ĐẦU TIÊN vào panel: Vim xử lý mapping TRƯỚC khi chuyển cửa sổ
    " (và `getmousepos()` chỉ có từ Vim 8.1), nên lúc này con trỏ vẫn ở file
    " cũ -> chưa xác định được dòng entry. Thử lại sau 25ms, lúc panel đã là
    " buffer hiện tại, để ghi nhận cú click này.
    if s:wl_click_retry == 0
        let s:wl_click_retry = 1
        call timer_start(25, {-> s:WinListClickRetry()})
    endif
endfunction

function! WinListDiag() abort
    let l:map = maparg('<LeftMouse>', 'n')
    let l:dbl = maparg('<2-LeftMouse>', 'n')
    let l:res = s:WinListEntryLine(line('.'))
    echo 'filetype   : ' . &filetype
    echo 'bufname    : ' . bufname('%')
    echo '<LeftMouse>: ' . (l:map ==# '' ? '*** KHONG CO MAP ***' : l:map)
    echo '<2-Left>   : ' . (l:dbl ==# '' ? '*** KHONG CO MAP ***' : l:dbl)
    echo 'cursor line: ' . line('.') . '  -> entry line: ' . l:res
    echo 'line text  : [' . getline('.') . ']'
    echo 'hdr_tids   : ' . (empty(get(b:, 'winlist_hdr_tids', {})) ? '*** TRONG ***' : string(get(b:, 'winlist_hdr_tids', {})))
    echo 'dblclick ms: ' . get(g:, 'winlist_dblclick_ms', 1200)
    echo 'clicks     : ' . s:wl_click_count . ' last on line ' . s:wl_click_line

    let l:name  = s:WinListEntryName(l:res)
    let l:dir   = s:WinListEntryDir(l:res)
    let l:nr    = s:WinListBestBuffer(l:name, l:dir)
    echo 'entry name : [' . l:name . ']  dir: [' . l:dir . ']'
    echo 'best buffer: ' . l:nr . ' ' . (l:nr > 0 ? bufname(l:nr) : '')
    echo 'bufwinnr   : ' . (l:nr > 0 ? bufwinnr(l:nr) : -1)
    echo 'cur tab/buf: ' . tabpagenr() . '/' . bufnr('%')
endfunction
command! WinListDiag call WinListDiag()

function! s:WinListEntryName(lnum) abort
    let l:name = matchstr(getline(a:lnum), '^[> ]*\[\d\+\] \zs.*')
    " Dòng entry ĐANG ACTIVE được đệm space cho kín nền xanh -> phải cắt
    " đuôi, không thì fnamemodify(':t') trả 'b.c      ' và không khớp buffer.
    let l:name = substitute(l:name, '\s\+$', '', '')
    let l:name = substitute(l:name, '\s*\[+\]$', '', '')
    return l:name ==# '[No Name]' ? '' : l:name
endfunction

function! s:WinListEntryDir(lnum) abort
    " (v7.308) Heading thư mục nằm PHÍA TRÊN entry (gom nhóm theo thư mục):
    " lùi lên tìm dòng heading thư mục gần nhất, dừng ở header tab.
    let l:n = a:lnum - 1
    while l:n > 0
        let l:s = getline(l:n)
        if l:s =~# '^=== Tab '
            return ''
        endif
        if l:s =~# '^[…\/~]'
            return substitute(l:s, '\s\+$', '', '')
        endif
        let l:n -= 1
    endwhile
    return ''
endfunction

function! s:WinListBestBuffer(name, dir) abort
    if a:name ==# ''
        return -1
    endif

    let l:tail = substitute(a:dir, '^…/*', '', '')
    " (v7.308) "~" trong regex Vim là chuỗi thay thế trước đó -> phải escape
    " \~ mới là ký tự tilde; thiếu escape gây E33 khi chưa có :s nào.
    if l:tail =~# '^\~/' 
        let l:tail = expand('~') . l:tail[1:]
    endif
    let l:tail = substitute(l:tail, '/\+$', '', '')

    let l:best  = -1
    let l:score_best = 0
    for l:nr in range(1, bufnr('$'))
        if !bufloaded(l:nr)
            continue
        endif
        let l:nm = bufname(l:nr)
        if l:nm ==# '' || fnamemodify(l:nm, ':t') !=# a:name
            continue
        endif
        let l:score = 1
        if l:tail !=# '' && stridx(fnamemodify(l:nm, ':p'), l:tail) >= 0
            let l:score = 2
        endif
        if l:score > l:score_best
            let l:score_best = l:score
            let l:best = l:nr
        endif
    endfor

    return l:best
endfunction

function! s:WinListWindowInTab(nr, display_idx) abort
    let l:count = 0
    let l:fallback = -1
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn)
            continue
        endif
        " (v7.308) WinList chỉ liệt kê FILE (không hiện terminal) -> đếm số thứ tự
        " trên panel cũng bỏ qua cửa sổ terminal để display_idx khớp cửa sổ đích.
        if getbufvar(l:bn, '&buftype') ==# 'terminal'
            continue
        endif
        let l:count += 1
        if l:bn != a:nr
            continue
        endif
        if l:fallback == -1
            let l:fallback = l:i
        endif
        if a:display_idx <= 0 || l:count == a:display_idx
            return l:i
        endif
    endfor
    return l:fallback
endfunction

let s:wl_last_target_buf = -1

function! s:WinListGoWindow(nr, prefer_tab, display_idx) abort
    " (v7.309) WinList phẳng (không header tab) -> tìm cửa sổ chứa buffer a:nr ở
    " tab hiện tại trước, rồi prefer_tab (nếu có), rồi quét mọi tab còn lại.
    let s:wl_last_target_buf = a:nr
    let l:curtab = tabpagenr()
    let l:tabs = []
    if a:prefer_tab > 0 && a:prefer_tab <= tabpagenr('$') && a:prefer_tab != l:curtab
        call add(l:tabs, a:prefer_tab)
    endif
    call add(l:tabs, l:curtab)
    for l:t in range(1, tabpagenr('$'))
        if index(l:tabs, l:t) < 0
            call add(l:tabs, l:t)
        endif
    endfor

    for l:t in l:tabs
        if l:t != tabpagenr()
            execute 'noautocmd tabnext ' . l:t
        endif
        let l:w = s:WinListWindowInTab(a:nr, a:display_idx)
        if l:w != -1
            execute l:w . 'wincmd w'
            " (v7.345) `noautocmd tabnext` ở trên NUỐT luôn TabEnter -> WinListOnTabEnter
            " không chạy -> tab đích đang ON mặc định mà chưa từng mở panel (tab mở nền,
            " tab dựng lại từ session...) thì KHÔNG có WinList. Hẹn EnsureWinListInTab
            " y như TabEnter; nó thấy s:wl_quiet_until nên tự hoãn 500ms cho cú nhảy
            " khỏi bị `topleft split` chen ngang.
            if tabpagenr() != l:curtab
                let l:tgt = tabpagenr()
                call timer_start(20, {-> s:EnsureWinListInTab(l:tgt)})
            endif
            return 1
        endif
    endfor
    let s:wl_last_target_buf = -1
    return 0
endfunction

function! s:WinListFocusEntry(name, dir, prefer_tab, display_idx) abort
    let l:nr = s:WinListBestBuffer(a:name, a:dir)
    if l:nr == -1
        return 0
    endif
    return s:WinListGoWindow(l:nr, a:prefer_tab, a:display_idx)
endfunction

function! s:WinListGoQuiet() abort
    let s:wl_quiet_until   = reltime()
    let s:wl_reassert_left = 4
    if s:wl_after_jump_timer != -1
        call timer_stop(s:wl_after_jump_timer)
    endif
    let s:wl_after_jump_timer = timer_start(150, {-> s:WinListReassertTick()})
endfunction

" Sau cú nhảy, bám lại buffer đích vài nhịp (~750ms). Việc dựng panel ở tab
" đích (topleft split, có thể do TabEnter/EnsureWinListInTab hẹn giờ) chen
" vào giữa nên cửa sổ hiện tại có thể bị đổi sang file khác — nhịp này kéo
" con trỏ về đúng file đích, rồi mới dựng lại panel.
function! s:WinListReassertTick(...) abort
    let s:wl_after_jump_timer = -1
    if s:wl_reassert_left <= 0
        return
    endif
    let s:wl_reassert_left -= 1

    if s:wl_last_target_buf > 0 && mode() !~# '^[iRvVsSt!]'
        let l:w = bufwinnr(s:wl_last_target_buf)
        if l:w != -1 && bufnr('%') != s:wl_last_target_buf
            execute 'noautocmd ' . l:w . 'wincmd w'
        endif
    endif

    if s:wl_reassert_left > 0
        let s:wl_after_jump_timer = timer_start(200, {-> s:WinListReassertTick()})
    else
        let s:wl_quiet_until = []
        silent! call WinListRefreshAllTabs()
    endif
endfunction

function! WinListJump() abort
    " (v7.309) WinList phẳng, gom theo thư mục: entry cho tên file, heading thư
    " mục phía trên cho đường dẫn; tìm buffer theo tên+đường dẫn rồi quét mọi
    " tab/cửa sổ để nhảy đúng chỗ.
    let l:line = getline('.')
    if l:line !~# '^[> ]*\[\d\+\] '
        return
    endif
    if s:WinListFocusEntry(s:WinListEntryName(line('.')),
        \ s:WinListEntryDir(line('.')), -1, 0)
        " Không dựng lại panel ngay: giữ yên 0.8s để cú nhảy không bị lag
        " (trên NFS, WinListRefreshAllTabs rất đắt).
        call s:WinListGoQuiet()
        return
    endif
    echo 'WinList: file not found'
endfunction

function! WinListOpen() abort
    silent! call CombinedPanelOpen()
endfunction

function! WinListClose() abort
    silent! call CombinedPanelClose()
endfunction

function! WinListToggle() abort
    silent! call CombinedPanelToggle()
endfunction

function! WinListOpenInAllTabs() abort
    let l:cur = tabpagenr()
    tabdo silent! call CombinedPanelOpen()
    execute 'tabnext ' . l:cur
endfunction

function! WinListOnTabLeave() abort
    " (v7.305) Tab rời đi mà cờ vẫn ON nhưng panel đã bị đóng tay (:q/:close/:only)
    " -> đồng bộ OFF để lần quay lại tab không tự dựng panel.
    " (v7.311) CHỈ làm vậy khi panel ĐÃ TỪNG mở trong tab (`t:winlist_opened`) và
    " trạng thái tab được set TƯỜNG MINH = 1. Trước đây tab mặc định-ON (chưa kịp
    " mở panel, vd. tab mới tạo rồi chuyển đi ngay khi mở nhiều tab -p, NERDTree T,
    " session restore) bị TabLeave đặt thành 0 -> WinList vĩnh viễn không mở lại.
    let l:t = tabpagenr()
    if gettabvar(l:t, 'winlist_on', -1) == 1
        \ && gettabvar(l:t, 'winlist_opened', 0) == 1
        \ && !WinListIsOpen()
        call s:WinListTabSet(0, l:t)
    endif
endfunction

function! WinListOnTabEnter() abort
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if get(g:, 'winlist_always', 0)
        " Chế độ cũ (g:winlist_always = 1): tab nào cũng tự mở panel
        call timer_start(20, {-> s:EnsureWinListInTab(tabpagenr())})
        return
    endif
    " (v7.305) Mặc định: CHỈ dựng lại nếu TAB NÀY đang được người dùng toggle ON.
    " Tab OFF (kể cả tab mới) không bị tính năng khác tự bật WinList.
    if s:WinListTabState(tabpagenr())
        call timer_start(20, {-> s:EnsureWinListInTab(tabpagenr())})
    endif
endfunction

function! s:EnsureWinListInTab(tabnr) abort
    if tabpagenr() != a:tabnr        | return | endif
    if get(g:, 'netrw_expanding', 0) | return | endif
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if !get(g:, 'winlist_always', 0) && !s:WinListTabState(a:tabnr)
        return
    endif

    " Vừa nhảy file sang một tab CHƯA có panel: HOÃN việc dựng panel. Dựng
    " ngay lúc này thì `topleft split` chen vào đúng lúc cửa sổ đích vừa
    " được chọn -> tranh chấp, con trỏ có lúc dừng ở file khác.
    if !empty(s:wl_quiet_until)
        \ && reltimefloat(reltime(s:wl_quiet_until)) < 0.5
        call timer_start(500, {-> s:EnsureWinListInTab(a:tabnr)})
        return
    endif

    if WinListIsOpen()
        silent! call WinListRefreshAllTabs()
    else
        silent! call CombinedPanelOpen()
    endif
endfunction

function! WinListOnTabNew() abort
    " (v7.306) Tab MỚI: WinList mặc định theo g:winlist_default_on (1 = ON như cũ;
    " đặt 0 để tab mới bắt đầu đóng như v7.305).
    call s:WinListTabSet(get(g:, 'winlist_default_on', 1), tabpagenr())
    call settabvar(tabpagenr(), 'winlist_opened', 0)
endfunction

let s:wl_both_last = reltime()

function! s:RefreshPanelsSoon() abort
    if g:winlist_opening || g:panel_opening || g:netrw_expanding
        return
    endif
    if mode() =~# '^[iRvVsSt!]'
        return
    endif
    " chỉ khi con trỏ đang ở cửa sổ NỘI DUNG
    if WinListIsSpecial() || WinListIsNERDTree()
        return
    endif
    if reltimefloat(reltime(s:wl_both_last)) < 0.3
        return
    endif
    let s:wl_both_last = reltime()

    silent! call WinListRefreshSoon()

    " Vào cửa sổ code = "chốt" lại layout: trả 2 panel về cỡ cấu hình
    " (WinList = g:winlist_width, NERDTree = g:NERDTreeWinSize). Trong lúc con
    " trỏ còn ở panel thì KHÔNG đụng, nên kéo vạch chia vẫn giữ nguyên.
    silent! call WinListFixWidth()
    silent! call SyncNERDTreeWidth()

    if exists(':NERDTreeRefreshRoot')
        let l:cur = winnr()
        for l:i in range(1, winnr('$'))
            if WinListIsNERDTree(winbufnr(l:i))
                execute 'noautocmd ' . l:i . 'wincmd w'
                silent! NERDTreeRefreshRoot
                execute 'noautocmd ' . l:cur . 'wincmd w'
                break
            endif
        endfor
    endif
endfunction

augroup WinListAuto
    autocmd!
    autocmd BufWritePost * silent! call WinListRefreshSoon()
    autocmd BufReadPost  * silent! call WinListRefreshSoon()
    autocmd BufAdd       * silent! call WinListRefreshSoon()
    autocmd BufDelete    * silent! call WinListRefreshSoon()
    autocmd BufWipeout   * silent! call WinListRefreshSoon()
    " Đổi TRẠNG THÁI file (sửa, undo, ghi) -> cập nhật panel ngay (120ms),
    " không đợi tới lần WinEnter/BufWritePost kế tiếp.
    autocmd TextChanged,TextChangedI * silent! call s:WinListStatusSoon()
    autocmd InsertLeave * silent! call s:WinListStatusSoon()

    autocmd WinEnter * silent! call WinListCheckAutoCloseTab()
    autocmd WinEnter * silent! call WinListRefreshSoon()
    autocmd BufEnter * silent! call WinListRefreshSoon()
" (v7.339) Chống rò statusline WinList sang cửa sổ code (ảnh 57: statusbar
" code window hiện [winlist] 5 files 4 tabs): nếu cửa sổ/buffer không phải
" winlist mà &l:statusline còn dính WinListStatusLine thì xoá về statusline
" toàn cục.
function! s:HaozFixLeakedWinListStatus() abort
    if &filetype !=# 'winlist' && &l:statusline =~# 'WinListStatusLine'
        setlocal statusline=
    endif
endfunction
autocmd WinEnter,BufEnter,TabEnter * silent! call s:HaozFixLeakedWinListStatus()
    " Con trỏ sang CỬA SỔ CODE -> refresh CẢ WinList VÀ NERDTree (gộp, tối đa
    " 1 lần/300ms). Đứng ở panel thì bỏ qua nên kéo vạch chia không bị chen.
    autocmd WinEnter,BufEnter * silent! call s:RefreshPanelsSoon()

    autocmd TabEnter * silent! call WinListApplyStatusLine()

    autocmd TabLeave * silent! call WinListOnTabLeave()
    autocmd TabEnter * silent! call WinListOnTabEnter()
    autocmd TabNew   * silent! call WinListOnTabNew()

    autocmd VimResized * silent! call WinListRefreshSoon()
augroup END

" (v7.344) TỰ CHỮA BUFFER CODE TỪNG BỊ WINLIST LÀM BẨN (ảnh 60/61): nếu buffer
" file bình thường lỡ bị set `nomodifiable` hoặc bị WinListApplySyntax() cũ
" chạy lên (b:winlist_syntax_done / b:current_syntax='winlist') thì bật lại
" modifiable + nạp lại syntax đúng filetype + reset indent line.
function! s:HaozHealCodeBuf() abort
    if &buftype !=# ''
        return
    endif
    if &filetype ==# 'winlist' || &filetype ==# 'termList'
        return
    endif
    let l:fixed = 0
    let l:bad = get(b:, 'winlist_syntax_done', 0)
        \ || get(b:, 'current_syntax', '') ==# 'winlist'
    if !&modifiable
        setlocal modifiable
        let l:fixed = 1
    endif
    if l:bad
        unlet! b:winlist_syntax_done
        let l:syn = &l:syntax !=# '' ? &l:syntax : &l:filetype
        if l:syn !=# '' && l:syn !=# 'winlist'
            silent! syntax clear
            unlet! b:current_syntax
            setlocal syntax=
            let &l:syntax = l:syn
        endif
        let l:fixed = 1
    endif
    if l:fixed && exists(':IndentLinesReset') == 2
        silent! IndentLinesReset
    endif
endfunction
augroup HaozHealCodeBuf
    autocmd!
    autocmd BufEnter,WinEnter,FileType,BufWinEnter,CursorHold *
        \ silent! call s:HaozHealCodeBuf()
augroup END

augroup WinListStartup
    autocmd!
    autocmd VimEnter * call timer_start(60, {-> s:StartupWinList()})
augroup END

function! s:StartupWinList() abort
    if !get(g:, 'winlist_enabled', 1) | return | endif
    if !get(g:, 'winlist_always', 0) && !s:WinListTabState() | return | endif
    if get(g:, 'netrw_expanding', 0)  | return | endif
    if WinListIsOpen()                | return | endif

    " (v7.306) KHÔNG tự mở thư mục hiện tại (edit dir -> NERDTree/netrw) khi gvim
    " mở không có file nữa: trước đây dòng đó làm cửa sổ thành NERDTree đặc biệt
    " nên CombinedPanelOpen không có cửa sổ nội dung để bám (panel không mở).
    silent! call CombinedPanelOpen()
endfunction

nnoremap <silent> wl :call WinListToggle()<CR>

noremap <silent> <C-b> :call NERDTreePanelToggle()<CR>

nnoremap <silent> <leader>w  :call WinListToggle()<CR>
nnoremap <silent> <leader>W  :call WinListFixWidth()<CR>
nnoremap <silent> <leader>wa :call WinListOpenInAllTabs()<CR>
nnoremap <silent> <leader>wh :call WinListFixPanelHeights()<CR>

command! WinList        call WinListOpen()
command! WinListClose   call WinListClose()
command! WinListFix     call WinListFixWidth()
command! WinListRefresh call WinListRefreshAllTabs()
command! WinListAllTabs call WinListOpenInAllTabs()
command! WinListFixH    call WinListFixPanelHeights()

let g:splitexpand_active  = 0
let g:splitexpand_timer   = 0
let g:splitexpand_pending = 0

function! SplitExpandCurrentWin() abort
    let l:total       = winnr('$')
    let l:cur         = winnr()
    let l:avail_width = &columns

    let l:wl_wnr = bufwinnr(WinListBufName())
    if l:wl_wnr != -1
        let l:avail_width -= winwidth(l:wl_wnr) + 1
    endif
    for l:i in range(1, l:total)
        if WinListIsNERDTree(winbufnr(l:i))
            let l:avail_width -= winwidth(l:i) + 1
        endif
    endfor

    let l:normal_wins = []
    for l:i in range(1, l:total)
        let l:bn = winbufnr(l:i)
        if !WinListIsSpecial(l:bn) && !WinListIsNERDTree(l:bn)
            call add(l:normal_wins, l:i)
        endif
    endfor

    if len(l:normal_wins) <= 1
        return
    endif

    if l:wl_wnr != -1
        call setwinvar(l:wl_wnr, '&winfixwidth', 1)
    endif
    for l:i in range(1, l:total)
        if WinListIsNERDTree(winbufnr(l:i))
            call setwinvar(l:i, '&winfixwidth', 1)
        endif
    endfor

    let l:min_w  = 1
    let l:main_w = l:avail_width - (len(l:normal_wins) - 1) * (l:min_w + 1)
    if l:main_w < 1
        let l:main_w = 1
    endif

    " Nhớ option hiển thị của các cửa sổ bị co để khôi phục khi Enter-Enter
    let g:splitexpand_saved = {}

    " Thu các cửa sổ KHÁC về 1 cột TRƯỚC, rồi mới giãn cửa sổ hiện tại —
    " làm ngược lại thì mỗi lệnh `vertical resize` sau đó lại chia bớt phần
    " vừa giãn cho các cửa sổ còn lại.
    let g:splitexpand_saved = {}
    for l:i in l:normal_wins
        if l:i == l:cur
            continue
        endif
        call setwinvar(l:i, '&winfixwidth', 0)
        execute 'noautocmd ' . l:i . 'wincmd w'
        let l:bn = bufnr('%')
        let g:splitexpand_saved[l:bn] = [
            \ getwinvar(l:i, '&number'),
            \ getwinvar(l:i, '&relativenumber'),
            \ getwinvar(l:i, '&signcolumn'),
            \ getwinvar(l:i, '&foldcolumn'),
            \ ]
        setlocal nonumber norelativenumber signcolumn=no foldcolumn=0
        execute 'vertical resize ' . l:min_w
    endfor
    if l:cur >= 1 && l:cur <= winnr('$')
        call setwinvar(l:cur, '&winfixwidth', 0)
        execute 'noautocmd ' . l:cur . 'wincmd w'
        execute 'vertical resize ' . l:main_w
    endif

    execute 'noautocmd ' . l:cur . 'wincmd w'
    let g:splitexpand_active = 1
endfunction

function! SplitExpandRestore() abort
    let l:total  = winnr('$')
    let l:cur    = winnr()
    let l:wl_wnr = bufwinnr(WinListBufName())

    for l:i in range(1, l:total)
        call setwinvar(l:i, '&winfixwidth', 0)
    endfor

    " trả lại number / relativenumber / signcolumn / foldcolumn đã tắt khi co
    for l:bn in keys(get(g:, 'splitexpand_saved', {}))
        let l:o = g:splitexpand_saved[l:bn]
        let l:w = bufwinnr(str2nr(l:bn))
        if l:w == -1
            continue
        endif
        call setwinvar(l:w, '&number', l:o[0])
        call setwinvar(l:w, '&relativenumber', l:o[1])
        call setwinvar(l:w, '&signcolumn', l:o[2])
        call setwinvar(l:w, '&foldcolumn', l:o[3])
    endfor
    let g:splitexpand_saved = {}

    if l:wl_wnr != -1
        execute 'noautocmd ' . l:wl_wnr . 'wincmd w'
        execute 'vertical resize ' . s:PanelWidth()
        call setwinvar(l:wl_wnr, '&winfixwidth', 1)
    endif

    execute 'noautocmd ' . l:cur . 'wincmd w'
    silent! execute 'wincmd ='

    if l:wl_wnr != -1
        silent! call WinListFixWidth()
    endif

    let g:splitexpand_active = 0
endfunction

" PHÓNG TO = Ctrl-Enter, và CHỈ phóng to (không thu về, không toggle).
function! SplitExpandCtrlEnter() abort
    silent! call SplitExpandCurrentWin()
endfunction

" CĂN ĐỀU = Enter 2 lần trong 350ms, và CHỈ căn đều. Đang phóng to thì đây
" cũng là đường thu về: trả lại number/signcolumn đã tắt + `wincmd =`.
function! SplitExpandEqualize() abort
    if g:splitexpand_active
        silent! call SplitExpandRestore()
        return
    endif
    silent! execute 'wincmd ='
    silent! call WinListFixWidth()
    silent! call SyncNERDTreeWidth()
    " vùng terminal: panel + cửa sổ terminal quay về cao BẰNG NHAU = 1/4 màn hình
    " (v7.295) `Enter` `Enter` = CĂN ĐỀU THẬT -> xoá cỡ đã NHỚ trước, không thì
    " `s:TermAreaFixHeights()` trả về cỡ bạn kéo tay chứ không phải 1/4
    let s:term_area_h  = -1
    let s:term_panel_w = -1
    silent! call s:TermAreaFixHeights()
endfunction

function! SplitExpandHandleEnter() abort
    if g:splitexpand_pending
        if g:splitexpand_timer != 0
            silent! call timer_stop(g:splitexpand_timer)
            let g:splitexpand_timer = 0
        endif
        let g:splitexpand_pending = 0
        silent! call SplitExpandEqualize()
    else
        let g:splitexpand_pending = 1
        let g:splitexpand_timer   = timer_start(350, {-> s:SplitExpandTimeout()})
    endif
endfunction

function! s:SplitExpandTimeout() abort
    let g:splitexpand_pending = 0
    let g:splitexpand_timer   = 0
endfunction

function! s:SplitExpandCheckStillValid() abort
    let l:normal_wins = 0
    for l:i in range(1, winnr('$'))
        let l:bn = winbufnr(l:i)
        if !WinListIsSpecial(l:bn) && !WinListIsNERDTree(l:bn)
            let l:normal_wins += 1
        endif
    endfor
    if l:normal_wins <= 1
        let g:splitexpand_active = 0
    endif
endfunction

augroup SplitExpandReset
    autocmd!
    " (bỏ hook cũ: với cách `tab split` thì tab phóng to chỉ có 1 cửa sổ, hook
    " đó sẽ tự tắt cờ ngay -> bấm Ctrl-Enter lần 2 lại mở thêm tab mới)
    autocmd BufWinLeave * let g:splitexpand_active = 0
augroup END

nnoremap <silent> <CR>   :call SplitExpandHandleEnter()<CR>
nnoremap <silent> <C-CR> :call SplitExpandCtrlEnter()<CR>

function! s:HasNetrwWindow() abort
    for l:i in range(1, winnr('$'))
        if getbufvar(winbufnr(l:i), '&filetype') ==# 'netrw'
            return 1
        endif
    endfor
    return 0
endfunction

function! s:IsNetrwBuffer() abort
    return &filetype ==# 'netrw' || bufname('%') =~# '^netrw'
endfunction

function! s:NetrwBack() abort
    let l:bn   = get(g:, 'netrw_back_buf', -1)
    let l:path = get(g:, 'netrw_back_path', '')

    if l:bn > 0 && bufexists(l:bn) && l:bn != bufnr('%')
        silent! execute 'buffer ' . l:bn
        return
    endif

    if l:path !=# '' && filereadable(l:path)
        silent! execute 'edit ' . fnameescape(l:path)
        return
    endif

    let l:alt = bufnr('#')
    if l:alt > 0 && bufexists(l:alt) && getbufvar(l:alt, '&filetype') !=# 'netrw'
        silent! execute 'buffer ' . l:alt
        return
    endif

    echo 'Ctrl-O: no previous buffer to return to.'
endfunction

function! SmartCtrlO() abort
    if s:IsNetrwBuffer()
        silent! call s:NetrwBack()
        return
    endif

    if !exists(':Explore')
        echo ':Explore (netrw) not available - cannot open explorer.'
        return
    endif

    if get(g:, 'netrw_explore_active', 0) && !s:HasNetrwWindow()
        let g:netrw_explore_active = 0
        let g:netrw_expanding      = 0
    endif

    let g:netrw_back_buf  = bufnr('%')
    let g:netrw_back_path = expand('%:p')

    let g:netrw_expanding      = 1
    let g:netrw_explore_active = 1

    silent! execute 'Explore'
endfunction

function! SmartCtrlORestore() abort
    if !get(g:, 'netrw_explore_active', 0) | return | endif
    let g:netrw_explore_active = 0
    let g:netrw_expanding      = 0
endfunction

augroup NetrwExpandRestore
    autocmd!
    autocmd BufLeave    * if &filetype ==# 'netrw' | call SmartCtrlORestore() | endif
    autocmd BufWinLeave * if &filetype ==# 'netrw' | call SmartCtrlORestore() | endif
augroup END

noremap <silent> <C-o> :call SmartCtrlO()<CR>

function! s:DefineEAsEdit() abort
    silent! delcommand E
    command! -nargs=? -bang -complete=file E edit<bang> <args>
endfunction

augroup ForceEAsEdit
    autocmd!
    autocmd VimEnter * call s:DefineEAsEdit()
augroup END

silent! call s:DefineEAsEdit()

if !exists('g:closed_file_stack')
    let g:closed_file_stack = []
endif

" Bộ đếm thứ tự đóng: mỗi lần đóng file/tab tăng 1. Nhờ nó mà Ctrl-Shift-T
" biết cái nào vừa đóng sau cùng để khôi phục đúng thứ tự (LIFO thật sự),
" thay vì "hễ có tab trong stack là ưu tiên tab".
if !exists('g:closed_seq')
    let g:closed_seq = 0
endif

let g:closed_file_stack_max = 20

function! s:ClosedEntryPath(e) abort
    return type(a:e) == type({}) ? get(a:e, 'path', '') : a:e
endfunction

function! s:ContentWinOrdinal(bn) abort
    let l:c = 0
    for l:i in range(1, winnr('$'))
        if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
            let l:c += 1
            if winbufnr(l:i) == a:bn
                return l:c
            endif
        endif
    endfor
    return 0
endfunction

function! s:ContentWinNr(n) abort
    let l:c = 0
    for l:i in range(1, winnr('$'))
        if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
            let l:c += 1
            if l:c == a:n | return l:i | endif
        endif
    endfor
    return 0
endfunction

function! ClosedFileStackPush() abort
    let l:name = expand('%:p')
    let l:bt   = &buftype

    if l:name ==# ''               | return | endif
    if l:bt   !=# ''               | return | endif
    if l:name =~# 'NERD_tree'      | return | endif
    if l:name =~# '__WindowList__' | return | endif
    if !filereadable(l:name)       | return | endif

    let l:tabidx = tabpagenr()
    let l:ord    = s:ContentWinOrdinal(bufnr('%'))

    let g:closed_seq += 1
    let l:entry = {
        \ 'path':   l:name,
        \ 'tabid':  WinListGetTabID(),
        \ 'tabidx': l:tabidx,
        \ 'ord':    l:ord,
        \ 'w':      winwidth(0),
        \ 'seq':    g:closed_seq,
        \ }

    call filter(g:closed_file_stack,
        \ 'type(v:val) == type({})'
        \ . ' ? (v:val.path !=# l:name'
        \ . '    && !(get(v:val, "tabidx", -1) == l:tabidx'
        \ . '         && get(v:val, "ord", -1) == l:ord))'
        \ . ' : v:val !=# l:name')
    call insert(g:closed_file_stack, l:entry, 0)

    if len(g:closed_file_stack) > g:closed_file_stack_max
        let g:closed_file_stack = g:closed_file_stack[:g:closed_file_stack_max - 1]
    endif
endfunction

function! ReopenLastClosedFile() abort
    if empty(g:closed_file_stack)
        echo 'No recently closed files.'
        return 0
    endif

    let l:entry = remove(g:closed_file_stack, 0)
    let l:path  = s:ClosedEntryPath(l:entry)

    if l:path ==# '' || !filereadable(l:path)
        echo 'File no longer readable: ' . l:path
        return 0
    endif

    let l:is_dict = type(l:entry) == type({})
    let l:tabid   = l:is_dict ? get(l:entry, 'tabid',  '') : ''
    let l:tabidx  = l:is_dict ? get(l:entry, 'tabidx', 0)  : 0
    let l:ord     = l:is_dict ? get(l:entry, 'ord',    0)  : 0
    let l:width   = l:is_dict ? get(l:entry, 'w',      0)  : 0

    if get(g:, 'tab_restore_debug', 0)
        echo printf('FILE RESTORE: %s tabid=%s tabidx=%d ord=%d w=%d',
            \ fnamemodify(l:path, ':t'), l:tabid, l:tabidx, l:ord, l:width)
    endif

    let l:tab = l:tabid ==# '' ? -1 : WinListFindTabByID(l:tabid)

    if l:tab == -1 && !empty(get(g:, 'last_restored_tab', {}))
        let l:lrt = g:last_restored_tab
        if get(l:lrt, 'index', -1) == l:tabidx
            \ && get(l:lrt, 'tabnr', 0) >= 1
            \ && get(l:lrt, 'tabnr', 0) <= tabpagenr('$')
            let l:tab = l:lrt.tabnr
            let g:last_restored_tab = {}
        endif
    endif

    call s:RestoreLog(printf('POP-WIN %s tabidx=%d ord=%d -> tab %d',
        \ fnamemodify(l:path, ':t'), l:tabidx, l:ord, l:tab))

    if l:tab == -1 && l:tabidx > 0
        let l:n_before = tabpagenr('$')
        silent! execute 'tabnew'
        if tabpagenr('$') == l:n_before + 1
            silent! execute 'edit ' . fnameescape(l:path)

            let g:last_restored_tab = {'tabnr': tabpagenr(), 'index': l:tabidx}

            " (v7.305) KHÔNG tự mở WinList khi dựng lại tab (tab mới mặc định đóng)

            let l:target = max([0, min([l:tabidx - 1, tabpagenr('$') - 1])])
            silent! execute 'tabmove ' . l:target

            if l:width > 0 && winwidth(0) != l:width
                silent! execute 'vertical resize ' . l:width
            endif

            silent! call WinListRefreshAllTabs()
            echo printf('Ctrl-Shift-T: rebuilding tab %d with %s',
                \ tabpagenr(), fnamemodify(l:path, ':t'))
            return 1
        endif
    elseif l:tab != -1 && l:tab != tabpagenr()
        silent! execute 'tabnext ' . l:tab
    endif

    let l:n_wins = 0
    for l:i in range(1, winnr('$'))
        if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
            let l:n_wins += 1
        endif
    endfor

    let l:anchor = s:ContentWinNr(max([1, l:ord - 1]))
    if l:anchor == 0
        let l:anchor = s:ContentWinNr(l:n_wins)
    endif

    if l:anchor == 0
        silent! execute 'edit ' . fnameescape(l:path)
    else
        execute 'noautocmd ' . l:anchor . 'wincmd w'
        if l:ord <= 1
            silent! execute 'leftabove vsplit ' . fnameescape(l:path)
        else
            silent! execute 'rightbelow vsplit ' . fnameescape(l:path)
        endif
    endif

    if l:width > 0 && winwidth(0) != l:width
        silent! execute 'vertical resize ' . l:width
    endif

    silent! call WinListRefreshAllTabs()
    echo printf('Ctrl-Shift-T: %s -> tab %d, position %d, width %d',
        \ fnamemodify(l:path, ':t'), tabpagenr(), l:ord, winwidth(0))
    return 1
endfunction

function! SmartClose() abort
    silent! call ClosedFileStackPush()
    quit
endfunction

noremap <silent> <C-w> :call SmartClose()<CR>

nnoremap <silent> <C-S-t> :call ReopenLastClosed()<CR>
inoremap <silent> <C-S-t> <Esc>:call ReopenLastClosed()<CR>

if !exists('g:closed_tab_stack')
    let g:closed_tab_stack = []
endif
if !exists('g:tab_layout_cache')
    let g:tab_layout_cache = {}
endif

let g:closed_tab_stack_max = 10

let g:tab_snapshot_last = reltime()

if !exists('g:restore_log')
    let g:restore_log = []
endif

if !exists('g:last_restored_tab')
    let g:last_restored_tab = {}
endif

function! s:RestoreLog(msg) abort
    call add(g:restore_log, strftime('%H:%M:%S') . '  ' . a:msg)
    while len(g:restore_log) > 40
        call remove(g:restore_log, 0)
    endwhile
endfunction

function! ClosedInfo() abort
    echomsg '── closed_tab_stack (newest first) ──'
    if empty(g:closed_tab_stack)
        echomsg '  (empty)'
    else
        let l:i = 0
        for l:s in g:closed_tab_stack
            let l:i += 1
            echomsg printf('  %d) tab %d  tid=%s  dir=%s  active=%d  wins=%s',
                \ l:i, get(l:s, 'index', -1), get(l:s, 'tid', '?'),
                \ get(l:s, 'dir', '?'), get(l:s, 'active', 0),
                \ string(map(copy(get(l:s, 'wins', [])),
                \            'fnamemodify(v:val.path, ":t")')))
        endfor
    endif
    echomsg '── closed_file_stack (newest first) ──'
    if empty(g:closed_file_stack)
        echomsg '  (empty)'
    else
        let l:i = 0
        for l:e in g:closed_file_stack
            let l:i += 1
            if type(l:e) == type({})
                echomsg printf('  %d) %s  tabid=%s  tabidx=%d  ord=%d  w=%d',
                    \ l:i, fnamemodify(get(l:e, 'path', ''), ':t'),
                    \ get(l:e, 'tabid', ''), get(l:e, 'tabidx', 0),
                    \ get(l:e, 'ord', 0), get(l:e, 'w', 0))
            else
                echomsg printf('  %d) %s  (legacy entry)', l:i, l:e)
            endif
        endfor
    endif
    echomsg '── open tabs / Tab-ID ──'
    for l:t in range(1, tabpagenr('$'))
        echomsg printf('  tab %d  tid=%s  wins=%s', l:t,
            \ gettabvar(l:t, 'winlist_tab_id', '?'),
            \ string(map(copy(tabpagebuflist(l:t)), 'fnamemodify(bufname(v:val), ":t")')))
    endfor
    echomsg '── restore_log (old -> new) ──'
    if empty(g:restore_log)
        echomsg '  (empty)'
    else
        for l:m in g:restore_log
            echomsg '  ' . l:m
        endfor
    endif
endfunction
command! ClosedInfo call ClosedInfo()

function! s:CollectLayoutLeaves(node, out) abort
    " winlayout() trả DẠNG LỒNG: ['leaf', id] | ['row', [con, con...]] |
    " ['col', [con, con...]] — các con nằm trong MỘT list ở node[1].
    " (Bản cũ duyệt 'for child in node[1:]' nên gặp đúng list con -> so sánh
    " List với 'leaf' nổ E691 trên Vim mới và bỏ sót cửa sổ khi chia nhánh.)
    if type(a:node) != type([]) || empty(a:node) | return | endif
    if type(a:node[0]) == type('') && a:node[0] ==# 'leaf'
        call add(a:out, a:node[1])
        return
    endif
    for l:child in a:node[1:]
        if type(l:child) == type([])
            for l:c in l:child
                call s:CollectLayoutLeaves(l:c, a:out)
            endfor
        endif
    endfor
endfunction

function! s:PruneLayout(node) abort
    if type(a:node) != type([]) || empty(a:node) | return [] | endif
    if type(a:node[0]) == type('') && a:node[0] ==# 'leaf'
        let l:bn = winbufnr(a:node[1])
        if l:bn <= 0 | return [] | endif
        if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn) | return [] | endif
        if WinListIsSpecial(l:bn) | return [] | endif
        if getbufvar(l:bn, '&buftype') ==# 'terminal' | return [] | endif
        return a:node
    endif

    let l:kids = []
    for l:child in a:node[1:]
        if type(l:child) == type([])
            for l:c in l:child
                let l:p = s:PruneLayout(l:c)
                if !empty(l:p)
                    call add(l:kids, l:p)
                endif
            endfor
        endif
    endfor

    if empty(l:kids)     | return []       | endif
    if len(l:kids) == 1  | return l:kids[0] | endif
    return [a:node[0]] + l:kids
endfunction

function! s:SnapshotTabLayout(tabnr) abort
    try
        call WinListEnsureTabID(a:tabnr)
        let l:tid = WinListGetTabID(a:tabnr)
        if l:tid ==# '' | return {} | endif

        let l:root = []
        let l:wids = []
        if exists('*winlayout')
            let l:root = winlayout(a:tabnr)
            call s:CollectLayoutLeaves(l:root, l:wids)
        endif

        let l:wins = []
        for l:wid in l:wids
            let l:bn = winbufnr(l:wid)
            if l:bn <= 0 | continue | endif
            if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn) | continue | endif
            if WinListIsSpecial(l:bn) | continue | endif
            " KHÔNG lưu TERMINAL (v7.238): session chỉ ghi FILE đang mở. Cửa sổ
            " terminal / panel termlist bị bỏ qua; tab chỉ có terminal thì
            " `empty(l:wins)` bên dưới sẽ bỏ luôn cả tab.
            if getbufvar(l:bn, '&buftype') ==# 'terminal' | continue | endif
            let l:name  = bufname(l:bn)
            let l:apath = l:name ==# '' ? '' : fnamemodify(l:name, ':p')
            call add(l:wins, {
                \ 'nr':   l:bn,
                \ 'path': l:apath,
                \ 'name': l:name ==# '' ? '[No Name]' : fnamemodify(l:name, ':t'),
                \ 'w':    winwidth(l:wid),
                \ 'h':    winheight(l:wid),
                \ })
        endfor

        if empty(l:wins)
            for l:bn in tabpagebuflist(a:tabnr)
                if l:bn <= 0 | continue | endif
                if WinListIsWinList(l:bn) || WinListIsNERDTree(l:bn) | continue | endif
                if WinListIsSpecial(l:bn) | continue | endif
                " KHÔNG lưu terminal (v7.238) — xem chú thích ở vòng lặp trên
                if getbufvar(l:bn, '&buftype') ==# 'terminal' | continue | endif
                let l:name  = bufname(l:bn)
                let l:apath = l:name ==# '' ? '' : fnamemodify(l:name, ':p')
                call add(l:wins, {
                    \ 'nr':   l:bn,
                    \ 'path': l:apath,
                    \ 'name': l:name ==# '' ? '[No Name]' : fnamemodify(l:name, ':t'),
                    \ 'w':    0,
                    \ 'h':    0,
                    \ })
            endfor
        endif

        if empty(l:wins) | return {} | endif

        let l:dir = 'row'
        let l:pruned = empty(l:root) ? [] : s:PruneLayout(l:root)
        if type(l:pruned) == type([]) && !empty(l:pruned)
            if l:pruned[0] ==# 'col'
                let l:dir = 'col'
            endif
        endif

        let l:active_buf = (a:tabnr == tabpagenr())
            \ ? s:CurrentContentBuf()
            \ : get(g:winlist_last_active, a:tabnr, -1)

        let l:active = 0
        let l:i = 0
        for l:w in l:wins
            let l:i += 1
            if l:w.nr == l:active_buf
                let l:active = l:i
            endif
        endfor

        " Danh sách tab id nằm BÊN TRÁI tab này lúc đóng. Lúc khôi phục, vị trí
        " được tính bằng "đứng sau tab sống cuối cùng trong danh sách này", nhờ
        " vậy restore tab về đúng chỗ dù các tab khác đã đóng/mở xen kẽ.
        let l:left = []
        if a:tabnr > 1
            for l:t in range(1, a:tabnr - 1)
                call WinListEnsureTabID(l:t)
                let l:ltid = WinListGetTabID(l:t)
                if l:ltid !=# ''
                    call add(l:left, l:ltid)
                endif
            endfor
        endif

        return {
            \ 'index':  a:tabnr,
            \ 'tid':    l:tid,
            \ 'left':   l:left,
            \ 'wins':   l:wins,
            \ 'dir':    l:dir,
            \ 'active': l:active,
            \ 'seen':   localtime(),
            \ }
    catch
        return {}
    endtry
endfunction

function! s:PushClosedTab(snap) abort
    if empty(a:snap) || empty(get(a:snap, 'wins', [])) | return | endif

    let g:closed_seq += 1
    let a:snap.seq = g:closed_seq

    call s:RestoreLog(printf('PUSH-TAB index=%d tid=%s wins=%s',
        \ get(a:snap, 'index', -1), get(a:snap, 'tid', '<none>'),
        \ string(map(copy(a:snap.wins), 'fnamemodify(v:val.path, ":t")'))))

    if !empty(g:closed_tab_stack)
        let l:top = g:closed_tab_stack[0]
        if get(l:top, 'index', -1) == a:snap.index
            \ && map(copy(l:top.wins), 'v:val.nr') == map(copy(a:snap.wins), 'v:val.nr')
            return
        endif
    endif

    call insert(g:closed_tab_stack, a:snap, 0)
    if len(g:closed_tab_stack) > g:closed_tab_stack_max
        let g:closed_tab_stack = g:closed_tab_stack[: g:closed_tab_stack_max - 1]
    endif
endfunction

function! s:SnapshotAllTabLayouts(...) abort
    let l:force = a:0 > 0 && a:1
    if !l:force && reltimefloat(reltime(g:tab_snapshot_last)) < 0.2
        return
    endif
    let g:tab_snapshot_last = reltime()

    let l:live = {}
    for l:t in range(1, tabpagenr('$'))
        call WinListEnsureTabID(l:t)
        let l:tid = WinListGetTabID(l:t)
        let l:live[l:tid] = 1
        let l:snap = s:SnapshotTabLayout(l:t)
        if !empty(l:snap)
            let g:tab_layout_cache[l:tid] = l:snap
        endif
    endfor

    for l:tid in keys(g:tab_layout_cache)
        if !has_key(l:live, l:tid)
            call s:PushClosedTab(remove(g:tab_layout_cache, l:tid))
        endif
    endfor
endfunction

" Đóng tab phải được ghi nhận NGAY lúc đóng (không đợi lần vẽ WinList sau), nếu
" không thì seq của tab bị đóng dấu muộn hơn file vừa đóng sau nó -> Ctrl-Shift-T
" lại chọn sai thứ tự.
augroup HaozTabClosedSnap
    autocmd!
    autocmd TabClosed * silent! call timer_start(0, {-> s:SnapshotAllTabLayouts(1)})
augroup END

function! s:OpenSnapshotBuf(w) abort
    let l:nr   = get(a:w, 'nr', -1)
    let l:path = get(a:w, 'path', '')
    if l:path !=# '' && l:path !~# '^\%(/\|\a:[/\\]\)'
        let l:path = fnamemodify(l:path, ':p')
    endif
    if l:path !=# '' && filereadable(l:path)
        silent! execute 'edit ' . fnameescape(l:path)
        if fnamemodify(bufname('%'), ':p') ==# l:path
            return 1
        endif
        silent! execute 'edit! ' . fnameescape(l:path)
        return fnamemodify(bufname('%'), ':p') ==# l:path ? 1 : 0
    endif
    if l:nr > 0 && bufexists(l:nr) && bufname(l:nr) ==# ''
        silent! execute 'buffer ' . l:nr
        return bufnr('%') == l:nr ? 1 : 0
    endif
    return 0
endfunction

function! s:NormalWinId(n) abort
    let l:c = 0
    for l:i in range(1, winnr('$'))
        if !WinListIsSpecial(winbufnr(l:i)) && !WinListIsNERDTree(winbufnr(l:i))
            let l:c += 1
            if l:c == a:n
                return win_getid(l:i)
            endif
        endif
    endfor
    return 0
endfunction

function! s:FocusNormalWin(n) abort
    if a:n <= 0 | return | endif
    let l:wid = s:NormalWinId(a:n)
    if l:wid != 0
        silent! call win_gotoid(l:wid)
    endif
endfunction

function! s:ApplySnapshotSizes(snap) abort
    if !exists('*win_execute') | return | endif
    let l:j = 0
    for l:w in a:snap.wins
        let l:j += 1
        let l:wid = s:NormalWinId(l:j)
        if l:wid == 0 | continue | endif
        let l:size = (a:snap.dir ==# 'col') ? l:w.h : l:w.w
        if l:size <= 0 | continue | endif
        let l:cmd = (a:snap.dir ==# 'col')
            \ ? 'resize ' . l:size : 'vertical resize ' . l:size
        silent! call win_execute(l:wid, l:cmd)
    endfor
endfunction

" Đếm xem có bao nhiêu tab đang sống nằm trong danh sách "bên trái" của tab
" sắp khôi phục -> đó chính là vị trí 0-based cần tabmove tới.
function! s:RestoreTargetIndex(left, cur_tids) abort
    let l:target = 0
    let l:i = 0
    for l:tid in a:cur_tids
        let l:i += 1
        if index(a:left, l:tid) >= 0
            let l:target = l:i
        endif
    endfor
    return l:target
endfunction

function! ReopenLastClosedTab() abort
    if empty(g:closed_tab_stack)
        echo 'No recently closed tabs.'
        return 0
    endif

    let l:snap     = g:closed_tab_stack[0]
    let l:n_before = tabpagenr('$')

    call s:RestoreLog(printf('POP-TAB index=%d tid=%s wins=%s fe=%s',
        \ get(l:snap, 'index', -1), get(l:snap, 'tid', '<none>'),
        \ string(map(copy(l:snap.wins), 'fnamemodify(v:val.path, ":t")')),
        \ empty(g:closed_file_stack) ? 'none'
        \   : s:ClosedEntryPath(g:closed_file_stack[0])))

    if get(g:, 'tab_restore_debug', 0)
        echo printf('TAB RESTORE: index=%d dir=%s active=%d wins=%s',
            \ l:snap.index, l:snap.dir, l:snap.active,
            \ string(map(copy(l:snap.wins), 'fnamemodify(v:val.path, ":t")')))
    endif

    let g:panel_opening = 1
    let l:newtab  = 0
    let l:missing = []
    try
        silent! execute 'tabnew'

        if tabpagenr('$') != l:n_before + 1
            echo 'Ctrl-Shift-T: could not create a new tab - state kept.'
            return 0
        endif
        let l:newtab = tabpagenr()

        let g:last_restored_tab = {'tabnr': l:newtab, 'index': l:snap.index}

        if get(l:snap, 'tid', '') !=# ''
            silent! call settabvar(l:newtab, 'winlist_tab_id', l:snap.tid)
        endif

        let l:i = 0
        for l:w in l:snap.wins
            if tabpagenr() != l:newtab
                silent! execute 'tabnext ' . l:newtab
            endif
            if l:i > 0
                silent! execute 'belowright '
                    \ . (l:snap.dir ==# 'col' ? 'split' : 'vsplit')
            endif
            if !s:OpenSnapshotBuf(l:w)
                call add(l:missing, l:w.path ==# '' ? '[No Name]' : l:w.path)
            endif
            let l:i += 1
        endfor

        if len(l:missing) == len(l:snap.wins)
            if tabpagenr('$') > 1
                silent! close
            endif
            echo 'Ctrl-Shift-T: could not open any file of the closed tab - kept in stack.'
            return 0
        endif

        " Vị trí: đứng ngay sau tab sống cuối cùng vốn nằm bên trái nó. Không
        " dùng thẳng l:snap.index vì khi đóng nhiều tab, chỉ số cũ bị lệch ->
        " tab restore ra "lung tung", không đúng chỗ.
        let l:cur = []
        for l:t in range(1, tabpagenr('$'))
            let l:tid = WinListGetTabID(l:t)
            if l:tid ==# '' || l:tid ==# get(l:snap, 'tid', '') | continue | endif
            call add(l:cur, l:tid)
        endfor

        let l:target = s:RestoreTargetIndex(get(l:snap, 'left', []), l:cur)
        if empty(get(l:snap, 'left', []))
            let l:target = l:snap.index - 1
        endif
        let l:target = max([0, min([l:target, tabpagenr('$') - 1])])
        silent! execute 'tabmove ' . l:target
    finally
        let g:panel_opening = 0
    endtry

    " (v7.305) KHÔNG tự mở WinList khi dựng lại tab (tab mới mặc định đóng)
    silent! call s:ApplySnapshotSizes(l:snap)

    silent! call s:FocusNormalWin(l:snap.active)
    silent! call WinListRefreshAllTabs()

    call s:RestoreLog(printf('RESTORED-TAB index=%d (%d cửa sổ)',
        \ l:snap.index, len(l:snap.wins)))

    echo printf('Ctrl-Shift-T: tab %d (%d windows: %s)',
        \ l:snap.index, len(l:snap.wins),
        \ join(map(copy(l:snap.wins), 'fnamemodify(v:val.path, ":t")'), ', '))

    if !empty(l:missing)
        echo 'Ctrl-Shift-T: could not open ' . join(l:missing, ', ')
    endif

    call remove(g:closed_tab_stack, 0)
    return 1
endfunction

" Trả về 'tab', 'file' hoặc '' (không còn gì). Chọn thứ ĐÓNG SAU CÙNG theo
" g:closed_seq, không phải "hễ có tab là ưu tiên tab" — trước đây đóng file A,
" rồi đóng tab, rồi đóng file B thì Ctrl-Shift-T lại khôi phục TAB trước thay vì
" file B -> đúng lỗi "restore lung tung, không restore đúng thứ tự file đóng".
function! s:ClosedNextKind() abort
    let l:ts = empty(g:closed_tab_stack)  ? -1 : get(g:closed_tab_stack[0],  'seq', -1)
    let l:fs = empty(g:closed_file_stack) ? -1 : get(g:closed_file_stack[0], 'seq', -1)

    if l:ts < 0 && l:fs < 0
        return ''
    elseif l:ts >= l:fs
        return 'tab'
    endif
    return 'file'
endfunction

function! ReopenLastClosed() abort
    if empty(g:closed_tab_stack) && empty(g:closed_file_stack)
        echo 'Ctrl-Shift-T: nothing left to restore (empty stack).'
        call s:RestoreLog('EMPTY (không còn gì để khôi phục)')
        return 0
    endif

    let l:kind = s:ClosedNextKind()
    call s:RestoreLog(printf('NEXT kind=%s tabseq=%d fileseq=%d',
        \ l:kind,
        \ empty(g:closed_tab_stack)  ? -1 : get(g:closed_tab_stack[0],  'seq', -1),
        \ empty(g:closed_file_stack) ? -1 : get(g:closed_file_stack[0], 'seq', -1)))

    if l:kind ==# 'tab'
        call ReopenLastClosedTab()
    elseif l:kind ==# 'file'
        silent! call ReopenLastClosedFile()
    endif
endfunction

let g:session_max         = 20
let g:session_picker_buf  = '__SessionPicker__'

function! s:SessionsDir() abort
    let l:dir = expand('~/.gvim_sessions')
    if !isdirectory(l:dir)
        silent! call mkdir(l:dir, 'p')
    endif
    return l:dir
endfunction

function! s:SessionSortKey(path) abort
    " (v7.311) khoá sort = trường `saved` trong JSON (đúng cái đang hiện trên
    " dòng === ... === của F2). Thiếu/hỏng thì lấy stamp trong tên file rồi mới
    " tới mtime — tránh lệch khi tên file/mtime bị chép tay khác ngày `saved`.
    let l:s = s:SessionRead(a:path)
    let l:saved = get(l:s, 'saved', '')
    if l:saved !=# ''
        return l:saved
    endif
    let l:st = matchstr(fnamemodify(a:path, ':t'), '\d\{8}-\d\{6}')
    if l:st !=# ''
        return l:st[0:3] . '-' . l:st[4:5] . '-' . l:st[6:7] . ' '
            \ . l:st[9:10] . ':' . l:st[11:12] . ':' . l:st[13:14]
    endif
    return strftime('%Y-%m-%d %H:%M:%S', getftime(a:path))
endfunction

function! s:SessionFiles() abort
    let l:files = glob(s:SessionsDir() . '/session-*.json', 1, 1)
    if empty(l:files) | return [] | endif
    " (v7.311) MỚI NHẤT LÊN ĐẦU (F2 session picker): sort theo trường `saved`
    " (`YYYY-MM-DD HH:MM:SS`) giảm dần; cùng giây thì mtime giảm dần.
    let l:keyed = []
    for l:f in l:files
        call add(l:keyed, [s:SessionSortKey(l:f), getftime(l:f), l:f])
    endfor
    call sort(l:keyed, {a, b -> a[0] ==# b[0] ? b[1] - a[1] : (a[0] <# b[0] ? 1 : -1)})
    return map(l:keyed, 'v:val[2]')
endfunction

function! s:SessionRead(path) abort
    try
        return json_decode(join(readfile(a:path), "\n"))
    catch
        return {}
    endtry
endfunction

function! s:PruneSessions() abort
    " Giữ tối đa g:session_max file. Khi vượt: xoá session TỰ ĐỘNG (auto) CŨ
    " NHẤT trước để không đè mất session bạn tự lưu tay (F3); hết auto rồi mới
    " xoá file cũ nhất nói chung.
    let l:files = s:SessionFiles()
    while len(l:files) > g:session_max
        let l:idx = -1
        let l:i = len(l:files) - 1
        while l:i >= 0
            if fnamemodify(l:files[l:i], ':t') =~# '^session-auto-'
                let l:idx = l:i
                break
            endif
            let l:i -= 1
        endwhile
        if l:idx == -1 | let l:idx = len(l:files) - 1 | endif
        silent! call delete(l:files[l:idx])
        call remove(l:files, l:idx)
    endwhile
endfunction

function! s:SessionSnapshot() abort
    let l:tabs = []
    for l:t in range(1, tabpagenr('$'))
        let l:s = s:SnapshotTabLayout(l:t)
        if empty(l:s) | continue | endif
        call add(l:tabs, {
            \ 'wins':   l:s.wins,
            \ 'dir':    l:s.dir,
            \ 'active': l:s.active,
            \ })
    endfor
    return {'saved': strftime('%Y-%m-%d %H:%M:%S'), 'tabs': l:tabs}
endfunction

function! s:WriteSession(data, label, silent) abort
    let l:data  = a:data
    let l:label = substitute(a:label, '[^0-9A-Za-z._-]', '-', 'g')
    let l:label = substitute(l:label, '^-\+\|-\+$', '', 'g')
    let l:data.label = l:label
    let l:stamp = strftime('%Y%m%d-%H%M%S')
    let l:name  = 'session-' . (l:label ==# '' ? '' : l:label . '-') . l:stamp . '.json'
    let l:path  = s:SessionsDir() . '/' . l:name
    try
        call writefile([json_encode(l:data)], l:path)
    catch
        if !a:silent
            echo 'SaveSession: cannot write ' . l:path
        endif
        return ''
    endtry
    call s:PruneSessions()
    if !a:silent
        echo 'Session saved: ' . l:name . '  (' . len(l:data.tabs) . ' tabs)'
    endif
    return l:path
endfunction

function! s:SaveSession(...) abort
    let l:label = a:0 > 0 ? a:1 : ''

    let l:data = s:SessionSnapshot()
    if empty(l:data.tabs)
        echo printf('SaveSession: nothing to save (winlayout=%d tabs=%d bufs=%s)',
            \ exists('*winlayout'), tabpagenr('$'), string(tabpagebuflist()))
        return ''
    endif

    let l:path = s:WriteSession(l:data, l:label, 0)
    if l:path !=# ''
        " lưu tay xong thì ghi nhớ trạng thái -> auto-save không ghi trùng
        let s:session_auto_sig = s:SessionSig(l:data.tabs)
    endif
    return l:path
endfunction

function! s:AskNameAndSave() abort
    let l:label = input('Session name (Enter = default, Ctrl-C = cancel): ')
    echo ''
    silent! redraw
    call s:SaveSession(l:label)
endfunction

function! s:BuildTabFromSnapshot(snap, index) abort
    let l:n_before = tabpagenr('$')
    silent! execute 'tabnew'
    if tabpagenr('$') != l:n_before + 1
        return 0
    endif
    let l:newtab = tabpagenr()

    let l:i   = 0
    let l:any = 0
    for l:w in get(a:snap, 'wins', [])
        if tabpagenr() != l:newtab
            silent! execute 'tabnext ' . l:newtab
        endif
        if l:i > 0
            silent! execute 'belowright '
                \ . (get(a:snap, 'dir', 'row') ==# 'col' ? 'split' : 'vsplit')
        endif
        if s:OpenSnapshotBuf(l:w) | let l:any = 1 | endif
        let l:i += 1
    endfor

    if !l:any
        if tabpagenr('$') > 1 | silent! close | endif
        return 0
    endif

    " (v7.305) KHÔNG tự mở WinList khi restore session (tab mới mặc định đóng)
    silent! call s:ApplySnapshotSizes(a:snap)
    silent! call s:FocusNormalWin(get(a:snap, 'active', 0))

    let l:target = max([0, min([a:index - 1, tabpagenr('$') - 1])])
    silent! execute 'tabmove ' . l:target
    return 1
endfunction

function! s:RestoreSession(sess) abort
    " Chặn auto-save trong lúc dựng lại tab/split (BuildTab bắn TabNew/WinNew/
    " BufReadPost liên tiếp) và huỷ timer auto đang chờ.
    let l:was_restoring = s:session_restoring
    let s:session_restoring = 1
    if s:session_auto_timer != -1
        silent! call timer_stop(s:session_auto_timer)
        let s:session_auto_timer = -1
    endif
    try
        return s:RestoreSessionInner(a:sess)
    finally
        let s:session_restoring = l:was_restoring
        let s:session_auto_sig = s:SessionSig(s:SessionSnapshot().tabs)
    endtry
endfunction

function! s:RestoreSessionInner(sess) abort
    if type(a:sess) != type({}) | return 0 | endif
    let l:tabs = get(a:sess, 'tabs', [])
    if empty(l:tabs)
        echo 'Session: the file has no tab.'
        return 0
    endif

    let l:old_tid     = WinListGetTabID()
    let l:old_special = (WinListIsSpecial() || bufname('%') ==# '') ? 1 : 0

    let l:restored = 0
    let l:i = 0
    for l:t in l:tabs
        let l:i += 1
        if s:BuildTabFromSnapshot(l:t, l:i) | let l:restored += 1 | endif
    endfor

    if l:restored == 0
        echo 'Session: could not open any tab.'
        return 0
    endif

    if l:old_special && l:old_tid !=# '' && tabpagenr('$') > 1
        let l:oldt = WinListFindTabByID(l:old_tid)
        if l:oldt != -1
            silent! execute 'tabnext ' . l:oldt
            silent! execute 'tabclose'
        endif
    endif

    silent! execute 'tabnext 1'
    silent! call WinListRefreshAllTabs()
    echo printf('Session restored: %d tab(s) (%s).', l:restored,
        \ get(a:sess, 'saved', '?'))
    return 1
endfunction

function! s:SessionPickerLines() abort
    let l:L = []
    let l:files = s:SessionFiles()
    if empty(l:files)
        call add(l:L, 'No saved sessions yet.')
        call add(l:L, 'Press <F3> to save the current session, then <F2> to revisit it.')
        call add(l:L, 'Directory: ' . s:SessionsDir())
        return l:L
    endif

    for l:f in l:files
        let l:s    = s:SessionRead(l:f)
        let l:tabs = get(l:s, 'tabs', [])
        let l:nw   = 0
        for l:t in l:tabs
            let l:nw += len(get(l:t, 'wins', []))
        endfor
        let l:label = get(l:s, 'label', '')
        call add(l:L, printf('=== %s%s   (%d tabs, %d windows) ===§%s',
            \ get(l:s, 'saved', fnamemodify(l:f, ':t:r')),
            \ l:label ==# '' ? '' : '   [' . l:label . ']',
            \ len(l:tabs), l:nw, l:f))
        let l:i = 0
        for l:t in l:tabs
            let l:i += 1
            let l:names = []
            for l:w in get(l:t, 'wins', [])
                call add(l:names, get(l:w, 'name',
                    \ fnamemodify(get(l:w, 'path', ''), ':t')))
            endfor
            call add(l:L, printf('   Tab %d  [%d split%s]  %s', l:i,
                \ len(l:names), len(l:names) == 1 ? '' : 's',
                \ join(l:names, '  →  ')))
        endfor
    endfor
    return l:L
endfunction

function! s:SessionPickerSetup() abort
    setlocal buftype=nofile bufhidden=hide noswapfile nobuflisted
    setlocal nowrap nolist nonumber norelativenumber
    setlocal cursorline signcolumn=no
    setlocal filetype=sessions
    setlocal conceallevel=2 concealcursor=nvic

    silent! highlight default SessionHeader guifg=#61AFEF ctermfg=75  gui=bold
    silent! highlight default SessionTab    guifg=#98c379 ctermfg=114 gui=NONE
    silent! highlight default SessionHint   guifg=#5c6370 ctermfg=59  gui=italic

    silent! syntax clear
    silent! syntax match SessionHeader /^=== .*===/
    silent! syntax match SessionHeaderHide /§.*$/   conceal
    silent! syntax match SessionTab    /^\s\+Tab \d\+.*$/

    nnoremap <silent> <nowait> <buffer> <CR>          :call <SID>SessionPickRestore()<CR>
    nnoremap <silent> <nowait> <buffer> <2-LeftMouse> :call <SID>SessionPickRestore()<CR>
    nnoremap <silent> <nowait> <buffer> q             :call <SID>SessionPickerClose()<CR>
    nnoremap <silent> <nowait> <buffer> r             :call <SID>SessionPickerFill()<CR>
endfunction

function! s:SessionPickerFill() abort
    setlocal modifiable
    silent! %delete _
    silent! call setline(1, s:SessionPickerLines())
    setlocal nomodifiable nomodified
    silent! call s:SessionPickerSetup()
endfunction

function! s:SessionPickerClose() abort
    if bufname('%') !=# g:session_picker_buf
        let l:wnr = bufwinnr(g:session_picker_buf)
        if l:wnr == -1 | return | endif
        execute l:wnr . 'wincmd w'
    endif

    let l:prev = get(b:, 'picker_prev_buf', -1)
    if l:prev > 0 && bufexists(l:prev) && bufname(l:prev) !=# g:session_picker_buf
        silent! execute 'buffer ' . l:prev
    else
        silent! enew
    endif
endfunction

function! SessionPicker() abort
    if bufwinnr(g:session_picker_buf) != -1
        call s:SessionPickerClose()
        return
    endif

    let l:prev = bufnr('%')
    silent! execute 'keepalt edit ' . fnameescape(g:session_picker_buf)
    if bufname('%') !=# g:session_picker_buf
        silent! enew
        silent! execute 'file ' . g:session_picker_buf
        if bufname('%') !=# g:session_picker_buf
            echo 'SessionPicker: cannot open the picker buffer.'
            return
        endif
    endif
    let b:picker_prev_buf = l:prev

    silent! call s:SessionPickerFill()
    setlocal statusline=\ 【Sessions】\ Enter:\ restore\ ·\ q:\ close\ ·\ r:\ reload
    echo 'Pick a session and press Enter (double-click also works); q to close.'
endfunction

function! s:SessionPickRestore() abort
    let l:path = ''
    for l:lnum in range(line('.'), 1, -1)
        let l:m = matchlist(getline(l:lnum), '§\(.\+\)$')
        if !empty(l:m)
            let l:path = l:m[1]
            break
        endif
    endfor

    if l:path ==# ''
        echo 'Session: this line does not belong to any session.'
        return
    endif
    if !filereadable(l:path)
        echo 'Session: file no longer exists: ' . l:path
        return
    endif

    let l:sess = s:SessionRead(l:path)
    if empty(l:sess)
        echo 'Session: cannot read ' . fnamemodify(l:path, ':t')
        return
    endif

    silent! call s:RestoreSession(l:sess)
endfunction

if has('gui_running')
    nnoremap <silent> <F2> :call SessionPicker()<CR>
    inoremap <silent> <F2> <Esc>:call SessionPicker()<CR>
    nnoremap <silent> <F3> :call <SID>AskNameAndSave()<CR>
    inoremap <silent> <F3> <Esc>:call <SID>AskNameAndSave()<CR>
endif
command! -nargs=? SaveSession call <SID>SaveSession(<q-args>)
command! SessionPicker call SessionPicker()

" ── TỰ ĐỘNG LƯU SESSION (v7.302) ──────────────────────────────────────────
" Mỗi khi MỞ THÊM file / tab / split (hoặc đóng tab/split -> bố cục đổi) thì
" hẹn giờ g:session_auto_delay ms; hết giờ chụp snapshot, SO VỚI LẦN AUTO
" TRƯỚC — trùng thì bỏ qua (panel WinList/NERDTree/terminal không tính vào
" snapshot nên mở chúng không sinh file rác). Khác thì ghi
" session-auto-YYYYmmdd-HHMMSS.json. File auto bị xoá TRƯỚC khi chạm
" g:session_max = 20 (bảo toàn session lưu tay F3).
" Tắt: let g:session_auto = 0. Không tự lưu lúc khởi động: đợi VimEnter
" xong g:session_auto_arm_ms ms mới bật.
let g:session_auto         = 1
let g:session_auto_delay   = 1200
let g:session_auto_label   = 'auto'
let g:session_auto_arm_ms  = 1500
let s:session_auto_ready   = 0
let s:session_auto_timer   = -1
let s:session_auto_sig     = ''
let s:session_restoring    = 0

function! s:SessionCanon(x) abort
    " Chuỗi chuẩn hoá (khoá dict đã sort) để so trạng thái không phụ thuộc
    " thứ tự khoá của json_encode.
    if type(a:x) == type({})
        let l:p = []
        for l:k in sort(keys(a:x))
            call add(l:p, string(l:k) . ':' . s:SessionCanon(a:x[l:k]))
        endfor
        return '{' . join(l:p, ',') . '}'
    elseif type(a:x) == type([])
        let l:p = []
        for l:v in a:x
            call add(l:p, s:SessionCanon(l:v))
        endfor
        return '[' . join(l:p, ',') . ']'
    endif
    return string(a:x)
endfunction

function! s:SessionSig(tabs) abort
    " Chữ ký để so trạng thái auto-save: chỉ gồm thứ tự cửa sổ (path+name) và
    " hướng chia của từng tab — BỎ 'active', bề rộng/chiều cao, số hiệu buffer.
    " Đổi cửa sổ/tab đang focus (WinList sync có thể làm lệch width vài cột)
    " KHÔNG phải mở thêm gì -> không sinh session mới.
    let l:stripped = []
    for l:t in a:tabs
        let l:ws = []
        for l:w in get(l:t, 'wins', [])
            call add(l:ws, [get(l:w, 'path', ''), get(l:w, 'name', '')])
        endfor
        call add(l:stripped, {'dir': get(l:t, 'dir', ''), 'wins': l:ws})
    endfor
    return s:SessionCanon(l:stripped)
endfunction

function! s:SessionAutoArm() abort
    let s:session_auto_ready = 1
endfunction

function! s:SessionAutoSchedule() abort
    if !get(g:, 'session_auto', 1) | return | endif
    if !s:session_auto_ready || s:session_restoring | return | endif
    if bufname('%') ==# get(g:, 'session_picker_buf', '__SessionPicker__') | return | endif
    if exists('*timer_start')
        if s:session_auto_timer != -1
            silent! call timer_stop(s:session_auto_timer)
        endif
        let s:session_auto_timer = timer_start(get(g:, 'session_auto_delay', 1200),
            \ {-> s:SessionAutoTick()})
    else
        call s:SessionAutoTick()
    endif
endfunction

function! s:SessionAutoTick(...) abort
    let s:session_auto_timer = -1
    if !get(g:, 'session_auto', 1) || s:session_restoring | return | endif
    if bufname('%') ==# get(g:, 'session_picker_buf', '__SessionPicker__') | return | endif
    let l:data = s:SessionSnapshot()
    if empty(get(l:data, 'tabs', [])) | return | endif
    let l:sig = s:SessionSig(l:data.tabs)
    if l:sig ==# s:session_auto_sig | return | endif
    if s:WriteSession(l:data, get(g:, 'session_auto_label', 'auto'), 1) !=# ''
        let s:session_auto_sig = l:sig
    endif
endfunction

augroup HaozSessionAuto
    autocmd!
    autocmd TabNew,TabClosed,WinNew,BufReadPost,BufNewFile call s:SessionAutoSchedule()
    if exists('##WinClosed')
        autocmd WinClosed * call s:SessionAutoSchedule()
    endif
    autocmd VimEnter * call timer_start(get(g:, 'session_auto_arm_ms', 1500), {-> s:SessionAutoArm()})
augroup END

" ── HIGHLIGHT THAY ĐỔI CỦA :R/:D (v7.364) ──────────────────────────────────
" Trước đây chỉ dựa vào hlsearch + @/: trên Vim 9.2 (gvim Windows) đặt @/
" trong script không tự vẽ lại highlight ngay -> thấy như "mất highlight".
" Giờ chồng thêm matchaddpos('Search', <các dòng đã đổi>) — hiện NGAY, độc
" lập hlsearch; <S-l> (HaozQuickClear) xoá cả match lẫn nohlsearch.
let s:quick_mark_ids = []

function! s:QuickMarkClear() abort
    for l:id in s:quick_mark_ids
        silent! call matchdelete(l:id)
    endfor
    let s:quick_mark_ids = []
endfunction

function! s:QuickMarkLines(lines) abort
    call s:QuickMarkClear()
    if empty(a:lines)
        return
    endif
    let l:id = matchaddpos('Search', a:lines)
    if l:id != -1
        call add(s:quick_mark_ids, l:id)
    endif
endfunction

function! HaozQuickClear() abort
    call s:QuickMarkClear()
    nohlsearch
endfunction

function! QuickReplace(args) abort
    let l:idx         = -1
    let l:search_from = 0
    while 1
        let l:found = stridx(a:args, '---', l:search_from)
        if l:found == -1 | break | endif
        let l:idx         = l:found
        let l:search_from = l:found + 1
    endwhile

    if l:idx == -1
        echo "Usage: :R <old word(s)> --- <new word(s)>"
        echo "  e.g. :R i am haoz --- haoz"
        echo "  e.g. :R foo.bar[0] --- baz->qux"
        echo "  e.g. :R assign a = b; --- assign a = b + 1;"
        return
    endif

    let l:old = trim(a:args[0 : l:idx - 1])
    let l:new = trim(a:args[l:idx + 3 :])

    if l:old ==# '' || l:new ==# ''
        echo "Usage: :R <old word(s)> --- <new word(s)>"
        return
    endif

    let l:escaped_old = escape(l:old, '\/')
    let l:pattern      = '\V\C' . l:escaped_old

    let l:escaped_new = escape(l:new, '\/&~')

    let l:count = 0
    let l:affected_lnum = []
    let l:lnum  = 1
    while l:lnum <= line('$')
        let l:line = getline(l:lnum)
        let l:pos  = 0
        let l:hit  = 0
        while 1
            let l:found = stridx(l:line, l:old, l:pos)
            if l:found == -1 | break | endif
            let l:count += 1
            let l:hit    = 1
            let l:pos    = l:found + max([1, len(l:old)])
        endwhile
        if l:hit | call add(l:affected_lnum, l:lnum) | endif
        let l:lnum += 1
    endwhile

    if l:count == 0
        echo "No match found for: " . l:old
        return
    endif

    execute 'silent! %substitute/' . l:pattern . '/' . l:escaped_new . '/g'

    set hlsearch
    let @/ = '\V\C' . escape(l:new, '\/')
    call s:QuickMarkLines(l:affected_lnum)

    echo printf("Replaced %d occurrence%s: [%s] -> [%s]  (Press <S-l> to clear)",
        \ l:count,
        \ l:count == 1 ? '' : 's',
        \ l:old,
        \ l:new)
endfunction

command! -nargs=+ R call QuickReplace(<q-args>)

function! QuickDelete(args) abort
    let l:target = trim(a:args)

    if l:target ==# ''
        echo "Usage: :D <word(s)/text to delete>"
        echo "  e.g. :D haoz"
        echo "  e.g. :D foo.bar[0]"
        echo "  e.g. :D assign a = b;"
        return
    endif

    let l:escaped = escape(l:target, '\/')
    let l:pattern = '\V\C' . l:escaped

    let l:count         = 0
    let l:affected_lnum = []
    let l:lnum = 1
    while l:lnum <= line('$')
        let l:line = getline(l:lnum)
        let l:pos  = 0
        let l:hit_on_line = 0
        while 1
            let l:found = stridx(l:line, l:target, l:pos)
            if l:found == -1 | break | endif
            let l:count += 1
            let l:hit_on_line = 1
            let l:pos = l:found + max([1, len(l:target)])
        endwhile
        if l:hit_on_line
            call add(l:affected_lnum, l:lnum)
        endif
        let l:lnum += 1
    endwhile

    if l:count == 0
        echo "No match found for: " . l:target
        return
    endif

    execute 'silent! %substitute/' . l:pattern . '//g'

    let l:parts = []
    for l:n in l:affected_lnum
        call add(l:parts, '\%' . l:n . 'l')
    endfor
    let l:linepattern = join(l:parts, '\|')

    set hlsearch
    let @/ = '\%(' . l:linepattern . '\).*'
    call s:QuickMarkLines(l:affected_lnum)

    echo printf("Deleted %d occurrence%s: [%s]  (Press <S-l> to clear)",
        \ l:count,
        \ l:count == 1 ? '' : 's',
        \ l:target)
endfunction

command! -nargs=+ D call QuickDelete(<q-args>)

nnoremap <S-l> :call HaozQuickClear()<CR>

function! s:MarkedHighlights() abort
    silent! highlight default MarkedWord guibg=#7a333d guifg=NONE gui=NONE ctermbg=95 ctermfg=NONE
    silent! highlight default MarkedLine guibg=#7a333d guifg=NONE gui=NONE ctermbg=95 ctermfg=NONE
endfunction
call s:MarkedHighlights()

augroup MarkedHighlightColors
    autocmd!
    autocmd ColorScheme * call s:MarkedHighlights()
augroup END

if !exists('g:marked_store')
    let g:marked_store = {}
endif

function! s:MarkGuardOK() abort
    if WinListIsSpecial() || WinListIsNERDTree()
        return 0
    endif
    if &buftype !=# ''
        return 0
    endif
    return 1
endfunction

function! s:EnsureBufStore() abort
    let l:bn = bufnr('%')
    if !has_key(g:marked_store, l:bn)
        let g:marked_store[l:bn] = {}
    endif
    return l:bn
endfunction

function! s:ClearWindowMatches() abort
    if exists('w:marked_ids')
        for l:id in w:marked_ids
            silent! call matchdelete(l:id)
        endfor
    endif
    let w:marked_ids = []
endfunction

let s:maxpos = 8

function! s:ApplyMarksForCurrentBuffer() abort
    call s:ClearWindowMatches()
    let l:bn = bufnr('%')
    if !has_key(g:marked_store, l:bn) | return | endif

    let l:last = line('$')
    for [l:key, l:entry] in items(g:marked_store[l:bn])
        let l:valid = []
        for l:p in l:entry.pos
            if l:p[0] >= 1 && l:p[0] <= l:last && l:p[2] >= 1
                call add(l:valid, l:p)
            endif
        endfor
        if empty(l:valid)
            call remove(g:marked_store[l:bn], l:key)
            continue
        endif
        if len(l:valid) != len(l:entry.pos)
            let g:marked_store[l:bn][l:key].pos = l:valid
        endif

        let l:i = 0
        while l:i < len(l:valid)
            let l:chunk = l:valid[l:i : (l:i + s:maxpos - 1)]
            let l:id = 0
            silent! let l:id = matchaddpos(l:entry.group, l:chunk)
            if l:id > 0
                call add(w:marked_ids, l:id)
            endif
            let l:i += s:maxpos
        endwhile
    endfor
endfunction

augroup MarkedBufferSync
    autocmd!
    autocmd BufLeave             * call s:ClearWindowMatches()
    autocmd BufEnter,BufWinEnter * call s:ApplyMarksForCurrentBuffer()
augroup END

augroup MarkedBufWipe
    autocmd!
    autocmd BufWipeout * if has_key(g:marked_store, str2nr(expand('<abuf>')))
                       \ |   call remove(g:marked_store, str2nr(expand('<abuf>')))
                       \ | endif
augroup END

function! s:GetWordAtCursorPos() abort
    let l:cword = expand('<cword>')
    if l:cword ==# '' | return [] | endif

    let l:line     = getline('.')
    let l:pattern  = '\<' . escape(l:cword, '\.*$^~[]\') . '\>'
    let l:curcol   = col('.') - 1
    let l:startpos = 0

    while 1
        let [l:match, l:start, l:end] = matchstrpos(l:line, l:pattern, l:startpos)
        if l:start == -1 | break | endif
        if l:curcol >= l:start && l:curcol < l:end
            return [line('.'), l:start + 1, l:end - l:start]
        endif
        let l:startpos = l:end
    endwhile

    return []
endfunction

function! ToggleMarkWord() abort
    if !s:MarkGuardOK() | return | endif

    let l:pos = s:GetWordAtCursorPos()
    if empty(l:pos) | return | endif

    let l:bn = s:EnsureBufStore()
    let [l:lnum, l:col, l:len] = l:pos
    let l:key = printf('word_%d_%d_%d', l:lnum, l:col, l:len)

    if has_key(g:marked_store[l:bn], l:key)
        call remove(g:marked_store[l:bn], l:key)
        echo "Unmarked word"
    else
        let g:marked_store[l:bn][l:key] = {'group': 'MarkedWord', 'pos': [[l:lnum, l:col, l:len]]}
        echo "Marked word"
    endif

    call s:ApplyMarksForCurrentBuffer()
endfunction

function! s:GetVisualSelectionPositions() abort
    let l:mode  = visualmode()
    let l:start = getpos("'<")
    let l:end   = getpos("'>")
    let l:slnum = l:start[1]
    let l:scol  = l:start[2]
    let l:elnum = l:end[1]
    let l:ecol  = l:end[2]
    let l:positions = []

    if l:mode ==# "\<C-v>"
        let l:c1 = min([l:scol, l:ecol])
        let l:c2 = max([l:scol, l:ecol])
        for l:lnum in range(l:slnum, l:elnum)
            let l:linelen = strlen(getline(l:lnum))
            let l:cc2 = min([l:c2, l:linelen])
            if l:cc2 >= l:c1 && l:linelen > 0
                call add(l:positions, [l:lnum, l:c1, l:cc2 - l:c1 + 1])
            endif
        endfor
    elseif l:mode ==# 'V'
        for l:lnum in range(l:slnum, l:elnum)
            let l:len = strlen(getline(l:lnum))
            if l:len > 0
                call add(l:positions, [l:lnum, 1, l:len])
            endif
        endfor
    else
        if l:slnum == l:elnum
            let l:linelen = strlen(getline(l:slnum))
            let l:ecol2   = min([l:ecol, l:linelen])
            if l:ecol2 >= l:scol
                call add(l:positions, [l:slnum, l:scol, l:ecol2 - l:scol + 1])
            endif
        else
            let l:firstlen = strlen(getline(l:slnum))
            if l:firstlen >= l:scol
                call add(l:positions, [l:slnum, l:scol, l:firstlen - l:scol + 1])
            endif
            for l:lnum in range(l:slnum + 1, l:elnum - 1)
                let l:len = strlen(getline(l:lnum))
                if l:len > 0
                    call add(l:positions, [l:lnum, 1, l:len])
                endif
            endfor
            let l:lastlen = strlen(getline(l:elnum))
            let l:ecol2    = min([l:ecol, l:lastlen])
            if l:ecol2 >= 1
                call add(l:positions, [l:elnum, 1, l:ecol2])
            endif
        endif
    endif

    return l:positions
endfunction

function! ToggleMarkSelection() abort
    if !s:MarkGuardOK() | return | endif

    let l:positions = s:GetVisualSelectionPositions()
    if empty(l:positions) | return | endif
    if len(l:positions) > 500
        echo 'Selection too large to mark (max 500 lines)'
        return
    endif

    let l:bn  = s:EnsureBufStore()
    let l:key = 'sel_' . string(l:positions)

    if has_key(g:marked_store[l:bn], l:key)
        call remove(g:marked_store[l:bn], l:key)
        echo "Unmarked selection"
    else
        let g:marked_store[l:bn][l:key] = {'group': 'MarkedLine', 'pos': l:positions}
        echo "Marked selection"
    endif

    call s:ApplyMarksForCurrentBuffer()
endfunction

function! ClearAllMarks() abort
    let l:bn = bufnr('%')
    if has_key(g:marked_store, l:bn)
        let g:marked_store[l:bn] = {}
    endif
    call s:ApplyMarksForCurrentBuffer()
    echo "All marks cleared (this buffer)"
endfunction

nnoremap <silent> mh :call ToggleMarkWord()<CR>
vnoremap <silent> mh :<C-u>call ToggleMarkSelection()<CR>
nnoremap <silent> ml :call ClearAllMarks()<CR>

function! s:VimrcManualHighlights() abort
    silent! highlight default VMHeader  guifg=#61AFEF ctermfg=75  gui=bold
    silent! highlight default VMSubHead guifg=#98c379 ctermfg=114 gui=bold
    silent! highlight default VMKey     guifg=#e5c07b ctermfg=180 gui=bold
    silent! highlight default VMDim     guifg=#5c6370 ctermfg=59  gui=italic
endfunction
call s:VimrcManualHighlights()

augroup VimrcManualColors
    autocmd!
    autocmd ColorScheme * call s:VimrcManualHighlights()
augroup END

function! s:VimrcManualSyntax() abort
    silent! syntax clear
    syntax match VMHeader  /^═\+$/
    syntax match VMHeader  /^▶.*/
    syntax match VMSubHead /^  •.*/ contains=VMKey
    syntax match VMKey     /`[^`]\+`/
    syntax match VMDim     /^\s*$/
endfunction

" ── DANH SÁCH PHÍM — SINH TỪ MAPPING ĐANG SỐNG ────────────────────────────
" Dùng chung cho F1 và `:HaozKeys`, nhờ vậy tài liệu KHÔNG THỂ lệch code: sửa
" mapping thì mở F1 là thấy ngay. Bỏ mapping `<buffer>` (panel / F1 / terminal)
" và mapping `<Plug>` nội bộ của plugin.
function! s:MappingLines() abort
    let l:out = []
    let l:names = {'n': 'NORMAL', 'v': 'VISUAL / SELECT', 'x': 'VISUAL',
        \ 's': 'SELECT', 'o': 'OPERATOR-PENDING', 'i': 'INSERT',
        \ 'l': 'LANG-ARG', 'c': 'CMD-LINE', 't': 'TERMINAL'}

    if exists('*maplist')
        let l:rows = []
        for l:m in maplist()
            if get(l:m, 'buffer', 0) | continue | endif
            if l:m.lhs =~# '^<Plug>' || l:m.rhs =~# '<Plug>' | continue | endif
            let l:md = l:m.mode
            if l:md ==# ' ' || l:md ==# 'm' | let l:md = 'n' | endif
            call add(l:rows, [l:md, l:m.lhs,
                \ substitute(l:m.rhs, '<SNR>\d\+_', '', 'g')])
        endfor

        for l:mode in ['n', 'v', 'x', 's', 'o', 'i', 'l', 'c', 't']
            let l:sel = filter(copy(l:rows), 'v:val[0] ==# l:mode')
            if empty(l:sel) | continue | endif
            call add(l:out, '  ── ' . get(l:names, l:mode, l:mode)
                \ . ' (' . len(l:sel) . ' phím) ──')
            for l:r in l:sel
                call add(l:out, printf('    %-24s -> %s', l:r[1], l:r[2]))
            endfor
            call add(l:out, '')
        endfor
    else
        redir => l:raw
        silent map
        silent map!
        redir END
        call extend(l:out, split(l:raw, "\n"))
    endif
    return l:out
endfunction

function! s:VimrcManualContent() abort
    let l:L = []
    call add(l:L, '═══════════════════════════════════════════════════════════════════')
    call add(l:L, '  VIMRC MANUAL — haozxje custom GVim config   (F1 / q to close)')
    call add(l:L, '  Version ' . substitute(g:haoz_vimrc_version, '^V', '', '') . '  ·  ' . strftime('%Y-%m-%d'))
    call add(l:L, '═══════════════════════════════════════════════════════════════════')
    call add(l:L, '')

    call add(l:L, '▶ STATUSLINE')
    call add(l:L, '  • BUFFER CHƯA CÓ TÊN hiện `[<thư mục hiện tại> - No Name]` (v7.273): mở `gvim` không tham số hay `:tabnew` thì phần tên file KHÔNG còn là `[No Name]` trơ trọi mà là `[~/VDP - No Name]` — thư mục đang làm việc của gvim, `~` thay cho $HOME (hàm `HaozSLName()`; có tên file thì vẫn in FULL PATH y như `%F`). Thư mục được CACHE `s:sl_dir`, làm mới ở VimEnter/BufEnter/TabEnter/WinEnter + `DirChanged` nên statusline không gọi `getcwd()` mỗi lần vẽ. Chỉ đổi phần TÊN FILE; nhãn TAB vẫn là `[No Name]`.')
    call add(l:L, '  • Bố cục (v7.236, v7.364 bỏ dòng hiện tại): khối `[<tổng>-thụt-syntax-version]` đứng TRƯỚC tên file — `[431-4sp-vim-V7.364] ~/.vimrc` — đồng bộ với `[winlist] Tabs …` và `【termlist】 …`; số đầu = TỔNG số dòng (`%L`); đã bỏ số dòng hiện tại `%l` theo yêu cầu bạn haozxje 2026-12-30 (KHÔNG ghi `CL`/`TL`, v7.229)')
    call add(l:L, '  • Thứ tự BỐN mục trong MỘT cặp ngoặc, cách nhau bằng dấu `-` (v7.229): `[12:431-4sp-systemverilog-V7.54]` — trước đây là 4 khối rời sát nhau `[CL12:TL431][4sp][systemverilog][V7.54]`')
    call add(l:L, '  • Mục 2 `<indent>` — dò từ NỘI DUNG buffer: `4sp` = thụt 4 cột bằng dấu cách, `8tb` = thụt bằng TAB, `mix` = trộn cả hai (mỗi loại >= 10% số dòng có thụt). Khuôn: `<cỡ><tb|sp>`')
    call add(l:L, '  • AUTO-DETECT INDENT (kiểu VSCode): mở file là quét tối đa `g:haoz_autoindent_maxlines` dòng MỘT LẦN (v7.303: mặc định 1000, trước là 5000 — quét trải đều cả file bằng stride nên 1000 mẫu vẫn phủ toàn file mà nhanh gấp ~5 lần), tự đặt `expandtab`/`noexpandtab` + `tabstop`/ `shiftwidth`/`softtabstop` theo file.  Bỏ qua file md và file không tên (md: `s:MdBufferDefaults()` điền sẵn `b:haoz_indent_unit=4` từ v7.303 -> statusline không phải quét 5000 dòng sau mỗi lần sửa).  Tắt: `let g:haoz_autoindent = 0`; đổi số dòng quét: `let g:haoz_autoindent_maxlines = 800`.  Không chạy lại khi gõ.')
    call add(l:L, '  • (v7.219) THỨ TỰ ƯU TIÊN: (1) **`.editorconfig`** — tìm ngược lên từ thư mục file tới `/`, ghép các section khớp tên file (section sau đè section trước), đọc `indent_style` / `indent_size` / `tab_width`; có file này thì nó THẮNG tất cả. (2) **Auto-detect THIÊN VỀ SPACE**: TAB chỉ được chọn khi số dòng thụt TAB >= 2 lần số dòng thụt space (`g:haoz_indent_tab_ratio`, đặt 1 = đa số đơn thuần); file 50/50 hay 70/30 TAB đều ra space. Bề rộng = DELTA hay gặp nhất khi quét TRẢI ĐỀU CẢ FILE (tối đa `g:haoz_autoindent_maxlines` = 5000 dòng), không có delta thì lấy GCD; file TRỘN vẫn áp theo đa số + dấu `*` (`[2sp*]`). (3) File KHÔNG có dòng nào thụt -> dùng `g:haoz_indent_default` = `''4sp''` (thói quen của bạn). Ép cứng mọi file: `let g:haoz_indent_force = ''4sp''` (mặc định rỗng = không ép). Ép tay 1 buffer: `:IndentSet 4sp` (không gõ gì cũng = 4sp) / `:IndentSet 2sp` / `:IndentSet 4tb`. Chẩn đoán: `:HaozIndent` in số dòng TAB/space, quyết định, `.editorconfig` đọc được và option buffer.')
    call add(l:L, '  • Mục 3 `<filetype>` — filetype/syntax của buffer; buffer RỖNG (chưa có nội dung) hiện `none`, kể cả khi filetype chỉ là `log` do autocmd đặt mặc định.')
    call add(l:L, '  • Mục 4 `Vx` — VERSION của chính file .vimrc này, đọc từ header (`Version  : X.Y`) lúc khởi động -> bump header là statusline tự đổi, không phải sửa thêm chỗ nào. (`g:haoz_vimrc_version`; không đọc được file -> `V?`)')
    call add(l:L, '  • Cửa sổ ĐANG FOCUS (`StatusLine`): nền `#001933` = nền statusline của panel WinList (`WinListSLLabel`), chữ `#00ffff` = đúng màu `CursorLineNr` (số hàng của dòng con trỏ đang đứng).')
    call add(l:L, '  • Cửa sổ KHÔNG focus dùng `StatusLineNC`: chữ xám `#6c6c6c` trên nền `#1c1c1c` -> mờ hẳn, nhìn là biết cửa sổ nào đang làm việc.')
    call add(l:L, '  • `s:StatusLineColors()` + autocmd `ColorScheme` -> màu trên KHÔNG bị `colors/haoz.vim` (`StatusLine` = xanh, `StatusLineNC` = xanh) ghi đè lại mỗi lần đổi colorscheme.')
    call add(l:L, '  • Nền statusline đổi theo mode: `#001933` (Normal), cam `#661900` (Insert), xanh lá `#006619` (Replace). CHỮ giữ nguyên `#00ffff` cho cả 3 mode (`s:haoz_sl_insbg` / `s:haoz_sl_repbg` chỉ đổi nền).')
    call add(l:L, '  • (v7.293) VẠCH CHIA DỌC: ký tự `|` = XANH MUTED `#2f5d87` (sáng hơn nền một chút, KHÔNG dùng cyan `#00ffff` vì quá chói), nền cột = NAVY `#001933` đúng bằng `guibg` của `StatusLine` (bạn haozxje chốt 2026-12-04). PHÂN BIỆT hai màu: `guifg` = màu KÝ TỰ `|`, `guibg` = màu CỘT nền -> `guifg` BẮT BUỘC sáng hơn `guibg`, không thì `|` biến mất (đúng lỗi v7.292: đặt `guifg=#001933`, bạn haozxje báo "mất luôn ký hiệu |"). Đổi độ tương phản: sửa hex Ở CẢ HAI chỗ (dòng `highlight VertSplit` trong khối highlight + augroup `HaozVertSplit`); nhạt hơn `#244a6d`, rõ hơn `#61AFEF`. Augroup phải có vì `colors/haoz.vim` ghi đè nhóm này sau mỗi `:colorscheme` (`guifg=#2c323c` rồi `s:hi("VertSplit", s:blue, ...)`). Lịch sử: v7.291 từng đổi sakura `#ffb7c5` nhưng CHỈ vạch giữa panel termlist và cửa sổ terminal đổi màu, vạch giữa WinList và vùng code vẫn xanh -> vạch đó KHÔNG do `VertSplit` vẽ (nhóm highlight là TOÀN CỤC, một nhóm không thể ra 2 màu). BẮT BUỘC kèm `gui=NONE cterm=NONE term=NONE`: nhóm này mặc định mang `term=reverse cterm=reverse`, để nguyên thì `cterm` ĐẢO fg/bg. (`WinSeparator` chỉ có ở NEOVIM.)')
    call add(l:L, '')

    call add(l:L, '▶ TAB LABEL & WINDOW TITLE')
    call add(l:L, '  • Cả hai luôn hiện tên FILE THẬT, kể cả khi focus đang ở panel WinList/NERDTree — không còn hiện "__WindowList__"')
    call add(l:L, '  • Tab label: `GuiTabLabel()` → tên file + [M] + [RO] CÓ CACHE: chỉ dựng lại khi có sự kiện tab/buffer/window; gõ phím chỉ cập nhật tab hiện tại.  (Trước: tính lại MỌI tab ở mỗi lần redraw -> mở nhiều tab là lag.)')
    call add(l:L, '  • `[M]` TRÊN TAB HIỆN NGAY KHI ĐANG INSERT (v7.225): `s:UpdateCurrentTabLabel()` chạy ở `TextChanged` **và `TextChangedI`** + `InsertLeave` + `BufWritePost` -> vừa gõ ký tự đầu là tab có `[M]`, không đợi thoát Insert, và **nhanh hơn** panel (panel gộp 250ms). Chỉ tính lại ĐÚNG tab đang đứng nên không tốn gì.')
    call add(l:L, '  • BẪY `autocmd` KHÔNG `nested` (v7.226): `:write` của autosave chạy BÊN TRONG autocmd (`InsertLeave`, `BufLeave`, `TabLeave`…) nên Vim **CHẶN `BufWritePost`** -> cache nhãn tab vẫn giữ `[M]` dù file đã ghi xong (panel thì đúng vì đọc trạng thái sống), cho tới sự kiện tab/buffer kế tiếp. Vá 2 lớp: (1) `GuiTabLabel()` **luôn tính lại tab đang vẽ** (`v:lnum`), không trả cache; (2) sau mỗi `silent! write` trong `s:AutoSaveWrite()` gọi `s:TabLabelDirty()` để các tab KHÁC cũng được dựng lại ở lần redraw sau. Đừng "sửa" bằng cách thêm cờ `nested` cho autocmd autosave — dễ thành vòng lặp.')
    call add(l:L, '  • Window title: `GuiTitle()` qua `titlestring`, dạng `<thư mục> — <file> [M] [RO] (tab/tổng) — GVIM`')
    call add(l:L, '  • Cả hai dùng chung `s:IsPanelBuf()` để bỏ qua buffer panel')
    call add(l:L, '')

    call add(l:L, '▶ COMMENT SYSTEM')
    call add(l:L, '  • `cc`        Toggle comment on line (Normal) / range (Visual)')
    call add(l:L, '  • `hh`        Toggle trailing haozxje tag at end of line')
    call add(l:L, '  • `ch`        Toggle leading haozxje tag at start of code — tag có ngày: `[haozxje][YYYYMMDD] <lý do>` (v7.359; format cũ `[haozxje-YYYYMMDD-HHMM]` / `[haoz-…]` / `haoz: [YYYYMMDD-HHMM]` vẫn được nhận khi gỡ tag). Leader auto-detected per filetype: // # % " ; >')
    call add(l:L, '')

    call add(l:L, '▶ SENTENCE INSERT  (GVim: dd / dm)')
    call add(l:L, '  • `dd`  Chèn NGAY câu đầu tiên của `g:haoz_sentences`')
    call add(l:L, '  • `dm`  Menu chọn câu (↑↓ hoặc click chuột, Enter = chèn, Esc = huỷ); nơi không có popup_menu thì dùng inputlist')
    call add(l:L, '  • Câu được chèn thành DÒNG MỚI NGAY DƯỚI dòng con trỏ, con trỏ nhảy xuống dòng vừa chèn; dòng trước/sau KHÔNG bị sửa ký tự nào (chỉ dịch số dòng); `u` = undo 1 bước.')
    call add(l:L, '  • Dòng mới LẤY ĐÚNG LỀ của dòng đang đứng (space/tab như file) -> câu thẳng hàng với code xung quanh; con trỏ đặt ở ký tự đầu câu.')
    call add(l:L, '  • Hàm: `HaozInsertSentenceLine()`, `HaozSentenceMenu()`, `HaozSentenceMenuPick()`; phím map trong `.gvimrc` (ở đó `d` đã disable nên dd/dm không giành mất lệnh nào).')
    call add(l:L, '  • Sửa danh sách câu: trực tiếp trong `g:haoz_sentences`, hoặc `:SentenceAdd <câu>` (trong phiên) / `:SentenceList` (xem).')
    call add(l:L, '  • Chèn bằng `append()` rồi đưa con trỏ xuống dòng mới — KHÔNG dùng `:put =` vì `:execute` hiểu dấu `"` trong câu là COMMENT -> lệnh bị cắt, lỗi `E115: Missing quote`, không chèn được.')
    call add(l:L, '  • Sau khi chèn tự `zv` (mở fold đang che dòng mới) + `redraw` + echo số dòng, để không bị hiểu nhầm là "không chèn được".')
    call add(l:L, '')

    call add(l:L, '▶ AUTO-SAVE & AUTO-FEATURES')
    call add(l:L, '  • Buffer auto-saves (if writable): TextChanged HOÃN 1000ms (`g:autosave_delay`, sửa tiếp thì timer reset); InsertLeavePre, InsertLeave, BufLeave, WinLeave, TabLeave, BufWinLeave, FocusLost, VimLeavePre, CursorHold(I) ghi NGAY buffer VỪA rời. Danh sách event được đăng ký bằng vòng lặp + `exists(''##Event'')` -> Vim cũ thiếu `InsertLeavePre` (chỉ có từ Vim 8.2) KHÔNG còn báo `E216` và KHÔNG cắt phần còn lại của file .vimrc. -> Nhấn Esc là file trên đĩa đã đổi NGAY, không chờ 1 giây. (v7.303) FILE LỚN (>= `g:autosave_big_bytes` mặc định 1MB, hoặc >= `g:autosave_big_lines` mặc định 5000 dòng): các event rời/InsertLeave/CursorHold chỉ HẸN giờ `g:autosave_big_delay` (1500ms) mới ghi (`s:AutoSaveBigDefer()` — mỗi buffer 1 timer riêng trong `s:autosave_big_timers`) để Esc không bị treo vì ghi file 3-4MB qua NFS; TextChanged timer và `:w` vẫn ghi như cũ; `VimLeavePre` ghi NỐT mọi buffer lớn đang chờ trước khi thoát. Về hành vi cũ: `let g:autosave_big_bytes = 0` + `let g:autosave_big_lines = 0`.')
    call add(l:L, '  • DIFF/GDIFF: mỗi sự kiện rời cửa sổ/tab đều ghi buffer đang sửa (`<abuf>` được truyền vào), và timer còn fallback: nếu buffer đó không còn là buffer hiện tại thì `s:AutoSaveWrite()` tự nhảy sang cửa sổ/tab đang hiện nó (`noautocmd`), ghi, rồi quay lại chỗ cũ -> không cần focus tab đã sửa mới chịu ghi.')
    call add(l:L, '  • Đang gõ trong Insert CHƯA ghi (không có TextChangedI) -> thoát Insert là ghi. Điều kiện: `&modified`, không readonly, modifiable, buftype rỗng, có tên file (WinList/NERDTree/help không bị ghi). Tắt hẳn: `let g:autosave_enable = 0`')
    call add(l:L, '  • Unset filetype auto-defaults to "log" on read')
    call add(l:L, '  • `*.md` mang ft `md`, KHÔNG gọi `md#setup()` (7 phím leader `\= \- \l \x \t \z \p` của plugin đã bỏ; chỉ giữ fold + lệnh)')
    call add(l:L, '  • FTPPLUGIN md ĐÃ TẮT: đầu file `~/.vim/ftplugin/md.vim` có công tắc `g:md_ftplugin_enable` (mặc định 0 -> `finish` ngay). Buffer .md CHỈ còn syntax tô màu + fold/nowrap của vimrc. Bật lại toàn bộ tính năng md: `let g:md_ftplugin_enable = 1`. → plugin `hughbien/md-vim`; bản riêng của haozxje CHỈ 2 file: `~/.vim/syntax/md.vim` + `~/.vim/ftplugin/md.vim` (repo KHÔNG có autoload/ — md#setup nằm ngay trong ftplugin). Ngôn ngữ trong fence: `g:md_fenced_languages` (sv, v, c, …) Bản riêng: chữ thường TRẮNG; **đậm**/*nghiêng* đổi sang REGION nên tô được cả khi xuống dòng; dòng thụt 4 space VẪN có syntax (tắt: `let g:md_indent_is_code = 0`); mục list chia 3 cấp màu theo độ thụt (0-3 / 4-7 / >=8 space). `code` chứa `/` (đường dẫn) = XANH BIỂN; dấu ``` mở/đóng fence = CAM (không nền).  NỀN XÁM `g:md_fence_bg` có cạnh TRÁI = lề NHỎ NHẤT của khối (các dòng THẲNG CỘT) và chạy tới HẾT DÒNG; cạnh phải cũng thẳng hàng nên thành hình chữ nhật.  Mặc định `#363636` = đúng màu `highlight CursorLine` trong vimrc. Cạnh phải thẳng hàng nhờ formatter đệm space cuối dòng trong fence (`let g:md_fence_pad = 0` để tắt; `g:md_fence_bg = ''NONE''` để tắt hẳn nền).  Chữ có màu riêng vẫn giữ màu. Nền do ftplugin/md.vim vẽ bằng matchaddpos (`s:FenceBgApply`), KHÔNG bằng syntax: `syn keyword` đứng đầu dòng luôn thắng syn match/region nên tô nền bằng syntax thì dòng mở đầu bằng bit/if/constraint/end bị mất nền. BẢNG markdown cũng được tô nền y như khối ``` (`g:md_table_bg = 0` để tắt); dòng phân cách `| --- |` màu XANH BIỂN giống path (mdTableHead). Phím: CHỈ `za` (toggle fold hiện tại) + `zo` (toggle tất cả) FORMAT: TẮT HẾT.  Không tự format khi mở/sửa/ghi file, và `:MdFormatTable` cũng đã tắt (chỉ báo "disabled").  Chỉ còn SYNTAX tô màu.  Nếu thật sự cần: `:MdFormat` (format cả file) hoặc bật tự format bằng `let g:md_autoformat = 1`. `indentexpr` giữ lề mục con; `<Tab>` (sw=4) để lùi thêm 1 cấp. (Code căn bảng vẫn còn nguyên trong ftplugin, nhưng KHÔNG chạy ở đâu cả vì format đã tắt — bật lại bằng g:md_autoformat=1 hoặc gọi :MdFormat.)')
    call add(l:L, '  • (v7.301) NOTE TEXT THUẦN (khuôn 2026-12-15, README §16): note mở đầu bằng dòng "0 Contents" được syntax/md.vim tô theo chế độ text thuần — đề mục số+space (1 / 1.1 / 1.1.1, thụt (cấp-1)*4), vùng 0 Contents, bullet "- " (đỏ/vàng/cyan theo thụt 4-7 / 8-11 / >=12), bảng text thẳng cột + dòng kẻ "-+-", `[image: …]`, link "(http…)", dòng "---". Code = dòng thụt sâu hơn: chữ trắng thường (không fence, không tô theo ngôn ngữ). Note markdown cũ (đầu file "# Contents") vẫn tô đúng như trước. Ép chế độ: `let g:md_plain_text = 0` (markdown) / `1` (text thuần).')
    call add(l:L, '  • (v7.364) md.vim CHẾ ĐỘ TEXT THUẦN NHẬN THÊM NOTE MỞ ĐẦU BẰNG SỐ: ngoài dòng "0 Contents", nếu dòng 1 dạng "1 …" / "1.1 …" (`^\s*\d\+\(\.\d\+\)*\s\+\S` và không bắt đầu bằng `#`) cũng vào chế độ text thuần — bạn haozxje báo 2026-12-30 file Notes.md mở đầu "1 Weekly Task" trên Windows bị tô trắng. Muốn ép markdown: `let g:md_plain_text = 0`.')
    call add(l:L, '  • (v7.302) TỰ ĐỘNG LƯU SESSION (bạn haozxje yêu cầu 2026-12-15): autocmd `HaozSessionAuto` trên `TabNew,TabClosed,WinNew,BufReadPost,BufNewFile` (+ `WinClosed` nếu Vim có) gọi `s:SessionAutoSchedule()` — debounce `g:session_auto_delay` (1200 ms), timer gọi `s:SessionAutoTick()` -> `s:SessionSnapshot()` -> so chuỗi chuẩn hoá `s:SessionSig(tabs)` (chỉ path+name theo thứ tự + dir của từng tab; BỎ active/w/h/nr — đổi focus hay WinList sync lệch width không sinh file) với `s:session_auto_sig`; trùng thì bỏ, khác thì `s:WriteSession(data, ''auto'', 1)` (im lặng) -> `session-auto-<stamp>.json`. Kèm sửa lỗi cũ `s:CollectLayoutLeaves()`/`s:PruneLayout()`: `winlayout()` trả dạng LỒNG `[''row'', [con, con…]]` — bản cũ duyệt `node[1:]` nên so List với ''leaf'' nổ E691 trên Vim mới và bỏ sót cửa sổ khi chia nhánh; nay duyệt đúng list con (bỏ cả cửa sổ terminal khi xét hướng chia). `s:PruneSessions()` giờ xoá `session-auto-*` cũ nhất trước khi chạm `g:session_max = 20`, hết auto mới xoá file cũ nhất nói chung. `s:RestoreSession()` thành wrapper: bật `s:session_restoring`, huỷ timer, gọi `s:RestoreSessionInner()`, trong `finally` tắt cờ + ghi `s:session_auto_sig` theo trạng thái vừa khôi phục. `s:SaveSession()` lưu tay xong cũng cập nhật `s:session_auto_sig` để auto không ghi trùng. Công tắc: `g:session_auto` (1), `g:session_auto_delay` (1200), `g:session_auto_label` (''auto''), `g:session_auto_arm_ms` (1500).')
    call add(l:L, '  • (v7.303) TỐI ƯU HIỆU NĂNG FILE LỚN (bạn haozxje yêu cầu 2026-12-15, giữ nguyên mọi tính năng): (1) `s:MdBufferDefaults()` điền sẵn `b:haoz_indent_unit=4 / tabs=0 / mixed=0` -> `StatusIndent()` không còn gọi `s:DetectIndentInfo()` quét ~5000 dòng sau MỖI lần sửa note md (đo trên file 35k dòng, máy nhanh: 111ms -> 0.03ms/lần). (2) `g:haoz_autoindent_maxlines` mặc định 5000 -> 1000 (vẫn quét trải đều cả file bằng stride). (3) `syntax/md.vim` chế độ text thuần bỏ `syn region mdToc` (bullet TOC dùng chung `mdListItem..3` theo thụt, số vàng `mdTocNum` toàn cục), `syn sync minlines=1 maxlines=10` thay 120/360 -> không quét ngược 120 dòng mỗi lần vẽ lại; chế độ markdown cũ giữ nguyên. (4) autosave file lớn: `s:AutoSaveIsBig()` (>= `g:autosave_big_bytes` 1MB hoặc >= `g:autosave_big_lines` 5000 dòng) -> các event InsertLeave/BufLeave/WinLeave/TabLeave/FocusLost/CursorHold chỉ HẸN giờ `g:autosave_big_delay` (1500ms, mỗi buffer 1 timer trong `s:autosave_big_timers`), TextChanged cũng hẹn `big_delay`, `VimLeavePre` ghi nốt mọi buffer lớn đang chờ; tắt tối ưu: big_bytes=0 + big_lines=0. (5) `s:HaozIndentLineRefresh()` bỏ qua `IndentLinesReset` khi cửa sổ đã có vạch và shiftwidth không đổi. Kết quả đo local (Vim 9.1, file USB3 35k dòng): StatusIndent 111ms -> 0.03ms; syntax ~6ms -> ~2ms mỗi màn hình.')
    call add(l:L, '  • (v7.304) KHỐI CODE ``` … ``` TRONG NOTE TEXT THUẦN (bạn haozxje yêu cầu 2026-12-15: "md block, chỉ cho code thôi"): `syntax/md.vim` — khối FENCE (`syn region mdPreCode matchgroup=mdFence`) + include theo ngôn ngữ được đưa ra NGOÀI nhánh markdown để DÙNG CHUNG cả 2 chế độ. Chế độ text thuần (`0 Contents`) nay tô được khối ```[ngôn ngữ] … ```: dòng mở/đóng CAM, bên trong theo cluster ngôn ngữ (`g:md_fenced_languages`) hoặc `mdPreCode` trắng nếu không ghi tên. Sync trong chế độ text thuần chọn động: `search(''```'', ''nw'') > 0` -> minlines=120 maxlines=360 (như markdown), không có fence -> minlines=1 maxlines=10 (giữ hiệu năng v7.303). `plain_md_check.py` bỏ qua nội dung trong khối ``` và kiểm fence thụt cột nội dung, closing khớp thụt, fence chưa đóng; `style/plain_md_style.md` 2.7, `plain_md_sample.md`, README §16.6 + checklist, `temp/vault2txt.py` (giữ lại fence + tên ngôn ngữ khi convert; fence toàn bảng markdown vẫn thành bảng text như cũ) đã cập nhật.')
    call add(l:L, '  • (v7.305) WINLIST MẶC ĐỊNH ĐÓNG + TOGGLE RIÊNG TỪNG TAB (bạn haozxje yêu cầu 2026-12-16): `g:winlist_always` mặc định 1 -> 0 (không tự mở lúc khởi động, không dựng panel ở tab mới); trạng thái bật/tắt lưu ở biến tab-local `t:winlist_on` (helpers `s:WinListTabState()`/`s:WinListTabSet()` thay dict theo số tab `g:winlist_tab_open` cũ — tab đóng/di chuyển vẫn đúng). `CombinedPanelToggle()` KHÔNG còn đổi `g:winlist_enabled` (tắt ở tab này không ảnh hưởng tab khác); `CombinedPanelOpen()` đặt tab ON, `CombinedPanelClose()` đặt tab OFF; `WinListOnTabNew()` đặt tab mới OFF; `WinListOnTabEnter()`/`EnsureWinListInTab()` chỉ làm việc khi tab đó ON (hoặc `g:winlist_always = 1` kiểu cũ); `WinListOnTabLeave()` đồng bộ OFF nếu panel đã bị đóng tay. NERDTree: `PanelOpenWithNERDTree()` chỉ mở kèm WinList khi tab ON (hoặc always=1) — không tự bật WinList. Bỏ auto-open WinList ở session restore `s:BuildTabFromSnapshot()`, `ReopenLastClosedTab()` và restore tab đóng — tab dựng lại mặc định đóng. `s:StartupWinList()` chỉ chạy khi `g:winlist_always = 1` (đã sửa guard). Test headless: toggle tab1 không ảnh hưởng tab2/tab3; tabnew OFF; NERDTree bật/tắt không mở WinList khi tab OFF, giữ WinList khi tab ON; BuildTabFromSnapshot/WinListOpen/WinListClose đúng.')
    call add(l:L, '  • (v7.306) WINLIST BẬT LẠI THEO MẶC ĐỊNH (bạn haozxje yêu cầu 2026-12-16: "không quen khi thiếu winlist -> bật nó lên từ ban đầu"): thêm `g:winlist_default_on` mặc định 1; `s:WinListTabState()` trả `gettabvar(t, ''winlist_on'', g:winlist_default_on)` -> tab chưa có cờ coi là ON; `WinListOnTabNew()` đặt tab mới = `g:winlist_default_on` (1); `s:StartupWinList()` mở panel lúc khởi động khi tab đang ON (không cần `g:winlist_always=1`). GIỮ nguyên tính năng toggle riêng từng tab của v7.305: `wl` tắt ở tab nào thì tab đó về OFF (`t:winlist_on=0`) và không tự mở lại khi quay lại tab; tab khác/tab mới vẫn ON; NERDTree mở kèm WinList nếu tab đang ON. Muốn quay lại mặc định đóng như v7.305: `let g:winlist_default_on = 0`.')
    call add(l:L, '  • (v7.307) GIẢM BỀ NGANG WINLIST 50 -> 36 CỘT (bạn haozxje yêu cầu 2026-12-16: "giảm xuống còn 36"): `g:winlist_width = 36` (vẫn trong khoảng 15..60 và <= nửa màn hình). Muốn đổi: sửa `let g:winlist_width`.')
    call add(l:L, '  • (v7.308) WINLIST NỘI DUNG GỌN — GOM THEO THƯ MỤC, BỎ TERMINAL, STATUSLINE HIỆN TỔNG FILE (bạn haozxje yêu cầu 2026-12-16): `WinListBuildAllTabLines()` chỉ liệt kê FILE của mỗi tab, gom theo thư mục chung: dòng heading đường dẫn (rút gọn / full_path) rồi các file của thư mục đó bên dưới (`N: tên [+]`, active `>`), số N vẫn theo thứ tự cửa sổ; KHÔNG còn dòng `0: [terminal]`/`(shell)`. Sửa parser theo layout mới: `s:WinListEntryDir()` lùi lên tìm heading phía TRÊN; `s:WinListEntryLine()` click heading thư mục -> entry đầu tiên bên dưới; `WinListJump()` bỏ nhánh terminal; `s:WinListWindowInTab()` đếm số thứ tự bỏ cửa sổ terminal; `WinListApplySyntax()` WinListPath khớp dòng cột 0 (thay `^\s\+[…/]`). Thêm `s:WinListTotalFiles()` và `WinListStatusLine()` hiện `<N> files · tab/total` ở cuối statusline panel. Sửa bug regex cũ `^~/` -> `^\~/` trong `s:WinListBestBuffer()` (Vim coi `~` là chuỗi thay thế trước đó -> E33 khi chưa có :s, làm nhảy từ WinList lỗi).')
    call add(l:L, '  • (v7.309) WINLIST PHẲNG — BỎ HEADER TAB, BỎ DẤU `>` HIỂN THỊ, HIGHLIGHT FILE HIỆN TẠI (bạn haozxje yêu cầu 2026-12-16): `WinListBuildAllTabLines()` duyệt mọi tab/cửa sổ, chỉ lấy file (bt rỗng/acwrite; bỏ WinList/NERDTree/terminal/đặc biệt), gom theo thư mục thật (`dirpath`) — dòng heading `…/dir` rồi các file của thư mục đó (v7.310 bỏ đánh số file); KHÔNG in `=== Tab N ===`. File active = `s:CurrentContentBuf()` của tab hiện tại: line có marker nội bộ `> ` (padding đủ bề ngang) + `WinListApplySyntax()` thêm `WinListActiveMark /^>/ contained conceal cchar= ` nên `>` bị ẩn thành space, chỉ còn NỀN XANH của WinListActive + chữ trắng. `s:WinListGoWindow()` đổi thành quét tab hiện tại -> prefer_tab -> mọi tab còn lại; `WinListJump()` bỏ đoạn quét header tab, chỉ parse entry/heading rồi FocusEntry(…, -1, 0). `s:WinListEntryDir()`/`EntryLine()` giữ nguyên từ v7.308. Đã test: phẳng 2 tab/6 file gom 4 thư mục đúng, không còn dòng `=== Tab`, active line conceal [1, " ", 2] + bg #003366, nhảy từ tab 2 sang file ở tab 1 OK.')
    call add(l:L, '  • (v7.310) WINLIST `[x]` TAB + STATUSLINE TỔNG (bạn haozxje yêu cầu 2026-12-16): BỎ số thứ tự file; mỗi entry chỉ còn `  [x] tên_file [+]` với `x` = số thứ tự TAB (1-based) nơi file đang mở, active `> [x] tên_file` (dấu `>` vẫn ẩn bằng conceal nên thẳng cột với dòng thường); thêm highlight `WinListTab` / `WinListActiveTab` vàng #e5c07b bold; các regex parse entry đổi thành `^[> ]*\[\d\+\] ` (`s:WinListEntryName`, `s:WinListEntryLine`, `WinListJump`). `WinListStatusLine()` đổi thành `[winlist] <N> files <M> tabs` (N = tổng file đang mở, M = tổng số tab); bỏ danh sách Tabs và vị trí tab/total.')
    call add(l:L, '  • (v7.311) FIX WINLIST KHÔNG TỰ MỞ Ở CÁC TAB KHÁC + STATUSLINE ĐẾM FILE DUY NHẤT (bạn haozxje báo 2026-12-16): (1) `WinListOnTabLeave()` trước đây thấy `s:WinListTabState()` (mặc định ON cho tab chưa set) mà `!WinListIsOpen()` là đặt `t:winlist_on = 0` — nên tab mới tạo chưa kịp mở panel mà bị rời đi ngay (vd. `gvim -p` mở nhiều tab, NERDTree `T` mở tab mới rồi quay về tab cũ, session restore dựng nhiều `tabnew`) bị khoá OFF vĩnh viễn. Nay chỉ đồng bộ OFF khi tab được set TƯỜNG MINH `t:winlist_on == 1` VÀ `t:winlist_opened == 1` (marker mới, đặt trong `CombinedPanelOpen()` khi panel thực sự mở; `WinListOnTabNew()` đặt 0) mà panel không còn (đóng tay bằng `:q`/`:close`). Tab mặc định-ON chưa mở panel giữ nguyên trạng thái -> lần vào tab sẽ do `TabEnter`/`s:EnsureWinListInTab()` mở panel. (2) `s:WinListTotalFiles()` đếm theo dict `l:seen` key = `fnamemodify(bufname(buf), '':p'')` (file chưa có tên key `buf:<nr>`) -> file trùng path mở ở nhiều tab/split chỉ cộng 1 vào statusline `[winlist] x files y tabs`. (3) `s:SessionFiles()` sort MỚI NHẤT LÊN ĐẦU cho F2 session picker: khoá chính là trường `saved` trong JSON (`YYYY-MM-DD HH:MM:SS`, giảm dần — đúng thứ tự đang hiện trên dòng `===`), thiếu/hỏng mới fallback stamp `YYYYMMDD-HHMMSS` trong tên file rồi mtime; tie-break mtime (`s:SessionSortKey()`).')
    call add(l:L, '  • (v7.312) SỬA HÀM TAB / SHIFT-TAB (bạn haozxje yêu cầu 2026-12-16): `VisualModeTab()`/`VisualModeShiftTab()` + `NormalModeTab()`/`NormalModeShiftTab()` trước đây dùng `leadlen / sw` (floor khi Tab, `(leadlen-1)/sw` khi Shift-Tab) nên dòng lệch cấp (vd. 7 space với sw=4) bị xếp sai — Tab 4/7/4 ra 8/8/8 làm mất cấp lồng `begin/test/end`, Shift-Tab dòng 14 ra 12 (chỉ bớt 2 thay vì 1 cấp). Nay quy đổi về CẤP GẦN NHẤT trước (`s:TabIndentLevel()`: `(width + (sw-1)/2) / sw`, hoà giữa 2 cấp lấy cấp nhỏ) rồi ±1 cấp: 4/7/4 Tab → 8/12/8; Shift-Tab 8/14/8 → 4/8/4, 8/11/8 → 4/8/4, 4/7/4 → 0/4/0. Bỏ qua dòng trống khi indent/outdent visual (không sinh trailing space); dùng `strdisplaywidth()` cho tab; `s:TabShiftWidth()` fallback shiftwidth 0 -> tabstop -> 4.')
    call add(l:L, '  • (v7.313) VẠCH INDENT THEO CẤP ĐỨT/LIỀN (bạn haozxje yêu cầu 2026-12-16): đặt `g:indentLine_char_list = [''┃'', ''│'', ''╎'', ''┆'']` — cấp càng NÔNG càng liền, càng SÂU càng đứt nhiều mạch: level1 `┃` (liền đậm), level2 `│` (liền mảnh), level3 `╎` (double dash), level4 `┆` (triple dash, đứt nhiều nhất); sâu hơn 4 cấp thì lặp lại. Vẫn là conceal 1 màu `Conceal` (#363636) nên chỉ phân biệt bằng hình dạng nét, không đổi màu từng cấp.')
    call add(l:L, '  • (v7.314) CURSORCOLUMN: TẮT MẶC ĐỊNH + `<F4>` TOGGLE (bạn haozxje yêu cầu 2026-12-16): đổi `set cursorcolumn` → `set nocursorcolumn` (dòng ngang `cursorline` giữ nguyên BẬT); gắn `nnoremap <F4> :call HaozToggleCursorColumn()<CR>` + `inoremap <F4> <Esc>:call HaozToggleCursorColumn()<CR>` (F4 trước đây trống). Gọi tay vẫn được `:call HaozToggleCursorColumn()` hoặc `:set cursorcolumn!`. Không lưu giữa phiên — mở lại gvim là TẮT.')
    call add(l:L, '  • (v7.315) INDENT LINE: MẶC ĐỊNH 3 ĐỨT `┆`, CẤP HIỆN TẠI ĐỔI NÉT LIỀN ĐẬM `┃` (bạn haozxje 2026-12-16): bỏ `g:indentLine_char_list` xoay vòng — mọi cấp đều dùng `g:indentLine_char = ''┆''` (light triple dash). Thêm cơ chế active guide trong plugin `indentLine.vim` (CẦN COPY kèm `.vim/plugin/indentLine.vim`): `g:indentLine_highlight_active = 1`, `g:indentLine_active_char = ''┃''` (heavy vertical); `s:ActiveUpdate()` tính cấp hiện tại của dòng con trỏ (cột `((indent-1)/sw)*sw+1`), quét block quanh con trỏ tối đa `g:indentLine_active_max_scan`=300 dòng (dùng `indent()` trong C nên nhanh), rồi thêm 1 match `Conceal` priority 50 đè lên cột đó để đổi ký tự thành `┃`; debounce `g:indentLine_active_delay`=30ms qua `CursorMoved/CursorMovedI/WinEnter/BufEnter/TextChanged/TextChangedI(guard exists)/InsertLeave/InsertEnter`; tự xoá khi `IndentLinesDisable`. Chi phí: thêm 1 match/window + quét tối đa 600 dòng sau mỗi lần dừng con trỏ 30ms, không chạy mỗi phím gõ nên gần như không lag; tắt bằng `g:indentLine_highlight_active = 0`.')
    call add(l:L, '  • (v7.316) FIX ACTIVE INDENT GUIDE ĐÚNG CỘT CON TRỎ (bạn haozxje báo 2026-12-16): `s:ActiveUpdate()` trước lấy cột `((indent-1)/sw)*sw+1` (vạch của cấp CHA, lệch trái 1 cấp so với dòng con trỏ) -> đổi thành `l:col = indent(line('.')) + 1` = cột ký tự đầu tiên của dòng con trỏ (thẳng cột con trỏ khi đứng đầu dòng nội dung). Với dòng thụt đúng bội shiftwidth, ví dụ function (0) → for (4) → for (8) → if (12) → if (16): con trỏ ở dòng indent 16 → vạch `┃` ở cột 17 (trên các dòng con indent 20 của block đó), không còn ở cột 13 của block cha.')
    call add(l:L, '  • (v7.317) FIX MẤT VẠCH ACTIVE Ở DÒNG CÙNG CẤP (vd. `let` cùng cấp với `if`) (bạn haozxje 2026-12-16): trước chỉ quét block với `indent >= col` (indent+1) nên dòng `let` indent16 có col17 không có dòng con ngay dưới → mất vạch `┃`. Nay `s:ActiveScanBlock(lnum, thresh, col, maxscan)` quét theo mức thụt lề của CHÍNH dòng con trỏ (`indent >= w_cur`), lấy cả dòng ngang cấp: nếu trong block có dòng sâu hơn (`indent >= col`, vd. 2 dòng con indent20 dưới `if`) thì vạch cột 17 vẫn sáng `┃` kể cả khi con trỏ đứng ở `let`/`endif` cùng cấp; nếu dòng con trỏ là dòng LÁ không có dòng con nào sâu hơn thì fallback về vạch sâu nhất đang hiện trên dòng đó (`((w-1)/sw)*sw+1`) để không mất vạch.')
    call add(l:L, '  • (v7.318) ACTIVE INDENT LINE MÀU XANH NỀN CURSOR + TRÁNH CONCEAL ĐÈ CHỮ (bạn haozxje 2026-12-16, GVim 9.1): (1) Trên Vim/GVim có `+popupwin` (`exists(''*popup_create'')`): bỏ hẳn matchadd conceal overlay cho vạch active — vẽ ký tự `┃` bằng POPUP 1 cột trong suốt (`s:ActivePopupShow()` tạo popup tại screenpos các dòng con đủ indent>=col, mask các dòng trống xen kẽ; `s:ActivePopupClose()` đóng/tạo lại mỗi lần cập nhật; close khi WinLeave/TabLeave/BufLeave; cập nhật thêm event `WinScrolled`/`VimResized`) với highlight `IndentLineActivePopup` màu `g:indentLine_active_color` mặc định `[''#001933'', 17]` = đúng `guibg` CursorLine (#001933). Nhờ không còn match conceal thứ 2 ở cột active nên không còn lỗi che/mất chữ (vd. `matchlist`). (2) Vim cũ không popup: vẫn fallback matchadd `Conceal` cchar `┃` như cũ.')
    call add(l:L, '  • (v7.319) HIGHLIGHT TAB HIỆN TẠI TRÊN GVIM 9.1 GIỐNG VIM 8 (bạn haozxje 2026-12-16): GVim 9.1 dùng GTK GUI tab pages tự vẽ nền nên bỏ qua `guibg` của `TabLineSel` -> chỉ đổi chữ, khó phân biệt. Trong `if has(''gui_running'')` thêm `guioptions-=e` (tắt GUI tab pages, dùng tabline trong cửa sổ Vim) + `set tabline=%!HaozTabLine()`: hàm mới `HaozTabLine()` (đặt cạnh `GuiTabLabel()`) vẽ clickable `%nT` cho từng tab, dùng chung `s:BuildTabLabel()` (tên file + [M] + [RO]), chọn `%#TabLineSel#` cho tab hiện tại và `%#TabLine#` cho tab khác, cuối cùng `%#TabLineFill#%T`. Đổi `TabLineSel` thành chữ trắng đậm trên nền NAVY `#001933` (ctermfg=231 ctermbg=17 gui=bold) — `TabLine` xám #888888/đen, `TabLineFill` đen. Muốn màu khác chỉ sửa dòng `highlight TabLineSel`.')
    call add(l:L, '  • (v7.320) FIX TABLINE GVIM 9.1 + MÀU ACTIVE INDENT LINE (bạn haozxje 2026-12-17): (1) Lỗi tab không đổi là do câu `set guioptions-=mTe`: Vim chỉ bỏ được MỘT cờ mỗi lệnh (`-=` so khớp nguyên chuỗi con) nên `mTe` không khớp gì -> cờ `e` vẫn còn, GUI tab pages GTK vẫn hiện. Tách thành `set guioptions-=m`, `set guioptions-=T`, `set guioptions-=e` -> tabline do Vim vẽ (`HaozTabLine`, `TabLineSel` nền navy #001933 chữ trắng đậm) mới thực sự thay GUI tab pages. (2) `g:indentLine_active_color` đổi từ `[''#001933'', 17]` sang `[''#2f5d87'', 24]` = đúng `guifg` của thanh chia dọc `VertSplit` (xanh sáng hơn một chút, không chói).')
    call add(l:L, '  • (v7.321) FIX THOÁT VISUAL LINE KHI BẤM LÊN/XUỐNG + VẠCH ACTIVE NÉT LIỀN MẢNH (bạn haozxje 2026-12-17): (1) khi đang ở Visual/Select mode (`mode()` khớp `^[vV^VsS]`), `s:ActiveUpdate()` gọi `s:ActiveClear()` và KHÔNG tạo/cập nhật popup vạch active — tránh popup overlay bật/tắt trong lúc kéo chọn làm GVim 9.1 thoát Visual mode khi bấm mũi tên lên/xuống. Rời Visual xong popup hiện lại nhờ thêm autocmd `ModeChanged` (guard `exists(''##ModeChanged'')`) + CursorMoved như cũ. (2) `g:indentLine_active_char` đổi từ `┃` (heavy) sang `│` (LIGHT VERTICAL) — vạch cấp hiện tại là nét liền mảnh màu VertSplit #2f5d87; nền các cấp vẫn `┆` đứt 3 gạch.')
    call add(l:L, '  • (v7.322) BỎ POPUP OVERLAY -> ACTIVE INDENT LINE BẰNG TEXTPROP (hết bug chuột/Ctrl-L/Visual) + FIX MENU-TOOLBAR & TABLINE GVIM 9.1 + FIX AUTOINDENT 2sp/4sp (bạn haozxje 2026-12-17): (1) Thay popup 1 cột bằng text property: plugin thêm nhóm IndentLineActive (guifg #2f5d87 cterm24), che ô space ở cột active bằng matchadd Conceal cchar rỗng (0 width) rồi prop_add kiểu IndentLineActiveText text ┆ chèn virtual text ┆ màu xanh đúng cột — mặc định các cấp vẫn ┆ đứt 3 gạch; không còn cửa sổ popup nên không chặn chuột/scroll, không làm thoát Visual, không ảnh hưởng Ctrl-L. Khi buffer mở ở nhiều hơn 1 cửa sổ thì fallback conceal cchar │. (2) GUI options: gom vào HaozApplyGuiOptions() gọi lúc source + autocmd GUIEnter,VimEnter (sau khi GUI khởi động) để ẩn menu/toolbar (guioptions-=m, -=T), tắt GUI tab pages (-=e) và bật tabline Vim vẽ HaozTabLine (tab hiện tại trắng đậm trên nền navy #001933); F10 vẫn toggle menu/toolbar nếu cần. (3) Autoindent: s:HaozAutoIndent() không set b:haoz_indent_done trước các điều kiện sớm nữa (bỏ skip bufname rỗng), thêm autocmd retry BufReadPost,BufWinEnter,BufWritePost,InsertLeave,TextChanged khi buffer chưa đủ điều kiện lúc FileType -> hết cảnh statusline báo [2sp] mà shiftwidth/softtabstop vẫn 4.')
    call add(l:L, '  • (v7.323) FIX Ctrl-V PASTE VM <-> VSCODE + KHÔNG TĂNG INDENT KHI DÁN TRONG INSERT (bạn haozxje 2026-12-17): (1) ClipPull() giờ lấy clipboard TƯƠI mỗi lần dán từ công cụ hệ thống (wl-paste/xclip/xsel/powershell/pbpaste) để đồng bộ clipboard VSCode/VDP remote, fallback register + nếu không có tool; chuẩn hoá CRLF (ký tự CR) -> LF trước khi setreg. (2) Gộp mapping Ctrl-V cho cả hai trường hợp: Normal :call ClipPull()<CR>p, Visual gvp, Cmdline <C-r>; Insert đổi từ <C-r>+ sang <C-r>=ClipPull()<CR><C-r><C-o> kèm nháy kép đích — <C-r><C-o> chèn LITERAL không autoindent nên dán code nhiều dòng/backslash continuation như HaozToggleFullscreen không tăng indent liên tục. Copy/cut vẫn dùng nháy kép cộng y/d khi có clipboard, hoặc ClipPush khi không có.')
    call add(l:L, '  • (v7.324) FIX INDENT LINE: BỎ VẠCH ĐÔI DO VIRTUAL TEXT + HẾT KHỰNG CON TRỎ (bạn haozxje 2026-12-17): (1) Text property `text` chèn virtual text làm Vim dịch cột `%v` của các match ảo phía sau thêm 1 -> pattern base `%21v` khớp nhầm ô space -> vẽ THÊM 1 vạch cạnh vạch active. Sửa: plugin dùng cột BYTE `%{i}c` thay `%v` khi buffer expandtab (mặc định), cả pattern base lẫn pattern che space của active; file dùng tab vẫn giữ %v. (2) `s:ActiveTextShow()` chỉ thêm property cho các dòng ĐANG HIỂN THỊ (w0..w$) thay vì cả block tới 600 dòng, và cache signature [buf,changedtick,col,top,bot,w0,w1,active_char] trong `w:indentLine_activeSig` — di chuyển con trỏ trong cùng block không xoá/tạo lại property nên không còn khựng 1 nhịp; thêm lại event WinScrolled/VimResized để cập nhật khi cuộn cửa sổ.')
    call add(l:L, '  • (v7.325) FIX CON TRỎ KẸT 2 LẦN KHI ĐI QUA VẠCH ACTIVE (bạn haozxje + ảnh 40): fallback cũ khi block không có dòng con sâu hơn (vd. dòng continuation indent12 toàn khối cùng cấp) chọn vạch cấp cha col < indent → ô space bị che 0-width nằm NGAY TRÊN dòng con trỏ nên bấm Left phải 2 lần mới qua. Bỏ fallback: nếu `ActiveScanBlock` báo không có dòng nào `indent >= col` thì gọi `s:ActiveClear()` và không vẽ active guide (cấp hiện tại không có vạch riêng để tô); nhờ vậy ô che 0-width chỉ nằm trên các dòng con sâu hơn, không bao giờ nằm trên dòng con trỏ → con trỏ di chuyển bình thường.')
    call add(l:L, '  • (v7.326) FIX 2 LỖI ẢNH 41 (bạn haozxje): (1) "KHÔNG MÀU": khôi phục fallback active guide khi block không có dòng sâu hơn (v7.325 bỏ fallback nên mất màu); kẹt con trỏ 2 lần được xử lý bằng cách đặt virtual text của textprop ở cột `col+1` (SAU ô space che 0-width) thay vì `col` — hiển thị y hệt nhưng con trỏ ở cột `col` nằm bên trái glyph nên Left/Right qua glyph chỉ 1 nhịp. (2) "2sp VẼ 4": thêm `s:HaozIndentGuard()` hẹn `timer_start(0)` sau FileType để khôi phục `shiftwidth/tabstop/softtabstop/expandtab` đã dò nếu ftplugin khác (sleuth/verilog...) ghi đè, rồi refresh indentLine; plugin thêm `s:EnsureWidth()` (lưu `w:indentLine_space`, tự dựng lại match nếu bề rộng đổi mà OptionSet lỡ) nên statusline [2sp] và vạch luôn cùng 2 space.')
    call add(l:L, '  • (v7.327) FIX "SELECT BỊ MẤT MÀU" (bạn haozxje + ảnh 42): nhóm `Visual` mặc định runtime GUI chạy khi `background=dark` mang `guifg=LightGrey`, lệnh cũ `highlight Visual guibg=#003366` không xoá fg nên khi bôi đen mọi chữ thành 1 màu xám nhạt, mất màu syntax. Đổi thành `highlight Visual guifg=NONE ctermfg=NONE guibg=#003366 ctermbg=238 gui=NONE cterm=NONE term=NONE` (fg trong suốt, giữ màu syntax, chỉ đổi nền xanh đậm; bỏ `reverse` mặc định) và khai báo lại trong augroup `HaozVertSplit` trên `ColorScheme` để không bị colorscheme ghi đè.')
    call add(l:L, '  • (v7.328) VISUALNOS = VISUAL (bạn haozxje hỏi ảnh 43 rồi yêu cầu sửa): khi bôi đen xong chuyển sang GVim khác rồi quay lại, cửa sổ mất focus/không sở hữu selection nên Vim vẽ vùng chọn bằng nhóm `VisualNOS` — mặc định runtime chỉ `gui=bold,underline` không có nền nên mất nền xanh, chỉ còn gạch chân. Đặt `VisualNOS` giống hệt `Visual` (`guifg=NONE ctermfg=NONE guibg=#003366 ctermbg=238 gui=NONE cterm=NONE term=NONE`) và khai báo lại trong augroup `HaozVertSplit` trên `ColorScheme`.')
    call add(l:L, '  • (v7.329) FIX VẠCH INDENT LỆCH 1 CỘT (bạn haozxje + ảnh 45): active guide tính cột `w_cur+1` nên khi indent dòng con trỏ không chia hết cho shiftwidth (vd. file thụt 2 space nhưng shiftwidth lệch 3 -> dòng indent 4) vạch xanh nằm SÁT BÊN PHẢI vạch xám thay vì trùng lưới nền (plugin vẽ vạch nền ở các cột `k*sw+1`). Plugin `s:ActiveUpdate` giờ SNAP cột về lưới nền: `(w_cur / sw) * sw + 1` (khi w chia hết sw vẫn ra đúng w+1 như cũ). Đồng thời `s:DetectIndentInfo` thêm bộ đếm `l:div[u]` (số dòng thụt chia hết cho u): nếu delta thắng phiếu nhưng không giải thích được >=75% dòng thụt thì chọn bề rộng phủ >=90% (ưu tiên số lớn khi hoà), và fallback GCD hỏng cũng chọn theo độ phủ -> hết cảnh file 2sp bị dò thành 3sp do nhiều dòng nối dài.')
    call add(l:L, '  • (v7.330) FIX CURSORCOLUMN LỆCH PHẢI 1 Ô KHI BẬT F4 (bạn haozxje + ảnh 46): Vim 9.1 tính `virtcol`/vẽ `cursorcolumn` có cộng virtual text của active indent guide nằm trước con trỏ, nên khi active guide (che space 0-width + prop `┆`) nằm trên chính dòng con trỏ thì vệt dọc cursorcolumn bị đẩy sang phải 1 ô so với con trỏ. Plugin `s:ActiveTextShow()` khi `&l:cursorcolumn` đang BẬT thì LOẠI dòng con trỏ khỏi active prop + thêm match conceal priority 60 khôi phục ô space bình thường trên dòng đó (vạch xám như thường lệ), các dòng khác trong block vẫn xanh; `HaozToggleCursorColumn()` gọi `HaozIndentActiveRefresh()` (plugin) qua timer 0 để cập nhật ngay khi bấm F4 (thêm cả `OptionSet cursorcolumn -> s:ActiveSchedule()`). Khi cursorcolumn TẮT hành vi cũ giữ nguyên.')
    call add(l:L, '  • (v7.331) FIX "GIỰT HÀNG" KHI BÔI ĐEN 1-2 CHỮ (bạn haozxje + ảnh 47): `concealcursor` mặc định của plugin là `inc` (thiếu `v`), nên vừa vào Visual mode Vim BỎ conceal trên dòng con trỏ: ô space đang bị active guide che 0-width lộ ra thành space rỗng (rộng 1) trong khi virtual text `┆` vẫn còn (~30ms tới khi debounce ActiveClear) -> cả dòng dịch phải 1 ô rồi lại về, nhìn như giựt hàng. Đổi mặc định thành `invc` (giữ conceal cả trong Visual) nên độ rộng dòng không đổi khi vào/thoát Visual; active guide vẫn tự tắt như cũ sau debounce.')
    call add(l:L, '  • (v7.332) INDENT CÓ PHẦN DƯ ĐẦU BLOCK (bạn haozxje đề xuất): nhiều người thêm 1..sw-1 space trước cả block (vd. sw=4 nhưng các dòng thụt 1,5,9 hoặc 2,6,10...). (1) `s:DetectIndentInfo()` thêm phân bố phần dư `l:rem[u][w%u]` + `s:BestRemPct()`: bề rộng u được coi là khớp nếu một lớp phần dư phủ >=90% dòng thụt (fallback GCD hỏng) hoặc fit >=60% khi delta thắng phiếu; nhờ vậy file block lệch offset vẫn ra đúng unit thay vì rơi về 4. (2) Plugin `indentLine.vim`: với buffer expandtab + không dùng char_list, thay vòng lặp match theo cột cố định bằng MỘT regex tính lưới vạch từ CUỐI phần thụt (`\%(^\s\{sw,}\)\@<= \ze\s\{sw-1}\%(\s\{sw}\)*\%([^ \t]\|$\)`) nên tự bỏ phần dư đầu dòng cho từng dòng — block thụt 9 space (sw4, dư1) có vạch ở cột 6 thay vì 5/9. Active guide: cột `w+1` (khớp lưới offset), fallback dòng lá dùng `w-sw+1` khi w>=2sw, `ActiveScanBlock` trả thêm `deepw` để snap cột active về lưới của dòng con nếu phần dư khác nhau.')
    call add(l:L, '  • (v7.333) FIX DÒ INDENT FILE LỚN BỊ LỆCH 4SP (bạn haozxje + ảnh 49): trước đây file dài hơn `g:haoz_autoindent_maxlines` (1000) bị lấy mẫu nhảy bước `range(1,nlines,stride)` và BỎ đếm delta (chỉ còn GCD các dòng mẫu) — file 2 space mà mẫu rơi vào các dòng thụt bội 4 (hoặc cấu trúc chẵn/lẻ) cho GCD=4 -> statusline [4sp], vạch lưới 4 lệch. Nay chia ngân sách 1000 dòng thành 5 KHỐI LIỀN NHAU rải đều đầu/giữa/cuối file; trong mỗi khối các dòng vẫn liền nhau nên delta +2 vẫn đếm được, `prev=-1` reset đầu khối; tổng số dòng quét vẫn <= cap nên không chậm thêm.')
    call add(l:L, '  • (v7.334) ACTIVE INDENT LINE THEO CỘT DỌC CON TRỎ (bạn haozxje hỏi ảnh 50): nếu con trỏ đang đứng trên ô space thuộc lưới vạch indent trong phần thụt (vd. sw=2, dòng thụt 6 space, con trỏ ở cột 5 -> cột 5 là vạch nền), active guide giờ lấy đúng cột `col(''.'')`/`virtcol(''.'')` của con trỏ thay vì cột `w_cur+1`; điều kiện `(c-1) % sw == w_cur % sw`, `c > sw`, `c <= w_cur`. Con trỏ ở ngoài vùng thụt / cột không thuộc lưới vẫn fallback như cũ (cột cấp hiện tại).')
    call add(l:L, '  • (v7.335) SPAM Ctrl-A / Ctrl-L KHÔNG MẤT VÙNG CHỌN (bạn haozxje yêu cầu): trước đây `nnoremap <C-a> ggVG` chỉ ở Normal nên bấm Ctrl-A lần 2 trong Visual Line gõ `V` làm THOÁT Visual (toggle mất chọn), còn Ctrl-L (`V`) tương tự. Thêm `xnoremap <C-a> <Esc>ggVG` (luôn chọn lại toàn bộ dạng linewise, kết thúc vẫn trong Visual Line) và `xnoremap <C-l> <Esc>gv` (giữ nguyên vùng chọn + mode + con trỏ/anchor); Normal/Insert của Ctrl-L giữ như cũ.')
    call add(l:L, '  • (v7.336) ACTIVE INDENT LINE PHỦ CẢ VẠCH DỌC + GIỮ VẠCH HIỆN TẠI KHI ĐI SÂU (bạn haozxje + ảnh 51): (1) Khi con trỏ đứng trên một vạch indent (guide_mode), trước đây `ActiveScanBlock` quét theo indent dòng con trỏ nên vạch xanh chỉ phủ block nhỏ (vd. 2 dòng). Nay `s:ActiveScanGuide()` + `s:HasGuideAt()` quét trọn các dòng liền nhau THỰC SỰ có vạch nền tại cột đó (`w >= col+sw-1` và `(w-col) % sw == sw-1`) -> phủ hết cả vạch dọc dài. (2) Khi con trỏ di chuyển ngang vào giữa 2 vạch (vd. cột 6 giữa vạch 5 và 7 với sw=2), active giữ vạch vừa rời nhờ `w:indentLine_cursorGuide` cho tới khi con trỏ chạm vạch kế tiếp (hoặc sang dòng khác thì lấy vạch floor theo cột mới).')
    call add(l:L, '  • (v7.337) FIX CON TRỎ LỆCH PHẢI/TRÁI KHI LÊN/XUỐNG + GLITCH DÒNG OFFSCREEN + BỎ Ctrl-Insert (bạn haozxje + ảnh 52/53/54): (1) Active overlay luôn LOẠI dòng con trỏ (không chỉ khi cursorcolumn ON): dòng con trỏ giữ vạch xám conceal gốc rộng 1, các dòng khác vẫn xanh -> cursor không đứng trên ô hide 0-width/virtual text nên cursorcolumn và vẽ cursor không lệch. (2) Thêm `HaozIndentActiveClearNow()` và map `j k G <Down> <Up> <PageDown> <PageUp> <C-e> <C-y> <LeftMouse>` (Normal; Insert thêm các phím mũi tên/Page; các map C-u/C-d/C-b/C-f sẵn có giữ nguyên) qua `HaozBeforeMove()` xoá active overlay ĐỒNG BỘ trước khi di chuyển -> con trỏ không đáp vào ô hide 0-width của dòng đích (hết lệch 1 ô khi click/↓/↑); overlay tự hiện lại sau debounce khi dừng. (3) Hide match của active guide giờ CHỈ phủ vùng đang hiển thị `l:lo..l:hi` thay vì cả block `a:top..a:bot`: dòng mới cuộn vào màn hình chưa có prop (debounce) vẫn hiển thị vạch xám bình thường, không bị hide 0-width thiếu glyph -> hết glitch line/indent sai khi cuộn qua dòng offscreen. (4) Bỏ tính năng Ctrl-Insert: `noremap/noremap!/tnoremap <C-Insert> <Nop>`.')
    call add(l:L, '  • (v7.338) FIX "THIẾU MÀU" ACTIVE GUIDE TRÊN DÒNG CON TRỎ (bạn haozxje + ảnh 55): dòng con trỏ vẫn LUÔN tách khỏi textprop overlay (hide 0-width + virtual text) để cursor/virtcol/cursorcolumn/lên-xuống/click không lệch; glyph xanh trên đúng dòng con trỏ được vẽ bằng POPUP 1 ô trong suốt (`s:ActivePopupShow`, highlight IndentLineActive, padding/border=0) — không đụng buffer nên vạch xanh liền mạch trên dòng con trỏ mà cursor vẫn chuẩn. Popup tự đóng/mở theo `ActiveTextClear`/`ActiveClear`; các mapping `HaozBeforeMove` (thêm ScrollWheelUp/Down, LeftMouse ở Insert/Visual) xoá active + đóng popup TRƯỚC khi di chuyển/click nên click xuyên qua được và không đáp vào ô hide 0-width. Khi con trỏ đứng đúng ô vạch xanh hoặc bật cursorcolumn thì popup không vẽ (giữ vạch xám + cursor).')
    call add(l:L, '  • (v7.339) FIX "THIẾU MÀU" QUA DÒNG TRỐNG (ảnh 56) + STATUSLINE WINLIST RÒ SANG CODE (ảnh 57): (1) `s:ActiveScanGuide()` bỏ qua dòng trắng thay vì dừng — trước đây một dòng trống giữa block cắt vạch active nên chỉ dòng con trỏ còn xanh (popup), phần dưới thành xám; hide match của active cũng thêm `\ze\s*\S` để không che space trên dòng chỉ có space. (2) Statusline cửa sổ code đôi khi bị setlocal thành `%!WinListStatusLine()` (rò từ panel WinList) → thêm `s:HaozFixLeakedWinListStatus()` trên WinEnter/BufEnter/TabEnter: cửa sổ không phải winlist mà &l:statusline còn WinListStatusLine thì `setlocal statusline=` để dùng lại statusline chuẩn.')
    call add(l:L, '  • (v7.340) FIX CUỘN CHUỘT GÂY RELOAD/SAI BÉT + STATUSLINE WINLIST (bạn haozxje + ảnh 58): (1) BỎ hẳn mapping `<expr> <ScrollWheelUp>/<ScrollWheelDown>` và các mapping `<LeftMouse>` toàn cục thêm ở v7.337/7.338 — mapping chuột toàn cục làm cuộn chuột trong GVim bị rối/redraw sai; trả lại hành vi cuộn chuột gốc của Vim. Các map `j k G <Down> <Up> <Page*>` giữ nguyên để xoá active trước khi di chuyển dòng. (2) Statusline WinList rò sang code: sửa TẬN GỐC `WinListApplyStatusLine()`, `WinListRefresh()`, `WinListRefreshAllTabs()` dùng `setwinvar(win, ''&statusline'', ''%!WinListStatusLine()'')` thay vì switch cửa sổ + `setlocal`; giữ guard `s:HaozFixLeakedWinListStatus()` để dọn nếu còn sót.')
    call add(l:L, '  • (v7.341) FIX SÓT MÀU XÁM ĐÚNG Ô CON TRỎ TRÊN VẠCH ACTIVE (bạn haozxje + ảnh 59): `s:ActivePopupShow()` trước bỏ qua popup khi `col(".") == active_col` (cố tránh che cursor), nên khi con trỏ đứng đúng ô vạch thì còn 1 điểm xám/đứt màu. Bỏ điều kiện đó: popup 1 ô trong suốt vẫn vẽ glyph xanh tại ô con trỏ (chỉ phủ glyph, cursor bar nền vẫn hiện) — vạch xanh liền mạch kể cả ô con trỏ.')
    call add(l:L, '  • (v7.342) INSERT ENTER GIỮ NGUYÊN INDENT (bạn haozxje yêu cầu): tắt `indentexpr`, `cindent`, `smartindent`, `indentkeys` cho buffer code (trừ md/markdown) bằng `timer_start(0)` sau FileType để đè các indent script/ftplugin (vd. `GetVerilogSystemVerilogIndent()`/`SystemVerilogIndent()` làm Enter sau `begin` tự tăng 1 cấp). Chỉ còn `autoindent`: gõ Enter trong Insert sẽ copy đúng độ thụt của dòng hiện tại, không tự lên/xuống level.')
    call add(l:L, '  • (v7.343) ĐỔI NÉT INDENT: MẶC ĐỊNH `│` LIỀN MẢNH + HIGHLIGHT `│` LIỀN MẢNH MÀU XANH (bạn haozxje yêu cầu): `g:indentLine_char = ''│''` (U+2502 light vertical, thay `┆`) và `g:indentLine_active_char = ''│''` (màu xanh #2f5d87 giữ nguyên) — mọi cấp vạch nền là nét liền mảnh; vạch cấp hiện tại cũng nét liền mảnh nhưng màu xanh.')
    call add(l:L, '  • (v7.344) FIX RELOAD LIÊN TỤC + MẤT SYNTAX/INDENT LINE + E21 NOMODIFIABLE (ảnh 60/61): (1) `s:AutoSaveWrite()` ghi trong autocmd (InsertLeave/CursorHold) bị Vim chặn BufWritePost nên `b:haoz_ftime` cũ -> `s:HaozCheckTimeSafe()` tưởng file đổi trên đĩa, gọi `checktime` reload liên tục sau mỗi lần Esc/gõ. Thêm `s:AutoSaveStamp()` cập nhật `b:haoz_ftime` ngay sau mỗi `:write`; `s:HaozCheckTimeSafe()` bỏ qua khi đang Insert/Replace (`mode()=~''^[iR]''`). (2) WinList không bao giờ `wincmd` + `setlocal` lên buffer khác nữa: thêm `s:WinListWriteBuf()` ghi thẳng buffer `__WindowList__` bằng `deletebufline()/setbufline()` (+ fallback có guard tên buffer), `s:WinListApplySyntaxSafe()` dùng `win_execute()` vào đúng cửa sổ WinList, `WinListApplySyntax()` có hard guard `bufname(''%'') !=# WinListBufName()` -> không bao giờ `syntax clear`/`setlocal nomodifiable` lên buffer code. (3) Thêm `s:HaozHealCodeBuf()` (BufEnter/WinEnter/FileType/BufWinEnter/CursorHold): tự bật lại `modifiable`, nạp lại syntax theo filetype và reset indent line cho buffer code từng bị làm bẩn.')
    call add(l:L, '  • (v7.345) FIX NHẢY FILE BẰNG WINLIST SANG TAB KHÁC KHÔNG MỞ WINLIST CỦA TAB ĐÍCH (bạn haozxje báo 2026-12-19): `s:WinListGoWindow()` đổi tab bằng `noautocmd tabnext N` nên Vim KHÔNG bắn `TabEnter` -> `WinListOnTabEnter()` không chạy -> `s:EnsureWinListInTab()` không được hẹn -> tab đích đang ON mặc định mà chưa từng mở panel (tab mở nền, tab dựng lại từ session, tab tạo bằng `noautocmd tabnew`...) nằm trơ không có WinList. Nay sau khi nhảy sang tab khác (so với `l:curtab` lúc bắt đầu nhảy) hàm tự hẹn `timer_start(20, EnsureWinListInTab(tab đích))` y như `TabEnter`; `EnsureWinListInTab` thấy `s:wl_quiet_until` nên tự hoãn 500ms cho `topleft split` khỏi chen ngang cú nhảy (reassert tick giữ con trỏ ở file đích), rồi panel tab đích tự mở. Tab đã tắt WinList (`t:winlist_on = 0`) vẫn giữ nguyên trạng thái đóng; tab đã có panel thì chỉ refresh như cũ. Test wl168/wl169: tab đích ON chưa có panel -> sau jump tab=2 open=1, panel đúng active `> [3] c.sv`; tab OFF -> open=0; nhảy trong cùng tab không đổi gì.')
    call add(l:L, '  • (v7.346) VIẾT LẠI VẠCH INDENT ACTIVE — BỎ CONCEAL RỖNG + VIRTUAL TEXT, THAY BẰNG 1 Ô MÀU ĐẶC BẰNG MATCHADD (bạn haozxje báo 2026-12-19: "lại làm ẩn chữ bị highlight" + "không highlight indent"): cơ chế cũ (v7.315-v7.345: matchadd conceal rỗng 0 width + prop_add virtual text `│` + popup trên dòng con trỏ) đã gây lỗi lặp lại: vạch xám `│` lạc giữa dòng đè lên khoảng trắng trước dấu phẩy (ô thành nền đen cắt ngang dòng đang highlight CursorLine), chữ bị đẩy lệch 1 ô khi prop cũ trôi theo text (prop_remove chỉ xoá các dòng đã ghi danh sách cũ), và không thấy vạch xanh active. Nay plugin `indentLine.vim` (bản v7.346 — CẦN COPY kèm `.vimrc`): (1) xoá toàn bộ ActiveTextShow/ActivePopupShow/ActiveTextClear; thay bằng `s:ActiveBarShow(top,bot,col)` = MỘT matchadd THƯỜNG group `IndentLineActiveBar` (highlight guifg=guibg=#2f5d87 ctermfg=ctermbg=24, ưu tiên 50) với pattern `^\%>{top-1}l\%<{bot+1}l\s\+\zs\%{col}c ` — chỉ khớp ô SPACE trong phần thụt đầu dòng nên KHÔNG BAO GIỜ che hay làm lệch chữ; ô active hiện thành 1 ô xanh đặc (đè cả ô vạch nền Conceal). (2) `s:ActiveBarClear()` xoá match cũ mỗi lần cập nhật; `s:ActiveLegacyPropsClean()` chạy lúc plugin nạp: `prop_type_delete(''IndentLineActiveText'')` dọn sạch prop của cơ chế cũ còn sót trong buffer đang mở. (3) Cursor line giờ cũng được vẽ bar trực tiếp (không cần loại trừ/popup/protect match); cursorcolumn/F4/chuột/Visual/undo đều không còn bị ảnh hưởng vì không thêm ô ảo nào. `g:indentLine_active_char`/`_fallback_char` không còn dùng (giữ biến cho tương thích). Test render thật (`--not-a-term` + `screenstring`/mã ANSI, file sw=2 thụt 4/6): L2 c24 -> bar xanh đúng ô col5 trên 2 dòng con, chữ không xô lệch; L10 c20 -> bar xanh trên chính dòng con trỏ; L2 c3 (trong thụt) -> bar col3 cả block; L1 indent 0 -> không bar.')
    call add(l:L, '  • (v7.347) VẠCH ACTIVE TRỞ LẠI KIỂU THIN MÀU XANH + FIX GỐC LỖI VẠCH LẠC GIỮA DÒNG (bạn haozxje báo 2026-12-19: "indent highlight là màu xanh line mảnh"): bỏ bar 1 ô xanh đặc của v7.346, dùng lại textprop vach mảnh: che ô space của vạch nền bằng matchadd Conceal cchar rỗng (0 width) rồi prop_add virtual text `│` màu xanh IndentLineActive (#2f5d87) cho các dòng block; dòng con trỏ vẽ `│` xanh bằng popup 1 ô + protect match giữ ô space (như v7.337-345). SỬA GỐC BUG CŨ: `prop_remove()` chỉ xoá MỘT prop mỗi lần gọi — dòng còn prop cũ (trôi theo text khi sửa) thì ActiveTextClear cũ không dọn hết -> vạch xám lạc giữa dòng đè lên khoảng trắng trước dấu phẩy. Nay `s:ActiveTextClear()` lấy toàn bộ prop kiểu IndentLineActiveText bằng `prop_list(1, {''types'': [...], ''end_lnum'': -1})` rồi lặp prop_remove tới khi dòng sạch; `s:ActiveTextShow()` GUARD từng dòng: chỉ nhận dòng có strlen >= col và col byte đầu đều là SPACE (không bao giờ đặt virtual text lạc giữa chữ), bỏ prop khi noexpandtab. Test wl182/wl183: chèn prop giả L10 col61 (giữa chuỗi) -> move cursor là prop giả bị xoá sạch, chỉ còn prop đúng col6 trên L10/L12; render ANSI: L2 c24 -> 2 glyph `│` xanh, L10 c20 -> 1, L2 c3 -> 12, không xô lệch chữ.')
    call add(l:L, '  • (v7.348) FIX "KHÔNG HIỆN LINE + ẨN CHỮ" VỚI FILE THỤT TRỘN TAB+SPACE (bạn haozxje báo 2026-12-19, file SV `2sp*`): `s:ActiveTextShow()` guard chỉ nhận dòng mà `a:col` byte đầu TOÀN space (bỏ qua dòng thụt có tab), nhưng hide match cũ `\s\+\zs\%{col}c ` lại dùng `\s` (khớp cả tab) -> dòng tab+space bị conceal 0-width mà KHÔNG có virtual text thay thế: mất 1 ô thụt (chữ dịch trái = "ẩn chữ") và không có vạch xanh ("không hiện line"). Nay hide/protect pattern dùng SPACE THẬT `^ \{col-1}\zs ` (khớp đúng các dòng guard đã nhận, trùng khít) -> dòng tab+space không bị đụng tới, chỉ mất vạch active trên dòng đó chứ chữ nguyên vẹn. Kèm: `s:ActiveTextClear()` lặp `prop_remove` tới khi dòng sạch + quét `prop_list(1, {types, end_lnum:-1})` toàn buffer + dùng `prop_list(ln)` KHÔNG options (Vim 9.1 patch cũ không có ''types''); popup guard cũng đòi `a:col` byte đầu toàn space. Test wl184 (zmix.sv dòng uvm_error thụt tab+4 space): trước fix hide khớp dòng đó và chữ dịch trái 1 ô; sau fix dòng giữ nguyên, prop chỉ đặt trên dòng space (L12), ANSI render đúng. wl180/wl182/wl168 vẫn pass.')
    call add(l:L, '  • (v7.349) VIẾT LẠI VẠCH INDENT ACTIVE BẰNG POPUP 1 Ô — MẶC ĐỊNH `┆` 3 NÉT ĐỨT, ACTIVE `│` LIỀN MẢNH MÀU XANH, KHÔNG BAO GIỜ CHE CHỮ (bạn haozxje 2026-12-19: "sửa lại mặc định 3 nét đứt, highlight liền mảnh màu xanh và không được ẩn chữ đang highlight"): bỏ HẲN cơ chế conceal cchar rỗng (0-width) + virtual text `│` + text property của v7.315-7.348 (nguồn gốc mọi lần ẩn chữ/xô lệch, nhất là trên file thụt trộn tab+space). `g:indentLine_char = ''┆''` (3 nét đứt, xám #363636) vẽ bằng matchadd Conceal như cũ; cấp hiện tại = các POPUP 1 ô (`│`, highlight IndentLineActive màu xanh #2f5d87, border/padding 0, mapping 0, drag/resize 0) đặt đè lên đúng ô space của vạch trong phần thụt đầu dòng của các dòng đang hiển thị trong block (`s:ActivePopupsShow(top,bot,col)`, cache theo sig buf/changedtick/col/top/bot/w0/w1/winheight/columns/lines/char). Popup vẽ đè trên màn hình, KHÔNG đụng buffer, KHÔNG conceal, KHÔNG virtual text -> không che chữ, không đổi độ rộng dòng, không lệch cursor/virtcol/cursorcolumn. Guard mỗi dòng: `strlen >= col`, dòng không rỗng, `a:col` byte đầu TOÀN space (`''^ \+$''`) -> dòng thụt tab trộn bị bỏ qua hoàn toàn (chữ nguyên vẹn, chỉ không có popup trên dòng đó). Plugin cũng dọn prop IndentLineActiveText cũ lúc nạp (prop_type_delete). Test wl185/wl186/wl174b: z.sv (thuần space) base `┆` + popup xanh đúng cột, chữ không xô lệch; zmix.sv dòng uvm_error thụt tab+space -> không popup, không mất ô nào; L10c20 (leaf) -> popup trên chính dòng con trỏ.')
    call add(l:L, '  • (v7.350) VẠCH ACTIVE: HỖ TRỢ NOEXPANDTAB + FALLBACK Ô XANH ĐẶC (bạn haozxje báo "giờ thì chẳng có highlight indent nào"): `s:ActivePopupsShow()` v7.349 bail ngay khi `&l:expandtab != 1` nên buffer thụt tab không bao giờ có vạch active. Nay bỏ điều kiện đó: expandtab dùng byte col như cũ; noexpandtab đổi cột hiển thị `a:col` sang byte index bằng `virtcol2col(winid, lnum, col)` rồi mới đặt popup (chỉ nhận ký tự SPACE nằm trong phần thụt, `indent(lnum) >= col`). Nếu không có `popup_create`/`screenpos` hoặc có dòng đủ điều kiện mà không tạo được popup nào -> fallback `s:ActiveBarFallback()` = matchadd group `IndentLineActiveBar` (fg=bg=#2f5d87, ưu tiên 50) tô nền ô space thành 1 ô xanh đặc (expandtab: `^ \{col-1}\zs `; noexpandtab: `\s\+\zs\%{col}v `) — cũng KHÔNG conceal, KHÔNG đổi độ rộng nên không ẩn chữ. `hlexists(''IndentLineActive'')` thiếu thì tự định nghĩa lại. Test: z.sv expandtab -> popup `│` xanh đúng cột (2 glyph L2c24, 1 glyph L10c20); file tab (noexpandtab) -> có popup/fallback, chữ nguyên vẹn.')
    call add(l:L, '  • (v7.351) POPUP TẠO CHỊU LỖI (bạn haozxje + ảnh 4: v7.350 hiện 2 Ô XANH ĐẶC ở L21/L23 = fallback bar chạy vì popup_create cũ ném lỗi/không tồn tại trên Vim máy VM): thêm `s:PopupTryCreate(text,row,col)` thử lần lượt dict đầy đủ -> bỏ các key mới (`scrollbar`, rồi `drag`/`resize`, rồi chỉ padding/border) -> `{}` cho tới khi popup_create trả id > 0. Mục đích: Vim 8.1/8.2 bản cũ không nhận vài option -> trước đây try/catch nuốt lỗi -> toàn bộ popup fail -> rơi xuống fallback ô đặc. Nếu vẫn ra ô đặc thì Vim VM không có popupwin (vd Vim 8.0) — cần `:echo v:version has(''popupwin'') exists(''*popup_create'') exists(''*prop_add'')` để biết.')
    call add(l:L, '  • (v7.352) ĐỔI MẶC ĐỊNH VẠCH INDENT VỀ NÉT LIỀN MẢNH (bạn haozxje yêu cầu 2026-12-19: "đổi cho tao mặc định liền mảnh"): `g:indentLine_char = ''│''` (U+2502 light vertical, màu xám #363636) thay `''┆''` 3 nét đứt — mọi cấp là nét liền mảnh; cấp hiện tại vẫn highlight xanh (#2f5d87) qua popup `│` nếu Vim có popupwin, không thì fallback ô xanh đặc IndentLineActiveBar.')
    call add(l:L, '  • (v7.353) TẮT HIGHLIGHT VẠCH INDENT CẤP HIỆN TẠI (bạn haozxje yêu cầu 2026-12-19: "tắt tính năng highlight current active indent line … nó làm lag gvim"): `g:indentLine_highlight_active` mặc định **0** — KHÔNG còn popup/ô xanh/active bar, KHÔNG quét block, KHÔNG hẹn timer mỗi lần di chuyển con trỏ. Vạch nền `│` xám #363636 vẫn giữ nguyên. Plugin `indentLine.vim` thêm guard cùng cờ ở `HaozIndentActiveClearNow()` (đường `HaozBeforeMove` gọi mỗi lần bấm `j`/`k`/mũi tên) và các autocmd active tự thoát ngay ở dòng đầu. Bật lại tạm trong phiên: `:let g:indentLine_highlight_active = 1` (hoặc sửa số 0 -> 1 trong `.vimrc`).')
    call add(l:L, '  • (v7.355) FIX gf MỞ TRÙNG FILE -> WINLIST LIỆT KÊ 1 FILE 2 DÒNG (bạn haozxje + ảnh: sau khi gf, WinList hiện `[1] jtag_force_password_323609948.log` VÀ `[2] jtag_force_password_323609948.log` — cùng tên, cùng heading đường dẫn, 2 số tab khác nhau): do gf so khớp file ĐANG MỞ bằng chuỗi thô (`simplify(fnamemodify(name, ":p"))`) nên buffer mở bằng tên tương đối/symlink/.. không được nhận ra -> `:tabedit` mở thêm tab/buffer trùng cho cùng file. Vá: thêm `s:NormPath()` + `s:NormPathCached()` (expand + `fnamemodify(":p")` + `simplify` + `resolve()` symlink + bỏ `/` cuối, cache) dùng ở `s:ResolvePath()`, `s:BufNrForPath()` (khớp đường dẫn thật, ưu tiên buffer loaded), `WinListBuildAllTabLines()` (gom nhóm + nhận diện trùng theo dir/file đã chuẩn hoá: cùng file chỉ hiện MỘT entry, bản trùng đang ACTIVE thì thay chỗ bản cũ), `s:WinListTotalFiles()`; `s:JumpToBuf()` ưu tiên TAB HIỆN TẠI trước rồi mới quét các tab khác. (Bản v7.354 thử đoán sai thành layout ngang nên đã GỠ HẲN — WinList rộng là do bạn tự kéo vạch chia, không phải lỗi.)')
    call add(l:L, '  • (v7.356) ĐỔI BỀ NGANG WINLIST 36 -> 50 CỘT (bạn haozxje yêu cầu 2026-12-28: "đổi thành size 50"): `let g:winlist_width = 50` (dòng 2750; vẫn trong khoảng 15..60 = `g:winlist_min_width`..`g:winlist_max_width` và <= nửa màn hình). Không đổi code nào khác — `s:ColumnWidth()`, `s:WinListEnforceWidth()`, `WinListFixWidth()` đều đọc `g:winlist_width`. Ép ngay trong phiên: `:let g:winlist_width = 50` rồi `<leader>W` (`:WinListFix`).')
    call add(l:L, '  • (v7.357) MÀU ĐƯỜNG DẪN TRONG WINLIST = XANH BIỂN (bạn haozxje yêu cầu 2026-12-28: "đổi màu path của file thành màu xanh biển"): `WinListPath` trong `WinListSetupHighlight()` đổi từ xám `#7a8a9a` (ctermfg 66) -> xanh biển `#61afef` (ctermfg 75, gui=NONE), đúng tông `blue` của `colors/haoz.vim` (dùng chung với mdCodePath / Function / WinListHeader). Áp cho dòng heading thư mục (bắt đầu bằng `…`, `/`, `~`) và cả phần wrap của nó (cùng một dòng buffer). `ColorScheme` gọi lại `WinListSetupHighlight()` nên không bị colorscheme đè.')
    call add(l:L, '  • (v7.364) [Windows] `WinListPath` nhận cả đường dẫn ổ đĩa `C:\…` và UNC `\\server\…`: regex cũ chỉ khớp `/`, `~`, `…` nên path trên Windows bị tô TRẮNG thay vì xanh biển. Regex mới: `^\%(…\|[\/~]\|[A-Za-z]:[\/\\]\|\\\\\).*` (v7.366 sửa nốt lỗi `\.*` = khớp dấu chấm thật, chỉ tô được 3 ký tự `C:\` đầu dòng → `.*` tô cả dòng).')
    call add(l:L, '  • (v7.358) TẮT HIGHLIGHT DÒNG ĐƯỜNG DẪN TRONG WINLIST (bạn haozxje yêu cầu 2026-12-28: "đừng highlight path được không, highlight file hiện tại là đẹp rồi"): bỏ `cursorline` của panel WinList -> `setlocal nocursorline` ở cả 2 chỗ: autocmd `FileType winlist` và `s:SetupWinListWindow()`. Dòng heading đường dẫn (và dòng con trỏ khi đứng trong panel) không còn thanh nền `#001933` của `CursorLine`; chữ heading vẫn xanh biển `WinListPath`; file đang active vẫn tô nền xanh `#003366` (`WinListActive`) như cũ.')
    call add(l:L, '  • (v7.359) ĐỔI FORMAT TAG HAOZXJE (bạn haozxje yêu cầu 2026-12-28: "đổi format cho tao thành [haozxje][YYYYMMDD]"): `s:HaozTagText()` trả `[haozxje][YYYYMMDD] ` (strftime ''%Y%m%d'', bỏ giờ HHMM) thay vì `[haozxje-YYYYMMDD-HHMM] `. `s:HaozTagPattern()` thêm nhánh `l:plain = \[\%(haozxje\|haoz\)\]\s*\[\d\{8\}\]` đứng ĐẦU danh sách để `hh`/`ch` gỡ được tag format mới, đồng thời vẫn nhận các format cũ (`[haozxje-YYYYMMDD-HHMM]`, `[haoz-…]`, `haoz: [YYYYMMDD-HHMM]`). Không đổi phím hay hành vi gì khác — `hh` = cuối dòng, `ch` = đầu code, `cc` = comment thường.')
    call add(l:L, '  • (v7.360) FIX `cc` TRÊN VÙNG CHỌN CÓ DÒNG TRỐNG KHÔNG BỎ COMMENT ĐƯỢC (bạn haozxje báo 2026-12-28: "khi chọn nhiều dòng, có dòng trống, khi muốn bỏ comment thì không được"): `ToggleCommentRange()` cũ coi MỌI dòng trong vùng, kể cả dòng trống/space, là phải bắt đầu bằng comment leader -> có dòng trống là `all_commented = 0` mãi -> lần nào bấm `cc` cũng chạy nhánh COMMENT (còn thêm leader lên vùng đã comment). Nay bỏ qua dòng trống/chỉ có space (`content = substitute(getline(lnum), ''^\s*'', '''', '''')`; chỉ xét dòng `content != ''''`). Kèm `CommentRange()` chỉ thêm leader cho dòng CHƯA comment (`line !~ ''^\s*'' . cl`) -> vùng trộn không bị `// // code`. UncommentRange/CommentLine giữ nguyên.')
    call add(l:L, '  • THEO LINK NỘI BỘ: đặt con trỏ lên `[text](#anchor)` (bảng Contents) rồi `<C-]>` hoặc DOUBLE-CLICK -> nhảy tới tiêu đề có slug khớp (GitHub-style, giữ dấu tiếng Việt; không khớp chính xác thì so lần 2 sau khi bỏ dấu cả hai phía; vẫn không khớp thì so TIỀN TỐ, và anchor `%xx` được giải mã). Tiêu đề thụt lề bao nhiêu cũng được. Link không nằm dưới con trỏ mà dòng chỉ có 1 link thì vẫn nhảy.  Nhảy xong TỰ VỀ NORMAL (double-click không để lại Visual mode). Lệnh: `:MdLink`.  (`:MdSyn` = soi nhóm syntax/màu dưới con trỏ) (FOLD của .md xem mục ▶ FOLDING)')
    call add(l:L, '  • `noautoread` — KHÔNG tự nạp lại file khi file đổi trên đĩa (NFS lệch giờ làm Vim tưởng file đổi liên tục -> tự reload, MẤT dòng chưa ghi, con trỏ nhảy).  Muốn nạp lại: `:e` (hoặc `:e!`). `FileChangedShell` chặn nạp lại nếu buffer còn thay đổi chưa ghi.')
    call add(l:L, '  • SWAP FILE: vẫn bật (lưới an toàn cho auto-save), nhưng dồn về `~/.vim/swp/` — không rải *.swp trong cây source')
    call add(l:L, '  • `shortmess+=A`: gặp file đã có swap thì KHÔNG hỏi "[O]pen Read-Only / (E)dit anyway ..."), vào thẳng EDIT')
    call add(l:L, '  • Cursor position restored on reopening a file')
    call add(l:L, '  • Auto-comment continuation disabled (fo-=c,r,o)')
    call add(l:L, '')

    call add(l:L, '▶ PERFORMANCE (các chỗ đã tối ưu)')
    call add(l:L, '  • AUTO-SAVE: TextChanged chỉ HẸN ghi sau 1000ms (`let g:autosave_delay = 1500`); các event rời buffer/tab ghi ngay -> không còn 1 lần ghi đĩa cho MỖI phím sửa. (v7.303) file lớn: TextChanged hẹn `g:autosave_big_delay` thay vì `g:autosave_delay`; event rời buffer chỉ hẹn giờ, không ghi ngay')
    call add(l:L, '  • WINLIST: mọi event đều đi qua `WinListRefreshSoon()` — gộp nhiều event liền nhau thành 1 lần dựng (40ms) + 1 lần dựng bù (60ms); panel ẩn thì KHÔNG dựng nội dung; `syntax match` của panel chỉ đặt 1 lần/buffer; bề ngang panel + đường dẫn rút gọn được cache theo lần dựng')
    call add(l:L, '  • STATUSLINE `[Nsp]`: đang Insert thì quét tối đa 1 lần/giây (trước: quét 400 dòng cho mỗi phím); rời Insert quét lại ngay')
    call add(l:L, '  • `[Nsp]` và `shiftwidth` GIỜ DÙNG CHUNG một quy tắc (v7.144): bề rộng = DELTA hay gặp nhất giữa 2 dòng liên tiếp có thụt tăng (2–8), hoà thì lấy số nhỏ; dòng TRỐNG không cắt mạch. Trước đây statusline lấy GCD -> file thụt 4 mà có 1 dòng 6 là GCD = 2 -> hiện `[2sp]` sai; dòng trống sau mỗi dòng (kiểu note .md) làm mất hết delta -> cũng rơi về 2.')
    call add(l:L, '  • Snapshot layout cho Ctrl-Shift-T vẫn chạy, tự chặn 1 lần/200ms')
    call add(l:L, '  • INDENTLINE (vạch `┆`): plugin tự TẮT khi FileType chạy lại (file reload/`:e`) mà không tự bật lại -> vạch biến mất.  Đã thêm `s:HaozIndentLineRefresh()` (timer 0ms sau BufReadPost/FileType/ BufWinEnter) gọi `:IndentLinesReset` cho MỌI buffer, kể cả md (md dùng `conceallevel=2 concealcursor=nvic` như các file khác). (v7.303) BỎ qua `IndentLinesReset` khi cửa sổ ĐÃ có vạch (`w:indentLine_indentLineId` khác rỗng) và shiftwidth không đổi -> đổi tab/cửa sổ (BufWinEnter) không còn xoá + thêm lại ~20 match mỗi lần.')
    call add(l:L, '  • Đo startup: `gvim --startuptime /tmp/st.log` rồi xem /tmp/st.log')
    call add(l:L, '')

    call add(l:L, '▶ FOLDING  (mặc định + phím, riêng cho từng loại buffer)')
    call add(l:L, '  • `.md`: `foldmethod=indent` (C code, NHANH khi gõ) với `shiftwidth=4` được GHIM cho buffer md (`FileType`/`BufWinEnter`) để sleuth đổi sw cũng không làm fold sai (lỗi "fold 559 dòng"). Cấp: cột 0 = 1 (`#`,`##`), 4 space = 2 (`###`), 8 space = 3 … Mở file: **`foldlevel=99`** -> MỞ HẾT, thấy toàn bộ nội dung. Bấm `zo` để GẬP VỀ mức 2 (`#`/`##` mở, `###` gập `▸ ... ⋯ N dòng`). Note text thuần (`0 Contents`): cấp fold theo độ thụt — cột 0 = cấp 1 (`1 Overview`), 4 space = cấp 2 (`1.1 …`), 8 space = cấp 3 (`1.1.1 …`); `zo` gập về mức 2 y như cũ.')
    call add(l:L, '  • `.sv/.v/.svh/.svt/.svti`: `foldmethod=indent`, `foldlevel=3`. `foldtext=HaozSvFoldText()` — GIỐNG md: `▸ <dòng đầu>  ⋯ N dòng` `foldlevel` chỉ đặt ở lần mở buffer ĐẦU (b:haoz_fold_init) nên buffer reload không làm fold tự gập.')
    call add(l:L, '  • Phím: `za` = toggle fold hiện tại (Vim gốc) | `zo` = toggle TẤT CẢ fold | `zA` = toggle fold hiện tại + toàn bộ node con (chỉ .sv — `HaozFoldToggleRecursive`)')
    call add(l:L, '  • `zo` toggle giữa MỞ HẾT <-> GẬP VỀ `b:haoz_fold_home` (= 2 cho .md, 3 cho .sv)')
    call add(l:L, '  • Mọi mapping đều `<buffer>`; `zc`/`zO`/`zC`/`zM`/`zR` vẫn là lệnh gốc của Vim.')
    call add(l:L, '')

    call add(l:L, '▶ CLIPBOARD / EDITING')
    call add(l:L, '  • `Ctrl-C` / `Ctrl-V` / `Ctrl-X`  Copy/Paste/Cut via system clipboard "+ Normal: `C-c` = copy CẢ DÒNG (`"+yy`), `C-v` = paste (`"+p`), `C-x` = cut dòng.  Visual: copy/paste/cut VÙNG CHỌN.  Insert: `C-v` = paste; `C-c` KHÔNG map (thoát Insert như Vim gốc). Vim thiếu +clipboard -> dùng xclip/xsel (cần cài trên máy).')
    call add(l:L, '  • `Ctrl-Z`   Undo (Normal/Insert/Visual)')
    call add(l:L, '  • `Ctrl-U`   Toggle case of word (Normal) / selection (Visual)')
    call add(l:L, '  • `Ctrl-A`   Select whole buffer')
    call add(l:L, '  • `Ctrl-D`   Select word under cursor + set search')
    call add(l:L, '  • `Ctrl-F`   Search word under cursor / visual selection')
    call add(l:L, '  • `V`        Enter BLOCKWISE visual (remapped from linewise)')
    call add(l:L, '  • `x` / `Del` / `o` disabled in Normal mode (no accidental char delete / stray new line; thay bằng `dd` `S-Del` `cc` `O`)')
    call add(l:L, '  • RỜI INSERT KHI ĐỔI TAB / SPLIT (v7.265): đang Insert trong cửa sổ code mà bấm chuột sang TAB khác (thanh tab) hay sang SPLIT khác -> tự về Normal mode, không gõ nhầm vào file khác. Trước đây Vim GIỮ nguyên Insert ở cửa sổ mới. Cài bằng autocmd `TabEnter`/`WinEnter` -> `:stopinsert` (lệnh chính thức của Vim cho việc này, `:h :stopinsert`: "works like typing <Esc> in Insert mode"; không phải Insert thì không làm gì nên Normal / Terminal-Job / panel không bị đụng). Thoát Insert cũng là lúc autosave ghi buffer vừa rời.')
    call add(l:L, '  • TRONG GVIM, `.gvimrc` (version 1.0, nạp SAU file này) disable THÊM: `a h j k l s c v d x p o` (Normal) và `p d` (Visual) -> điều hướng bằng phím mũi tên/chuột.  `vim` trong terminal KHÔNG nạp .gvimrc nên các phím đó vẫn dùng bình thường.')
    call add(l:L, '  • `S-Del`    Delete current line (dd)')
    call add(l:L, '  • `S-l`      Clear search highlight + highlight dòng đã đổi của :R/:D (HaozQuickClear: matchdelete + :nohlsearch)')
    call add(l:L, '')

    call add(l:L, '▶ NAVIGATION')
    call add(l:L, '  • `Ctrl-Left/Right`      Word jump (Normal/Visual/Insert)')
    call add(l:L, '  • `Ctrl-Shift-Left/Right` Extend selection by word')
    call add(l:L, '  • `Shift-Arrow/Home/End`  GUI-style text selection')
    call add(l:L, '  • `Home`                 Jump to first non-blank char (^)')
    call add(l:L, '  • `n` / `N`               Next/prev search match + re-center (zz)')
    call add(l:L, '  • `1..9,0`                Jump directly to tab N (0 = tab 10)')
    call add(l:L, '  • GIỚI HẠN TAB KHI MỞ NHIỀU FILE BẰNG `gvim -p` (v7.267): `-p` mở MỖI FILE MỘT TAB nhưng Vim chặn ở `''tabpagemax''` — mặc định của Vim là **10**, đây đặt **30** (`set tabpagemax=30`) nên `gvim -p` mở được tới 30 tab (trước đây file thứ 11 trở đi "biến mất" dù vẫn nằm trong buffer list). Vượt 30 file: `s:TabPageMaxWarn()` in MỘT dòng `[tabpagemax] N file nhung chi mo 30 tab …` lúc VimEnter (hẹn 400ms để không bị message khác đè), kèm cách mở hết (`:set tabpagemax=N` rồi `:tab all`); mở **<=** 30 file thì IM LẶNG. File thừa vẫn nằm trong argument list (`:args`, `:n`, `:b <tên>`) chứ KHÔNG bị bỏ. Lưu ý `''tabpagemax''` chỉ giới hạn `-p` và `:tab all`, KHÔNG giới hạn tab tạo tay (`:tabnew`, `Ctrl-\`, NERDTree `T`).')
    call add(l:L, '  • `Ctrl-Up` / `Ctrl-Down` Prev/Next tab')
    call add(l:L, '  • `Alt-Left` / `Alt-Right` Cycle real editing splits (auto-skips WinList/NERDTree panel windows)')
    call add(l:L, '')

    call add(l:L, '▶ SPLIT / WINDOW MANAGEMENT')
    call add(l:L, '  • `Ctrl-\`     Vertical split + focus new window')
    call add(l:L, '  • `Ctrl-Enter` PHÓNG TO cửa sổ hiện tại (thu các cửa sổ code khác về 1 cột, panel giữ nguyên bề ngang) — CHỈ phóng to, bấm lại cũng vẫn phóng to, KHÔNG thu về.')
    call add(l:L, '  • `Enter Enter` (2 lần trong 350ms) CĂN ĐỀU các cửa sổ: `wincmd =` rồi trả WinList về `s:PanelWidth()`, NERDTree về `s:NERDTreeColumnWidth()` — CHỈ căn đều, KHÔNG phóng to. Đang phóng to mà bấm Enter-Enter thì đây là đường thu về (trả lại number/signcolumn + `wincmd =`).')
    call add(l:L, '  • `Ctrl-W`     Close window — đẩy vào stack: file + TAB (Tab-ID) + vị trí cửa sổ trong tab + bề rộng của nó')
    call add(l:L, '  • `Ctrl-Shift-T` Mỗi lần bấm khôi phục ĐÚNG MỘT thứ, giống restore tab của browser: ưu tiên TAB vừa đóng (đúng vị trí, đúng các cửa sổ con: hướng chia + bề rộng/chiều cao + cửa sổ active); hết tab thì đến CỬA SỔ vừa đóng bằng Ctrl-W (stack, max 20) — về ĐÚNG TAB cũ và ĐÚNG VỊ TRÍ (cửa sổ nội dung thứ N), đúng bề rộng.  Tab chứa cửa sổ đó đã đóng hẳn thì DỰNG LẠI TAB đó ở vị trí cũ, chỉ với cửa sổ đang khôi phục; các cửa sổ khác của tab đó (nếu có) đến ở những lần bấm sau, vào đúng tab đó nhờ g:last_restored_tab.')
    call add(l:L, '  • Đóng 1 split rồi mở split khác ĐÚNG CHỖ ĐÓ rồi đóng: entry của split mới GHI ĐÈ split cũ (cùng tabidx + cùng ord), nên chỉ restore đúng 1 lần cho vị trí đó, không dồn thành 2 lần bấm.')
    call add(l:L, '  • Hết ngăn xếp: chỉ báo "không còn gì để khôi phục", không đổi layout/buffer hiện tại (khôi phục rỗng). WinList KHÔNG tính vào phần khôi phục: bản chụp chỉ giữ cửa sổ nội dung; panel tự mở lại như ở mọi tab khác. Vị trí/cửa sổ active lấy ANCHOR từ nội dung WinList (dấu `>`, tức g:winlist_last_active theo BUFFER NUMBER) chứ không dựa vào tabpagewinnr — vì khi chuyển qua lại giữa các tab, hoặc khi focus đang ở panel, index đó trỏ sai cửa sổ. Khi dựng lại thì mở theo ĐƯỜNG DẪN, không theo buffer number.')
    call add(l:L, '  • Nếu tab mới không tạo được, hoặc không mở được file nào, thì báo lỗi và GIỮ tab vừa đóng trong stack để bấm lại; file nào')
    call add(l:L, '  • Chẩn đoán: `:ClosedInfo` in 2 ngăn xếp (tab/file) + Tab-ID các tab đang mở + restore_log (lịch sử push/pop từng lần) Mỗi lần Ctrl-Shift-T cũng tự báo nó đã khôi phục cái gì, ở tab nào, vị trí nào, rộng bao nhiêu không mở được cũng được nêu tên. Đặt g:tab_restore_debug=1 để in snapshot (index/dir/active/danh sách file) khi restore.')
    call add(l:L, '')

    call add(l:L, '▶ SIDE PANEL — WinList (mặc định BẬT, toggle RIÊNG từng tab) + NERDTree (on demand)')
    call add(l:L, '  • STATUSLINE của panel WinList: (v7.235) có nhãn `[winlist]` ngay trước `Tabs …`; (v7.308) thêm tổng số file; (v7.310) RÚT GỌN còn đúng `[winlist] x files x tabs` — x đầu = TỔNG số file đang mở (mọi tab/split, bỏ WinList/NERDTree/terminal), x sau = TỔNG số tab (`tabpagenr("$")`); KHÔNG còn danh sách Tabs và vị trí tab/total. Phân biệt với statusline panel terminal (`【termlist】 n:mới · r:đổi tên · d:đóng · q:ẩn`).')
    call add(l:L, '  • Độ rộng (v7.153): NERDTree | WinList | code là BA CỘT RIÊNG. WinList mặc định `g:winlist_width = 50` (v7.307 đổi 50 -> 36, v7.356 đổi lại 36 -> 50) (15..60 = `g:winlist_min_width`..`g:winlist_max_width`, <= nửa màn hình); NERDTree luôn `g:NERDTreeWinSize = 78` (<= columns-20). `s:ColumnWidth()` = cỡ WinList, `s:NERDTreeColumnWidth()` = cỡ NERDTree. `s:WinListEnforceWidth()` CHỈ quản WinList, không bao giờ resize NERDTree -> kéo cột nào cũng không bị giành nhau.')
    call add(l:L, '  • REFRESH (v7.156): panel CHỈ dựng lại khi con trỏ ở CỬA SỔ CODE — `s:RefreshPanelsSoon()` gọi cả WinList và `:NERDTreeRefreshRoot`, tối đa 1 lần/300ms. Đứng ở panel (đang kéo vạch chia) thì không refresh. Header dài hơn bề ngang được CẮT BỚT, không wrap.')
    call add(l:L, '  • TRẠNG THÁI FILE CẬP NHẬT TỨC THÌ (v7.221): `TextChanged`, `TextChangedI`, `InsertLeave` -> `s:WinListStatusSoon()` hẹn 120ms (`g:winlist_status_ms`) rồi `WinListRefreshStatus()` CHỈ dựng lại nội dung panel (không đụng bề ngang, không refresh NERDTree, không đổi cửa sổ). Nội dung y hệt thì BỎ QUA (so `b:winlist_rendered`) nên không nháy, không tốn CPU.')
    call add(l:L, '  • DẤU `[+]` HIỆN NGAY KHI ĐANG INSERT (v7.224): `TextChangedI` -> `s:WinListPatchInInsert()` hẹn `g:winlist_patch_insert_ms` (mặc định 250ms, dài hơn 120ms vì đường này dựng lại cả danh sách) rồi ghi THẲNG vào buffer panel bằng `setbufline()` — KHÔNG `wincmd` sang panel, nên không cắt phiên gõ, con trỏ không nhảy, không đụng bề ngang/NERDTree. Chỉ ghi những dòng thật sự khác, và chỉ khi số dòng panel không đổi (mở/đóng buffer thì để đường refresh đầy đủ lo). Visual/Select/Replace vẫn hoãn tới `InsertLeave`; Vim < 8.1 (không có `setbufline()`) cũng giữ hành vi cũ. Tắt hẳn: `let g:winlist_patch_insert = 0`; đổi nhịp: `let g:winlist_patch_insert_ms = 400`.')
    call add(l:L, '  • WinList (v7.306) MẶC ĐỊNH BẬT lại (`g:winlist_default_on = 1`) — mở panel lúc khởi động, tab mới cũng ON; bật/tắt RIÊNG từng tab bằng `wl`/`:WinList` (trạng thái `t:winlist_on`): tắt ở tab nào thì chỉ tab đó OFF, không tự mở lại khi quay lại; đặt `let g:winlist_default_on = 0` nếu muốn mặc định đóng như v7.305. Khi bật hiện ở cột trái, full height Dòng tiêu đề `=== Tab N  [x split] ===...` được ĐỆM `=` cho vừa ĐÚNG bề ngang panel; Tab-ID (trước đây nối sau dấu `§`) không còn in ra nữa -> không bị wrap thành dòng `====` thừa. Panel WRAP (`wrap linebreak`): tên test/file dài thì xuống dòng, không bị cắt cụt ở mép panel.  Dòng active được đệm space tới textw-1 nên nền xanh phủ kín hàng mà không tràn.')
    call add(l:L, '  • (v7.309) NỘI DUNG WINLIST GỌN HƠN NỮA (bạn haozxje yêu cầu 2026-12-16): BỎ header `=== Tab N [x splits] ===` và BỎ dấu `>` hiển thị — WinList là danh sách PHẲNG gom TOÀN BỘ file đang mở (mọi tab + mọi split) theo THƯ MỤC CHUNG: mỗi thư mục 1 dòng heading đường dẫn (mặc định rút gọn 5 thành phần cuối, vd `…/verification/ipsec2/rt_vip`; `let g:winlist_full_path = 1` để hiện đủ đường dẫn với `~`), bên dưới là các file của thư mục đó đánh số lại từ 1 trong từng thư mục (`1: tên_file [+]`); thứ tự nhóm theo file xuất hiện đầu tiên (tab nhỏ -> lớn, split trái -> phải); bỏ terminal và buffer đặc biệt (chỉ file bt rỗng/acwrite). FILE ĐANG ACTIVE (tab hiện tại + cửa sổ đang đứng) được tô NỀN XANH `WinListActive` + chữ trắng, dấu `>` chỉ là marker nội bộ ẩn bằng `conceal cchar= ` nên hiển thị giống hệt dòng thường. `WinListJump()`/`s:WinListGoWindow()` tìm buffer theo tên + heading thư mục rồi quét mọi tab/cửa sổ để nhảy đúng chỗ (không cần header tab); click heading thư mục vẫn nhảy tới file đầu tiên của nhóm.')
    call add(l:L, '  • (v7.308) TERMINAL KHÔNG HIỆN TRONG WINLIST nữa (bạn haozxje yêu cầu: khi nào cần sẽ báo sau): không còn dòng `0: [terminal]` / `(shell)`, terminal không tính vào danh sách lẫn `[N splits]`; file vẫn đánh số 1..N theo thứ tự cửa sổ; `WinListJump()` đã bỏ nhánh nhảy terminal. (Thay cho hành vi v7.264: terminal số 0 đứng đầu khối tab.)')
    call add(l:L, '  • `wl` (hoặc <leader>w) Bật/tắt WinList cho RIÊNG TAB HIỆN TẠI (v7.305, mặc định BẬT từ v7.306): trạng thái lưu ở biến tab-local `t:winlist_on` — bật ở tab này KHÔNG làm tab khác bật, tắt ở tab này KHÔNG tắt tab khác. Tab mới = `g:winlist_default_on` (mặc định 1 = ON); `q`/`:WinListClose`/`wl` đóng panel cũng đặt tab đó về OFF.')
    call add(l:L, '     MẶC ĐỊNH KHỞI ĐỘNG (v7.306): WinList BẬT (`g:winlist_default_on = 1`; `g:winlist_always = 0`); `s:StartupWinList()` mở panel lúc VimEnter; `WinListOnTabEnter()`/`s:EnsureWinListInTab()` dựng panel cho tab đang ON (mặc định ON, trừ tab đã bị toggle OFF); NERDTree (`Ctrl-B`/`PanelOpenWithNERDTree`) mở kèm WinList khi tab đang ON; tab đã OFF thì NERDTree mở một mình. `let g:winlist_default_on = 0` = mặc định đóng như v7.305; `let g:winlist_always = 1` = kiểu cũ bỏ qua toggle; `g:winlist_enabled = 0` = tắt hẳn mọi tính năng WinList.')
    call add(l:L, '     ĐI ĐÔI với panel TERMLIST (v7.241): CombinedPanelClose() gọi s:TermListHide(), CombinedPanelOpen() dựng lại panel termlist dưới WinList rồi trả focus về cửa sổ cũ; không có WinList thì s:TermListAttach() KHÔNG tạo panel (không còn cột lẻ).')
    call add(l:L, '  • BUG ĐÃ SỬA (v7.121) - Enter/double-click KHÔNG nhảy: `WinListJump()` cần `b:winlist_hdr_tids` để biết dòng header thuộc tab nào, nhưng biến này CHỈ được set trong `s:WinListRefresh()`; panel thực tế dựng bằng `WinListRefreshAllTabs()` (đường chạy ở gần như mọi event) -> `b:winlist_hdr_tids` rỗng -> tab-id = "" -> `real_tab = -1` -> hàm `echo "tab no longer exists"` rồi return, không nhảy gì. Vá: set `b:winlist_hdr_tids` ở CẢ HAI đường render + fallback lấy số tab in trên header (`=== Tab N`) khi map rỗng.')
    call add(l:L, '  • `Ctrl-B`        Bật/tắt NERDTree. NERDTree mở ra ở NỬA DƯỚI của cột trái (WinList giữ nửa trên). Nếu tab đang bật WinList thì WinList giữ nguyên (NERDTree ở nửa dưới cột trái, v7.153); nếu tab đang TẮT WinList thì NERDTree mở MỘT MÌNH (v7.305 — không tự bật WinList). Con trỏ nhảy vào NERDTree, tắt thì trả về cửa sổ code.')
    call add(l:L, '  • `<leader>W`   Fix/sync WinList panel width')
    call add(l:L, '  • `<leader>wa`  Open panel in ALL tabs')
    call add(l:L, '  • `<leader>wh`  Fix panel heights (50/50 split when NERDTree is up)')
    call add(l:L, '  • Inside panel: `Enter` / double-click jumps to entry, `q` closes, `r` refreshes')
    call add(l:L, '  • DOUBLE-CLICK tự phát hiện, KHÔNG phụ thuộc `<2-LeftMouse>` của Vim: `<LeftMouse>` map sang chính nó + `s:WinListClick()`; 2 click cùng dòng trong `g:winlist_dblclick_ms` (mặc định 1200ms, KHÔNG dùng `&mousetime` -> VNC/NFS chậm vẫn ăn) -> nhảy. `<2-LeftMouse>` vẫn map tới `WinListMouseJump()`; `s:WinListJumpEntry()` chặn nhảy 2 lần trong 0.25s. Click vào DÒNG PATH cũng nhảy (tự lùi lên dòng entry gần nhất ≤ 3 dòng).')
    call add(l:L, '  • CHUỘT TRONG PANEL: chỉ map `<LeftMouse>` (dời con trỏ + tự phát hiện double-click) và `<2-LeftMouse>`. KHÔNG map `<LeftDrag>`, `<LeftRelease>`, `x<LeftMouse>` — chặn sự kiện kéo/nhả chuột làm GUI kẹt trạng thái "đang kéo" -> treo khi bôi đen. Chống Select mode bằng option `setlocal selectmode=` (bôi đen vẫn chạy, chỉ là Visual thường).')
    call add(l:L, '  • PANEL KHÔNG VÀO ĐƯỢC INSERT MODE (v7.264): WinList và termlist là buffer `nofile` chỉ để xem, vào Insert ở đó chỉ sinh `E21: Cannot make changes, ''modifiable'' is off` (termlist thì còn nháy panel). `s:PanelLockInsert()` map `<buffer>` các phím MỞ INSERT -> `<Nop>`: `i I a A o O R gR s S c C gi gI` (chỉ Normal mode, phạm vi buffer nên THẮNG cả `<Nop>` toàn cục của `.gvimrc`, và chạy cả trong `vim`). Phím của panel KHÔNG bị đụng: `Enter` / `<LeftMouse>` / `<2-LeftMouse>` (WinList) và `Enter` / `<2-LeftMouse>` / `n` / `r` / `d` / `q` (termlist) -> double-click và Enter vẫn nhảy đích. Lưới an toàn cho đường khác (`:startinsert`, plugin): autocmd `InsertEnter` -> `:stopinsert`, thoát Insert ngay, không kịp ghi gì.')
    call add(l:L, '  • NHẢY TỐI ĐA 1 LẦN ĐỔI TAB: `s:WinListGoWindow()` chỉ thử tab in trên header, KHÔNG quét mọi tab (mỗi `tabnext` phải vẽ lại cả tab -> VNC/NFS thành treo vài giây).')
    call add(l:L, '  • NHẢY ĐÚNG CỬA SỔ SPLIT: `s:WinListWindowInTab()` chọn cửa sổ có số hiển thị trùng dòng entry (không chỉ "cửa sổ đầu tiên chứa file"). Ưu tiên tab ghi trên header, rồi mới tab hiện tại.')
    call add(l:L, '  • CON TRỎ KHÔNG Ở LẠI PANEL: `s:WinListRefocusTick()` (1.5s, đổi bằng `g:winlist_refocus_ms`) đưa con trỏ về cửa sổ nội dung nếu bạn chỉ click panel mà không làm gì; `s:WinListReassertTick()` bám lại buffer đích 4 nhịp (~750ms) sau khi nhảy, và panel của tab đích bị HOÃN 500ms để không chen ngang lúc nhảy.')
    call add(l:L, '  • Không nhảy được -> đứng trong panel chạy `:WinListDiag` để xem mapping có tồn tại không, dòng đang đứng, số click đã đếm.')
    call add(l:L, '  • NERDTree Enter/double-click opens file as a NEW right split (panel stays open, stable Tab-ID survives tab drag-reorder)')
    call add(l:L, '  • NERDTree `T` mở file ở TAB MỚI nhưng đặt ở VỊ TRÍ CUỐI thanh tab (focus vẫn ở tab đang đứng, như hành vi gốc của T)')
    call add(l:L, '  • NERDTree dùng phím mặc định: `o` mở/thu node, `O` mở đệ quy, `x`/`X` đóng, `P` về root (không remap gì thêm)')
    call add(l:L, '  • Commands: `:WinList` `:WinListClose` `:WinListFix` `:WinListRefresh` `:WinListAllTabs` `:WinListFixH`')
    call add(l:L, '')

    call add(l:L, '▶ NETRW QUICK BROWSE')
    call add(l:L, '  • `Ctrl-O`  Mở netrw (`:Explore`) ngay trong cửa sổ hiện tại — KHÔNG ẩn panel, KHÔNG phóng to, layout tab giữ nguyên')
    call add(l:L, '  • `Ctrl-O` lần 2 (khi đang trong netrw) Quay lại file vừa xem: đúng buffer cũ -> mở lại theo path nếu buffer bị xoá -> cuối cùng là alternate buffer. Không còn gì để quay lại thì báo lỗi.')
    call add(l:L, '  • Chọn file -> file mở ra thay chỗ netrw (browse_split = 0), panel vẫn nguyên; không có layout nào phải dựng lại')
    call add(l:L, '  • `:E` giống `:e` — mở file theo đường dẫn (`:E <path>`, `:E!` như `:e!`). Explorer là `:Explore`, KHÔNG phải `:E`')
    call add(l:L, '')

    call add(l:L, '▶ QUICK REPLACE / DELETE (whole buffer, literal text)')
    call add(l:L, '  • `:R <old> --- <new>`  Replace ALL literal occurrences of <old> with <new> (case-sensitive, symbol/space-safe). Các DÒNG đã đổi được highlight (v7.364: matchaddpos nhóm Search — hiện ngay cả trên Vim 9.2/Windows, không chỉ dựa hlsearch). Clear via `S-l`.')
    call add(l:L, '  • `:D <text>`           Delete ALL literal occurrences of <text>. Affected FULL LINES get highlighted (v7.364: matchaddpos nhóm Search). Clear via `S-l`.')
    call add(l:L, '')

    call add(l:L, '▶ MARK / BOOKMARK HIGHLIGHT (per-buffer, persistent)')
    call add(l:L, '  • `mh`  (Normal) Toggle highlight mark on word under cursor')
    call add(l:L, '  • `mh`  (Visual) Toggle highlight mark on selection')
    call add(l:L, '  • `ml`  Clear all marks in current buffer CHỈ 2 phím này; `m` một mình trả lại lệnh đặt mark gốc của Vim (`ma`, `mb`, …). Marks persist across buffer switches, cleaned up on BufWipeout Selection tối đa 500 dòng; mark lưu theo (dòng,cột) nên khi sửa file, vị trí không còn hợp lệ sẽ tự bị bỏ (không còn lỗi ở BufEnter).  `timeoutlen=300` (BASIC SETTINGS) để `mh`/`ml` phản hồi nhanh.')
    call add(l:L, '')

    call add(l:L, '▶ MỞ PATH DƯỚI CON TRỎ Ở TAB MỚI')
    call add(l:L, '  • `gf`  (Normal, KHÔNG phải diff) Mở file mà path dưới con trỏ trỏ tới ở TAB MỚI (tab cuối). Đang diff thì `gf` chạy đúng lệnh gốc của Vim. Hàm `HaozOpenPathTab()`.')
    call add(l:L, '  • `Ctrl` + click 2 lần  Cùng tác dụng: `<C-LeftMouse>` tự phát hiện double-click bằng mốc thời gian (KHÔNG phụ thuộc `<2-LeftMouse>` của Vim, qua VNC vẫn ăn); ngưỡng `g:haoz_openpath_ctrlclick_ms` = 800ms.')
    call add(l:L, '  • File ĐÃ MỞ (bất kỳ tab nào) thì KHÔNG tạo tab mới — chỉ nhảy con trỏ tới đúng tab/cửa sổ đang hiện file đó (`s:BufNrForPath()` + `s:JumpToBuf()` quét `tabpagebuflist()` mọi tab).')
    call add(l:L, '  • Nhận: path tuyệt đối, tương đối (thử cwd rồi thư mục file đang mở), `~/`, `$HOME/`, có dấu cách; tự bỏ `:123` / `:12:5` / `#L12` (mở xong nhảy tới dòng đó) và dấu nháy/nhọn bao quanh.')
    call add(l:L, '')
    call add(l:L, '▶ DIFF MODE')
    call add(l:L, '  • `dn` / `db`  Next / previous diff change (]c / [c)')
    call add(l:L, '  • `df`         diff-put (dp) — push current change across, RỒI GHI LUÔN file đích (v7.223): `:diffput` sửa buffer bên kia nên Vim không phát event cho buffer đó, autosave không thấy -> trước đây phải click sang cửa sổ đích mới lưu. `DiffPutAndSave()` gọi `dp` rồi sau 20ms ghi mọi buffer đang modified (`s:AutoSaveWrite`). `df`/`dn`/`db` là mapping `<expr>`: ngoài diff chúng chạy đúng lệnh gốc (nên `dfa` vẫn xoá tới ký tự a).')
    call add(l:L, '  • All diff windows auto-unfold on VimEnter')
    call add(l:L, '')

    call add(l:L, '▶ SESSION — lưu / khôi phục phiên làm việc (tab + split)')
    call add(l:L, '  • `<F3>`  Hỏi tên rồi lưu: `Enter` = tên mặc định (session-<ngày giờ>.json), gõ tên = session-<tên>-<ngày giờ>.json, `Ctrl-C` = huỷ. Tên hiện trong ngoặc [] ở picker.')
    call add(l:L, '  • Thoát GVim (nút X hay `:q`) KHÔNG hỏi và KHÔNG tự lưu gì — việc lưu là do anh bấm F3')
    call add(l:L, '  • (v7.302) TỰ ĐỘNG LƯU SESSION: mỗi khi MỞ THÊM file / tab / split (hoặc ĐÓNG tab / split -> bố cục đổi) thì hẹn giờ `g:session_auto_delay` (mặc định 1200 ms, gộp nhiều event liền nhau thành 1 lần chụp); hết giờ chụp snapshot, SO VỚI LẦN AUTO TRƯỚC — trùng thì BỎ QUA (panel WinList/NERDTree/terminal không vào snapshot nên mở chúng không sinh file rác). Khác thì ghi `~/.gvim_sessions/session-auto-YYYYmmdd-HHMMSS.json` (nhãn `[auto]` trong picker, không in thông báo). Tắt: `let g:session_auto = 0`. Không lưu lúc khởi động: đợi VimEnter xong `g:session_auto_arm_ms` (1500 ms) mới bật. Trong lúc khôi phục session (F2/Enter) auto-save bị chặn. Giới hạn `g:session_max = 20` tính CHUNG auto + tay; khi vượt, file `session-auto-*` CŨ NHẤT bị xoá TRƯỚC để không đè session bạn tự lưu tay (F3).')
    call add(l:L, '  • `:SaveSession [tên]`  Lưu tay, có thể kèm tên')
    call add(l:L, '  • KHÔNG LƯU TERMINAL (v7.238): `s:SnapshotTabLayout()` bỏ mọi cửa sổ `buftype=terminal` (và panel `__TermList__`), session chỉ ghi FILE đang mở; tab nào CHỈ có terminal thì bỏ luôn cả tab. Hàm: `<F3>` -> `s:AskNameAndSave()` -> `s:SaveSession()` -> `s:SessionSnapshot()` -> `s:SnapshotTabLayout()`. (Còn "stack file đã đóng" là ngăn xếp của `Ctrl-W` / khôi phục bằng `Ctrl-Shift-T` -> `ReopenLastClosed()` — khác F3.)')
    call add(l:L, '  • Session lưu trong `~/.gvim_sessions/session-YYYYmmdd-HHMMSS.json` gồm mọi tab + mọi split: đúng thứ tự, hướng chia, bề rộng, chiều cao, cửa sổ active. Mỗi cửa sổ lưu FULL PATH của file (kèm `name` để hiển thị) — WinList không nằm trong bản lưu')
    call add(l:L, '  • `<F2>`  TOGGLE danh sách session NGAY TRONG CỬA SỔ HIỆN TẠI (không mở tab mới — thao tác này hay dùng khi vừa mở GVim trống). Bấm F2 lần nữa để đóng. Tên session = ngày giờ lưu, kèm danh sách tab/split; `Enter`/double-click khôi phục, `q` đóng, `r` đọc lại. Chữ trong picker là TIẾNG ANH. KHÔNG map Ctrl-Shift-O: với chữ cái, Vim bỏ qua Shift khi đi cùng Ctrl nên <C-S-o> chính là <C-o> (sẽ đè phím Ctrl-O explorer). Danh sách sort MỚI NHẤT lên đầu (v7.311: theo stamp trong tên file, tie-break mtime). Giữ tối đa 20 session.')
    call add(l:L, '')

    call add(l:L, '▶ MISC / FUNCTION KEYS')
    call add(l:L, '  • `F1`   Toggle this manual (you are here)')
    call add(l:L, '  • `F2`   Toggle the session picker (see SESSION section above)')
    call add(l:L, '  • `F3`   Save session (asks for a name; Enter = default)')
    call add(l:L, '  • `F5`   Reload current file (:edit!)')
    call add(l:L, '  • (v7.274) ĐÃ BỎ BIND `<F6>` (bạn haozxje yêu cầu): không còn phím nào gọi `HaozTermSelectMode()` — hàm vẫn giữ, cần thì `:call HaozTermSelectMode()` hoặc tự `nnoremap` lại. `s:term_hold_normal` luôn = 0 nên `s:TermEnsureJob()` vẫn tự bật Terminal-Job như cũ. Mô tả của tính năng cũ:ở Terminal-Job Vim đưa CHUỘT cho shell nên bôi đen không chọn được, mà autocmd `WinEnter` còn tự bật lại Job sau 20ms. `<F6>` sang Terminal-Normal và GIỮ ở đó (cờ `s:term_hold_normal` chặn `s:TermEnsureJob()`): kéo chuột (hoặc `v`) để chọn — `''clipboard''` mặc định của GVim/X11 có `autoselect` nên NHẢ CHUỘT là vùng chọn vào clipboard; `<C-c>` chép vào `+` (Visual `"+y`, Normal `"+yy`); `i` để về Job gõ tiếp (hoặc `<F8>`, từ v7.270 F8 ở lại cửa sổ terminal). Hàm `HaozTermSelectMode()`.')
    call add(l:L, '  • `F7`   KÉO DẢI TERMINAL LÊN CAO NHẤT ⇄ VỀ ĐÚNG CỠ (v7.294, bạn haozxje yêu cầu 2026-12-05; TRƯỚC v7.294 `F7` lật vạch highlight cột `cursorcolumn` — NAY VẠCH CỘT KHÔNG CÒN PHÍM TẮT, hàm `HaozToggleCursorColumn()` vẫn giữ, gọi tay `:call HaozToggleCursorColumn()`, vạch vẫn mặc định BẬT): bấm `<F7>` -> cửa sổ terminal + panel `__TermList__` CAO LÊN `&lines - g:haoz_term_max_keep` (mặc định chừa 2 dòng cho vùng code, tối thiểu 1; đổi bằng `let g:haoz_term_max_keep = 8`), panel luôn cao BẰNG cửa sổ terminal; bấm `<F7>` lần nữa -> về ĐÚNG cỡ chuẩn `max([8, lines/4])` = 1/4 màn hình (`s:TermAreaFixHeights()`). Trạng thái đo bằng chiều cao THẬT (`winheight()`) chứ không lưu cờ, nên kéo tay vạch chia rồi bấm `<F7>` vẫn về đúng 1/4 trước khi phóng; dải đang ẨN thì `<F7>` mở luôn (hiện lại đúng shell cũ). Map ở Normal + Insert + Terminal: bấm khi đang GÕ trong shell thì đổi chiều cao xong TỰ bật lại Terminal-Job (`s:TermWake()`), không phải bấm `i`. Hàm `HaozTermMaxToggle()`, `s:TermAreaSetHeight()`, `s:TermNormalHeight()`. (v7.295) CỠ VỪA ĐẶT ĐƯỢC NHỚ: sau `<F7>` thì `s` / `n` / `<F9>` / `<C-P>` / `<CR>` / `q` KHÔNG kéo dải về 1/4 nữa (`s:TermAreaCapture()` đo rồi nhớ, `s:TermAreaWantH()` đọc lại) — trước v7.295 chúng dựng lại dải là mất cỡ vừa phóng. Muốn về đúng 1/4: `Enter` `Enter` (căn đều) hoặc `<F7>` lúc đang phóng. (`F4` vẫn trống.)')
    call add(l:L, '  • `F10`  Toggle GVim menu bar + toolbar')
    call add(l:L, '  • `F11`  FULL MÀN HÌNH ⇄ cửa sổ 1600x900 ở GIỮA màn hình Trạng thái lấy THẬT từ X11 (`xprop -id … _NET_WM_STATE`), không đoán theo biến nhớ: đang KHÔNG full -> bấm F11 là FULL trước; đang full -> bấm F11 mới thu về 1600x900. Độ phân giải: `xrandr --current`, không có thì `xdpyinfo`, cuối cùng 1920x1080 — CACHE lại nên chỉ đọc 1 lần.  Bỏ full + resize gộp trong MỘT lệnh `wmctrl` (không sleep) nên không bị delay. Đổi kích thước: `let g:haoz_win_w = 1600`, `g:haoz_win_h = 900`')
    call add(l:L, '  • `F11` [Windows] (v7.361) cùng hành vi nhưng không cần wmctrl/xprop/xrandr: `s:HaozWin32Ps()` gọi PowerShell → user32.dll (ShowWindow/IsZoomed/SetWindowPos) với HWND = `v:windowid`; tự maximize lúc GUIEnter (timer 10ms), F11 đảo maximize ⇄ cửa sổ `g:haoz_win_w` x `g:haoz_win_h` ở giữa màn hình (kích thước màn hình lấy từ System.Windows.Forms). Gỡ lỗi: `let g:haoz_win_debug = 1` → chuỗi lệnh/kết quả ở `g:haoz_win_debug_cmd` / `g:haoz_win_debug_last`.')
    call add(l:L, '  • `F12`  Copy full file path to clipboard')
    call add(l:L, '  • `<C-P>` ẨN/HIỆN terminal tích hợp (một shell duy nhất): mở trong split dưới (1/4 màn hình), bấm lần nữa là ẩn (job vẫn chạy), mở lại đúng shell đó. Cần `+terminal` (`:echo has(''terminal'')` = 1). Đóng hẳn: `<C-\><C-N>` rồi `:bwipeout!`.')
    call add(l:L, '  • `<F8>` ĐẢO Job ⇄ Normal, Ở LẠI CỬA SỔ TERMINAL (v7.270 — trước đây F8 nhảy về cửa sổ code, bạn haozxje đổi lại): đang gõ trong terminal (Terminal-Job) bấm `<F8>` -> Terminal-Normal nhưng VẪN đứng trong cửa sổ terminal (lăn chuột, kéo thanh trượt, di chuyển/yank được — ở Job mode Vim đưa chuột cho shell nên cuộn không ăn); bấm `<F8>` lần nữa -> bật lại Terminal-Job ngay, không phải bấm `i`; còn đang ở cửa sổ code/panel thì `<F8>` nhảy VÀO cửa sổ terminal + Job như cũ. RA cửa sổ code: `<C-w>` rồi `<C-w>`, hoặc chuột, hoặc `<M-Left/Right>`. Hàm `HaozTermFocusToggle()` chỉ map cho Normal/Insert; `tnoremap <F8>` chỉ gửi `<C-\><C-n>` (gọi hàm thì hàm bật Job trở lại ngay).')
    call add(l:L, '  • PANEL TERMINAL RIÊNG (kiểu WinList) + NHIỀU TERMINAL: DẢI TERMINAL (v7.247): cửa sổ terminal là MỘT HÀNG NGANG (`botright N split`) nằm DƯỚI TẤT CẢ cột split -> `:vs` chỉ tách vùng code ở trên, dải terminal không bị chia nhỏ; panel `__TermList__` là ô TRÁI của chính dải đó (`vertical leftabove new` NGAY TRONG cửa sổ terminal — KHÔNG dùng `vertical topleft` vì `topleft` chèn ở mép trái màn hình, đè lên cột WinList). Panel cũng KHÔNG hiện thành dòng trong WinList chính (v7.233: `WinListIsWinList()`/`WinListIsSpecial()`/`s:IsPanelBuf()` đều coi `__TermList__` là panel). Mở terminal mới bằng `<F9>` (mọi mode) hoặc `n` trong panel — MỖI terminal là MỘT buffer `:terminal`, cửa sổ terminal chỉ hiện 1 cái tại một thời điểm nên KHÔNG sinh thêm split, layout không bung. GIỐNG WINLIST (v7.239): dòng đang hiện được ĐỆM space hết bề ngang panel nên nền xanh `WinListActive` phủ kín cả hàng (không chỉ hết chữ), panel TẮT `cursorline` (v7.244: CursorLine xám đè nền xanh của dòng active), dòng đang chọn dùng marker `>` + nhóm `TermListActive` (nền `#003366`, chữ trắng KHÔNG bold — v7.271, trước đây link `WinListActive` nên bold; dấu `>` ĐỎ `#E06C75` = `TermListActiveMark` → `WinListActiveMark`, v7.266 — trước đây `>` rơi về màu trắng nên khác WinList; số thứ tự = `TermListActiveNum` TRẮNG trên nền xanh, cũng KHÔNG bold — v7.271, trước đây link `WinListActiveNum` nên xanh lá), dòng thường: số thứ tự xanh lá (`TermListHead` → `WinListNumber`), TÊN terminal `#ffffff` KHÔNG bold — ĐÚNG như tên file ở DÒNG THƯỜNG của WinList (`TermListName`; v7.271 bỏ bold — trước đó v7.268 đặt `#ffffff` BOLD nên đậm hơn WinList, xưa hơn thì xanh `#61afef` (link `WinListHeader`) hoặc chìm vào nền (link `Normal` từ v7.264)); DÒNG ĐANG CHỌN cũng KHÔNG bold (v7.271 — `TermListActive` không còn link `WinListActive`), chỉ khác dòng thường ở NỀN XANH + dấu `>`, và chữ `TERMINAL` ở dòng tiêu đề cũng xanh `#61afef` (`TermListHeader` → `WinListHeader`, số lượng `(n)` VÀNG `TermListHeaderNum` → `WinListSplitCnt` — đúng nhóm `[N splits]` của WinList, v7.264) — dùng `nextgroup` vì `\zs` không chạy trong `:syntax match`; các link này ở `s:TermListColors()`, tự nối lại sau `ColorScheme` (v7.254/7.256), và (v7.288) ĐÃ BỎ TỰ-ĐỘNG-RỜI-PANEL: đứng ở panel termlist bằng chuột thì con trỏ NẰM YÊN, không còn tự nhảy về cửa sổ terminal sau 2 giây như trước (`s:TermListRefocusSoon()`; máy nào vẫn muốn hành vi cũ thì `let g:termlist_refocus = 1`, đổi thời gian chờ bằng `g:termlist_refocus_ms`, mặc định 2000). KÍCH THƯỚC (v7.253): dải terminal cao `max([8, lines/4])` = 1/4 màn hình, panel termlist CAO đúng bằng cửa sổ terminal + RỘNG đúng bằng cột WinList; (v7.294) `<F7>` kéo dải lên CAO NHẤT (`&lines - g:haoz_term_max_keep`, mặc định chừa 2 dòng cho code) rồi bấm lần nữa về đúng 1/4 — xem mục `F7` ở trên và `HaozTermMaxToggle()`; bấm `Enter` `Enter` (căn đều) thì `wincmd =` xong `s:TermAreaFixHeights()` canh lại CẢ cao lẫn rộng cho panel; (v7.295) CỠ DO BẠN KÉO TAY ĐƯỢC NHỚ — `s:term_area_h`/`s:term_panel_w` đo bằng `winheight`/`winwidth` mỗi khi rời cửa sổ terminal/panel (autocmd `WinLeave`) và ở đầu mỗi thao tác trong panel, nên `<CR>`/`s`/`n`/`q`/`<C-P>` dựng lại dải vẫn giữ đúng cỡ bạn kéo; công thức 1/4 + bề ngang WinList chỉ dùng khi CHƯA có số đo (hoặc sau `Enter` `Enter` / `<F7>` — hai đường đó XOÁ số đo để về cỡ chuẩn). Trước v7.295 mọi thao tác đều kéo về 1/4 (bạn haozxje báo 2026-12-07). Statusline panel viết ngắn `n:new r:name q:quit` (bỏ tiền tố 【termlist】 vì panel hẹp, chữ dài bị Vim cắt từ bên trái). Thân panel KHÔNG in dòng gợi ý phím nữa (đã có trên statusline của panel). Trong panel: `<CR>`/double-click = hiện terminal ở dòng đó, `r` = ĐẶT TÊN cho terminal ở dòng đó (tên lưu ở buffer variable `b:haoz_term_name`, sống qua ẩn/hiện; để trống rồi Enter = bỏ tên, quay lại nhãn mặc định `[terminal - N]` (N = số thứ tự trong panel, v7.271 — trước đây lấy title do shell tự đặt); tên này hiện Y HỆT ở panel và ở STATUSLINE CỬA SỔ TERMINAL (`[terminal - N]` hoặc tên đặt tay, qua `HaozTermTitle()`), vì hai nơi dùng chung `s:TermLabel()`), `d` = đóng hẳn (kill job), `q` = ĐÓNG CẢ VÙNG terminal (panel + cửa sổ terminal, job vẫn chạy, mở lại bằng `<C-P>`) — v7.275, trước đây (v7.242) `q` chỉ ẩn panel nên cửa sổ terminal nằm lại thành DẢI LẺ hết bề ngang, không còn panel để chuyển terminal; hàm `s:TermListHide()` vẫn còn cho các đường nội bộ (đóng WinList, shell thoát). Panel đặt `buftype=nofile` nên WinList chính KHÔNG liệt kê nó.')
    call add(l:L, '  • STATUSLINE của panel WinList / panel termlist / cửa sổ terminal (v7.251, cập nhật v7.271): KHÔNG nhúng `%#nhóm#` — Vim tự tô `StatusLine` cho cửa sổ ĐANG FOCUS và `StatusLineNC` (xám) cho cửa sổ khác, Y HỆT statusline của cửa sổ code. Trước đây nhúng nhóm riêng (HaozTermSL…) nên Vim luôn vẽ màu đó kể cả khi không focus, và `g:statusline_winid` không có trên Vim cũ. Đổi màu = đổi `StatusLine`/`StatusLineNC` (hàm `s:StatusLineColors()`). HAI NGOẠI LỆ v7.271 (yêu cầu 2026-12-03: chữ statusline khi FOCUS đổi sang ĐỎ SAKURA `#ffb7c5`): (1) CỬA SỔ TERMINAL dùng cặp nhóm riêng của Vim `StatusLineTerm` / `StatusLineTermNC` — focus = chữ hồng sakura trên nền `#001933`, không focus = xám `#6c6c6c` trên `#1c1c1c`; (2) PANEL termlist là buffer `buftype=nofile` nên Vim KHÔNG dùng `StatusLineTerm` cho nó -> statusline của panel nhúng `%#TermListSL#` và `s:TermListSLFocus()` đổi màu CHÍNH NHÓM ĐÓ theo focus (autocmd `WinEnter`/`WinLeave` của augroup `HaozTermList`, đặt lại sau `ColorScheme` vì `hi clear` xoá màu), nên không tái phạm lỗi "luôn vẽ màu của nhóm kể cả khi không focus".')
    call add(l:L, '  • `<BS>` (ĐANG GÕ TRONG TERMINAL) ép gửi `0x7f`: GVim gửi Backspace cho job là `0x08` (`^H`), app raw mode (`claude`, `fzf`, `less`, node/ink) thường chỉ hiểu `0x7f` nên bấm như không bấm. App nào cần `^H` thì `:let g:haoz_term_bs_ctrl_h = 1`. Kiểm tra byte: chạy `cat -v` trong terminal rồi bấm Backspace — `^?` = 0x7f (đúng), `^H` = 0x08.')
    call add(l:L, '  • BÔI ĐEN **KHÔNG** COPY — mặc định TẮT từ v7.274 (bật lại: `let g:haoz_sel_sync_plus = 1` đặt trước khi source, vd. dòng đầu `~/.gvimrc`):mặc định GVim/X11 chỉ ghi vùng chọn vào `*` (PRIMARY), KHÔNG vào `+` (CLIPBOARD) — nên `<C-v>` dán từ `+` không thấy gì. Cờ `P` của `''guioptions''` (= `autoselectplus`, Vim >= 8.2.4602) làm đúng việc đó; bản cũ hơn thì `s:SelSyncSoon()` (autocmd `CursorMoved`) chép `*` -> `+` sau khi NGỪNG di chuột ~120ms. Chỉ chạy khi đang bôi đen, không poll định kỳ. (v7.274) MẶC ĐỊNH TẮT HẲN: biến `g:haoz_sel_sync_plus` mặc định 0 — = 0 thì KHÔNG đặt cờ `P` và KHÔNG gắn autocmd `CursorMoved`, nên bôi đen không bao giờ ghi vào `+` (chỉ ghi `*` = PRIMARY như chuẩn X11, vì cờ `a` vẫn để nguyên; muốn tắt luôn PRIMARY: `:set guioptions-=a`). Lý do tắt: nó ghi đè `+` sau mỗi lần kéo chuột nên `Ctrl-C` copy xong mà kéo chuột là `<C-v>` dán ra nội dung CŨ. Bật lại bằng `let g:haoz_sel_sync_plus = 1`.')
    call add(l:L, '  • `<C-v>` DÁN VÀO TERMINAL (v7.268): trước đây `<C-v>` đi thẳng vào shell thành `^V` (quoted-insert của readline) nên "không dán được". `tnoremap <C-v> <C-w>"+` dùng cú pháp RIÊNG của Vim để đưa register vào job (`CTRL-W "`, `:h t_CTRL-W_quote`) — chạy ngay khi đang Terminal-Job, không phải thoát ra Normal rồi quay lại; lấy từ `+` = clipboard hệ thống. `<C-S-v>` map y hệt. Copy thì xem `<F6>`.')
    call add(l:L, '  • LĂN CHUỘT TRONG TERMINAL = CUỘN SCROLLBACK (v7.294, bạn haozxje yêu cầu 2026-12-05): ở Terminal-Job mode Vim đưa CHUỘT cho shell (`:h terminal-typing`) nên lăn chuột không cuộn gì được; hai mapping `tnoremap <ScrollWheelUp>` / `<ScrollWheelDown>` CHẶN cú lăn, thoát Job NGAY bằng `<C-\><C-n>` rồi THẢ LẠI chính phím lăn để Vim xử lý như cửa sổ thường (`set mouse=a` đã bật sẵn nên `''scroll''`/`scrolloff` ăn y như cửa sổ code) — phần sau `<C-\><C-n>` được Vim đọc tiếp ở mode MỚI, đúng như `tnoremap <F9>` đang dùng. ĐÁNH ĐỔI: sau khi lăn con trỏ nằm ở Terminal-NORMAL để GIỮ vị trí cuộn; (v7.294, hỏi tiếp cùng ngày) TỰ VỀ TERMINAL-JOB SAU KHI NGỪNG LĂN: mỗi cú lăn ARM timer `g:haoz_term_wheel_back_ms` (mặc định **250ms**), hết giờ mà vẫn ở cửa sổ terminal + Terminal-Normal thì `s:TermEnsureJob()` bơm `i` -> gõ tiếp luôn, KHÔNG phải bấm `i`/`<F8>`). VIM KHÔNG CÓ event "ngừng lăn" nên timer chính là cách đo khoảng ngừng; muốn về sớm hơn nữa thì hạ `g:haoz_term_wheel_back_ms` (150 = gần như tức thì), nhưng ĐỪNG đặt 0 với chế độ 1 — mỗi cú lăn vừa cuộn đã bị đá về đáy, không thấy gì (đúng lỗi chế độ 3 đã thử và bỏ). Công tắc `g:haoz_term_wheel_back`: **1** = MẶC ĐỊNH — timer: mỗi cú lăn ARM `g:haoz_term_wheel_back_ms` (**250ms**, cho phép `0`), hết giờ mà vẫn ở cửa sổ terminal + Terminal-Normal thì `s:TermEnsureJob()` bơm `i`; **2** = như 1 nhưng chỉ tự về khi đã cuộn TỚI ĐÁY buffer (`line(''w$'') >= line(''$'')`); **3** = về Job NGAY sau mỗi cú lăn, không timer (cú lăn là `<C-\><C-n>` + phím lăn + `i`) — GIỮ LÀM TUỲ CHỌN, trên máy này nó làm cú lăn "không ăn" vì vào lại Job là Vim vẽ lại phần đuôi terminal (|Terminal-Normal|: "the window will be updated to show the contents of the terminal"), đúng lỗi bạn haozxje báo 2026-12-05 "lăn chuột không được" -> chốt quay lại timer và giảm 800ms xuống 250ms; **0** = tắt (lăn xong tự bấm `i`). Lý do phải chọn: vào lại Job thì Vim LUÔN nhảy về đáy buffer nên không thể vừa giữ chỗ đang đọc vừa gõ tiếp. Hai đường bắt sự kiện, THIẾU MỘT LÀ TIMER KHÔNG BAO GIỜ CHẠY: `tnoremap <ScrollWheel*>` (cú lăn đầu lúc đang Job) và mapping `<buffer>` `<expr>` trong `s:TermSetupWindow()` (các cú lăn tiếp theo ở Terminal-Normal — arm timer rồi trả lại đúng phím lăn, kết quả `<expr>` không bị map lại nên không đệ quy). Lăn ở cửa sổ code/panel thì KHÔNG đổi gì.')
    call add(l:L, '  • (v7.364) [Windows] mặc định `g:haoz_term_wheel_back = 2` (chỉ tự về Job khi cuộn TỚI ĐÁY): Vim 9.2 vào lại Terminal-Job là vẽ lại phần đuôi terminal nên mode 1 (250ms) làm cuộn giữa history bị nhảy về cuối (bạn haozxje báo 2026-12-30). Linux vẫn mặc định 1; muốn như cũ trên Windows: đặt `let g:haoz_term_wheel_back = 1` trước khi source.')
    call add(l:L, '  • TERMLIST WRAP + MÀU TÊN (v7.268): panel `__TermList__` đặt `wrap` + `linebreak` + `breakindentopt=shift:2` nên tên terminal dài (đường dẫn `/nobackup/...` do shell tự đặt vào title) XUỐNG DÒNG thay vì bị cắt ở mép phải — mỗi terminal vẫn là MỘT dòng buffer nên `b:haoz_tlist_rows`/`<CR>` không đổi. Tên terminal = `#ffffff` BOLD (`TermListName`, không đặt guibg: nền `#003366` chỉ dành cho dòng đang hiện).')
    call add(l:L, '  • TERMLIST MẤT MÀU KHI TOGGLE (fix v7.268): `s:TermListSetup()` chạy `setlocal filetype=termList` -> bắn event `FileType` -> `syntax/synload.vim` chạy `syntax clear` cho buffer (không có file `syntax/termList.vim` để nạp lại), mà cờ `b:haoz_tlist_syntax` cũ lại CHẶN lần khai báo thứ hai -> ẩn/hiện `<C-P>` vài lần là panel trắng không màu. Giờ mỗi lần setup đều `silent! syntax clear` rồi khai báo lại, không dùng cờ nữa.')
    call add(l:L, '  • GÕ `exit` Ở TERMINAL CUỐI -> DỌN DẢI TERMINAL (v7.268): Vim không có event báo job `:terminal` kết thúc (`TermClose` không tồn tại, `:terminal ++close` chỉ có từ 8.2) nên `s:TermExitWatch()` HỎI `term_getstatus()` mỗi `g:haoz_term_exit_ms` (500ms), chỉ chạy khi đang hiện cửa sổ terminal. Còn terminal khác sống -> chỉ vẽ lại panel; terminal CUỐI thoát -> đóng cửa sổ + ẨN LUÔN panel termlist (`s:TermListHide()`) + `bwipeout!` buffer + về cửa sổ code. Giữ scrollback: `let g:haoz_term_exit_wipe = 0`; tắt hẳn: `let g:haoz_term_exit_autoclose = 0`. (v7.272) THỰC TẾ CHÍNH VIM TỰ ĐÓNG CỬA SỔ: cả Vim 8.0 lẫn 9.x đóng cửa sổ terminal + xoá buffer NGAY khi shell thoát, TRƯỚC nhịp poll 500ms -> `s:TermAfterExit()` không chạy, panel termlist nằm lại một mình thành cột lẻ. Đã bắt thêm bằng event của Vim (`BufWipeout`/`BufDelete`/`BufHidden` của buffer terminal -> `s:TermGoneCheck()`, đợi 30ms): còn cửa sổ terminal thì bỏ qua; không còn panel thì bỏ qua; còn terminal KHÁC đang sống thì DỰNG LẠI terminal đó trong dải; terminal CUỐI cùng thì ẩn panel + về cửa sổ code (hàm `s:TermFocusCode()`).')
    call add(l:L, '  • (v7.276) PANEL `s` — TÁCH/GỘP CỬA SỔ TERMINAL: dải terminal có thể có HAI cửa sổ CẠNH NHAU, mỗi cửa sổ một buffer `:terminal` KHÁC nhau (panel `__TermList__` vẫn ở ngoài cùng bên trái). `s` lần 1 = dựng cửa sổ PHẢI và hiện terminal KHÁC đang sống (chưa có terminal thứ hai thì tạo shell mới luôn); `s` lần 2 = GỘP, đóng cửa sổ phải nhưng buffer + job vẫn sống, vẫn còn dòng trong panel (`<CR>` mở lại). Hàm `HaozTermListSplit()`, `s:TermSplitOpen()`, `s:TermSplitMerge()`, `s:TermSplitEven()`; `s:TermWins()` liệt kê các cửa sổ terminal, `s:TermWinNr()` ưu tiên cửa sổ ĐANG ĐỨNG nên `d`/`<CR>`/`<F8>` ăn đúng cửa sổ bạn ở; `<C-P>`/`q` đóng HẾT các cửa sổ (`s:TermCloseAllWins()`). Cửa sổ terminal đặt `winwidth=1` để Vim không tự nới cửa sổ đang focus lên 20 cột (làm 2 cửa sổ nhảy 20/8 dù vừa chia đều).')
    call add(l:L, '  • (v7.276) PANEL `q` = KILL HẾT TERMINAL: v7.275 `q` chỉ ẩn vùng như `<C-P>` (job vẫn chạy) nên "bấm `q` mà terminal không tắt" (bạn haozxje báo 2026-12-03); giờ `q` gọi `HaozTermCloseAll()` — `bwipeout!` MỌI buffer `:terminal` (Vim dọn pty/job giùm) rồi đóng dải + về cửa sổ code. Muốn ẨN mà giữ shell thì `<C-P>`; muốn đóng 1 terminal thì `d`. PANEL PHÂN BIỆT 3 TRẠNG THÁI: `>` = terminal đang FOCUS (nền xanh), `+` = đang MỞ ở CỬA SỔ KIA của dải (dải đang split — panel `s`), dấu cách = CHỈ nằm trong danh sách, chưa mở ở cửa sổ nào (`<CR>` để mở).')
    call add(l:L, '  • (v7.276) SỬA LỖI QUANH `exit`: (1) "SAI VÙNG" khi có ≥2 terminal — Vim đóng cửa sổ terminal thì panel `__TermList__` (đặt `winfixwidth`) là cửa sổ DUY NHẤT còn lại của dải nên bị GIÃN hết bề ngang, rồi `s:TermShowBuf()` dựng cửa sổ terminal mới ở DƯỚI panel -> panel thành dải ngang, terminal thành dải dưới (bạn haozxje báo 2026-12-03); giờ `s:TermGoneCheck()` gọi `s:TermAreaRebuild()`: bỏ panel cũ (`s:TermListHide()`) rồi mới `s:TermShowBuf()` -> band + panel dựng lại đúng chỗ, dải đang SPLIT 2 cửa sổ thì chỉ vẽ lại panel. (2) "GÕ `exit` MÀ TERMLIST KHÔNG ĐỔI" — Vim 8.x chỉ ĐÓNG CỬA SỔ, KHÔNG xoá buffer, nên buffer terminal đã chết vẫn nằm trong `s:TermBufs()` và panel vẫn in dòng của nó; giờ `s:TermGoneCheck()` + `s:TermAfterExit()` xoá giùm buffer đó khi `s:TermJobDead()` (tôn trọng `g:haoz_term_exit_wipe`), còn `s:TermExitTick()` đóng giùm cửa sổ terminal có job đã chết (Vim 8.x không tự đóng) rồi dựng lại vùng. Statusline cửa sổ terminal đổi từ `[[terminal - N]]` thành `[terminal - N]` (`HaozTermStatusTitle()`).')
    call add(l:L, '  • (v7.277) HEADER TERMLIST KIỂU WINLIST + ĐỒNG BỘ KHÔNG CẦN TIMER: header panel in `▶ TERMINAL (n) [k splits]` — `(n)` = TỔNG số terminal trong danh sách, `[k splits]` = số terminal ĐANG MỞ Ở DẢI (split 2 cửa sổ -> `[2 splits]`), cùng cách WinList in `[N splits]`; nhóm syntax `TermListHeaderSplit` link `WinListSplitCnt` nên cũng VÀNG. `s:TermSync()` (soi trạng thái thật, xoá buffer/shell đã chết, dựng lại vùng, vẽ lại panel khi "dấu vân tay" `s:term_sig` đổi) chạy theo 2 đường: nhịp `g:haoz_term_exit_ms` (500ms, `s:TermExitTick()`) VÀ `WinEnter` -> `s:TermSyncSoon()` (debounce 30ms) — vì Vim đóng cửa sổ terminal thì focus nhảy sang cửa sổ khác, luôn có `WinEnter`, nên panel cập nhật ngay cả khi timer không chạy. `s:TermJobDead()` thêm dự phòng `job_status(term_getjob(buf))` cho máy mà `term_getstatus()` báo sai.')
    call add(l:L, '  • (v7.278) SỬA GỐC LỖI "`exit` MÀ TERMLIST KHÔNG ĐỔI": `s:TermJobDead()` HỎI `job_status(term_getjob(buf))` TRƯỚC, chỉ tin `term_getstatus()` sau. Trên Vim 8.x, khi shell thoát thì buffer `:terminal` NẰM LẠI nhưng MẤT JOB (`term_list()` không liệt kê nữa, `term_getstatus()` trả RỖNG, `term_getjob()` trả `v:null`) — check cũ thấy "không kết luận được" nên coi là CÒN SỐNG, thành ra panel giữ nguyên dòng của terminal đã chết (chẩn đoán bạn haozxje gửi: `ver=V7.277 ... termwins=[] buf 3 status=running job=run` = chỉ còn 1 buffer thật). Giờ "không còn job" = ĐÃ CHẾT -> `s:TermSync()` xoá buffer đó, panel rụng dòng ngay. Dấu `>` cũng chỉ in khi buffer ĐANG HIỆN ở cửa sổ terminal.')
    call add(l:L, '  • (v7.279) PANEL TERMLIST CHỈ CẬP NHẬT NỬA VỜI (ảnh bạn haozxje chụp 2026-12-03: header ghi `▶ TERMINAL (1) [1 split]` mà vẫn còn 2 dòng): `s:TermListRender()` xoá buffer bằng `deletebufline()` — hàm này CHỈ CÓ TỪ Vim 8.1.0036, máy đích là 8.0 nên `silent!` nuốt lỗi và `setbufline()` chỉ GHI ĐÈ phần đầu, các dòng THỪA của lần render trước nằm lại vĩnh viễn. Giờ: có `deletebufline()`+`setbufline()` thì dùng, KHÔNG có thì sang panel `%delete _` + `setline()` như WinList rồi trả con trỏ về. Nhờ vậy số dòng panel luôn khớp header.')
    call add(l:L, '  • (v7.280) `<CR>` TRONG PANEL GIỐNG WINLIST: mỗi dòng = MỘT terminal, dải terminal có thể chứa NHIỀU terminal split cạnh nhau; bấm `<CR>`/double-click vào dòng của terminal ĐANG HIỆN ở một cửa sổ thì con trỏ NHẢY TỚI đúng cửa sổ đó (bật Terminal-Job) — hai cửa sổ KHÔNG đổi buffer; terminal chưa hiện ở cửa sổ nào thì mới hiện vào cửa sổ dùng gần nhất (`HaozTermListSelect()` dùng `bufwinnr()` trước, không có mới gọi `s:TermShowInArea()`).')
    call add(l:L, '  • (v7.281) HEADER TERMLIST IN Y NHƯ TAB CỦA WINLIST: `=== Terminal  (3) [2 splits] ==================` — đệm `=` cho hết bề ngang panel, hẹp quá thì cắt bớt (`strcharpart`) thay vì xuống dòng, đúng khuôn `=== Tab 1 [2 splits] ===` của WinList; syntax `TermListHeader` đổi thành `/^=== Terminal.*===/` nên chữ + số vẫn đúng màu WinList (`TermListHeader` → `WinListHeader`, `(n)` và `[k splits]` → `WinListSplitCnt`). Dưới header là danh sách: mỗi dòng MỘT terminal, `>` = đang focus, `+` = đang mở ở cửa sổ kia của dải, trống = chỉ nằm trong danh sách.')
    call add(l:L, '  • (v7.282) NHIỀU "VÙNG TERMINAL" (NHÓM) TRONG CÙNG MỘT DẢI: panel in `=== Terminal N ===` rồi liệt kê terminal của nhóm đó (thụt lề 2 cột, `[k splits]` chỉ in cho nhóm đang hiện khi có >1 cửa sổ), dải CHỈ hiện các terminal của NHÓM ĐANG CHỌN — nhóm khác vẫn sống (`bufhidden=hide`), bấm dòng của nhóm khác là chuyển cả dải sang nhóm đó. `n`/`<F9>` = NHÓM MỚI + shell mới; `s` = tách thêm cửa sổ TRONG nhóm đang hiện (terminal mới cũng thuộc nhóm đó); `d` = kill terminal ở dòng đang chọn (nhóm hết terminal thì dải tự chuyển nhóm khác / ẩn nếu hết sạch); `q` = Y HỆT `d` — kill ĐÚNG terminal đang chọn, KHÔNG ẩn panel/termList (v7.283, bạn haozxje chốt: "q thì kill terminal được chọn thôi, không ẩn termlist đi"; các bản 7.275-7.282 làm sai: ẩn vùng / kill hết / kill cả nhóm). Nhóm lưu ở `b:haoz_term_group` (mặc định 1 = nhóm gốc), số thứ tự trong panel đánh lại từ 1 cho mỗi nhóm; hàm `s:TermGroups()`, `s:TermGroupBufs()`, `s:TermGroupShow()`, `s:TermFirstAlive()`, dấu vân tay `s:TermSig()`.')
    call add(l:L, '  • (v7.284) `s` LUÔN THÊM CỬA SỔ MỚI Ở NGOÀI CÙNG BÊN PHẢI: tách từ cửa sổ terminal PHẢI NHẤT của dải (không tách từ cửa sổ đang đứng, không toggle gộp như v7.276-7.283) và nhảy luôn vào cửa sổ mới; terminal đưa vào là terminal CÙNG NHÓM chưa hiện ở cửa sổ nào, hết thì tạo shell mới (không hiện trùng 1 buffer ở 2 cửa sổ). MÀU: dòng đang chọn đã thụt lề nên syntax đổi `^>` -> `^\s*>` (`TermListActive`, `TermListActiveMark`) — sửa xong dòng active mới có lại nền xanh giống WinList; các nhóm màu khác vẫn link nguyên: `TermListHead`->`WinListNumber`, `TermListName` #ffffff, `TermListActive` #ffffff trên #003366 không bold, `TermListHeader`->`WinListHeader`, `(n)`/`[k splits]` -> `WinListSplitCnt`, `TermListHint`->`WinListTerminalDim`.')
    call add(l:L, '  • (v7.285) ĐỔI TÊN TERMINAL (`r`) XONG THÌ XOÁ DÒNG NHẮC: `input()` để lại `Tên cho terminal: …` trên dòng lệnh mãi -> `HaozTermListRename()` chạy `silent! echo ''''` + `redraw` ngay sau khi nhập (đặt TRƯỚC cả nhánh `l:new == l:old` nên Enter mà không đổi tên cũng được dọn), và lặp lại sau `s:TermListRender()` để statusline cửa sổ terminal kịp vẽ tên mới.')
    call add(l:L, '  • (v7.286) NHỚ BỐ CỤC SPLIT THEO TỪNG VÙNG + CHỈ CÒN `q`: (1) mỗi nhóm nhớ danh sách buffer theo đúng thứ tự cửa sổ TRÁI->PHẢI (`s:term_gwins`, hàm `s:TermSaveLayout()`), chuyển nhóm rồi quay lại hoặc `<C-P>` ẩn/hiện xong là dải dựng lại ĐÚNG số cửa sổ và đúng vị trí — trước đây quay lại chỉ còn 1 cửa sổ (bạn haozxje báo "nhảy qua phải giữ nguyên split/vị trí"). Bố cục được chốt ở `s:TermGroupShow()` (trước khi rời nhóm), `HaozTermToggle()` (trước khi ẩn), `s:TermSplitOpen()`/`s:TermAddRight()` (sau khi dựng) — KHÔNG chốt trong `s:TermListRender()` vì lúc ẩn dải mỗi cửa sổ đóng lại bắn `WinEnter` -> sync -> vẽ lại -> ghi đè bố cục bằng danh sách đang bị dọn. (2) TRONG PANEL BỎ HẲN PHÍM `d`: chỉ còn `q` để kill terminal ở dòng đang chọn (statusline `n:new s:split r:name q:kill`).')
    call add(l:L, '  • (v7.287) NHÃN TERMINAL CÓ SỐ VÙNG: `[terminal - 2.1]` = VÙNG 2, terminal thứ 1 trong vùng (trước đây chỉ `[terminal - 1]` nên hai terminal ở hai vùng khác nhau TRÙNG TÊN — nhìn ảnh chụp 2026-12-03 không biết cửa sổ thuộc vùng nào). `[k splits]` trên header nhóm giờ đếm số cửa sổ ĐANG HIỆN của CHÍNH nhóm đó. CHỐNG DẢI TRỘN VÙNG: `s:TermSaveLayout()` chỉ nhớ buffer THUỘC nhóm đang hiện, `s:TermSplitOpen()` lấy `s:term_group` theo buffer trong cửa sổ đang đứng. Bẫy khi sửa `s:TermListRender()`: ĐỪNG dùng lại tên `l:b` trong vòng lặp con — `l:b` là buffer PANEL, ghi đè là panel trắng.')
    call add(l:L, '  • (v7.288) TERMLIST KHÔNG TỰ NHẢY VỀ TERMINAL: đứng ở panel `__TermList__` bằng chuột thì con trỏ NẰM YÊN (trước đây sau `g:termlist_refocus_ms` = 2000ms nó tự về cửa sổ terminal + bật Terminal-Job). Công tắc `g:termlist_refocus` mặc định **0**; muốn hành vi cũ: `let g:termlist_refocus = 1` (+ `g:termlist_refocus_ms`). Hai hàm `s:TermListRefocusSoon()`/`s:TermListRefocusTick()` vẫn còn, chỉ `return` ngay khi tắt. Lưu ý WinList VẪN tự về (1.5s) — chỉ termlist bị bỏ.')
    call add(l:L, '  • (v7.289) `n` / `<F9>` TREO GVIM — ĐÃ SỬA GỐC: trước đây shell mới được tạo bằng `:terminal ++curwin` NGAY TRONG CỬA SỔ TERMINAL CŨ, rồi `s:TermGroupShow()` gọi `s:TermCloseAllWins()` đóng chính cửa sổ đó (`:enew!` + `:close`) và `:buffer` lại vào cửa sổ mới dựng sau -> trên Vim 8.0 gvim treo ngay sau khi shell mới hiện ra (bạn haozxje báo 2026-12-04). Giờ `HaozTermNew()` làm NGƯỢC LẠI: nhớ bố cục nhóm đang hiện -> dọn dải + panel -> đặt `s:term_group` = số nhóm mới -> `s:TermShowBuf(0, gid)` dựng dải rồi mới chạy `:terminal ++curwin` ĐÚNG MỘT LẦN trong cửa sổ vừa tạo (cửa sổ này không bị dọn nữa). `s:TermShowBuf()` vì vậy nhận `a:buf <= 0` = tạo shell mới, tham số thứ hai (tuỳ chọn) = số nhóm gán cho buffer đó. Đường `s` (tách cửa sổ trong nhóm) và `s:TermGroupShow()` (chuyển nhóm) không đổi vì chúng chỉ HIỆN lại buffer đã có, không tạo terminal trong cửa sổ sắp bị đóng. Chẩn đoán nếu còn treo: `let g:haoz_term_log = 1` -> các bước được ghi kèm giờ vào `~/.haoz_term.log`.')
    call add(l:L, '  • (v7.290) `s` TRONG PANEL: cửa sổ terminal MỚI NẰM NGOÀI CÙNG BÊN PHẢI — trước đây nó rơi sang TRÁI (bạn haozxje báo 2026-12-04). Nguyên nhân: chuỗi modifier `noautocmd vertical belowright new|split` trên Vim 8.0 bị bỏ mất `belowright` (modifier đứng sau `vertical`), nên hướng tách do `''splitright''` — đang TẮT — quyết định, tức là tách sang trái; `vertical` thì vẫn ăn (cửa sổ mới đúng là split dọc) nên trước đây không ai thấy sai. Vá: hàm mới `s:TermSplitRight(kind)` bật TẠM `''splitright''` rồi chạy `:vertical new|:vertical split` (luôn trả option về giá trị cũ trong `finally`), dùng ở cả 3 chỗ tạo cửa sổ phải: `s:TermSplitOpen()` (phím `s`), `s:TermAddRight()` (khôi phục bố cục nhóm) và nhánh `split` khi hiện terminal đã có. Đừng quay lại `vertical belowright` — trên máy đích nó im lặng đi sai hướng, không báo lỗi.')
    call add(l:L, '  • (v7.294) HAI YÊU CẦU CỦA BẠN HAOZXJE (2026-12-05): (1) `<F7>` = KÉO DẢI TERMINAL LÊN CAO NHẤT ⇄ VỀ ĐÚNG CỠ — `HaozTermMaxToggle()` + `s:TermAreaSetHeight()`, chi tiết ở mục `F7` phía trên; `F7` KHÔNG còn lật `cursorcolumn` (hàm `HaozToggleCursorColumn()` vẫn giữ, chỉ bỏ mapping theo yêu cầu "bỏ F7"). (2) LĂN CHUỘT TRONG TERMINAL — `tnoremap <ScrollWheelUp>/<ScrollWheelDown>` = `<C-\><C-n>` + thả lại phím lăn, chi tiết ở mục "LĂN CHUỘT TRONG TERMINAL".')
    call add(l:L, '  • (v7.295) CỠ DẢI TERMINAL KHÔNG TỰ RESET KHI THAO TÁC TRONG TERMLIST (bạn haozxje báo 2026-12-07: "mỗi khi thao tác gì trong termlist thì kích thước cửa sổ terminal + termlist bị auto reset"): mọi đường dựng lại dải (`<CR>`, `s`, `n`/`<F9>`, `q`, `<C-P>`, `s:TermAreaRebuild()`) đều gọi `s:TermAreaFixHeights()`, mà hàm này tính cỡ từ CÔNG THỨC `max([8, &lines/4])` + bề ngang cột WinList -> kéo vạch chia xong là bị kéo về đúng công thức. Giờ cỡ do bạn kéo được ĐO rồi NHỚ: `s:TermAreaCapture()` (gọi ở `WinLeave` của cửa sổ terminal/panel VÀ ở đầu `HaozTermListSelect()`, `HaozTermNew()`, `s:TermSplitOpen()`, `HaozTermListClose()`, `HaozTermToggle()`) ghi `s:term_area_h` / `s:term_panel_w`; `s:TermAreaWantH()` / `s:TermPanelWantW()` đọc lại, công thức chỉ dùng khi CHƯA có số đo; `s:TermShowBuf()` và `HaozTermOpen()` cũng cắt split theo cỡ đã nhớ. HAI ĐƯỜNG XOÁ SỐ ĐO để về cỡ chuẩn 1/4: `Enter` `Enter` (căn đều, `SplitExpandEqualize()`) và `<F7>` lúc đang phóng (`HaozTermMaxToggle()`); cỡ `<F7>` VỪA ĐẶT lại được nhớ luôn nên thao tác sau không làm mất. Bẫy khi sửa: `s:TermAreaWantH()` phải chừa ĐÚNG `g:haoz_term_max_keep` dòng cho vùng code (không phải 4 dòng) — chừa nhiều hơn thì cỡ CAO NHẤT của `<F7>` bị hụt mỗi lần dải dựng lại.')
    call add(l:L, '  • (v7.296) `gf` + Ctrl-double-click = MỞ FILE DƯỚI CON TRỎ Ở SPLIT PHẢI (bạn haozxje yêu cầu 2026-12-09, chốt lại từ "tab mới" sang "split phải"): `HaozOpenPathSplit()`, `s:PathClean()`, `s:PathUnderCursor()`, `s:ResolvePath()`, `s:BufNrForPath()`, `s:JumpToBuf()`, `s:RightSplit()`; mapping `<expr> gf` (diff -> `gf` gốc) + `<C-LeftMouse>`. `s:RightSplit()` bật TẠM `''splitright''` rồi `:vertical …` vì Vim 8.0 nuốt `belowright` khi đứng sau `vertical` (bài học v7.290). File đã mở thì KHÔNG tạo split, chỉ nhảy con trỏ (`s:JumpToBuf()` quét `tabpagebuflist()` mọi tab).')
    call add(l:L, '  • (v7.297) `gf` MỞ TAB MỚI (bạn haozxje yêu cầu 2026-12-13, đổi lại từ "split phải" sang "tab mới"): `HaozOpenPathTab()` thay `HaozOpenPathSplit()` — chưa mở thì `:tabedit` (buffer đã nạp mà không hiện ở đâu thì `tabnew` + `:buffer N`), đã mở thì `s:JumpToBuf()` nhảy thẳng tới tab đó, KHÔNG tạo tab trùng. Bỏ `s:RightSplit()` và `g:haoz_openpath_width` (không còn split nên không cần độ rộng).')
    call add(l:L, '  • (v7.298) VẠCH CON TRỎ (cursorline/cursorcolumn) ĐỔI SANG NỀN STATUS BAR (bạn haozxje yêu cầu 2026-12-13): `guibg=#001933` = đúng `guibg` của `StatusLine`, `ctermbg=236`, thêm `gui=NONE cterm=NONE term=NONE` vì `CursorLine` mặc định `term=underline` còn `CursorColumn` mặc định `term=reverse` (để nguyên là cterm ĐẢO fg/bg — bài học v7.293). Trước đó cả hai là xám `#363636`.')
    call add(l:L, '  • (v7.299) `<F8>` = ẨN/HIỆN DẢI TERMINAL, BỎ BIND `<F9>` (bạn haozxje yêu cầu 2026-12-13): từ v7.270 `<F8>` bị đổi sang "đảo Job ⇄ Normal" nên mất chức năng ẩn/hiện — nay `<F8>` gọi `HaozTermToggle()` y như `<C-P>` (job không bị kill; mở lại đúng số cửa sổ + đúng cỡ đã nhớ), map ở Normal/Insert/terminal. `HaozTermFocusToggle()` vẫn còn nhưng KHÔNG bind. `<F9>` không còn tạo terminal mới (hàm `HaozTermNew()` vẫn còn, dùng `n` trong panel termlist); F9 giờ TRỐNG.')
    call add(l:L, '  • (v7.300) THOÁT GVIM KHÔNG HỎI "JOB STILL RUNNING" (bạn haozxje yêu cầu 2026-12-13): buffer `:terminal` đang chạy job bị Vim coi là modified nên `:q`/`:qa`/bấm X hiện hộp thoại. Vim >= 8.1: `term_setkill(buf, ''kill'')` đặt trong `s:TermSetupWindow()` (có kill method thì đóng cửa sổ không còn E947). Vim 8.0: augroup `HaozTermQuit` — `QuitPre` xoá cờ ''modified'' của mọi buffer terminal (KHÔNG kill job, Cancel thì shell còn nguyên), `VimLeavePre` kill hết job khi thoát thật. Tắt: `let g:haoz_term_kill_on_exit = 0`.')
    call add(l:L, '  • (v7.301) SYNTAX `~/.vim/syntax/md.vim` HAI CHẾ ĐỘ THEO DÒNG ĐẦU (bạn haozxje yêu cầu 2026-12-15, khuôn note text thuần README §16): dòng 1 = "0 Contents" -> tô theo khuôn TEXT THUẦN (đề mục số+space thụt đúng (cấp-1)*4: số vàng `mdHeaderNum`, chữ theo cấp `mdHeader`..`mdHeader6`; vùng 0 Contents `mdContents`/`mdTocLine`/`mdTocNum`/`mdTocBullet`; bullet "- " thụt 4-7/8-11/>=12 = đỏ/vàng/cyan `mdListItem..3`; bảng text " | " = `mdTableRow` + dấu | xám `mdTableBorder`, dòng kẻ "-+-" = `mdTableHead` xanh biển đậm; `[image: …]` = `mdImg`; link "(http…)" = `mdLinkUrl`; dòng "---" = `mdSeparator`; code thụt sâu chỉ chữ trắng thường — khuôn này không có fence nên không include ngôn ngữ). Note markdown cũ (dòng đầu "# Contents") vẫn tô y như trước. Ép chế độ: `let g:md_plain_text = 0` hoặc `1`. (v7.303) chế độ TEXT THUẦN BỎ `syn region mdToc` -> mọi luật đều 1 dòng, bullet TOC dùng chung `mdListItem..3` theo thụt + số vàng `mdTocNum`; `syn sync minlines=1 maxlines=10` (trước 120/360) -> không quét ngược 120 dòng mỗi lần vẽ lại; chế độ markdown giữ nguyên 120/360. (v7.304) TEXT THUẦN CÓ LẠI KHỐI CODE ``` … ``` (markdown DUY NHẤT còn dùng, chỉ cho code): khối FENCE dùng chung cho cả 2 chế độ — dòng mở ``` + tên ngôn ngữ (tuỳ chọn), dòng đóng ```, thụt cột nội dung; dòng fence CAM `mdFence`, trong khối tô theo ngôn ngữ (`g:md_fenced_languages`) hoặc trắng nếu không ghi tên; buffer CÓ ``` tự dùng sync 120/360, KHÔNG có ``` giữ minlines=1. Code không rào (dòng thụt sâu) vẫn hợp lệ (chữ trắng).')
    call add(l:L, '  • THANH CUỘN NGANG: `set guioptions+=b` (bottom scrollbar) trong khối `has(''gui_running'')`; thanh dọc vẫn giữ nguyên. Thanh ngang chỉ chạy khi buffer `nowrap` và dòng dài hơn cửa sổ.')
    call add(l:L, '  • `Alt-Z` Toggle line wrap — MẶC ĐỊNH **NOWRAP cho MỌI file** (`set nowrap`; `linebreak` + `breakindent` + `↪` vẫn giữ, chỉ hiện khi bạn bật wrap.  *.md cũng nowrap khi mở lần đầu)')
    call add(l:L, '  • *.md + AUTOREAD: mặc định md (`nowrap`, `shiftwidth=4`) CHỈ đặt LẦN ĐẦU buffer được nạp (`s:MdBufferDefaults()` + cờ `b:haoz_md_defaults`). Trước đây autocmd chạy ở mọi `BufReadPost`/`WinEnter` nên sau mỗi lần file bị ghi lại từ ngoài, `wrap` bạn tự bật bị đè về 0. Giờ bật wrap là giữ nguyên.')
    call add(l:L, '')
    call add(l:L, '▶ FONT & TIẾNG VIỆT (GVim)')
    call add(l:L, '  • Font: `JetBrains Mono` -> `Noto Sans Mono` -> `DejaVu Sans Mono` (chuỗi dự phòng, khai báo ở .vimrc VÀ .gvimrc; thiếu font đầu GVim tự lùi font sau — Noto/DejaVu đủ dấu tiếng Việt)')
    call add(l:L, '  • Đổi cỡ/thứ tự: sửa `guifont=…:h5` (`h6`/`h7` to hơn). Xem trước bằng hộp thoại: `:set guifont=*`  — OK là GVim in ra đúng chuỗi `guifont` để copy vào file cấu hình.')
    call add(l:L, '  • CÀI FONT ĐÓNG GÓI SẴN (~/.vim), chỉ cần 1 trong 2 nguồn: ~/.vim/fonts/*.ttf   — copy nguyên file nhị phân (bản NL: không ligature) ~/.vim/fonts.b64     — 1 file TEXT base64 (copy-paste được)')
    call add(l:L, '')
    call add(l:L, '  • CÁCH 1 (KHUYÊN — chỉ mở GVim 1 lần): cài bằng TERMINAL trước, rồi mới mở GVim: mkdir -p ~/.local/share/fonts && base64 -d ~/.vim/fonts.b64 | tar -xz -C ~/.local/share/fonts && fc-cache -f fc-list | grep -i jetbrains     (thấy 4 dòng là xong) Mở GVim lần đầu tiên ĐÃ có font, không cần mở lại.')
    call add(l:L, '')
    call add(l:L, '  • CÁCH 2 (lưới an toàn): quên bước trên thì .gvimrc tự giải nén + `fc-cache` vào `~/.local/share/fonts/haoz-vim`.  fontconfig chỉ đọc danh sách font LÚC TIẾN TRÌNH KHỞI ĐỘNG, nên nếu lần đó chưa nhận font thì mở lại GVim ĐÚNG 1 LẦN nữa (sau đó không bao giờ lặp lại — điều kiện !isdirectory() chặn). (Thực tế: .gvimrc cài xong rồi `set guifont` ngay sau, Vim truy vấn fontconfig tại thời điểm đó nên NHIỀU MÁY có font luôn ở lần mở đầu; nếu chưa có thì `:set guifont=JetBrains Mono:h5` lại trong phiên, hoặc mở lại 1 lần.)')
    call add(l:L, '  • [Windows] (v7.361, tự động từ v7.362, gộp layout từ v7.363) Bỏ qua fontconfig: `.gvimrc` TỰ CÀI font lần đầu mở gvim (nếu chưa có `~/.vim/.fonts-installed`) từ 4 file `~/.vim/fonts/*.ttf` → chép vào `%LOCALAPPDATA%\Microsoft\Windows\Fonts`, ghi registry `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts` (JetBrains Mono NL Regular/Bold/Italic/Bold Italic), gọi AddFontResourceEx + broadcast WM_FONTCHANGE bằng PowerShell (`HaozRunPs()` trong .vimrc). Lần mở ĐẦU nếu font chưa kịp nhận thì mở lại gvim 1 lần nữa. `guifont` viết dạng `JetBrains Mono NL:h9` (Win32). Khối fc-cache trong `.gvimrc` chỉ chạy khi `!has(''win32'')`; trên máy Windows plugin nằm trong `~/.vim/` (được thêm vào ''runtimepath'') chứ không dùng ~/vimfiles.')
    call add(l:L, '  • (v7.365) [Linux/GTK] cú pháp `guifont` phải là `JetBrains Mono NL 9` (khoảng trắng, size tính theo point của Pango); `:h9` CHỈ đúng trên Win32 — GTK coi `:h9` là một phần TÊN font nên lookup ra font khác/thiếu dấu tiếng Việt. `.vimrc`/`.gvimrc` nay rẽ nhánh `has(''win32'')` cho cả 4 chỗ set guifont/guifontwide.')
    call add(l:L, '')
    call add(l:L, '  • Kiểm tra: `fc-list | grep -i jetbrains`; nếu trống thì GVim vẫn chạy với Noto/DejaVu (không lỗi).')
    call add(l:L, '  • Cài bằng gói (không cần copy gì): `sudo apt install fonts-jetbrains-mono` (hoặc `dnf install jetbrains-mono-fonts`).')
    call add(l:L, '  • Dấu tiếng Việt bị lệch/rơi (không phải lỗi font): file có thể ở dạng NFD -> chuẩn hoá NFC bằng python3 + unicodedata.normalize, đọc/ghi file với encoding utf-8 (hoặc dùng: uconv -x any-nfc).')
    call add(l:L, '')
    call add(l:L, '▶ TOÀN BỘ PHÍM TẮT (sinh TRỰC TIẾP từ `maplist()` lúc mở F1)')
    call add(l:L, '  • Danh sách lấy từ mapping ĐANG SỐNG (gồm cả `.gvimrc`) nên LUÔN khớp code — không còn bản chép tay bị lệch. Bỏ mapping `<buffer>` của panel/F1/terminal và `<Plug>` của plugin.')
    call add(l:L, '')
    call extend(l:L, s:MappingLines())
    call add(l:L, '')
    call add(l:L, '')
    call add(l:L, '═══════════════════════════════════════════════════════════════════')
    return l:L
endfunction

function! ToggleVimrcManual() abort
    let l:bufname = '__VimrcManual__'
    let l:winnr   = bufwinnr(l:bufname)

    if l:winnr != -1
        execute l:winnr . 'wincmd c'
        return
    endif

    let l:height = max([10, &lines / 2])
    execute 'topleft ' . l:height . 'split ' . l:bufname

    setlocal buftype=nofile bufhidden=hide noswapfile nobuflisted
    setlocal nowrap number norelativenumber
    setlocal winfixheight signcolumn=no
    setlocal filetype=vimrcmanual
    setlocal modifiable

    silent! %delete _
    call setline(1, s:VimrcManualContent())
    call s:VimrcManualSyntax()

    setlocal nomodifiable nomodified
    setlocal statusline=\ 【Vimrc\ Manual】\ Press\ F1\ or\ q\ to\ close

    nnoremap <silent> <buffer> q  :call ToggleVimrcManual()<CR>
    nnoremap <silent> <buffer> <F1> :call ToggleVimrcManual()<CR>
endfunction

function! HaozKeys() abort
    let l:out = s:MappingLines()

    execute 'botright split __HaozKeys__'
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
    setlocal wrap linebreak nonumber norelativenumber nolist
    setlocal modifiable
    silent! %delete _
    silent! call setline(1, l:out)
    setlocal nomodifiable nomodified
    silent! setlocal statusline=\ 【All\ keymaps】\ q\ to\ close
    nnoremap <silent> <buffer> q :close<CR>
endfunction
command! HaozKeys call HaozKeys()

" ── TERMINAL TÍCH HỢP — <C-P> ──────────────────────────────────────────────
" MỘT terminal duy nhất: <C-P> mở, <C-P> lần nữa là ẨN (job vẫn chạy), mở lại
" đúng shell đó (giữ history + thư mục). Cần Vim có +terminal
" (`:echo has('terminal')` = 1, Vim >= 8.0.1795).
let s:term_last_toggle = reltime()

function! s:TermLog(msg) abort
    if get(g:, 'haoz_term_log', 0)
        call writefile([strftime('%H:%M:%S') . ' ' . a:msg], expand('~/.haoz_term.log'), 'a')
    endif
endfunction

" (v7.276) TẤT CẢ cửa sổ terminal trong tab hiện tại, thứ tự TRÁI -> PHẢI
" (Vim đánh số cửa sổ từ trái sang phải trong cùng một hàng). Từ v7.276 dải
" terminal có thể có HAI cửa sổ (panel `s`) nên mọi chỗ cần "cửa sổ terminal"
" phải đi qua đây thay vì tự quét `winnr('$')`.
function! s:TermWins() abort
    let l:r = []
    for l:i in range(1, winnr('$'))
        if getbufvar(winbufnr(l:i), '&buftype') ==# 'terminal'
            call add(l:r, l:i)
        endif
    endfor
    return l:r
endfunction

" Cửa sổ terminal để THAO TÁC. (v7.276) Ưu tiên cửa sổ ĐANG ĐỨNG nếu nó là
" cửa sổ terminal (đang split 2 cửa sổ thì `d`/`<CR>`/`<F8>` phải ăn đúng cửa
" sổ bạn đang ở), rồi tới cửa sổ đang hiện terminal dùng lần cuối, cuối cùng
" mới là cửa sổ TRÁI NHẤT (sát panel). Trước v7.276 chỉ có 1 cửa sổ nên hàm
" này chỉ là vòng quét lấy cửa sổ đầu tiên.
function! s:TermWinNr() abort
    if &buftype ==# 'terminal'
        return winnr()
    endif
    let l:lb = get(s:, 'term_last_buf', -1)
    if l:lb > 0 && bufexists(l:lb)
        let l:w = bufwinnr(l:lb)
        if l:w != -1
            return l:w
        endif
    endif
    let l:wins = s:TermWins()
    return empty(l:wins) ? -1 : l:wins[0]
endfunction

" Vim cũ bỏ qua `:startinsert` khi gọi từ mapping/timer -> bơm phím 'i'.
function! s:TermEnsureJob(buf) abort
    if bufnr('%') != a:buf
        return
    endif
    call s:TermLog('ensure: mode=' . mode())
    if mode() ==# 't' || mode() =~# '^[iR]'
        return
    endif
    " (v7.268) đang CHỌN TEXT (`<F6>`) hoặc đang bôi đen bằng chuột -> để yên:
    " bật Job lúc này là mất vùng chọn, không copy được. Muốn gõ lại thì bấm
    " `i` (Terminal-Normal + `i` = về Job, đúng luật Vim) hoặc `<F8>`.
    if s:term_hold_normal || mode() =~# '^[vV]'
        return
    endif
    call feedkeys('i', 'n')
    call s:TermLog('ensure: feedkeys i')
endfunction

" Hiện lại terminal đang ẩn: Vim không tự đọc output còn tồn trong pty.
function! s:TermWake(buf) abort
    if exists('*term_wait')
        silent! call term_wait(a:buf, 15)
    endif
    silent! startinsert
    " (v7.268) vào terminal bằng đường CHỦ ĐỘNG (`<C-P>`, `<F8>`, `<F9>`) thì
    " thoát chế độ chọn -> tự-động-Job chạy lại như cũ.
    let s:term_hold_normal = 0
    " (v7.257) xoá dòng thông báo còn sót (vd `--No lines in buffer--`,
    " `[Modified]`) khi vừa chuyển sang cửa sổ terminal
    silent! echo ''
    call timer_start(30, {-> s:TermEnsureJob(a:buf)})
endfunction

function! s:TermSetupWindow(buf) abort
    setlocal nonumber norelativenumber nolist signcolumn=no
    setlocal bufhidden=hide
    " (v7.276) `winwidth=1`: mặc định 20 nên khi dải terminal bị chia đôi (panel
    " `s`) mà màn hẹp, cửa sổ VÀO FOCUS bị Vim tự nới lên 20 cột và LẤY cột của
    " cửa sổ bên cạnh -> hai cửa sổ nhảy thành 20/8 dù vừa chia đều. `winwidth`
    " chỉ áp cho cửa sổ đang focus nên phải đặt cho MỌI cửa sổ terminal.
    setlocal winwidth=1
    " Chặn mọi hành vi chuột "lạ" bên trong cửa sổ terminal (double-click,
    " ctrl-click) — trước đây double-click vào terminal làm layout bung ra
    " toàn màn hình. Muốn dùng terminal thì đã tự vào Job mode (WinEnter).
    nnoremap <silent> <buffer> <2-LeftMouse>  <Nop>
    nnoremap <silent> <buffer> <C-LeftMouse>  <Nop>
    " (v7.294) LĂN CHUỘT khi đã ở Terminal-Normal — CHỈ dùng cho chế độ timer
    " `g:haoz_term_wheel_back` = 1/2 (cú lăn đầu tiên do `tnoremap
    " <ScrollWheel*>` bắt): arm timer "tự về Job" rồi TRẢ LẠI đúng phím lăn ->
    " Vim cuộn y như cũ. Kết quả của mapping `<expr>` KHÔNG bị map lại nên
    " không đệ quy. Chế độ 3 (về Job NGAY sau cú lăn, không timer) và 0 (tắt)
    " thì KHÔNG đặt mapping nào ở đây — phím lăn đi thẳng cho Vim như trước.
    " (v7.364) MẶC ĐỊNH trên Windows = 2 (chỉ về Job khi đã cuộn tới đáy): Vim
    " 9.2 vào lại Terminal-Job là vẽ lại phần ĐUÔI terminal -> bị nhảy về cuối
    " ngay sau 250ms (bạn haozxje báo 2026-12-30). Linux vẫn mặc định 1 như cũ.
    if index([1, 2], get(g:, 'haoz_term_wheel_back', has('win32') ? 2 : 1)) >= 0
        nnoremap <silent> <buffer> <expr> <ScrollWheelUp>
            \ <SID>TermWheelKey("\<ScrollWheelUp>")
        nnoremap <silent> <buffer> <expr> <ScrollWheelDown>
            \ <SID>TermWheelKey("\<ScrollWheelDown>")
    endif
    " statusline: Vim tự tô theo FOCUS — cửa sổ terminal dùng cặp nhóm riêng
    " `StatusLineTerm` / `StatusLineTermNC` (định nghĩa trong
    " `s:StatusLineColors()`: focus = chữ HỒNG SAKURA #ffb7c5, không = xám).
    " (v7.276) BỎ cặp ngoặc vuông bao ngoài: `s:TermLabel()` đã trả
    " `[terminal - N]` sẵn nên statusline cũ in ra `[[terminal - N]]` (bạn
    " haozxje báo 2026-12-03). Tên ĐẶT TAY (`r`) không có ngoặc ->
    " `HaozTermStatusTitle()` bọc cho đồng bộ.
    setlocal statusline=\ %{HaozTermStatusTitle()}\ Ctrl\ P:\ toggle\ termlist+terminal
    " (v7.300) ĐÓNG CỬA SỔ / THOÁT KHÔNG HỎI "JOB STILL RUNNING": buffer
    " terminal đang chạy job bị Vim coi là 'modified' nên `:q` hiện hộp thoại.
    " Theo :h terminal-close, khi đã đặt kill method thì đóng cửa sổ KHÔNG còn
    " E947 (job bị kill theo cách này). Vim 8.0 không có hàm -> xem augroup
    " `HaozTermQuit` bên dưới.
    if exists('*term_setkill')
        silent! call term_setkill(a:buf, 'kill')
    endif
    " (v7.268) bật đồng hồ theo dõi shell vừa hiện — gõ `exit` là dọn dải terminal
    call s:TermExitWatch()
endfunction

" ── THOÁT KHÔNG HỎI "JOB STILL RUNNING" (v7.300) ────────────────────────────
" Vim 8.0 (máy bạn haozxje) KHÔNG có `term_setkill()` nên phải chặn ở đây:
"   • `QuitPre`  : xoá cờ 'modified' của MỌI buffer terminal -> bước kiểm tra
"                  "No write since last change" của Vim đi qua, không hiện hộp
"                  thoại. KHÔNG kill job (nếu bạn Cancel lệnh quit thì shell
"                  vẫn còn nguyên).
"   • `VimLeavePre`: kill hết job cho sạch tiến trình khi Vim thực sự thoát.
" `setbufvar(..., '&modified', 0)` chỉ là CỜ, không mất nội dung scrollback.
" Tắt hành vi này: `let g:haoz_term_kill_on_exit = 0` trước khi source.
let g:haoz_term_kill_on_exit = get(g:, 'haoz_term_kill_on_exit', 1)

function! s:TermClearModified() abort
    if !get(g:, 'haoz_term_kill_on_exit', 1) || !exists('*term_list')
        return
    endif
    for l:b in term_list()
        silent! call setbufvar(l:b, '&modified', 0)
    endfor
endfunction

function! s:TermKillAll() abort
    if !get(g:, 'haoz_term_kill_on_exit', 1) || !exists('*term_list')
        return
    endif
    for l:b in term_list()
        silent! call job_stop(l:b, 'kill')
    endfor
endfunction

augroup HaozTermQuit
    autocmd!
    autocmd QuitPre      * call s:TermClearModified()
    autocmd VimLeavePre  * call s:TermKillAll()
augroup END

" Cửa sổ CODE để tách vùng terminal: ưu tiên buffer đang làm việc, rồi cửa
" sổ nội dung đầu tiên (bỏ panel WinList/TermList/NERDTree). Tách từ ĐÂY (chứ
" không phải `botright` từ cửa sổ bất kỳ) thì terminal nằm trong CÙNG CỘT với
" code -> bề ngang terminal = bề ngang code, không chạy dưới cột panel.
function! s:TermAnchorWin() abort
    let l:lb = get(g:winlist_last_active, tabpagenr(), -1)
    if l:lb > 0 && bufexists(l:lb) && getbufvar(l:lb, '&buftype') ==# ''
        let l:w = bufwinnr(l:lb)
        if l:w != -1
            return l:w
        endif
    endif
    return WinListFindNormalWin()
endfunction

" a:buf > 0  = hiện buffer terminal đã có.
" a:buf <= 0 = TẠO SHELL MỚI ngay trong cửa sổ vừa dựng (v7.289), a:1 (tuỳ
"              chọn) = số NHÓM gán cho shell đó. Trước v7.289 đường `n`/`<F9>`
"              tạo shell trong cửa sổ terminal CŨ rồi `s:TermGroupShow()` đóng
"              chính cửa sổ đó -> Vim 8.0 treo (bạn haozxje báo 2026-12-04).
function! s:TermShowBuf(buf, ...) abort
    " Refresh panel TRƯỚC khi tạo split: `WinListRefreshAllTabs()` có chuyển
    " cửa sổ nội bộ, chạy sau `:buffer` sẽ làm cửa sổ vừa hiện terminal bị
    " nhảy về buffer khác (và `startinsert` rơi vào cửa sổ code).
    silent! call WinListRefreshAllTabs()

    " (v7.295) chiều cao = cỡ đã NHỚ (bạn kéo tay), chưa có mới 1/4 màn hình —
    " cắt ở đây thì `s:TermAreaFixHeights()` không phải sửa lại sau khi dựng
    let l:h = s:TermAreaWantH()
    let l:aw = s:TermAnchorWin()
    if l:aw != -1
        execute 'noautocmd ' . l:aw . 'wincmd w'
    endif
    " `botright` = DẢI NGANG hết bề rộng, nằm DƯỚI TẤT CẢ cột split (v7.247).
    " Nhờ vậy về sau mở `:vs` chỉ tách vùng code ở trên, dải terminal không bị
    " chia nhỏ theo từng cột.
    execute 'botright ' . l:h . 'split'
    if a:buf > 0
        execute 'silent! buffer ' . a:buf
    else
        " `:terminal ++curwin` = shell mới NGAY trong cửa sổ vừa tách, cửa sổ
        " này KHÔNG bị dọn nữa nên không có cảnh "tạo xong lại đóng".
        execute 'terminal ++curwin'
    endif
    let l:buf = bufnr('%')
    if a:buf <= 0 && a:0 > 0
        call setbufvar(l:buf, 'haoz_term_group', a:1)
    endif
    call s:TermSetupWindow(l:buf)
    let s:term_last_buf = l:buf
    " cột panel danh sách terminal bên trái (tạo nếu chưa có)
    call s:TermListAttach()
    let l:tw = s:TermWinNr()
    if l:tw != -1
        execute 'noautocmd ' . l:tw . 'wincmd w'
    endif
    call s:TermWake(l:buf)
    return l:buf
endfunction

function! s:TermFirstBuf() abort
    for l:b in term_list()
        if bufexists(l:b)
            return l:b
        endif
    endfor
    return -1
endfunction

" Mở terminal (đang ẩn thì hiện lại; chưa có thì tạo MỘT cái)
function! HaozTermOpen() abort
    if !exists(':terminal')
        echo 'Vim nay khong co :terminal (can Vim >= 8.0.1795 co +terminal)'
        return
    endif

    let l:tw = s:TermWinNr()
    if l:tw != -1
        " vùng terminal đã hiện: bảo đảm có panel rồi mới wake
        let s:term_last_buf = winbufnr(l:tw)
        execute 'noautocmd ' . l:tw . 'wincmd w'
        call s:TermListAttach()
        let l:tw = s:TermWinNr()
        if l:tw != -1
            execute 'noautocmd ' . l:tw . 'wincmd w'
            call s:TermWake(winbufnr(l:tw))
        endif
        return
    endif

    let l:b = (s:term_last_buf > 0 && bufexists(s:term_last_buf))
        \ ? s:term_last_buf : s:TermFirstBuf()
    if l:b != -1
        " (v7.286) mở lại bằng `s:TermGroupShow()` để KHÔI PHỤC bố cục split
        " của nhóm đó, không chỉ một cửa sổ
        call s:TermGroupShow(s:TermGroup(l:b), l:b)
        return
    endif

    " (v7.295) cỡ đã NHỚ (bạn kéo tay), chưa có mới 1/4 màn hình
    let l:h = s:TermAreaWantH()
    let l:aw = s:TermAnchorWin()
    if l:aw != -1
        execute 'noautocmd ' . l:aw . 'wincmd w'
    endif
    " DẢI NGANG dưới tất cả split (v7.247), xem `s:TermShowBuf()`
    execute 'botright ' . l:h . 'split'
    execute 'terminal ++curwin'
    call s:TermSetupWindow(bufnr('%'))
    let l:tb = bufnr('%')
    let s:term_last_buf = l:tb
    silent! call WinListRefreshAllTabs()
    call s:TermListAttach()
    let l:w = s:TermWinNr()
    if l:w != -1
        execute 'noautocmd ' . l:w . 'wincmd w'
    endif
    call s:TermWake(l:tb)
    call s:TermLog('tao terminal buf=' . l:tb)
endfunction

function! HaozTermToggle() abort
    if !exists(':terminal')
        echo 'Vim nay khong co :terminal (can Vim >= 8.0.1795 co +terminal)'
        return
    endif

    if reltimefloat(reltime(s:term_last_toggle)) < 0.15
        return
    endif
    let s:term_last_toggle = reltime()

    let l:tw = s:TermWinNr()
    call s:TermLog('toggle: wins=' . winnr('$') . ' termwin=' . l:tw)

    if l:tw == -1
        call HaozTermOpen()
        return
    endif

    if winnr('$') <= 1
        silent! enew!
        return
    endif

    let l:before = winnr('$')
    execute 'noautocmd ' . l:tw . 'wincmd w'
    if getbufvar(bufnr('%'), '&buftype') !=# 'terminal'
        call s:TermLog('  -> wincmd sai cua so, bo qua')
        return
    endif

    " ẩn: enew! (bắt buộc ! vì terminal luôn [Modified]) rồi đóng split.
    " (v7.276) Đóng HẾT mọi cửa sổ terminal trong dải.
    " (v7.286) CHỐT BỐ CỤC trước khi đóng — để `<C-P>` mở lại đúng số cửa sổ
    " và đúng vị trí như lúc ẩn.
    " (v7.295) nhớ cỡ dải TRƯỚC khi ẩn -> `<C-P>` mở lại đúng cỡ bạn kéo
    call s:TermAreaCapture()
    call s:TermSaveLayout()
    call s:TermCloseAllWins()
    call s:TermLog('  -> an: ' . l:before . ' -> ' . winnr('$'))

    if winnr('$') == l:before
        let l:tw2 = s:TermWinNr()
        if l:tw2 != -1
            execute 'noautocmd ' . l:tw2 . 'wincmd w'
            silent! close!
            call s:TermLog('  -> ep dong: wins=' . winnr('$'))
        endif
    endif

    " đóng luôn cột panel danh sách terminal (nếu có)
    call s:TermListHide()

    " focus về CỬA SỔ CODE
    let l:back = -1
    let l:lastbuf = get(g:winlist_last_active, tabpagenr(), -1)
    if l:lastbuf > 0 && getbufvar(l:lastbuf, '&buftype') ==# ''
        let l:back = bufwinnr(l:lastbuf)
    endif
    if l:back == -1
        for l:i in range(1, winnr('$'))
            let l:bn = winbufnr(l:i)
            if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
                \ && getbufvar(l:bn, '&buftype') ==# ''
                let l:back = l:i
                break
            endif
        endfor
    endif
    if l:back != -1
        execute 'noautocmd ' . l:back . 'wincmd w'
        call s:TermLog('  -> focus ve code: win ' . l:back)
    endif

    silent! call WinListRefreshAllTabs()
endfunction
nnoremap <silent> <C-p> :call HaozTermToggle()<CR>
tnoremap <silent> <C-p> <C-\><C-n>:call HaozTermToggle()<CR>

" Đang gõ TRONG terminal thì mọi phím đi vào shell, nên các phím điều hướng
" của bạn phải map lại cho terminal-mode. Tab switching + chuyển cửa sổ:
tnoremap <silent> <C-Down>  <C-\><C-n>:tabnext<CR>
tnoremap <silent> <C-Up>    <C-\><C-n>:tabprevious<CR>
tnoremap <silent> <M-Left>  <C-\><C-n>:call WinListNavLeft()<CR>
tnoremap <silent> <M-Right> <C-\><C-n>:call WinListNavRight()<CR>
tnoremap <silent> <C-w>     <C-\><C-n><C-w>

" ── <F8> ẨN / HIỆN DẢI TERMINAL (v7.299, bạn haozxje yêu cầu 2026-12-13) ────
" TRƯỚC v7.299 `<F8>` đảo Job ⇄ Normal (v7.270) nên KHÔNG còn ẩn/hiện được —
" bạn ấy báo đúng lỗi đó. Nay `<F8>` làm ĐÚNG việc ẩn/hiện, y như `<C-P>`:
" cùng hàm `HaozTermToggle()`, job KHÔNG bị kill.
"   • đang ẩn  -> dựng lại dải terminal, đúng số cửa sổ + đúng cỡ đã nhớ;
"   • đang hiện -> ẩn dải, terminal vẫn chạy nền.
" `HaozTermFocusToggle()` VẪN CÒN nhưng KHÔNG bind (đảo Job ⇄ Normal, ở lại cửa
" sổ terminal — v7.270): cần thì `:call HaozTermFocusToggle()` hoặc tự map.
" (giữ lại từ v7.270, KHÔNG bind từ v7.299) Đảo Terminal-Job ⇄ Terminal-Normal,
" ở lại cửa sổ terminal; đang ở cửa sổ code thì nhảy vào terminal + Job.
function! HaozTermFocusToggle() abort
    if !exists(':terminal')
        echo 'Vim nay khong co :terminal (can Vim >= 8.0.1795 co +terminal)'
        return
    endif
    if &buftype ==# 'terminal'
        call s:TermWake(bufnr('%'))
        call s:TermLog('f8: o lai terminal, bat Job')
        return
    endif
    let l:tw = s:TermWinNr()
    if l:tw == -1
        call HaozTermOpen()
        call s:TermLog('f8: chua co terminal -> mo moi')
        return
    endif
    execute 'noautocmd ' . l:tw . 'wincmd w'
    call s:TermWake(winbufnr(l:tw))
    call s:TermLog('f8: vao terminal, win ' . l:tw)
endfunction

nnoremap <silent> <F8> :call HaozTermToggle()<CR>
inoremap <silent> <F8> <Esc>:call HaozTermToggle()<CR>
tnoremap <silent> <F8> <C-\><C-n>:call HaozTermToggle()<CR>

" ── CHẾ ĐỘ CHỌN TEXT TRONG TERMINAL (v7.268; BỎ PHÍM TẮT từ v7.274) ───────
" Ở Terminal-Job mode Vim đưa CHUỘT cho shell (`:h terminal-typing`) nên kéo
" chuột không chọn được gì; mà `s:TermEnsureJob()` (autocmd WinEnter) còn tự
" bật lại Job sau 20ms nên vừa chọn đã bị đá ra. `<F6>` sang Terminal-Normal
" và GIỮ ở đó:
"   • kéo chuột (hoặc `v` + chuyển động) để bôi đen — `'clipboard'` mặc định
"     của GVim/X11 có `autoselect` nên NHẢ CHUỘT là vùng chọn vào clipboard;
"   • `<C-c>` chép vào register `+` (Visual `"+y`, Normal `"+yy` — mapping sẵn);
"   • `i` về Terminal-Job để gõ tiếp (Terminal-Normal + `i` = vào lại Job)
"     — hoặc `<F8>` nếu muốn nhảy về cửa sổ code;
"   • muốn DÁN: ở Job mode bấm `<C-v>` (xem mục dán bên dưới).
function! HaozTermSelectMode() abort
    let l:tw = s:TermWinNr()
    if l:tw == -1
        echo 'khong co cua so terminal'
        return
    endif
    let s:term_hold_normal = 1
    execute 'noautocmd ' . l:tw . 'wincmd w'
    echo 'Terminal-Normal: keo chuot/v de chon, C-c copy, i de go lai'
endfunction

" (v7.274) KHÔNG map `<F6>` nữa (bạn haozxje yêu cầu bỏ bind F6). Hàm
" `HaozTermSelectMode()` vẫn giữ — cần thì gọi tay `:call HaozTermSelectMode()`
" hoặc tự map lại. Bỏ mapping KHÔNG ảnh hưởng gì khác: `s:term_hold_normal`
" luôn = 0 nên `s:TermEnsureJob()` vẫn tự bật Terminal-Job như cũ.

" ── <BS> TRONG TERMINAL — app chạy RAW mode (claude, fzf, less, node/ink) ──
" GVim gửi phím Backspace cho job dưới dạng 0x08 (`^H`); shell readline thì
" nhận cả `^H` lẫn `^?`, nhưng app raw mode thường CHỈ hiểu 0x7f (`^?`) ->
" bấm Backspace như không bấm. Mapping dưới ép lại đúng một byte 0x7f.
" Chỉ áp dụng khi đang gõ TRONG terminal; Normal/Insert mode của Vim không đổi.
" App nào lại cần 0x08 thì `:let g:haoz_term_bs_ctrl_h = 1` (hoặc đổi số 8/127).
" Kiểm tra nhanh byte Vim gửi: chạy `cat -v` trong terminal rồi bấm Backspace —
" ra `^?` là 0x7f (đúng), ra `^H` là 0x08.
tnoremap <silent> <expr> <BS> get(g:, 'haoz_term_bs_ctrl_h', 0) ? nr2char(8) : nr2char(127)

" ── DÁN VÀO TERMINAL (v7.268) ──────────────────────────────────────────────
" Trước đây `<C-v>` trong terminal đi THẲNG vào shell (thành `^V`, quoted-insert
" của readline) nên "không dán được". `CTRL-W "` là cú pháp RIÊNG của Vim để
" đưa nội dung một register vào job (`:h t_CTRL-W_quote`), dùng được NGAY khi
" đang Terminal-Job nên không phải thoát ra Normal rồi quay lại. `<C-v>` lấy
" từ `+` = clipboard hệ thống (đúng cái `<C-c>`/autoselect ghi vào).
" Lưu ý: terminal đã có `tnoremap <C-w> <C-\><C-n><C-w>` (chuyển cửa sổ), nhưng
" mapping dưới là `noremap` nên cụm `<C-w>"` gửi đi KHÔNG bị map lại — Vim
" nhận đúng lệnh dán của terminal.
tnoremap <silent> <C-v>   <C-w>"+
tnoremap <silent> <C-S-v> <C-w>"+

" ── LĂN CHUỘT TRONG TERMINAL = CUỘN SCROLLBACK (v7.294) ────────────────────
" Bạn haozxje yêu cầu 2026-12-05 ("lăn chuột trong terminal gvim"). Ở
" Terminal-Job mode Vim đưa CHUỘT cho shell (`:h terminal-typing`: "Mouse
" events ... are passed to the terminal") nên lăn chuột KHÔNG cuộn gì được.
" Hai `tnoremap` dưới chặn cú lăn: thoát Job NGAY (`<C-\><C-n>`, cú pháp sẵn
" có của Vim) rồi THẢ LẠI chính phím lăn để Vim xử lý như cửa sổ thường —
" phần sau `<C-\><C-n>` được Vim đọc tiếp ở mode MỚI (đúng như `tnoremap
" <F9>` đang dùng), `:set mouse=a` (dòng 92) là đủ, không phải tự tính số
" dòng cuộn (`'scroll'`/`scrolloff` ăn như mọi cửa sổ).
"
" ── TỰ VỀ TERMINAL-JOB SAU KHI NGỪNG LĂN (v7.294) ──────────────────────────
" MẶC ĐỊNH (`g:haoz_term_wheel_back = 1`): mỗi cú lăn ARM timer
" `g:haoz_term_wheel_back_ms` = **250ms**; hết giờ mà vẫn đứng ở cửa sổ terminal
" + Terminal-Normal thì `s:TermEnsureJob()` bơm `i` -> về Job gõ tiếp luôn.
" (Lịch sử trong ngày: 800ms -> thử chế độ 3 "về ngay sau mỗi cú lăn" -> bạn
"  haozxje báo "lăn chuột không được" và chốt "giữ lại timer nhưng giảm xuống":
"  chế độ 3 vào lại Job NGAY nên Vim vẽ lại phần ĐUÔI terminal, cú lăn coi như
"  không có tác dụng — xem |Terminal-Normal|: "The commands that would start
"  insert mode, such as 'i' and 'a', return to Terminal-Job mode. The window
"  will be updated to show the contents of the terminal".)
"
" Các chế độ (đặt TRƯỚC khi source, vd. dòng đầu `~/.gvimrc`):
"   • `1` — MẶC ĐỊNH: ngừng lăn `g:haoz_term_wheel_back_ms` (250ms) là về Job.
"   • `2` — như `1` nhưng CHỈ về khi đã cuộn TỚI ĐÁY buffer
"     (`line('w$') >= line('$')`); đang ở giữa history thì KHÔNG bị kéo đi.
"   • `3` — về Job NGAY sau mỗi cú lăn, KHÔNG timer (`…<ScrollWheelUp>i`).
"     Giữ làm tuỳ chọn: trên máy này nó làm cú lăn "không ăn".
"   • `0` — TẮT hẳn phần tự-về: lăn xong con trỏ nằm ở Terminal-Normal, gõ
"     tiếp phải bấm `i`/`<F8>`.
" Chế độ 1/2 cần HAI đường bắt sự kiện (thiếu một là timer chỉ chạy 1 lần):
"   (1) `tnoremap` = cú lăn ĐẦU TIÊN lúc đang Job: thoát Job + `:call` arm
"       timer + thả lại phím lăn;
"   (2) mapping `<buffer>` kiểu `<expr>` trong `s:TermSetupWindow()` = các cú
"       lăn TIẾP THEO (đã ở Terminal-Normal): arm timer rồi TRẢ LẠI chính phím
"       lăn, kết quả `<expr>` không bị map lại nên không đệ quy và cú lăn vẫn
"       cuộn y hệt Vim. Chế độ 3/0 thì KHÔNG đặt mapping `<buffer>` nào.
" (Vim 8.0 trên máy đích: tên phím là `<ScrollWheelUp>`/`<ScrollWheelDown>`.)
" (v7.364) Windows mặc định chế độ 2 (chỉ tự về Job khi cuộn TỚI ĐÁY) vì Vim
" 9.2 vẽ lại đuôi terminal mỗi lần vào Job -> cuộn giữa history bị nhảy về cuối.
let s:term_wheel_mode  = get(g:, 'haoz_term_wheel_back', has('win32') ? 2 : 1)
let s:term_wheel_timer = -1

if s:term_wheel_mode == 3
    " cuộn xong là vào lại Job NGAY: `i` ở cuối RHS (sau phím lăn con trỏ đang
    " ở Terminal-Normal, `i` = về Terminal-Job — xem |Terminal-Normal|)
    tnoremap <silent> <ScrollWheelUp>   <C-\><C-n><ScrollWheelUp>i
    tnoremap <silent> <ScrollWheelDown> <C-\><C-n><ScrollWheelDown>i
else
    tnoremap <silent> <ScrollWheelUp>   <C-\><C-n>:call <SID>TermWheelArm()<CR><ScrollWheelUp>
    tnoremap <silent> <ScrollWheelDown> <C-\><C-n>:call <SID>TermWheelArm()<CR><ScrollWheelDown>
endif

function! s:TermWheelArm() abort
    if s:term_wheel_mode == 0 || s:term_wheel_mode == 3
        return
    endif
    if s:term_wheel_timer != -1
        call timer_stop(s:term_wheel_timer)
    endif
    let s:term_wheel_timer = timer_start(
        \ max([0, get(g:, 'haoz_term_wheel_back_ms', 250)]),
        \ {-> s:TermWheelBack()})
endfunction

function! s:TermWheelBack() abort
    let s:term_wheel_timer = -1
    if s:term_wheel_mode == 0 || s:term_wheel_mode == 3
        return
    endif
    " chỉ can thiệp khi ĐANG đứng ở cửa sổ terminal và Vim đang ở
    " Terminal-Normal (`mode()` = "nt"); đang chọn text (`v`) hay đang gõ
    " trong Job (`t`) thì để yên.
    if &buftype !=# 'terminal'
        return
    endif
    if mode() !=# 'nt' && mode() !=# 'n'
        return
    endif
    " chế độ 2: chưa cuộn tới đáy thì KHÔNG cướp chỗ đang đọc
    if s:term_wheel_mode == 2 && line('w$') < line('$')
        return
    endif
    call s:TermEnsureJob(bufnr('%'))
endfunction

" `<expr>` mapping: arm timer rồi trả lại đúng phím lăn cho Vim xử lý
function! s:TermWheelKey(key) abort
    call s:TermWheelArm()
    return a:key
endfunction

" Đang ở Terminal-Job thì chuột bị đưa cho shell -> bấm vào panel/tab không
" được. Thoát về Normal rồi để Vim xử lý cú click như bình thường.

" Bấm chuột VÀO cửa sổ terminal (từ code/panel) thì Vim vào Terminal-Normal;
" tự bật lại Terminal-Job sau 20ms để gõ được ngay, không phải bấm `i`.
" (v7.268) `s:term_hold_normal` = đang ở CHẾ ĐỘ CHỌN TEXT (`<F6>`). Bật cờ
" này thì KHÔNG tự quay về Terminal-Job, nếu không thì vừa click vào terminal
" để bôi đen là bị đá về Job sau 20ms -> không chọn / không copy được.
let s:term_hold_normal = 0
augroup HaozTermWinEnter
    autocmd!
    autocmd WinEnter * if &buftype ==# 'terminal' && !s:term_hold_normal | call timer_start(20, {-> s:TermEnsureJob(bufnr('%'))}) | endif
augroup END
tnoremap <silent> <C-PageDown> <C-\><C-n>:tabnext<CR>
tnoremap <silent> <C-PageUp>   <C-\><C-n>:tabprevious<CR>
tnoremap <silent> <C-t>        <C-\><C-n>:tabnew<CR>

nnoremap <silent> <F1> :call ToggleVimrcManual()<CR>

" ═══════════════════════════════════════════════════════════════════════════
" PANEL DANH SÁCH TERMINAL (kiểu WinList) + NHIỀU TERMINAL — v7.229
" ───────────────────────────────────────────────────────────────────────────
" Vùng terminal = [ panel __TermList__ | cửa sổ terminal ], cả hai nằm trong
" split dưới (1/4 màn hình). MỖI terminal là MỘT buffer `:terminal`; cửa sổ
" terminal chỉ hiển thị 1 buffer tại một thời điểm, nên mở nhiều terminal
" KHÔNG sinh thêm split (layout không bung) — chuyển nhau bằng panel.
"   • `<F8>` ở bất cứ đâu     — ẨN / HIỆN dải terminal (v7.299; job vẫn chạy)
"   • panel `n`               — terminal mới (nhóm mới + shell); `<F9>` đã bỏ từ v7.299
"   • panel `<CR>`/double-click — hiện terminal ở dòng đó
"   • panel `d`               — đóng hẳn terminal ở dòng đó (kill job)
"   • panel `q`               — ẩn cả vùng terminal (như `<C-P>`)
"   • `<C-P>`                 — ẩn/hiện vùng terminal (panel đi kèm)
"   • `<F8>`                  — ẩn / hiện dải terminal (v7.299; trước đó là đảo Job ⇄ Normal)
let s:tlist_name    = '__TermList__'
let s:tlist_width   = 22
let s:term_last_buf = -1
" ── NHIỀU "VÙNG TERMINAL" (NHÓM) TRONG CÙNG MỘT DẢI (v7.282) ──────────────
" Dải terminal vẫn chỉ có MỘT (một hàng ngang ở đáy) nhưng chia thành nhiều
" NHÓM, mỗi nhóm là một "vùng terminal": panel in `=== Terminal N ===` rồi liệt
" kê các terminal của nhóm đó bên dưới; dải CHỈ hiện các terminal của NHÓM ĐANG
" CHỌN (nhóm khác vẫn sống, `bufhidden=hide`, bấm vào dòng là chuyển nhóm).
"   • `n`           — NHÓM MỚI + shell mới trong nhóm đó (`<F9>` đã bỏ từ v7.299)
"   • `s`           — tách thêm cửa sổ TRONG nhóm đang hiện
"   • `<CR>` 1 dòng — nhảy tới cửa sổ đang hiện terminal đó, khác nhóm thì
"                     chuyển hẳn dải sang nhóm của nó
" Nhóm của một buffer lưu ở `b:haoz_term_group` (mặc định 1 — nhóm gốc).
let s:term_gid      = 1     " bộ đếm: nhóm mới nhận số này rồi +1
let s:term_group    = 1     " NHÓM ĐANG HIỆN Ở DẢI
" (v7.286) BỐ CỤC SPLIT của từng nhóm: gid -> [buffer ở cửa sổ TRÁI, ..., PHẢI].
" Rời nhóm (chuyển sang nhóm khác) thì nhớ lại, quay về thì dựng đúng y như cũ
" — bạn haozxje yêu cầu 2026-12-03: "nhảy qua thì phải giữ nguyên split/vị trí".
let s:term_gwins    = {}
" (v7.295) CỠ DẢI TERMINAL DO BẠN KÉO TAY — nhớ lại để mọi thao tác trong panel
" KHÔNG kéo cửa sổ terminal + panel về cỡ mặc định nữa. -1 = CHƯA có số đo ->
" dùng công thức cũ (`max([8, lines/4])` cho chiều cao, bề ngang cột WinList cho
" panel). Đo ở `s:TermAreaCapture()`, đọc ở `s:TermAreaWantH()` /
" `s:TermPanelWantW()`.
let s:term_area_h   = -1    " chiều cao cửa sổ terminal (dòng, tính statusline)
let s:term_panel_w  = -1    " bề ngang panel `__TermList__` (cột)

function! s:TermGroup(buf) abort
    let l:g = getbufvar(a:buf, 'haoz_term_group', 0)
    return l:g > 0 ? l:g : 1
endfunction

" Các nhóm còn terminal, tăng dần
function! s:TermGroups() abort
    let l:r = []
    for l:b in s:TermBufs()
        let l:g = s:TermGroup(l:b)
        if index(l:r, l:g) == -1
            call add(l:r, l:g)
        endif
    endfor
    return sort(l:r, 'n')
endfunction

" Terminal của MỘT nhóm (giữ thứ tự của `s:TermBufs()`)
function! s:TermGroupBufs(gid) abort
    let l:r = []
    for l:b in s:TermBufs()
        if s:TermGroup(l:b) == a:gid
            call add(l:r, l:b)
        endif
    endfor
    return l:r
endfunction

" Số thứ tự của buffer TRONG NHÓM nó (1-based, đúng số in ở panel)
function! s:TermGroupIndex(buf) abort
    let l:i = 0
    for l:b in s:TermGroupBufs(s:TermGroup(a:buf))
        let l:i += 1
        if l:b == a:buf
            return l:i
        endif
    endfor
    return 0
endfunction

" Statusline của PANEL terminal + CỬA SỔ terminal (v7.271): cửa sổ ĐANG FOCUS
" có CHỮ HỒNG SAKURA `#ffb7c5` trên nền `#001933`; không focus thì xám
" `#6c6c6c` trên `#1c1c1c` y như `StatusLineNC`. Cửa sổ terminal do Vim tự lo
" (`StatusLineTerm` / `StatusLineTermNC`), panel termlist do `s:TermListSLFocus()`.
" Nhóm màu của panel termlist — LINK sang nhóm của WinList để luôn cùng bộ
" màu (dòng active = nền xanh `WinListActive`). Đăng ký lại mỗi lần đổi
" colorscheme vì colorscheme có thể xoá link. (v7.254: link này từng bị mất
" khi dọn code -> dòng đang chọn của termlist không có nền xanh.)
" v7.264: nội dung termlist dùng ĐÚNG bảng màu của nội dung WinList — số thứ
" tự xanh lá, TÊN terminal màu chữ thường (như tên file), số lượng `(n)` vàng
" (như `[N splits]`), dòng gợi ý hồng mờ (như `(shell)`). v7.271: dòng ĐANG
" CHỌN thì cả số lẫn tên đều TRẮNG (số trước đây xanh lá).
" (v7.271) Statusline của PANEL termlist đổi màu theo FOCUS, giống cách Vim
" tự chọn `StatusLine` / `StatusLineNC`: panel là buffer `buftype=nofile` nên
" Vim KHÔNG dùng nhóm `StatusLineTerm` (nhóm đó chỉ dành cho cửa sổ terminal).
" Vì vậy panel tự nhúng `%#TermListSL#` vào statusline và hàm này đổi màu
" nhóm đó mỗi khi panel được/bị rời focus: FOCUS -> chữ HỒNG SAKURA #ffb7c5,
" không focus -> xám #6c6c6c trên #1c1c1c y như `StatusLineNC`.
function! s:TermListSLFocus(on) abort
    if a:on
        silent! execute 'highlight TermListSL guifg=' . s:haoz_sl_pink
            \ . ' guibg=' . s:haoz_sl_bg
            \ . ' term=bold cterm=bold ctermfg=218 ctermbg=17 gui=bold'
    else
        silent! highlight TermListSL guifg=#6c6c6c guibg=#1c1c1c
            \ term=NONE cterm=NONE ctermfg=59 ctermbg=235 gui=NONE
    endif
endfunction

function! s:TermListColors() abort
    " (v7.271) Dòng ĐANG CHỌN: nền xanh #003366 + chữ trắng, KHÔNG bold —
    " yêu cầu 2026-12-03 "tên terminal đang chọn không được bold". Trước đây
    " link sang `WinListActive` (bold trắng trên #003366).
    " KHÔNG link nữa: giữ đúng nền xanh, chỉ bỏ bold.
    silent! highlight! TermListActive guifg=#ffffff guibg=#003366
        \ term=NONE ctermfg=231 ctermbg=DarkBlue gui=NONE
    " dấu `>` của dòng đang chọn = ĐỎ như WinList (v7.266)
    silent! highlight! link TermListActiveMark WinListActiveMark
    " (v7.271) SỐ của dòng đang chọn = TRẮNG trên nền xanh, KHÔNG bold — cho
    " đồng bộ với tên trên cùng dòng (tên có chứa số, vd `[terminal - 1]`, nên
    " số trong tên cũng khớp màu/độ đậm của số đứng đầu dòng).
    silent! highlight! TermListActiveNum guifg=#ffffff guibg=#003366
        \ term=NONE ctermfg=231 ctermbg=DarkBlue gui=NONE
    silent! highlight! link TermListHeader    WinListHeader
    " số lượng terminal `(n)` = VÀNG, đúng nhóm `[N splits]` của WinList
    silent! highlight! link TermListHeaderNum WinListSplitCnt
    " (v7.277) `[N splits]` = số terminal đang mở ở dải, cùng màu với WinList
    silent! highlight! link TermListHeaderSplit WinListSplitCnt
    " TÊN terminal = ĐÚNG màu tên file của WinList: `#ffffff`, KHÔNG bold.
    " (v7.268 đặt #ffffff; v7.271 bỏ bold cho khớp WinList — trong WinList CHỈ
    " dòng ĐANG CHỌN mới bold, tên file ở dòng thường là chữ thường. Dòng đang
    " chọn của termlist cũng KHÔNG bold nữa — xem `TermListActive` ở trên.)
    " KHÔNG đặt guibg: nền #003366 chỉ dành cho DÒNG ĐANG HIỆN
    " (`TermListActive`) — tô nền cho mọi dòng thì panel trông như chọn hết.
    silent! highlight! TermListName guifg=#ffffff ctermfg=231 gui=NONE
    silent! highlight! link TermListHead   WinListNumber
    " dòng gợi ý `(chưa có terminal)` = mờ, đúng vai trò dòng `(shell)` của WinList
    silent! highlight! link TermListHint   WinListTerminalDim
    " (v7.271) `:colorscheme` chạy `hi clear` -> nhóm `TermListSL` mất màu, nên
    " đặt lại theo FOCUS ngay tại đây (đang đứng trong panel thì sakura).
    call s:TermListSLFocus(&filetype ==# 'termList')
endfunction
silent! call s:TermListColors()
augroup HaozTermListColors
    autocmd!
    autocmd ColorScheme * silent! call s:TermListColors()
augroup END

function! s:TermBufs() abort
    let l:r = []
    if exists('*term_list')
        for l:b in term_list()
            if bufexists(l:b) && getbufvar(l:b, '&buftype') ==# 'terminal'
                call add(l:r, l:b)
            endif
        endfor
    endif
    " Bổ sung buffer kiểu terminal mà `term_list()` KHÔNG liệt kê (job đã thoát)
    " -> dòng đang hiện vẫn có marker `>` và nền xanh (v7.262).
    if exists('*getbufinfo')
        for l:info in getbufinfo()
            if getbufvar(l:info.bufnr, '&buftype') ==# 'terminal'
                \ && index(l:r, l:info.bufnr) == -1
                call add(l:r, l:info.bufnr)
            endif
        endfor
    endif
    return l:r
endfunction

" Số thứ tự của terminal trong panel (1-based, đúng cột số in ra ở panel).
" Không có trong danh sách (buffer vừa bị đóng) -> 0.
" (v7.282) Số thứ tự TRONG NHÓM (panel đánh số lại từ 1 ở mỗi `=== Terminal N ===`)
function! s:TermIndex(buf) abort
    return s:TermGroupIndex(a:buf)
endfunction

function! s:TermLabel(buf, ...) abort
    " Tên ĐẶT TAY (panel: `r`) thắng mọi thứ. Chưa đặt tên -> `[terminal - N]`
    " (v7.271, yêu cầu 2026-12-03: chèn số thứ tự vào tên), KHÔNG lấy title do
    " shell tự đặt (`term_gettitle` trả đường dẫn `/nobackup/...` dài, rối).
    " `a:1` = số thứ tự đã biết (panel truyền vào lúc render); không truyền thì
    " đọc cache `b:haoz_term_idx` do `s:TermListRender()` ghi, cuối cùng mới đếm
    " lại — nhờ vậy statusline của cửa sổ terminal không phải quét danh sách
    " terminal ở mỗi lần vẽ.
    let l:custom = getbufvar(a:buf, 'haoz_term_name', '')
    if l:custom !=# ''
        return l:custom
    endif
    let l:idx = a:0 > 0 ? a:1 : getbufvar(a:buf, 'haoz_term_idx', 0)
    if l:idx <= 0
        let l:idx = s:TermIndex(a:buf)
    endif
    " (v7.287) NHÃN CÓ CẢ SỐ VÙNG: `[terminal - 2.1]` = vùng 2, terminal thứ 1
    " trong vùng. Trước đây chỉ in `[terminal - 1]` nên hai terminal ở hai vùng
    " khác nhau TRÙNG TÊN, nhìn ảnh chụp không biết cửa sổ nào thuộc vùng nào.
    let l:g = s:TermGroup(a:buf)
    return l:idx > 0 ? printf('[terminal - %d.%d]', l:g, l:idx) : '[terminal]'
endfunction

function! s:TermListBuf() abort
    return bufnr('^' . s:tlist_name . '$')
endfunction

function! s:TermListWin() abort
    let l:b = s:TermListBuf()
    return l:b == -1 ? -1 : bufwinnr(l:b)
endfunction

" Terminal đang hiện trong vùng (chưa hiện thì buffer dùng lần cuối)
function! s:TermActiveBuf() abort
    let l:tw = s:TermWinNr()
    return l:tw != -1 ? winbufnr(l:tw) : s:term_last_buf
endfunction

" Ghi danh sách terminal vào panel. Chạy được cả khi panel KHÔNG phải cửa sổ
" hiện tại (dùng `setbufline()`), nhưng chỉ khi panel đang được hiển thị.
function! s:TermListRender() abort
    if s:TermListWin() == -1
        return
    endif
    let l:b      = s:TermListBuf()
    let l:textw  = winwidth(s:TermListWin())
    let l:act    = s:TermActiveBuf()
    " (v7.282) PANEL IN THEO TỪNG NHÓM ("vùng terminal"): mỗi nhóm một dòng
    " `=== Terminal N ===` rồi liệt kê terminal của nhóm đó THỤT LỀ 2 cột.
    " `[k splits]` chỉ in cho NHÓM ĐANG HIỆN Ở DẢI khi nhóm đó có >1 cửa sổ.
    let l:groups = s:TermGroups()
    let l:L      = []
    let l:rows   = {}
    " Giống WinList: dòng ĐANG HIỆN được ĐỆM space tới hết bề ngang panel để
    " nền xanh (WinListActive) phủ kín cả hàng, không chỉ hết chữ.
    for l:g in l:groups
        let l:gbufs = s:TermGroupBufs(l:g)
        let l:nhdr  = '=== Terminal ' . l:g
        " (v7.287) đếm số cửa sổ ĐANG HIỆN của CHÍNH nhóm này (không lấy tổng số
        " cửa sổ terminal — dải có thể còn sót cửa sổ của nhóm khác)
        let l:nshown = 0
        " tên biến KHÁC `l:b` — `l:b` là buffer của PANEL, dùng lại sẽ ghi đè và
        " làm hỏng `setbufvar(l:b, ...)` phía dưới (panel trắng)
        for l:tb0 in l:gbufs
            if bufwinnr(l:tb0) != -1
                let l:nshown += 1
            endif
        endfor
        if l:nshown > 1
            let l:nhdr .= '  [' . l:nshown . ' splits]'
        endif
        let l:nhdr .= ' '
        let l:pad  = l:textw - strwidth(l:nhdr)
        if l:pad > 3
            let l:nhdr .= repeat('=', l:pad)
        else
            let l:nhdr .= '==='
        endif
        if strwidth(l:nhdr) > l:textw
            let l:nhdr = strcharpart(l:nhdr, 0, l:textw)
        endif
        call add(l:L, l:nhdr)
        let l:i = 0
        for l:tb in l:gbufs
            let l:i += 1
            " ghi số thứ tự TRONG NHÓM vào buffer variable để statusline của cửa
            " sổ terminal (và `GuiTitle()`) hiện CÙNG tên `[terminal - N]`
            call setbufvar(l:tb, 'haoz_term_idx', l:i)
            " marker: `>` = đang FOCUS, `+` = đang mở ở CỬA SỔ KIA của dải,
            " ' ' = chỉ nằm trong danh sách (chưa mở ở cửa sổ nào)
            let l:shown = bufwinnr(l:tb) != -1
            let l:mark  = !l:shown ? ' ' : (l:tb == l:act ? '>' : '+')
            let l:entry = printf('  %s%2d %s', l:mark, l:i, s:TermLabel(l:tb, l:i))
            if l:tb == l:act
                let l:pad2 = l:textw - 1 - strwidth(l:entry)
                if l:pad2 > 0
                    let l:entry .= repeat(' ', l:pad2)
                endif
            endif
            call add(l:L, l:entry)
            let l:rows[len(l:L)] = l:tb
        endfor
    endfor
    if empty(l:groups)
        call add(l:L, '=== Terminal 1 ===')
        call add(l:L, '   (chưa có terminal)')
    endif
    call setbufvar(l:b, '&modifiable', 1)
    " (v7.278) GHI PANEL — PHẢI XOÁ HẾT DÒNG CŨ TRƯỚC. `deletebufline()` chỉ có
    " từ Vim 8.1.0036; máy đích là Vim 8.0 nên hàm KHÔNG tồn tại, `silent!` nuốt
    " lỗi, `setbufline()` chỉ ghi đè phần đầu => các dòng THỪA của lần render
    " trước nằm lại (panel hiện 2 dòng trong khi header ghi `(1)` — bạn haozxje
    " chụp màn hình 2026-12-03). Vim cũ thì sang panel `%delete _` như WinList.
    if exists('*deletebufline') && exists('*setbufline')
        silent! call deletebufline(l:b, 1, '$')
        silent! call setbufline(l:b, 1, l:L)
    else
        let l:cur = winnr()
        let l:pw  = s:TermListWin()
        if l:pw != -1
            execute 'noautocmd ' . l:pw . 'wincmd w'
            silent! %delete _
            silent! call setline(1, l:L)
            if l:cur >= 1 && l:cur <= winnr('$')
                execute 'noautocmd ' . l:cur . 'wincmd w'
            endif
        endif
    endif
    call setbufvar(l:b, '&modifiable', 0)
    call setbufvar(l:b, '&modified', 0)
    call setbufvar(l:b, 'haoz_tlist_rows', l:rows)
    " (v7.276) ghi "dấu vân tay" để `s:TermSync()` khỏi vẽ lại y nguyên mỗi 500ms
    " (v7.282) dùng chung `s:TermSig()` — có cả NHÓM đang hiện trong đó
    let s:term_sig = s:TermSig()
    " (v7.286) KHÔNG chốt bố cục ở đây: lúc ẩn dải (`<C-P>`) cửa sổ bị đóng dần
    " và mỗi lần đóng lại có `WinEnter` -> `s:TermSync()` -> vẽ lại, sẽ ghi đè
    " bố cục bằng danh sách cửa sổ ĐANG BỊ DỌN. Bố cục được chốt ở đúng chỗ:
    " `s:TermGroupShow()` (trước khi rời nhóm), `HaozTermToggle()` (trước khi
    " ẩn), `s:TermSplitOpen()`/`s:TermAddRight()` (sau khi dựng xong).
endfunction

function! s:TermListSetup() abort
    setlocal buftype=nofile bufhidden=hide noswapfile nobuflisted
    setlocal nonumber norelativenumber nolist signcolumn=no nospell wrap
    " (v7.268) WRAP (bạn haozxje yêu cầu): tên terminal dài — nhất là đường dẫn
    " `/nobackup/...` do shell tự đặt vào title — XUỐNG DÒNG thay vì bị cắt mất
    " ở mép phải. `linebreak` + `breakindent` cho dòng nối thụt vào bằng phần
    " tên nên nhìn ra ngay đâu là phần nối. CHỈ đổi phần HIỂN THỊ: mỗi terminal
    " vẫn là MỘT dòng buffer nên `b:haoz_tlist_rows` và `line('.')` (chọn bằng
    " `<CR>`) không đổi, copy tên ra vẫn nguyên một dòng.
    setlocal linebreak
    if exists('+breakindent')    | setlocal breakindent           | endif
    if exists('+breakindentopt') | setlocal breakindentopt=shift:2 | endif
    setlocal winfixwidth winfixheight
    setlocal filetype=termList
    " TẮT cursorline (v7.244): `CursorLine` (#001933 từ v7.298; #363636 trước đó) ĐÈ nền xanh `WinListActive`
    " của dòng active -> sau khi bấm chuột chọn terminal, dòng đó bị xám. Panel
    " không cần cursorline: focus đã hiện bằng statusline sakura/xám.
    setlocal nocursorline
    " statusline: (v7.271) nhúng `%#TermListSL#` để đổi màu theo FOCUS —
    " panel là buffer `nofile` nên Vim KHÔNG dùng `StatusLineTerm` cho nó.
    " Màu nhóm do `s:TermListSLFocus()` đặt (sakura khi focus, xám khi không).
    setlocal statusline=%#TermListSL#\ [termlist]\ n:new\ s:split\ r:name\ q:kill
    call s:TermListSLFocus(0)
    nnoremap <silent> <buffer> <CR>          :call HaozTermListSelect()<CR>
    nnoremap <silent> <buffer> <2-LeftMouse> :call HaozTermListSelect()<CR>
    nnoremap <silent> <buffer> n             :call HaozTermNew()<CR>
    nnoremap <silent> <buffer> r             :call HaozTermListRename()<CR>
    " (v7.286) CHỈ CÒN `q` ĐỂ KILL TERMINAL Ở DÒNG ĐANG CHỌN — bỏ hẳn phím `d`
    " (bạn haozxje chốt 2026-12-03: "chỉ nhấn q để kill terminal thôi, không cần
    " d"). `q` = `HaozTermCloseAll()` -> gọi `HaozTermListClose()`: xoá buffer
    " (kill job) đúng dòng đang đứng, KHÔNG ẩn panel. Muốn ẨN cả dải mà giữ
    " shell thì dùng `<C-P>`.
    nnoremap <silent> <buffer> q             :call HaozTermCloseAll()<CR>
    " Panel chỉ để xem: chặn mọi phím mở Insert (v7.264). `<CR>`/`<2-LeftMouse>`
    " ở trên KHÔNG bị đụng -> vẫn nhảy đích bình thường.
    call s:PanelLockInsert()
    " (v7.276) `s` = TÁCH/GỘP cửa sổ terminal — xem `HaozTermListSplit()`.
    " PHẢI map SAU `s:PanelLockInsert()`: hàm đó đặt `s`/`S`/`c`/`C`… thành
    " `<Nop>` để khoá mọi phím mở Insert của panel, map trước sẽ bị đè.
    nnoremap <silent> <buffer> s             :call HaozTermListSplit()<CR>
    " (v7.268) KHAI BÁO LẠI SYNTAX Ở MỌI LẦN SETUP — bỏ hẳn cờ "đã làm rồi".
    " `setlocal filetype=termList` ngay trên bắn event FileType, và
    " `syntax/synload.vim` phản ứng bằng `syntax clear` cho buffer này (không có
    " file `syntax/termList.vim` để nạp lại). Cờ `b:haoz_tlist_syntax` cũ chặn
    " lần khai báo thứ hai -> ẩn/hiện `<C-P>` vài lần là panel MẤT SẠCH MÀU.
    " Khai báo lại mỗi lần là idempotent và rẻ.
    silent! syntax clear
    " (v7.284) DÒNG ĐANG CHỌN đã THỤT LỀ 2 cột (panel in theo nhóm) nên khớp
    " `^\s*>` chứ không phải `^>` — trước đây sửa format xong dòng active MẤT
    " nền xanh vì pattern cũ không còn khớp (bạn haozxje báo "màu termlist phải
    " giống winlist").
    syntax match TermListActive /^\s*>.*$/ contains=TermListActiveMark,TermListActiveNum
    syntax match TermListActiveNum /\d\+/ contained
    " dấu `>` của dòng đang chọn: ĐỎ như `WinListActiveMark` (v7.266 — trước
    " đây không khai báo nên nó rơi về màu TRẮNG của `TermListActive`).
    syntax match TermListActiveMark /^\s*>/ contained
    " Khớp theo CHỮ `TERMINAL` (không dựa vào ký tự ▸/▶ để khỏi lệch charset);
    " chữ xanh như `Tab` của WinList, số lượng `(n)` xanh lá như ô đếm.
    " (v7.281) header giờ in y như tab của WinList: `=== Terminal  (3) [2 splits] ===`
    syntax match TermListHeader    /^=== Terminal.*===/ contains=TermListHeaderNum,TermListHeaderSplit
    syntax match TermListHeaderNum /(\d\+)/ contained
    " (v7.277) `[N splits]` trên header = số terminal ĐANG MỞ ở dải, tô VÀNG
    " đúng nhóm `[N splits]` của WinList (`TermListHeaderSplit`)
    syntax match TermListHeaderSplit /\[\d\+\s\+splits\?\]/ contained
    " PHẦN TÊN terminal (sau "> 1 ") = `TermListName`, từ v7.268 là #ffffff BOLD
    " (xem `s:TermListColors()`), không còn xanh #61AFEF.
    " `\zs` KHÔNG dùng được trong `:syntax match` -> dùng `nextgroup`: phần đầu
    " (dấu `>` + số thứ tự) một nhóm, phần TÊN terminal nhóm sau. Dòng đang
    " hiện vẫn do `TermListActive` (bắt đầu ở cột 0) thắng -> giữ nền xanh.
    syntax match TermListHead   /^\s*\d\+\s\+/ nextgroup=TermListName
    syntax match TermListName   /.\+$/ contained
    syntax match TermListHint   /^\s*(.*)$/
endfunction

" Nạp buffer panel vào cửa sổ hiện tại + đặt option/mapping của panel.
function! s:TermListLoad() abort
    if bufexists(s:tlist_name)
        execute 'silent! buffer! ' . s:tlist_name
        call s:TermListSetup()
        return
    endif
    " Cửa sổ mới có thể đang CHIA SẺ buffer với cửa sổ nguồn (WinList) — `:file`
    " trên buffer đó là ĐỔI TÊN chính nó (sẽ phá `__WindowList__`), nên phải
    " `:enew!` để có buffer mới rồi mới đặt tên.
    execute 'silent! enew!'
    execute 'silent! file ' . s:tlist_name
    call s:TermListSetup()
endfunction

" ── CỠ DẢI TERMINAL: NHỚ CỠ BẠN KÉO TAY (v7.295) ───────────────────────────
" Bạn haozxje báo 2026-12-07: "mỗi khi thao tác gì trong termlist thì cửa sổ
" terminal + termlist bị auto reset cỡ". Nguyên nhân: MỌI đường dựng lại dải
" (`<CR>`, `s`, `n`/`<F9>`, `q`, `<C-P>`) đều gọi `s:TermAreaFixHeights()`, mà
" hàm đó tính cỡ từ CÔNG THỨC `max([8, &lines/4])` + bề ngang cột WinList -> kéo
" vạch chia xong là bị kéo về (đúng cảnh "F7 phóng to rồi bấm <CR> là mất").
" Giờ cỡ do BẠN kéo được ĐO rồi NHỚ (`s:term_area_h`, `s:term_panel_w`); công
" thức chỉ dùng khi CHƯA có số đo. Lấy lại cỡ mặc định 1/4: `Enter` `Enter`
" (căn đều) hoặc `<F7>` (bấm lúc đang phóng) — hai đường đó XOÁ số đo.
function! s:TermAreaWantH() abort
    let l:h = get(s:, 'term_area_h', -1)
    if l:h <= 0
        return max([8, &lines / 4])
    endif
    " màn hình CO LẠI (bỏ full màn hình, đổi resolution) -> đừng đòi cao hơn chỗ
    " có, không thì `resize` nuốt hết vùng code phía trên. Chừa đúng
    " `g:haoz_term_max_keep` dòng cho vùng code — cùng công thức với cỡ CAO NHẤT
    " của `<F7>` để cỡ phóng to KHÔNG bị hụt 2 dòng khi dải dựng lại
    let l:keep = max([1, get(g:, 'haoz_term_max_keep', 2)])
    return max([4, min([l:h, &lines - l:keep])])
endfunction

function! s:TermPanelWantW() abort
    let l:w = get(s:, 'term_panel_w', -1)
    if l:w > 0
        return l:w
    endif
    let l:wlw = bufwinnr(WinListBufName())
    return l:wlw != -1 ? winwidth(l:wlw) : s:tlist_width
endfunction

" ĐO cỡ HIỆN TẠI của dải rồi nhớ. Phải gọi TRƯỚC thao tác làm đổi layout: trước
" khi rời cửa sổ terminal/panel (autocmd `WinLeave`) và ở đầu mỗi hàm mà phím
" trong panel gọi tới (kéo vạch chia LÚC ĐANG ĐỨNG TRONG PANEL thì `WinLeave`
" đã bắn từ trước, số đo cũ -> phải đo lại ngay tại đây).
" Không có cửa sổ terminal thì thôi: panel đứng một mình không phải "dải".
function! s:TermAreaCapture() abort
    let l:tw = s:TermWinNr()
    if l:tw == -1
        return
    endif
    let s:term_area_h = winheight(l:tw)
    let l:lw = s:TermListWin()
    if l:lw != -1 && l:lw != l:tw
        let s:term_panel_w = winwidth(l:lw)
    endif
endfunction

" Panel và cửa sổ terminal cao BẰNG NHAU. Cỡ = cỡ đã NHỚ (bạn kéo tay), chưa có
" thì 1/4 màn hình. Gọi sau khi tạo panel, sau `wincmd =` (Enter-Enter, đã xoá số
" đo) và sau mỗi lần dựng lại dải.
function! s:TermAreaFixHeights() abort
    let l:h   = s:TermAreaWantH()
    let l:cur = winnr()
    let l:tw  = s:TermWinNr()
    if l:tw != -1
        execute 'noautocmd ' . l:tw . 'wincmd w'
        silent! execute 'resize ' . l:h
    endif
    let l:lw = s:TermListWin()
    if l:lw != -1
        execute 'noautocmd ' . l:lw . 'wincmd w'
        " CAO = đúng cửa sổ terminal (không có terminal thì lấy cỡ mong muốn)
        let l:th = l:tw != -1 ? winheight(l:tw) : l:h
        silent! execute 'resize ' . l:th
        " RỘNG = bề ngang đã NHỚ, chưa có thì bề ngang cột WinList (v7.253)
        silent! execute 'vertical resize ' . s:TermPanelWantW()
    endif
    if l:cur >= 1 && l:cur <= winnr('$')
        execute 'noautocmd ' . l:cur . 'wincmd w'
    endif
endfunction

" ── <F7> KÉO DẢI TERMINAL LÊN CAO NHẤT ⇄ VỀ ĐÚNG CỠ (v7.294) ────────────────
" Bạn haozxje yêu cầu 2026-12-05: "bind F7 kéo cửa sổ terminal + termlist lên
" cao nhất, toggle F7 đưa về độ cao đúng của nó".
"   • Cỡ ĐÚNG của dải = `max([8, &lines / 4])` = 1/4 màn hình — công thức
"     `s:TermNormalHeight()`. (v7.295) `s:TermAreaFixHeights()` KHÔNG còn luôn
"     dùng công thức này: nó đọc cỡ bạn kéo tay đã nhớ (`s:TermAreaWantH()`),
"     nên nhánh THU VỀ dưới đây phải xoá số đo trước khi gọi.
"   • Cỡ CAO NHẤT = `&lines - g:haoz_term_max_keep`, chừa `g:haoz_term_max_keep`
"     dòng (mặc định 2) cho vùng code phía trên (đổi: `let g:haoz_term_max_keep
"     = 8`, tối thiểu 1).
"   • Panel `__TermList__` luôn cao BẰNG cửa sổ terminal (điều kiện của dải
"     ngang) nên resize cửa sổ terminal rồi đồng bộ chiều cao panel.
" Trạng thái KHÔNG lưu cờ mà ĐO chiều cao THẬT (`winheight`): đang cao hơn cỡ
" đúng = đang phóng -> bấm <F7> là thu về 1/4; ngược lại thì phóng lên. Nhờ vậy
" kéo tay vạch chia rồi bấm <F7> cũng về đúng cỡ chuẩn trước khi phóng.
" Bẫy: các đường dựng lại dải (`s`, `n`/<F9>, `<C-P>`, Enter-Enter căn đều)
" đều gọi `s:TermAreaFixHeights()` -> chiều cao tự về 1/4 như cũ, không cần
" dọn cờ gì.
function! s:TermNormalHeight() abort
    return max([8, &lines / 4])
endfunction

" Đặt CÙNG một chiều cao (đơn vị = dòng, tính cả statusline) cho cửa sổ terminal
" và panel termlist. Terminal là cửa sổ DUY NHẤT bắt buộc: không có nó thì thôi.
function! s:TermAreaSetHeight(h) abort
    let l:cur = winnr()
    let l:tw  = s:TermWinNr()
    if l:tw == -1
        return
    endif
    execute 'noautocmd ' . l:tw . 'wincmd w'
    silent! execute 'resize ' . a:h
    let l:th = winheight(l:tw)
    let l:lw = s:TermListWin()
    if l:lw != -1 && l:lw != l:tw
        execute 'noautocmd ' . l:lw . 'wincmd w'
        silent! execute 'resize ' . l:th
    endif
    if l:cur >= 1 && l:cur <= winnr('$')
        execute 'noautocmd ' . l:cur . 'wincmd w'
    endif
endfunction

" a:1 = gọi từ `tnoremap <F7>` (đang gõ trong shell): đổi chiều cao xong bật
" lại Terminal-Job để gõ tiếp được ngay, không phải bấm `i`/`<F8>`.
function! HaozTermMaxToggle(...) abort
    if !exists(':terminal')
        echo 'Vim nay khong co :terminal (can Vim >= 8.0.1795 co +terminal)'
        return
    endif

    let l:from_job  = a:0 > 0 && a:1
    let l:start_buf = bufnr('%')
    " đang đứng ở TERMINAL/panel termlist? -> bấm <F7> là chuyện của dải, không
    " được kéo con trỏ đi; còn đứng ở cửa sổ CODE thì sau khi mở dải phải TRẢ
    " con trỏ về chỗ cũ (HaozTermOpen() luôn nhảy vào shell).
    let l:start_in_term = (&buftype ==# 'terminal') || (&filetype ==# 'termList')

    " chưa mở dải -> mở trước (có terminal đang ẩn thì hiện lại đúng shell đó)
    if s:TermWinNr() == -1
        call HaozTermOpen()
        if s:TermWinNr() == -1
            return
        endif
    endif

    let l:norm = s:TermNormalHeight()
    let l:keep = max([1, get(g:, 'haoz_term_max_keep', 2)])
    let l:big  = max([l:norm + 2, &lines - l:keep])
    let l:tw   = s:TermWinNr()
    let l:msg  = ''

    if l:tw == -1
        return
    endif

    if winheight(l:tw) > l:norm
        " đang phóng -> về đúng cỡ (canh luôn bề ngang panel)
        " (v7.295) PHẢI xoá cỡ đã nhớ trước: không thì `s:TermAreaFixHeights()`
        " trả về đúng cỡ vừa phóng (nó đọc số đo đã nhớ), `<F7>` thành không ăn
        " CHỈ xoá chiều cao: bề ngang panel do bạn kéo vẫn giữ nguyên
        let s:term_area_h  = -1
        call s:TermAreaFixHeights()
        let l:msg = 'terminal: 1/4 man hinh'
    else
        call s:TermAreaSetHeight(l:big)
        let l:msg = 'terminal: CAO NHAT'
    endif

    " (v7.295) cỡ vừa đặt là cỡ BẠN CHỌN -> NHỚ lại, để thao tác sau trong panel
    " (`<CR>`, `s`, `n`, `q`) không kéo về 1/4 nữa
    call s:TermAreaCapture()

    let l:tw = s:TermWinNr()
    if l:tw != -1
        let l:msg .= ' (cao ' . winheight(l:tw) . '/' . &lines . ' dong)'
    endif

    " đứng ở cửa sổ code mà dải vừa được mở -> trả con trỏ về đúng buffer cũ
    " (`stopinsert` trước, không thì Insert của shell còn hiệu lực ở cửa sổ mới)
    if !l:start_in_term
        let l:sw = bufwinnr(l:start_buf)
        if l:sw != -1 && l:sw != winnr()
            silent! stopinsert
            execute 'noautocmd ' . l:sw . 'wincmd w'
        endif
    endif

    " gọi từ `tnoremap <F7>` (đang gõ trong shell) -> bật lại Terminal-Job
    if l:from_job && l:tw != -1
        call s:TermWake(winbufnr(l:tw))
    endif
    echo l:msg
endfunction

nnoremap <silent> <F7> :call HaozTermMaxToggle()<CR>
inoremap <silent> <F7> <Esc>:call HaozTermMaxToggle()<CR>
tnoremap <silent> <F7> <C-\><C-n>:call HaozTermMaxToggle(1)<CR>

" Tạo (nếu chưa có) panel ở ô TRÁI của DẢI terminal, rồi render.
" Dải terminal = một HÀNG NGANG nằm dưới TẤT CẢ cột split (v7.247), nên panel
" nằm ngay dưới cột WinList mà không cần cắt cột đó ra.
function! s:TermListAttach() abort
    if s:TermListWin() != -1
        call s:TermAreaFixHeights()
        call s:TermListRender()
        return
    endif
    let l:tw = s:TermWinNr()
    if l:tw == -1
        return
    endif
    " WinList + termlist đi đôi (v7.241): WinList đang tắt thì không dựng panel
    if bufwinnr(WinListBufName()) == -1
        return
    endif

    execute 'noautocmd ' . l:tw . 'wincmd w'
    " `new` + `vertical` -> buffer MỚI nên không vướng "buffer đã sửa" của
    " terminal; `noautocmd` để khỏi chạy BufEnter/autosave.
    " `leftabove` (KHÔNG `topleft`): `vertical topleft` chèn ở MÉP TRÁI MÀN HÌNH,
    " tức là đè lên cột WinList; `leftabove` chỉ tách ngay bên trái cửa sổ
    " terminal, gọn TRONG dải ngang.
    noautocmd vertical leftabove new
    call s:TermListLoad()
    execute 'silent! vertical resize ' . s:tlist_width
    call s:TermAreaFixHeights()
    call s:TermListRender()
    let l:tw2 = s:TermWinNr()
    if l:tw2 != -1
        execute 'noautocmd ' . l:tw2 . 'wincmd w'
    endif
endfunction

function! s:TermListHide() abort
    let l:lw = s:TermListWin()
    if l:lw == -1
        return
    endif
    execute 'noautocmd ' . l:lw . 'wincmd w'
    silent! enew!
    " `:close` trên cửa sổ DUY NHẤT thì E444 -> `enew!` ở trên đã đủ dọn
    if winnr('$') > 1
        silent! close
    endif
endfunction

" (v7.276) ĐÓNG MỌI CỬA SỔ TERMINAL trong dải. Dải có thể có 1 hoặc 2 cửa sổ
" (panel `s`); ẩn vùng (`<C-P>`, panel `q`) mà chỉ đóng cửa sổ đầu thì cửa sổ
" còn lại nằm thành DẢI LẺ hết bề ngang. `enew!` trước `:close` để KHÔNG mất
" buffer (job vẫn chạy, `<C-P>` mở lại đúng shell đó). Đóng từ PHẢI sang TRÁI
" để số cửa sổ còn lại không đổi giữa các vòng.
function! s:TermCloseAllWins() abort
    let l:guard = 0
    while l:guard < 8
        let l:guard += 1
        let l:wins = s:TermWins()
        if empty(l:wins) || winnr('$') <= 1
            break
        endif
        execute 'noautocmd ' . l:wins[-1] . 'wincmd w'
        silent! enew!
        if winnr('$') > 1
            silent! close
        endif
    endwhile
endfunction

" Dòng dưới con trỏ trong panel -> buffer terminal
function! s:TermRowBuf() abort
    return get(get(b:, 'haoz_tlist_rows', {}), line('.'), -1)
endfunction

" Hiện một terminal trong cửa sổ terminal (không tạo split mới)
" (v7.282) Chuyển DẢI sang NHÓM `gid` rồi hiện `buf` trong đó: dẹp mọi cửa sổ
" terminal + panel của nhóm cũ (buffer vẫn sống nhờ `bufhidden=hide`) rồi dựng
" lại dải + panel cho nhóm mới.
" (v7.286) Nhớ bố cục dải hiện tại (thứ tự TRÁI -> PHẢI) cho NHÓM đang hiện
function! s:TermSaveLayout() abort
    let l:r = []
    for l:w in s:TermWins()
        let l:b = winbufnr(l:w)
        " (v7.287) CHỈ nhớ buffer THUỘC NHÓM ĐANG HIỆN: nếu dải có sót cửa sổ
        " của nhóm khác (dải bị trộn) thì không ghi nó vào bố cục của nhóm này,
        " tránh lưu rác rồi lần sau khôi phục ra dải trộn.
        if s:TermGroup(l:b) == s:term_group
            call add(l:r, l:b)
        endif
    endfor
    if !empty(l:r)
        let s:term_gwins[s:term_group] = l:r
    endif
endfunction

" ── TÁCH CỬA SỔ TERMINAL SANG **PHẢI** — KHÔNG dùng `belowright` (v7.290) ───
" Trên Vim 8.0 (máy đích) chuỗi modifier `noautocmd vertical belowright new`
" bị bỏ mất `belowright` (modifier đứng SAU `vertical`), nên cửa sổ mới rơi
" sang **TRÁI** vì `'splitright'` đang tắt — đúng lỗi "bấm `s` mà terminal mới
" hiện ở bên trái cùng" (bạn haozxje báo 2026-12-04). Bằng chứng: modifier
" `vertical` VẪN ăn (cửa sổ mới đúng là split dọc), chỉ hướng là sai.
" Cách thay thế: bật TẠM `'splitright'` rồi `:vertical new|:vertical split` —
" hướng do OPTION quyết định, không phụ thuộc modifier có bị bỏ hay không.
" `'splitright'` là option TOÀN CỤC -> luôn trả lại giá trị cũ trong `finally`.
function! s:TermSplitRight(kind) abort
    let l:srr = &splitright
    let &splitright = 1
    try
        execute 'noautocmd vertical ' . a:kind
    finally
        let &splitright = l:srr
    endtry
endfunction

" (v7.286) Thêm MỘT cửa sổ terminal ở NGOÀI CÙNG BÊN PHẢI và hiện `buf` trong đó
function! s:TermAddRight(buf) abort
    let l:wins = s:TermWins()
    if empty(l:wins)
        return 0
    endif
    execute 'noautocmd ' . l:wins[-1] . 'wincmd w'
    call s:TermSplitRight('split')
    " `buffer!` bắt buộc: buffer terminal luôn [Modified]
    execute 'silent! buffer! ' . a:buf
    call s:TermSetupWindow(a:buf)
    call s:TermAreaFixHeights()
    call s:TermSplitEven()
    return 1
endfunction

" Dựng dải cho nhóm `gid`: khôi phục ĐÚNG bố cục split đã nhớ của nhóm đó
" (bỏ buffer đã chết), chưa có bố cục thì mở MỘT cửa sổ với `buf`.
function! s:TermGroupShow(gid, buf) abort
    call s:TermSaveLayout()          " nhớ bố cục của nhóm ĐANG rời đi
    let s:term_group    = a:gid
    let s:term_last_buf = a:buf
    call s:TermCloseAllWins()
    call s:TermListHide()
    let l:ok = []
    for l:b in get(get(s:, 'term_gwins', {}), a:gid, [])
        if bufexists(l:b) && !s:TermJobDead(l:b)
            call add(l:ok, l:b)
        endif
    endfor
    if empty(l:ok)
        let l:ok = [a:buf]
    elseif index(l:ok, a:buf) == -1
        call add(l:ok, a:buf)
    endif
    call s:TermShowBuf(l:ok[0])
    for l:b in l:ok[1:]
        call s:TermAddRight(l:b)
    endfor
    " (v7.286) chốt bố cục vừa khôi phục để lần rời sau vẫn nhớ đúng
    call s:TermSaveLayout()
    call s:TermListRender()
    call s:TermLog('chuyen sang nhom ' . a:gid . ' buf=' . a:buf . ' bo cuc=' . string(l:ok))
endfunction

function! s:TermShowInArea(buf) abort
    " (v7.282) terminal của NHÓM khác -> chuyển hẳn dải sang nhóm đó
    if s:TermGroup(a:buf) != s:term_group
        call s:TermGroupShow(s:TermGroup(a:buf), a:buf)
        return
    endif
    let l:tw = s:TermWinNr()
    if l:tw == -1
        call s:TermShowBuf(a:buf)
        return
    endif
    execute 'noautocmd ' . l:tw . 'wincmd w'
    if winbufnr(l:tw) != a:buf
        execute 'silent! buffer! ' . a:buf
        call s:TermSetupWindow(a:buf)
    endif
    let s:term_last_buf = a:buf
    call s:TermListAttach()
    call s:TermListRender()
    call s:TermWake(a:buf)
endfunction

" `<CR>` / double-click trong panel. (v7.280) GIỐNG WINLIST: terminal ĐÃ HIỆN
" ở cửa sổ nào thì NHẢY TỚI cửa sổ đó (bật Terminal-Job luôn), KHÔNG đè buffer
" của cửa sổ đang đứng — dải đang split 2 cửa sổ (test1 | test2) mà bạn bấm dòng
" `test1` ở panel thì con trỏ sang đúng ô `test1`, hai cửa sổ không đổi buffer.
" Terminal chưa hiện ở cửa sổ nào thì mới hiện vào cửa sổ dùng gần nhất.
function! HaozTermListSelect() abort
    let l:tb = s:TermRowBuf()
    if l:tb <= 0
        return
    endif
    " (v7.295) nhớ cỡ dải TRƯỚC khi đổi cửa sổ/nhóm -> không bị reset về 1/4
    call s:TermAreaCapture()
    let l:w = bufwinnr(l:tb)
    if l:w != -1 && getbufvar(winbufnr(l:w), '&buftype') ==# 'terminal'
        let s:term_last_buf = l:tb
        execute 'noautocmd ' . l:w . 'wincmd w'
        call s:TermWake(l:tb)
        call s:TermListRender()
        return
    endif
    call s:TermShowInArea(l:tb)
endfunction

" `r` trong panel: ĐẶT TÊN cho terminal ở dòng đang đứng. Tên lưu ở buffer
" variable `b:haoz_term_name` nên sống qua ẩn/hiện (`<C-P>`), mất khi đóng
" terminal. Để TRỐNG rồi Enter = bỏ tên, quay lại title do shell tự đặt.
function! HaozTermListRename() abort
    let l:tb = s:TermRowBuf()
    if l:tb <= 0
        return
    endif
    let l:old = getbufvar(l:tb, 'haoz_term_name', '')
    let l:new = input('Tên cho terminal: ', l:old)
    " (v7.285) `input()` để lại dòng `Tên cho terminal: ...` trên dòng lệnh ->
    " xoá ngay (bạn haozxje chụp màn hình 2026-12-03). Đặt TRƯỚC mọi `return`
    " để Enter mà không đổi tên cũng được dọn.
    silent! echo ''
    redraw
    if l:new ==# l:old
        return
    endif
    call setbufvar(l:tb, 'haoz_term_name', l:new)
    call s:TermListRender()
    " vẽ lại statusline cửa sổ terminal (tên mới hiện luôn ở đó) + dọn dòng lệnh
    silent! echo ''
    redraw
endfunction

" Tên terminal cho statusline của cửa sổ terminal — ĐÚNG tên hiện trong panel
" termlist: tên đặt tay, hoặc `[terminal - N]` (v7.271; trước đây là
" ` · <tên>` và bỏ trống khi chưa đặt tên).
function! HaozTermTitle() abort
    let l:b = bufnr('%')
    if getbufvar(l:b, '&buftype') !=# 'terminal'
        return 'terminal'
    endif
    return s:TermLabel(l:b)
endfunction

" (v7.276) Tên cho STATUSLINE của cửa sổ terminal: nhãn mặc định
" `[terminal - N]` đã có ngoặc vuông sẵn nên KHÔNG bọc thêm (trước đây
" statusline viết `[%{HaozTermTitle()}]` -> ra `[[terminal - N]]`); còn tên
" ĐẶT TAY (`r` trong panel, vd `db` hoặc `watch`) thì bọc cho đồng bộ.
function! HaozTermStatusTitle() abort
    let l:t = HaozTermTitle()
    if l:t ==# '' || strpart(l:t, 0, 1) ==# '['
        return l:t
    endif
    return '[' . l:t . ']'
endfunction

function! HaozTermListClose() abort
    let l:tb = s:TermRowBuf()
    if l:tb <= 0
        return
    endif
    " (v7.295) nhớ cỡ dải TRƯỚC khi kill: terminal cuối của nhóm chết thì
    " `s:TermSync()` dựng lại CẢ dải (`s:TermAreaRebuild()`) — không nhớ cỡ là
    " về 1/4
    call s:TermAreaCapture()
    silent! execute 'bwipeout! ' . l:tb
    if get(s:, 'term_last_buf', -1) == l:tb
        let s:term_last_buf = -1
    endif
    let s:term_sig = ''
    " (v7.282) Dọn dải/panel để `s:TermSync()` lo: nhóm còn terminal -> dựng
    " lại quanh terminal còn sống; nhóm vừa hết -> nhảy sang nhóm khác; hết
    " sạch terminal -> ẩn dải + về cửa sổ code. Trước đây hàm này tự xử lý 3
    " trường hợp đó bằng tay (chỉ đúng khi cả file chỉ có MỘT nhóm).
    call s:TermSync()
    " (v7.286) bố cục đổi (mất 1 cửa sổ) -> chốt lại cho nhóm đang hiện
    call s:TermSaveLayout()
    silent! call WinListRefreshAllTabs()
endfunction

" ── PANEL `s`: TÁCH / GỘP CỬA SỔ TERMINAL (v7.276) ─────────────────────────
" `s` = tách dải terminal làm ĐÔI: cửa sổ TRÁI giữ terminal đang hiện, cửa sổ
" PHẢI hiện MỘT TERMINAL KHÁC — buffer `:terminal` khác, ví dụ terminal 2 chạy
" `tail -f` / build dài trong khi vẫn gõ lệnh ở terminal 1. Chưa có terminal
" thứ hai thì tạo shell mới luôn trong cửa sổ phải. Panel `__TermList__` luôn
" ở NGOÀI CÙNG BÊN TRÁI (chỉ tách cửa sổ terminal, không đụng panel/WinList).
" Bấm `s` lần nữa = GỘP: đóng cửa sổ bên phải, buffer + job vẫn SỐNG, vẫn còn
" dòng trong panel (mở lại bằng `<CR>`).
function! HaozTermListSplit() abort
    " (v7.284) `s` = TÁCH THÊM cửa sổ (luôn thêm, không toggle gộp nữa — bạn
    " haozxje yêu cầu 2026-12-03: "nhấn s thì terminal mới ở phía bên phải ngoài
    " cùng"). Cửa sổ mới luôn được tách từ cửa sổ PHẢI NHẤT nên nằm ngoài cùng
    " bên phải; terminal đưa vào là terminal khác đang sống TRONG CÙNG NHÓM,
    " chưa có thì tạo shell mới (cũng nhóm đó).
    call s:TermSplitOpen()
endfunction

function! s:TermSplitOpen() abort
    let l:tw = s:TermWinNr()
    if l:tw == -1
        return
    endif
    " (v7.295) nhớ cỡ dải TRƯỚC khi tách cửa sổ -> chiều cao giữ nguyên
    call s:TermAreaCapture()
    let l:cur = winbufnr(l:tw)
    " (v7.287) BÁM THEO CỬA SỔ ĐANG HIỆN: nếu buffer trong cửa sổ thuộc nhóm
    " khác `s:term_group` (dải từng bị trộn) thì lấy nhóm của CHÍNH buffer đó,
    " không thì `s` sẽ kéo một terminal của nhóm khác vào dải.
    let s:term_group = s:TermGroup(l:cur)
    " (v7.282) chọn terminal KHÁC đang sống TRONG CÙNG NHÓM (split trong vùng);
    " hết thì tạo shell mới — cũng thuộc nhóm đó, không tạo nhóm mới
    " (v7.284) ưu tiên terminal CHƯA hiện ở cửa sổ nào; mọi terminal của nhóm
    " đều đang hiện rồi thì TẠO SHELL MỚI — không hiện trùng 1 buffer ở 2 cửa sổ
    let l:other = -1
    for l:b in s:TermGroupBufs(s:term_group)
        if l:b != l:cur && !s:TermJobDead(l:b) && bufwinnr(l:b) == -1
            let l:other = l:b
            break
        endif
    endfor
    " (v7.283) CỬA SỔ MỚI LUÔN NẰM NGOÀI CÙNG BÊN PHẢI (bạn haozxje yêu cầu
    " 2026-12-03): tách từ cửa sổ terminal PHẢI NHẤT của dải, không tách từ cửa
    " sổ đang đứng — tách từ giữa thì cửa sổ mới chen vào giữa dải.
    " `s:TermWins()` trả danh sách TRÁI -> PHẢI nên phần tử cuối là phải nhất.
    let l:allw = s:TermWins()
    if !empty(l:allw)
        let l:tw = l:allw[-1]
    endif
    execute 'noautocmd ' . l:tw . 'wincmd w'
    if l:other == -1
        " (v7.290) tách sang PHẢI bằng `s:TermSplitRight()` — KHÔNG dùng
        " `vertical belowright new` (Vim 8.0 bỏ mất `belowright` -> cửa sổ mới
        " rơi sang TRÁI, xem chú thích ở hàm đó). Dùng `new` + `:terminal` chứ
        " không `:terminal ++curwin` để chắc chắn có split mới.
        call s:TermSplitRight('new')
        execute 'terminal ++curwin'
        let l:other = bufnr('%')
        " (v7.282) shell mới trong `s` thuộc CÙNG NHÓM đang hiện
        call setbufvar(l:other, 'haoz_term_group', s:term_group)
        call s:TermSetupWindow(l:other)
        call s:TermLog('split: tao terminal moi buf=' . l:other
            \ . ' win=' . winnr() . ' wins=' . string(s:TermWins()))
    else
        " COPY cửa sổ terminal sang phải rồi đổi buffer; `buffer!` bắt buộc vì
        " buffer terminal luôn [Modified]. (v7.290) dùng `s:TermSplitRight()`.
        call s:TermSplitRight('split')
        execute 'silent! buffer! ' . l:other
        call s:TermSetupWindow(l:other)
        call s:TermLog('split: hien terminal buf=' . l:other
            \ . ' win=' . winnr() . ' wins=' . string(s:TermWins()))
    endif
    let s:term_last_buf = l:other
    call s:TermAreaFixHeights()
    call s:TermSplitEven()
    " (v7.286) chốt bố cục mới của nhóm
    call s:TermSaveLayout()
    call s:TermListRender()
    " (v7.283) nhảy vào CHÍNH cửa sổ vừa tạo (ngoài cùng bên phải) để gõ luôn
    let l:allw = s:TermWins()
    if !empty(l:allw)
        execute 'noautocmd ' . l:allw[-1] . 'wincmd w'
    endif
    call s:TermWake(l:other)
endfunction

" Chia ĐỀU bề ngang cho các cửa sổ terminal (panel giữ nguyên bề ngang). Gọi
" SAU `s:TermAreaFixHeights()` vì hàm đó kéo panel về đúng bề ngang cột
" WinList nên có thể ăn mất phần rộng của cửa sổ terminal.
function! s:TermSplitEven() abort
    let l:wins = s:TermWins()
    if len(l:wins) < 2
        return
    endif
    let l:total = 0
    for l:w in l:wins
        let l:total += winwidth(l:w)
    endfor
    let l:each = l:total / len(l:wins)
    let l:cur  = winnr()
    " đặt từ TRÁI sang PHẢI, bỏ cửa sổ cuối (nó nhận phần còn lại)
    for l:i in range(0, len(l:wins) - 2)
        execute 'noautocmd ' . l:wins[l:i] . 'wincmd w'
        execute 'vertical resize ' . l:each
    endfor
    if l:cur >= 1 && l:cur <= winnr('$')
        execute 'noautocmd ' . l:cur . 'wincmd w'
    endif
endfunction

function! s:TermSplitMerge() abort
    let l:wins = s:TermWins()
    " GIỮ cửa sổ TRÁI (sát panel), đóng các cửa sổ bên phải
    let l:keep    = l:wins[0]
    let l:keepbuf = winbufnr(l:keep)
    for l:w in reverse(copy(l:wins))
        if l:w == l:keep || winnr('$') <= 1
            continue
        endif
        execute 'noautocmd ' . l:w . 'wincmd w'
        silent! enew!
        if winnr('$') > 1
            silent! close
        endif
    endfor
    let s:term_last_buf = l:keepbuf
    let l:tw = s:TermWinNr()
    if l:tw != -1
        execute 'noautocmd ' . l:tw . 'wincmd w'
    endif
    call s:TermAreaFixHeights()
    call s:TermListRender()
    if l:tw != -1
        call s:TermWake(winbufnr(l:tw))
    endif
    call s:TermLog('split: gop ve 1 cua so')
endfunction

" Terminal MỚI (shell mới) — dùng cho `n` trong panel (`<F9>` đã bỏ từ v7.299)
" ── PANEL `q`: KILL HẾT TERMINAL + ẨN VÙNG (v7.276) ────────────────────────
" Trước đây (v7.275) `q` chỉ gọi `HaozTermToggle()` = ẨN vùng như `<C-P>`, job
" vẫn chạy nên "bấm `q` mà terminal không tắt" (bạn haozxje báo 2026-12-03).
" Giờ `q` = KILL thật: xoá buffer terminal (Vim dọn pty/job giùm) rồi đóng dải.
" Muốn ẩn mà GIỮ shell thì dùng `<C-P>`; `d` = đóng 1 terminal ở dòng đang đứng.
function! HaozTermCloseAll() abort
    " (v7.283) `q` = KILL ĐÚNG TERMINAL Ở DÒNG ĐANG CHỌN (y như `d`) và KHÔNG
    " ẩn panel/termList — bạn haozxje chốt 2026-12-03: "q thì kill terminal được
    " chọn thôi, không ẩn termlist đi".
    " Lịch sử: v7.275 `q` = ẩn cả vùng (job còn chạy); v7.276-7.281 `q` = kill
    " HẾT + ẩn dải; v7.282 = kill cả nhóm. Cả ba đều không đúng ý.
    call HaozTermListClose()
    call s:TermLog('panel q -> kill terminal o dong dang chon')
endfunction

" (v7.289) `n` trong panel (trước đây cả `<F9>`, đã bỏ từ v7.299): TẠO MỘT VÙNG TERMINAL MỚI.
" Thứ tự MỚI — dọn TRƯỚC, tạo shell SAU:
"   1. vùng đang ẩn thì hiện lại trước (giữ hành vi cũ);
"   2. nhớ bố cục nhóm đang hiện, tăng `s:term_gid`, đóng HẾT cửa sổ terminal
"      + panel của nhóm cũ (buffer/job vẫn sống nhờ `bufhidden=hide`);
"   3. `s:TermShowBuf(0, gid)` dựng dải + panel rồi chạy `:terminal ++curwin`
"      ĐÚNG MỘT LẦN trong cửa sổ vừa tạo.
" Trước v7.289 bước 3 làm ngược: shell mới được tạo trong cửa sổ terminal CŨ,
" rồi `s:TermGroupShow()` gọi `s:TermCloseAllWins()` đóng CHÍNH cửa sổ đó
" (`:enew!` + `:close`) rồi mới `:buffer` lại vào cửa sổ mới -> trên Vim 8.0
" (máy đích) gvim TREO ngay sau khi shell mới hiện ra (bạn haozxje báo 2026-12-04).
function! HaozTermNew() abort
    if !exists(':terminal')
        echo 'Vim nay khong co :terminal (can Vim >= 8.0.1795 co +terminal)'
        return
    endif
    call s:TermLog('new: bat dau (wins=' . winnr('$') . ' group=' . s:term_group . ')')
    " (v7.295) nhớ cỡ dải TRƯỚC khi dọn + dựng lại -> terminal mới cao đúng cỡ cũ
    call s:TermAreaCapture()

    " (1) vùng đang ẨN -> hiện lại trước, để bước sau luôn có cửa sổ terminal
    if s:TermWinNr() == -1
        let l:b = (s:term_last_buf > 0 && bufexists(s:term_last_buf))
            \ ? s:term_last_buf : s:TermFirstBuf()
        if l:b != -1
            call s:TermLog('new: hien lai vung terminal buf=' . l:b)
            call s:TermShowBuf(l:b)
        endif
        if s:TermWinNr() == -1
            " chưa có terminal nào sống -> shell ĐẦU TIÊN (nhóm 1)
            call HaozTermOpen()
            return
        endif
    endif

    " (2) nhớ bố cục nhóm đang hiện, dọn dải của nhóm đó, cấp số nhóm mới
    call s:TermSaveLayout()
    let s:term_gid += 1
    let l:gid = s:term_gid
    call s:TermLog('new: don dai, nhom moi=' . l:gid)
    call s:TermCloseAllWins()
    call s:TermListHide()
    let s:term_group    = l:gid
    let s:term_last_buf = -1

    " (3) dựng dải + panel với shell mới (mỗi :terminal chỉ tạo ĐÚNG MỘT lần)
    let l:nb = s:TermShowBuf(0, l:gid)
    call s:TermSaveLayout()
    call s:TermListRender()
    call s:TermLog('terminal moi buf=' . l:nb . ' nhom=' . l:gid
        \ . ' wins=' . winnr('$'))
endfunction

" (v7.299) BỎ BIND `<F9>` (bạn haozxje yêu cầu 2026-12-13): F9 không còn tạo
" terminal mới. Hàm `HaozTermNew()` vẫn còn — vào terminal bằng `n` trong panel
" termlist (`<C-P>` mở dải, `n` = nhóm mới + shell).

" ── SHELL GÕ `exit` -> DỌN DẢI TERMINAL (v7.268) ───────────────────────────
" Vim KHÔNG có event báo job của `:terminal` đã kết thúc (`TermClose` không
" tồn tại; `:terminal ++close` chỉ có từ 8.2 nên không dùng được trên máy
" đích), nên phải HỎI `term_getstatus()` định kỳ. Chỉ chạy khi đang hiện một
" cửa sổ terminal: ẩn cả vùng (`<C-P>`) là tick kế tiếp thấy không còn cửa sổ
" terminal -> tự dừng. Nhịp `g:haoz_term_exit_ms` (mặc định 500ms), mỗi nhịp
" chỉ 1 `term_getstatus` + 1 vòng `winnr('$')` -> rất nhẹ, không đụng NFS.
"   • Còn terminal KHÁC đang sống -> chỉ vẽ lại panel (dòng terminal vừa thoát
"     vẫn nằm đó, bấm được để xem scrollback).
"   • Terminal CUỐI vừa thoát -> đóng cửa sổ terminal + ẨN LUÔN panel termlist
"     (đúng yêu cầu: termlist không được nằm lại một mình), rồi về cửa sổ code.
"     `let g:haoz_term_exit_wipe = 0` nếu muốn GIỮ buffer để xem lại scrollback
"     bằng `<C-P>`; `let g:haoz_term_exit_autoclose = 0` để tắt hẳn tính năng.
let s:term_exit_timer = -1

function! s:TermJobDead(buf) abort
    if a:buf <= 0 || !bufexists(a:buf)
        return 0
    endif
    if getbufvar(a:buf, '&buftype') !=# 'terminal'
        return 0
    endif
    " (v7.277) HỎI JOB TRƯỚC — đây là chỗ hụt của bản cũ. Máy đích (Vim 8.x):
    " khi shell thoát, Vim GIỮ LẠI buffer `:terminal` nhưng buffer KHÔNG CÒN JOB;
    " `term_list()` không liệt kê nó nữa, còn `term_getstatus()`/`term_getjob()`
    " thì trả rỗng -> check cũ coi là "còn sống" nên panel giữ nguyên dòng của
    " terminal đã chết (bạn haozxje gửi chẩn đoán 2026-12-03: term_list() chỉ
    " còn 1 buffer mà panel vẫn 2 dòng). Buffer `:terminal` luôn có job khi sống
    " -> không còn job = ĐÃ CHẾT.
    if exists('*term_getjob')
        let l:job = term_getjob(a:buf)
        if type(l:job) != v:t_job
            return 1
        endif
        if exists('*job_status')
            return job_status(l:job) ==# 'dead'
        endif
    endif
    " Vim không có `term_getjob()` (rất cũ) -> đành tin `term_getstatus()`
    if !exists('*term_getstatus')
        return 0
    endif
    let l:st = ''
    try
        let l:st = term_getstatus(a:buf)
    catch
        let l:st = ''
    endtry
    return l:st =~# 'finished'
endfunction

function! s:TermExitWatch() abort
    if !get(g:, 'haoz_term_exit_autoclose', 1)
        return
    endif
    if s:term_exit_timer != -1
        return
    endif
    let s:term_exit_timer = timer_start(
        \ get(g:, 'haoz_term_exit_ms', 500), {-> s:TermExitTick()})
endfunction

" (v7.276) ĐỒNG BỘ vùng terminal với trạng thái THẬT của các buffer — chạy mỗi
" `g:haoz_term_exit_ms` (500ms) khi vùng đang hiện. KHÔNG tin vào event của Vim
" nữa: máy đích (Vim 8.x) có thể chỉ đóng cửa sổ mà không xoá buffer, không bắn
" `BufWipeout`, thậm chí giữ nguyên cả cửa sổ terminal -> panel không được vẽ
" lại ("gõ exit mà termlist không đổi" — bạn haozxje báo 2026-12-03).
"   • buffer terminal đã chết mà Vim không xoá -> xoá giùm (tôn trọng
"     `g:haoz_term_exit_wipe`);
"   • cửa sổ terminal có job đã chết           -> đóng giùm (Vim 8.x không tự
"     đóng), dải có thể có 2 cửa sổ - panel `s`;
"   • panel còn mà dải mất hết cửa sổ terminal -> dựng lại quanh terminal còn
"     sống; không còn terminal nào sống thì ẩn panel + về cửa sổ code;
"   • danh sách / terminal đang hiện thay đổi  -> vẽ lại panel; KHÔNG đổi thì
"     không vẽ (đỡ nháy panel mỗi 500ms).
function! s:TermSync() abort
    if s:TermListWin() == -1 && s:TermWinNr() == -1
        return 0                       " vùng đang ẩn: không có gì để canh
    endif
    " 1) xoá buffer terminal đã chết mà Vim bỏ lại (chỉ buffer KHÔNG hiện ở cửa
    "    sổ nào — buffer đang hiện thì để bước 2 đóng cửa sổ trước)
    if get(g:, 'haoz_term_exit_wipe', 1)
        for l:b in s:TermBufs()
            if s:TermJobDead(l:b) && bufwinnr(l:b) == -1 && bufexists(l:b)
                silent! execute 'bwipeout! ' . l:b
                if get(s:, 'term_last_buf', -1) == l:b
                    let s:term_last_buf = -1
                endif
            endif
        endfor
    endif
    " 2) đóng cửa sổ terminal có job đã chết
    for l:w in s:TermWins()
        if !s:TermJobDead(winbufnr(l:w))
            continue
        endif
        execute 'noautocmd ' . l:w . 'wincmd w'
        silent! enew!
        if winnr('$') > 1
            silent! close
        endif
    endfor
    " 3) dải mất hết cửa sổ terminal
    if s:TermWinNr() == -1
        if s:TermListWin() == -1
            return 0                   " cả vùng đã đi hết
        endif
        " (v7.282) ưu tiên terminal còn sống của NHÓM ĐANG HIỆN; nhóm đó hết
        " terminal thì nhảy sang nhóm còn sống đầu tiên
        let l:pick = s:TermFirstAlive()
        if l:pick == -1
            call s:TermListHide()
            silent! call WinListRefreshAllTabs()
            call s:TermFocusCode()
            return 1
        endif
        let s:term_group = s:TermGroup(l:pick)
        let s:term_last_buf = l:pick
        call s:TermAreaRebuild(l:pick)
        return 1
    endif
    " 4) vẽ lại panel khi danh sách terminal / nhóm / terminal đang hiện đổi
    if s:TermSig() !=# get(s:, 'term_sig', '')
        call s:TermListRender()
        return 1
    endif
    return 0
endfunction

" (v7.282) Buffer terminal còn sống đầu tiên: ưu tiên NHÓM ĐANG HIỆN, hết thì
" các nhóm khác theo thứ tự tăng dần. -1 = không còn terminal nào sống.
function! s:TermFirstAlive() abort
    for l:g in [s:term_group] + s:TermGroups()
        for l:b in s:TermGroupBufs(l:g)
            if !s:TermJobDead(l:b)
                return l:b
            endif
        endfor
    endfor
    return -1
endfunction

" "Dấu vân tay" của vùng terminal: panel chỉ vẽ lại khi cái này đổi
function! s:TermSig() abort
    return string(s:TermGroups()) . '|' . s:term_group . '|'
        \ . string(s:TermBufs()) . '|' . s:TermActiveBuf()
endfunction

function! s:TermExitTick(...) abort
    let s:term_exit_timer = -1
    call s:TermSync()
    " còn vùng (panel hoặc cửa sổ terminal) thì canh tiếp; ẩn hết thì thôi
    " (comment KHÔNG được đứng sau `return`: `:return` nhận biểu thức nên `"`
    " bị hiểu là MỞ CHUỖI -> E114)
    if s:TermListWin() != -1 || s:TermWinNr() != -1
        call s:TermExitWatch()
    endif
endfunction

function! s:TermAfterExit(buf) abort
    " còn terminal khác đang chạy -> không đóng gì, chỉ cập nhật panel
    for l:b in s:TermBufs()
        if l:b != a:buf && !s:TermJobDead(l:b)
            " (v7.276) Vim 8.x KHÔNG xoá buffer khi shell thoát -> buffer đã
            " chết vẫn nằm trong `s:TermBufs()` nên panel vẫn in dòng của nó
            " ("gõ exit mà termlist không đổi"). Xoá giùm trước khi vẽ lại.
            if bufexists(a:buf) && get(g:, 'haoz_term_exit_wipe', 1)
                silent! execute 'bwipeout! ' . a:buf
            endif
            " cửa sổ terminal đã mất -> phải dựng lại CẢ VÙNG, không thì panel
            " nằm lại một mình thành dải ngang sai vùng
            if s:TermWinNr() == -1
                call s:TermAreaRebuild(l:b)
            else
                call s:TermListRender()
            endif
            call s:TermExitWatch()
            return
        endif
    endfor

    " terminal CUỐI: dọn y như `HaozTermListClose()` đóng terminal cuối
    let l:tw = s:TermWinNr()
    if l:tw != -1
        execute 'noautocmd ' . l:tw . 'wincmd w'
        silent! enew!
        " `winnr('$') == 1` thì KHÔNG đóng được cửa sổ duy nhất (E444)
        if winnr('$') > 1
            silent! close
        endif
    endif
    call s:TermListHide()
    if s:term_last_buf == a:buf
        let s:term_last_buf = -1
    endif
    if get(g:, 'haoz_term_exit_wipe', 1)
        silent! execute 'bwipeout! ' . a:buf
    endif
    silent! call WinListRefreshAllTabs()

    " về cửa sổ CODE (giống đường đóng terminal bằng tay)
    let l:back   = -1
    let l:last   = get(g:winlist_last_active, tabpagenr(), -1)
    if l:last > 0 && getbufvar(l:last, '&buftype') ==# ''
        let l:back = bufwinnr(l:last)
    endif
    if l:back == -1
        for l:i in range(1, winnr('$'))
            let l:bn = winbufnr(l:i)
            if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
                \ && getbufvar(l:bn, '&buftype') ==# ''
                let l:back = l:i
                break
            endif
        endfor
    endif
    if l:back != -1
        execute 'noautocmd ' . l:back . 'wincmd w'
    endif
    call s:TermLog('shell thoat -> don dai terminal')
endfunction

" ── SHELL GÕ `exit`: VIM TỰ ĐÓNG CỬA SỔ, PANEL TERMLIST PHẢI ĐI THEO (v7.272) ─
" Trên CẢ Vim 8.0 (máy đích) lẫn Vim 9.x, khi shell của `:terminal` kết thúc thì
" CHÍNH VIM đóng cửa sổ terminal + xoá buffer (`WinClosed` + `BufWipeout`) TRƯỚC
" nhịp poll `g:haoz_term_exit_ms` (500ms) của `s:TermExitWatch()` -> phần lớn
" trường hợp `s:TermAfterExit()` KHÔNG bao giờ chạy, nên panel `__TermList__`
" nằm lại một mình thành cột lẻ (bạn haozxje báo 2026-12-03). Đường poll ở trên
" vẫn giữ (Vim nào không tự đóng cửa sổ thì nó lo); ở đây bắt thêm bằng chính
" event của Vim rồi đợi 30ms cho layout ổn định:
"   • còn cửa sổ terminal         -> KHÔNG phải "shell thoát" (đổi buffer,
"                                    ẩn/hiện `<C-P>`) -> không đụng gì;
"   • không còn panel termlist    -> không có gì để dọn;
"   • còn terminal KHÁC đang sống -> dựng lại terminal đó trong dải, giữ panel
"                                    (nếu không thì panel cũng thành cột lẻ);
"   • terminal CUỐI cùng          -> ẩn panel termlist + về cửa sổ code.
let s:term_gone_timer = -1

function! s:TermFocusCode() abort
    let l:back = -1
    let l:last = get(g:winlist_last_active, tabpagenr(), -1)
    if l:last > 0 && getbufvar(l:last, '&buftype') ==# ''
        let l:back = bufwinnr(l:last)
    endif
    if l:back == -1
        for l:i in range(1, winnr('$'))
            let l:bn = winbufnr(l:i)
            if !WinListIsWinList(l:bn) && !WinListIsNERDTree(l:bn)
                \ && getbufvar(l:bn, '&buftype') ==# ''
                let l:back = l:i
                break
            endif
        endfor
    endif
    if l:back != -1
        execute 'noautocmd ' . l:back . 'wincmd w'
    endif
endfunction

function! s:TermGoneSoon(abuf) abort
    if s:term_gone_timer != -1
        call timer_stop(s:term_gone_timer)
    endif
    let s:term_gone_timer = timer_start(30, {-> s:TermGoneCheck(a:abuf)})
endfunction

" (v7.276) DỰNG LẠI TOÀN BỘ vùng terminal quanh một terminal còn sống. LÝ DO:
" khi Vim tự đóng cửa sổ terminal, panel `__TermList__` (đặt `winfixwidth`) là
" cửa sổ DUY NHẤT còn lại của dải nên bị GIÃN hết bề ngang; `s:TermShowBuf()`
" sau đó tạo cửa sổ terminal mới bằng `botright split` từ cửa sổ code -> dải
" mới nằm DƯỚI cái dải panel đã giãn, và `s:TermListAttach()` thấy panel vẫn
" còn nên KHÔNG dựng lại -> panel thành dải ngang sai vùng (bạn haozxje báo
" 2026-12-03, tái hiện được: panel w=80 ngay trên terminal w=80). Bỏ panel cũ
" đi trước (`s:TermListHide()` làm dải cũ biến mất hẳn) rồi để `s:TermShowBuf()`
" dựng band + panel mới đúng chỗ.
function! s:TermAreaRebuild(buf) abort
    call s:TermListHide()
    call s:TermShowBuf(a:buf)
endfunction

" `a:abuf` = buffer terminal vừa bị Vim đóng/xoá; `-1` = KHÔNG biết buffer nào
" (đường poll `s:TermExitTick()` thấy dải không còn cửa sổ terminal) -> khi đó
" hàm tự soi trạng thái hiện tại.
function! s:TermGoneCheck(abuf) abort
    let s:term_gone_timer = -1
    if a:abuf > 0 && !bufexists(a:abuf) && get(s:, 'term_last_buf', -1) == a:abuf
        let s:term_last_buf = -1
    endif
    " (v7.276) Vim 8.x chỉ ĐÓNG CỬA SỔ mà không xoá buffer -> buffer terminal đã
    " chết vẫn nằm trong `s:TermBufs()` nên panel vẫn in dòng của nó ("gõ exit
    " mà termlist không đổi" — bạn haozxje báo 2026-12-03). Xoá giùm, nhưng CHỈ
    " khi job ĐÃ CHẾT: event `BufHidden` cũng bắn khi đổi terminal trong cùng
    " cửa sổ bằng `<CR>`, lúc đó job còn sống, xoá là mất shell.
    if a:abuf > 0 && bufexists(a:abuf) && get(g:, 'haoz_term_exit_wipe', 1)
        \ && s:TermJobDead(a:abuf)
        silent! execute 'bwipeout! ' . a:abuf
        if get(s:, 'term_last_buf', -1) == a:abuf
            let s:term_last_buf = -1
        endif
    endif
    if s:TermListWin() == -1
        return
    endif
    " (v7.276) vùng đang SPLIT 2 cửa sổ (panel `s`) -> shell ở một cửa sổ thoát
    " thì cửa sổ kia vẫn còn, bề ngang Vim tự chia lại: chỉ cần vẽ lại panel cho
    " rơi dòng vừa chết, KHÔNG dựng lại vùng.
    if s:TermWinNr() != -1
        call s:TermListRender()
        return
    endif
    for l:b in s:TermBufs()
        if l:b == a:abuf | continue | endif
        if !bufexists(l:b) || getbufvar(l:b, '&buftype') !=# 'terminal' | continue | endif
        if !s:TermJobDead(l:b)
            call s:TermAreaRebuild(l:b)
            return
        endif
    endfor
    call s:TermListHide()
    silent! call WinListRefreshAllTabs()
    call s:TermFocusCode()
endfunction

augroup HaozTermGone
    autocmd!
    autocmd BufWipeout,BufDelete,BufHidden *
        \ if getbufvar(str2nr(expand('<abuf>')), '&buftype') ==# 'terminal'
        \ | call s:TermGoneSoon(str2nr(expand('<abuf>'))) | endif
augroup END

" CON TRỎ TỰ RỜI PANEL TERMLIST — MẶC ĐỊNH TẮT từ v7.288.
" (v7.254…7.287: vào panel termlist bằng chuột rồi không làm gì thì sau
"  `g:termlist_refocus_ms` = 2000ms con trỏ tự nhảy về cửa sổ terminal + bật
"  Terminal-Job. Bạn haozxje yêu cầu BỎ 2026-12-04: đứng ở panel để đọc/soi
"  danh sách thì bị đá sang terminal, không kịp bấm phím nào.)
" Công tắc `g:termlist_refocus` mặc định 0 = KHÔNG tự nhảy -> con trỏ nằm yên
" trong panel cho tới khi bạn tự đổi cửa sổ. BẬT LẠI: `let g:termlist_refocus = 1`
" (đặt trước khi source, vd dòng đầu ~/.gvimrc); đổi thời gian chờ thì đặt
" thêm `g:termlist_refocus_ms`. Hai hàm dưới giữ nguyên, chỉ thoát ngay khi tắt.
let g:termlist_refocus = get(g:, 'termlist_refocus', 0)
let s:tlist_refocus_timer = -1

function! s:TermListRefocusSoon() abort
    if !get(g:, 'termlist_refocus', 0)
        return
    endif
    if s:tlist_refocus_timer != -1
        call timer_stop(s:tlist_refocus_timer)
    endif
    let s:tlist_refocus_timer = timer_start(
        \ get(g:, 'termlist_refocus_ms', 2000), {-> s:TermListRefocusTick()})
endfunction

function! s:TermListRefocusTick(...) abort
    let s:tlist_refocus_timer = -1
    " timer đã hẹn TRƯỚC khi công tắc bị tắt -> bỏ luôn, không nhảy.
    if !get(g:, 'termlist_refocus', 0)
        return
    endif
    if &filetype !=# 'termList'
        return
    endif
    " đang Insert/Visual/Select/Terminal/command-line (vd `r` đổi tên đang hỏi)
    " thì để yên
    if mode() =~# '^[iRvVsSt!c]'
        return
    endif
    let l:tw = s:TermWinNr()
    if l:tw != -1
        execute 'noautocmd ' . l:tw . 'wincmd w'
        call s:TermWake(winbufnr(l:tw))
        return
    endif
    let l:aw = s:TermAnchorWin()
    if l:aw != -1
        execute 'noautocmd ' . l:aw . 'wincmd w'
    endif
endfunction

" ── CANH VÙNG TERMINAL NGAY KHI LAYOUT ĐỔI (v7.277) ────────────────────────
" `s:TermSync()` chạy theo nhịp `g:haoz_term_exit_ms` (500ms), nhưng có máy
" timer không chạy như mong đợi -> panel termlist đứng im dù shell đã thoát.
" Khi Vim đóng cửa sổ terminal thì focus nhảy sang cửa sổ khác => CÓ `WinEnter`,
" nên bám luôn vào event đó (rẻ, và không phụ thuộc timer). Debounce 30ms để
" đổi cửa sổ liên tục chỉ chạy 1 lần.
let s:term_sync_timer = -1

function! s:TermSyncSoon() abort
    if s:term_sync_timer != -1
        return
    endif
    let s:term_sync_timer = timer_start(30, {-> s:TermSyncTick()})
endfunction

function! s:TermSyncTick(...) abort
    let s:term_sync_timer = -1
    call s:TermSync()
endfunction

augroup HaozTermList
    autocmd!
    " (v7.277) Canh lại vùng terminal NGAY khi layout đổi: Vim đóng cửa sổ
    " terminal -> focus nhảy sang cửa sổ khác -> có `WinEnter`. Nhờ vậy không
    " phụ thuộc nhịp timer `g:haoz_term_exit_ms`.
    autocmd WinEnter * silent! call s:TermSyncSoon()
    " (v7.288) `s:TermListRefocusSoon()` tự thoát NGAY khi `g:termlist_refocus`
    " = 0 (mặc định) -> không hẹn timer nào, con trỏ nằm yên trong panel.
    " Bật lại việc tự nhảy về terminal: `let g:termlist_refocus = 1`.
    autocmd WinEnter * if &filetype ==# 'termList'
        \ | silent! call s:TermListSLFocus(1)
        \ | silent! call s:TermListRender()
        \ | silent! call s:TermListRefocusSoon()
        \ | endif
    autocmd WinLeave * if &filetype ==# 'termList'
        \ | silent! call s:TermListSLFocus(0)
        \ | endif
    " (v7.295) RỜI cửa sổ terminal hoặc panel = CHỐT CỠ DẢI: kéo vạch chia xong
    " bấm sang cửa sổ khác là số đo được nhớ, nên các thao tác trong panel về sau
    " KHÔNG kéo cửa sổ về 1/4 màn hình nữa (`s:TermAreaCapture()`). Đo rất rẻ
    " (`winheight`/`winwidth`), KHÔNG đổi layout nên không sinh vòng lặp event.
    autocmd WinLeave * if &buftype ==# 'terminal' || &filetype ==# 'termList'
        \ | silent! call s:TermAreaCapture()
        \ | endif
    autocmd BufEnter * if &buftype ==# 'terminal'
        \ | let s:term_last_buf = bufnr('%')
        \ | silent! call s:TermListRender()
        \ | endif
    " statusline đổi màu theo FOCUS (như WinList): panel đang focus -> chữ HỒNG
    " SAKURA `#ffb7c5` trên nền `#001933`, không focus -> xám `#6c6c6c` trên
    " `#1c1c1c`. Cửa sổ TERMINAL thì Vim tự lo bằng `StatusLineTerm` /
    " `StatusLineTermNC` (xem `s:StatusLineColors()`), không cần autocmd.
augroup END
