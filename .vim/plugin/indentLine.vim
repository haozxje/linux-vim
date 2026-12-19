" Script Name: indentLine.vim
" Author:      Yggdroot <archofortune@gmail.com>
"
" Description: To show the indention levels with thin vertical lines

scriptencoding utf-8

if !has("conceal")
    echoerr "conceal is invalid. To use the plugin, please enable the conceal"
    finish
endif

if exists("g:indentLine_loaded")
    finish
endif
let g:indentLine_loaded = 1

let g:indentLine_newVersion = get(g:,'indentLine_newVersion',v:version > 704 || v:version == 704 && has("patch792"))

let g:indentLine_char = get(g:, 'indentLine_char', (&encoding ==# "utf-8" && &term isnot# "linux" ? '│' : '|'))
let g:indentLine_char_list = get(g:, 'indentLine_char_list', [])
let g:indentLine_first_char = get(g:, 'indentLine_first_char', (&encoding ==# "utf-8" && &term isnot# "linux" ? '¦' : '|'))
let g:indentLine_indentLevel = get(g:, 'indentLine_indentLevel', 20)
let g:indentLine_enabled = get(g:, 'indentLine_enabled', 1)
let g:indentLine_fileType = get(g:, 'indentLine_fileType', [])
let g:indentLine_fileTypeExclude = get(g:, 'indentLine_fileTypeExclude', ['leaderf'])
let g:indentLine_bufNameExclude = get(g:, 'indentLine_bufNameExclude', [])
let g:indentLine_bufTypeExclude = get(g:, 'indentLine_bufTypeExclude', [])
let g:indentLine_showFirstIndentLevel = get(g:, 'indentLine_showFirstIndentLevel', 0)
let g:indentLine_maxLines = get(g:, 'indentLine_maxLines', 3000)
let g:indentLine_setColors = get(g:, 'indentLine_setColors', 1)
let g:indentLine_setConceal = get(g:, 'indentLine_setConceal', 1)
let g:indentLine_defaultGroup = get(g:, 'indentLine_defaultGroup', "")
let g:indentLine_faster = get(g:, 'indentLine_faster', 0)
let g:indentLine_leadingSpaceChar = get(g:, 'indentLine_leadingSpaceChar', (&encoding ==# "utf-8" && &term isnot# "linux" ? '˰' : '.'))
let g:indentLine_leadingSpaceEnabled = get(g:, 'indentLine_leadingSpaceEnabled', 0)
let g:indentLine_highlight_active = get(g:, 'indentLine_highlight_active', 0)
let g:indentLine_active_char = get(g:, 'indentLine_active_char', '│')
let g:indentLine_active_fallback_char = get(g:, 'indentLine_active_fallback_char', '│')
let g:indentLine_active_color = get(g:, 'indentLine_active_color', ['#2f5d87', 24])
let g:indentLine_active_delay = get(g:, 'indentLine_active_delay', 30)
let g:indentLine_active_max_scan = get(g:, 'indentLine_active_max_scan', 300)
let g:indentLine_mysyntaxfile = fnamemodify(expand("<sfile>"), ":p:h:h")."/syntax/indentLine.vim"

"{{{1 function! s:InitColor()
function! s:InitColor()
    if !g:indentLine_setColors
        return
    endif

    let default_term_bg = "NONE"
    let default_gui_bg  = "NONE"
    if &background ==# "light"
        let default_term_fg = 249
        let default_gui_fg = "Grey70"
    else
        let default_term_fg = 239
        let default_gui_fg = "Grey30"
    endif

    if g:indentLine_defaultGroup != ""
        let default_id = synIDtrans(hlID(g:indentLine_defaultGroup))
        let default_term_fg = synIDattr(default_id, "fg", "cterm") == "" ? default_term_fg :  synIDattr(default_id, "fg", "cterm")
        let default_term_bg = synIDattr(default_id, "bg", "cterm") == "" ? default_term_bg :  synIDattr(default_id, "bg", "cterm")
        let default_gui_fg = synIDattr(default_id, "fg", "gui") == "" ? default_gui_fg :  synIDattr(default_id, "fg", "gui")
        let default_gui_bg = synIDattr(default_id, "bg", "gui") == "" ? default_gui_bg :  synIDattr(default_id, "bg", "gui")
    endif

    if !exists("g:indentLine_color_term")
        let term_color = default_term_fg
    else
        let term_color = g:indentLine_color_term
    endif

    if !exists("g:indentLine_bgcolor_term")
        let term_bgcolor = default_term_bg
    else
        let term_bgcolor = g:indentLine_bgcolor_term
    endif

    if !exists("g:indentLine_color_gui")
        let gui_color = default_gui_fg
    else
        let gui_color = g:indentLine_color_gui
    endif

    if !exists("g:indentLine_bgcolor_gui")
        let gui_bgcolor = default_gui_bg
    else
        let gui_bgcolor = g:indentLine_bgcolor_gui
    endif

    execute "highlight Conceal cterm=NONE ctermfg=" . term_color . " ctermbg=" . term_bgcolor
    execute "highlight Conceal gui=NONE guifg=" . gui_color .  " guibg=" . gui_bgcolor
    let l:ac = g:indentLine_active_color
    let l:agui = type(l:ac) == type([]) ? get(l:ac, 0, '#2f5d87') : l:ac
    let l:act  = type(l:ac) == type([]) ? get(l:ac, 1, 24) : 24
    execute printf('highlight IndentLineActive guifg=%s ctermfg=%s guibg=NONE ctermbg=NONE gui=NONE cterm=NONE',
        \ l:agui, l:act)
    " (v7.350) FALLBACK khi không có popup: tô nền ô space thành 1 ô xanh đặc.
    execute printf('highlight IndentLineActiveBar guifg=%s guibg=%s ctermfg=%s ctermbg=%s gui=NONE cterm=NONE term=NONE',
        \ l:agui, l:agui, l:act, l:act)

    if &term ==# "linux"
        if &background ==# "light"
            let tty_color = exists("g:indentLine_color_tty_light") ? g:indentLine_color_tty_light : 4
        else
            let tty_color = exists("g:indentLine_color_tty_dark") ? g:indentLine_color_tty_dark : 2
        endif
        execute "highlight Conceal cterm=bold ctermfg=" . tty_color .  " ctermbg=NONE"
    endif
endfunction

"{{{1 function! s:SetConcealOption()
function! s:SetConcealOption()
    if !g:indentLine_setConceal
        return
    endif
    if !(exists("b:indentLine_ConcealOptionSet") && b:indentLine_ConcealOptionSet)
        let b:indentLine_ConcealOptionSet = 1
        let b:indentLine_original_concealcursor = &l:concealcursor
        let b:indentLine_original_conceallevel = &l:conceallevel
        " (v7.331) thêm 'v' (visual): nếu thiếu, vào Visual mode Vim bỏ conceal
        " trên dòng con trỏ -> ô space 0-width của active guide lộ ra thành
        " space thật (+1 ô) trong lúc virtual text vẫn còn -> dòng bị giật
        " sang phải 1 ô (~30ms) mỗi lần bôi đen. Giữ conceal cả trong Visual.
        let &l:concealcursor = exists("g:indentLine_concealcursor") ? g:indentLine_concealcursor : "invc"
        let &l:conceallevel = exists("g:indentLine_conceallevel") ? g:indentLine_conceallevel : "2"
    endif
endfunction

"{{{1 function! s:ResetConcealOption()
function! s:ResetConcealOption()
    if exists("b:indentLine_ConcealOptionSet") && b:indentLine_ConcealOptionSet
        if exists("b:indentLine_original_concealcursor")
            let &l:concealcursor = b:indentLine_original_concealcursor
        endif
        if exists("b:indentLine_original_conceallevel")
            let &l:conceallevel = b:indentLine_original_conceallevel
        endif
        let b:indentLine_ConcealOptionSet = 0
    endif
endfunction

"{{{1 function! s:DisableOnDiff()
function! s:DisableOnDiff()
    if &diff
        call s:IndentLinesDisable()
        call s:LeadingSpaceDisable()
    endif
endfunction

"{{{1 function! s:VimEnter()
function! s:VimEnter()
    let init_winnr = winnr()
    noautocmd windo call s:DisableOnDiff()
    noautocmd exec init_winnr . "wincmd w"
endfunction

"{{{1 function! s:ToggleOnDiff()
function! s:ToggleOnDiff()
    if &diff
        call s:IndentLinesDisable()
        call s:LeadingSpaceDisable()
    else
        call s:Setup()
    endif
endfunction

"{{{1 function! s:IndentLinesEnable()
function! s:IndentLinesEnable()
    let l:space = get(g:, 'indentLine_indentSpace', &l:shiftwidth == 0 ? &l:tabstop : &l:shiftwidth)
    let s:indentSpace = l:space
    let w:indentLine_space = l:space
    if g:indentLine_newVersion
        if exists("b:indentLine_enabled") && b:indentLine_enabled == 0
            return
        endif

        if !exists("w:indentLine_indentLineId")
            let w:indentLine_indentLineId = []
        endif

        call s:SetConcealOption()

        if g:indentLine_showFirstIndentLevel
            call add(w:indentLine_indentLineId, matchadd('Conceal', '^ ', 0, -1, {'conceal': g:indentLine_first_char}))
        endif

        let l:colpat = &l:expandtab ? 'c' : 'v'
        let n = len(g:indentLine_char_list)
        let level = 0
        if l:colpat ==# 'c' && n == 0 && l:space >= 2
            " (v7.332) VẠCH NỀN THEO PHẦN DƯ ĐẦU DÒNG: nhiều người viết thêm 1..sw-1
            " space trước cả block (vd. sw=4: block bắt đầu cột 2/3 -> các mức
            " 6,10 hoặc 7,11...). Một regex duy nhất vẽ vạch ở các ô space mà sau
            " nó còn số space ≡ sw-1 (mod sw) và trước nó có >=sw space — tức
            " lưới vạch tính từ CUỐI phần thụt, tự bỏ phần dư đầu dòng của từng
            " dòng. Không dùng được cho g:indentLine_char_list (nhiều ký tự theo
            " cấp) hay buffer dùng tab -> giữ vòng lặp cũ bên dưới.
            let l:pat = '\%(^\s\{' . l:space . ',\}\)\@<= \ze\s\{'
                \ . (l:space - 1) . '\}\%(\s\{' . l:space . '\}\)*\%([^ \t]\|$\)'
            call add(w:indentLine_indentLineId,
                \ matchadd('Conceal', l:pat, 0, -1, {'conceal': g:indentLine_char}))
        else
            for i in range(l:space+1, l:space * g:indentLine_indentLevel + 1, l:space)
                if n > 0
                    let char = g:indentLine_char_list[level % n]
                    let level += 1
                else
                    let char = g:indentLine_char
                endif
                call add(w:indentLine_indentLineId, matchadd('Conceal', '^\s\+\zs\%'.i.l:colpat.' ', 0, -1, {'conceal': char}))
            endfor
        endif
        call s:ActiveSchedule()

        return
    endif

    if exists("b:indentLine_enabled") && b:indentLine_enabled
        return
    else
        let b:indentLine_enabled = 1
    endif

    call s:SetConcealOption()

    let g:mysyntaxfile = g:indentLine_mysyntaxfile

    if g:indentLine_showFirstIndentLevel
        execute 'syntax match IndentLine /^ / containedin=ALL conceal cchar=' . g:indentLine_first_char
    endif

    if g:indentLine_faster
        execute 'syntax match IndentLineSpace /^\s\+/ containedin=ALL contains=IndentLine'
        execute 'syntax match IndentLine / \{'.(s:indentSpace-1).'}\zs / contained conceal cchar=' . g:indentLine_char
        execute 'syntax match IndentLine /\t\zs / contained conceal cchar=' . g:indentLine_char
    else
        let pattern = line('$') < g:indentLine_maxLines ? 'v' : 'c'
        for i in range(s:indentSpace+1, s:indentSpace * s:indentLine_indentLevel + 1, s:indentSpace)
            execute 'syntax match IndentLine /\%(^\s\+\)\@<=\%'.i.pattern.' / containedin=ALL conceal cchar=' . g:indentLine_char
        endfor
    endif
endfunction

"{{{1 function! s:IndentLinesDisable()
function! s:IndentLinesDisable()
    if g:indentLine_newVersion
        if exists("w:indentLine_indentLineId") && ! empty(w:indentLine_indentLineId)
            for id in w:indentLine_indentLineId
                try
                    call matchdelete(id)
                catch /^Vim\%((\a\+)\)\=:E80[23]/
                endtry
            endfor
            let w:indentLine_indentLineId = []
        endif
        unlet! w:indentLine_space

        call s:ActiveClear()
        call s:ResetConcealOption()
        return
    endif

    let b:indentLine_enabled = 0
    try
        syntax clear IndentLine
        syntax clear IndentLineSpace
    catch /^Vim\%((\a\+)\)\=:E28/	" catch error E28
    endtry
endfunction

"{{{1 function! s:IndentLinesToggle()
function! s:IndentLinesToggle()
    if g:indentLine_newVersion
        if exists("w:indentLine_indentLineId") && ! empty(w:indentLine_indentLineId)
            let b:indentLine_enabled = 0
            call s:IndentLinesDisable()
        else
            let b:indentLine_enabled = 1
            call s:IndentLinesEnable()
        endif

        return
    endif

    if exists("b:indentLine_enabled") && b:indentLine_enabled
        call s:IndentLinesDisable()
    else
        call s:IndentLinesEnable()
    endif
endfunction

"{{{1 function! s:ResetWidth(...)
function! s:ResetWidth(...)
    if 0 < a:0
        noautocmd let &l:shiftwidth = a:1
    endif

    let b:indentLine_enabled = 1
    call s:IndentLinesDisable()
    call s:IndentLinesEnable()
endfunction

"{{{1 function! s:AutoResetWidth()
function! s:AutoResetWidth()

    let l:enable = get(
                    \ b:,
                    \ 'indentLine_enabled',
                    \ g:indentLine_enabled ? s:Filter() : 0
                    \)

    let g:indentLine_autoResetWidth = get(g:, 'indentLine_autoResetWidth', 1)

    if l:enable != 1 || g:indentLine_autoResetWidth != 1
        return
    endif

    let b:indentLine_enabled = l:enable
    call s:IndentLinesDisable()
    call s:IndentLinesEnable()
endfunction

"{{{1 function! s:Filter()
function! s:Filter()
    if index(g:indentLine_fileTypeExclude, &filetype) != -1
        return 0
    endif

    if index(g:indentLine_bufTypeExclude, &buftype) != -1
        return 0
    endif

    if len(g:indentLine_fileType) != 0 && index(g:indentLine_fileType, &filetype) == -1
        return 0
    endif

    for name in g:indentLine_bufNameExclude
        if matchstr(bufname(''), name) == bufname('')
            return 0
        endif
    endfor

    return 1
endfunction

"{{{1 function! s:Disable()
function! s:Disable()
    if s:Filter() == 0
        call s:IndentLinesDisable()
        call s:LeadingSpaceDisable()
    endif
endfunction

"{{{1 function! s:Setup()
function! s:Setup()
    if &filetype ==# ""
        call s:InitColor()
    endif

    if s:Filter() && g:indentLine_enabled || exists("b:indentLine_enabled") && b:indentLine_enabled
        call s:IndentLinesEnable()
    endif

    if s:Filter() && g:indentLine_leadingSpaceEnabled || exists("b:indentLine_leadingSpaceEnabled") && b:indentLine_leadingSpaceEnabled
        call s:LeadingSpaceEnable()
    endif
endfunction

"{{{1 function! s:LeadingSpaceEnable()
function! s:LeadingSpaceEnable()
    if g:indentLine_newVersion
        if exists("b:indentLine_leadingSpaceEnabled") && b:indentLine_leadingSpaceEnabled == 0
            return
        endif

        if !exists("w:indentLine_leadingSpaceId")
            let w:indentLine_leadingSpaceId = []
        endif

        call s:SetConcealOption()

        call add(w:indentLine_leadingSpaceId, matchadd('Conceal', '\%(^\s*\)\@<= ', 0, -1, {'conceal': g:indentLine_leadingSpaceChar}))

        if exists("w:indentLine_indentLineId") && ! empty(w:indentLine_indentLineId)
            call s:ResetWidth()
        endif

        return
    endif

    if g:indentLine_faster
        echoerr 'LeadingSpace can not be shown when g:indentLine_faster == 1'
        return
    endif
    let g:mysyntaxfile = g:indentLine_mysyntaxfile
    let b:indentLine_leadingSpaceEnabled = 1
    call s:SetConcealOption()
    execute 'syntax match IndentLineLeadingSpace /\%(^\s*\)\@<= / containedin=ALLBUT,IndentLine conceal cchar=' . g:indentLine_leadingSpaceChar
endfunction

"{{{1 function! s:LeadingSpaceDisable()
function! s:LeadingSpaceDisable()
    if g:indentLine_newVersion
        if exists("w:indentLine_leadingSpaceId") && ! empty(w:indentLine_leadingSpaceId)
            for id in w:indentLine_leadingSpaceId
                try
                    call matchdelete(id)
                catch /^Vim\%((\a\+)\)\=:E80[23]/
                endtry
            endfor
            let w:indentLine_leadingSpaceId = []
        endif

        return
    endif

    let b:indentLine_leadingSpaceEnabled = 0
    try
        syntax clear IndentLineLeadingSpace
    catch /^Vim\%((\a\+)\)\=:E28/   " catch error E28
    endtry
endfunction

"{{{1 function! s:LeadingSpaceToggle()
function! s:LeadingSpaceToggle()
    if g:indentLine_newVersion
        if exists("w:indentLine_leadingSpaceId") && ! empty(w:indentLine_leadingSpaceId)
            let b:indentLine_leadingSpaceEnabled = 0
            call s:LeadingSpaceDisable()
        else
            let b:indentLine_leadingSpaceEnabled = 1
            call s:LeadingSpaceEnable()
        endif

        return
    endif

    if exists("b:indentLine_leadingSpaceEnabled") && b:indentLine_leadingSpaceEnabled
        call s:LeadingSpaceDisable()
    else
        call s:LeadingSpaceEnable()
    endif
endfunction

"{{{1 Active indent guide — POPUP 1 Ô MỎNG MÀU XANH + FALLBACK Ô XANH ĐẶC (v7.350)
" Lịch sử: v7.315-7.348 vẽ active bằng conceal cchar rỗng (0 width) + virtual
" text -> nhiều lần ẩn chữ/xô lệch, đặc biệt với file thụt trộn tab+space.
" Từ v7.349: KHÔNG conceal, KHÔNG text property/virtual text.
"   - Vạch active = các POPUP 1 ô (ký tự `│`, highlight IndentLineActive xanh
"     #2f5d87) đè lên ĐÚNG ô space của vạch trong phần thụt đầu dòng, theo
"     screenpos() — không đụng buffer, không đổi độ rộng, không che chữ.
"   - v7.350: bỏ điều kiện bắt buộc expandtab (trước đây file không expandtab
"     => không có highlight nào). Với noexpandtab thì đổi cột hiển thị `a:col`
"     sang byte index bằng virtcol2col() rồi mới đặt popup (bỏ qua ô không phải
"     space). Nếu KHÔNG có popup_create/screenpos (hoặc popup tạo thất bại)
"     thì fallback = matchadd group IndentLineActiveBar (tô nền ô space thành
"     1 ô xanh đặc) — cũng không conceal/không đổi độ rộng nên không ẩn chữ.
let s:active_popups = []
let s:active_popup_sig = ''

function! s:ActiveBarClear() abort
    if exists('w:indentLine_activeBar') && w:indentLine_activeBar != -1
        try
            call matchdelete(w:indentLine_activeBar)
        catch /^Vim\%((\a\+)\)\=:E80[23]/
        endtry
        let w:indentLine_activeBar = -1
    endif
endfunction

function! s:ActiveBarFallback(top, bot, col) abort
    call s:ActiveBarClear()
    if a:col < 1 || a:top < 1 || a:bot < a:top
        return
    endif
    if &l:expandtab && a:col >= 2
        let l:pat = '^\%>' . (a:top - 1) . 'l\%<' . (a:bot + 1)
            \ . 'l \{' . (a:col - 1) . '\}\zs '
    else
        let l:pat = '^\%>' . (a:top - 1) . 'l\%<' . (a:bot + 1)
            \ . 'l\s\+\zs\%' . a:col . 'v '
    endif
    try
        let w:indentLine_activeBar = matchadd('IndentLineActiveBar', l:pat, 50, -1)
    catch /^Vim\%((\a\+)\)\=:E80[23]/
        let w:indentLine_activeBar = -1
    endtry
endfunction

function! s:ActivePopupsClose() abort
    for l:id in s:active_popups
        if l:id > 0 && exists('*popup_close')
            silent! call popup_close(l:id)
        endif
    endfor
    let s:active_popups = []
    let s:active_popup_sig = ''
    call s:ActiveBarClear()
endfunction

" (v7.351) Tạo popup chịu lỗi: thử lần lượt từ dict đầy đủ đến tối thiểu —
" Vim 8.1/8.2 bản cũ có thể không nhận vài key ('scrollbar', 'drag'...), khi
" đó popup_create() ném E và trước đây cả vạch active bị mất. Trả id > 0 nếu OK.
function! s:PopupTryCreate(text, row, col) abort
    let l:base = {'line': a:row, 'col': a:col,
        \ 'highlight': 'IndentLineActive', 'wrap': 0}
    let l:extras = [
        \ {'padding': [0, 0, 0, 0], 'border': [0, 0, 0, 0],
        \  'mapping': 0, 'drag': 0, 'resize': 0, 'close': 'none'},
        \ {'padding': [0, 0, 0, 0], 'border': [0, 0, 0, 0],
        \  'mapping': 0, 'close': 'none'},
        \ {'padding': [0, 0, 0, 0], 'border': [0, 0, 0, 0]},
        \ {}
        \ ]
    for l:ex in l:extras
        let l:opts = extend(copy(l:base), l:ex)
        let l:id = 0
        try
            let l:id = popup_create(a:text, l:opts)
        catch /^Vim\%((\a\+)\)\=:E/
            let l:id = 0
        endtry
        if l:id > 0
            return l:id
        endif
    endfor
    return 0
endfunction

function! s:ActivePopupsShow(top, bot, col) abort
    if a:col < 1 || a:top < 1 || a:bot < a:top
        call s:ActivePopupsClose()
        return
    endif
    if !exists('*popup_create') || !exists('*screenpos')
        call s:ActivePopupsClose()
        call s:ActiveBarFallback(a:top, a:bot, a:col)
        return
    endif
    if !hlexists('IndentLineActive')
        silent! hi IndentLineActive guifg=#2f5d87 ctermfg=24 guibg=NONE ctermbg=NONE gui=NONE cterm=NONE term=NONE
    endif
    let l:w0 = line('w0')
    let l:w1 = line('w$')
    let l:lo = max([a:top, l:w0])
    let l:hi = min([a:bot, l:w1])
    let l:sig = join([bufnr('%'), b:changedtick, a:col, a:top, a:bot,
        \ l:w0, l:w1, winheight(0), &columns, &lines, &l:expandtab,
        \ g:indentLine_active_char], ':')
    if s:active_popup_sig ==# l:sig && !empty(s:active_popups)
        return
    endif
    call s:ActivePopupsClose()
    if l:lo > l:hi
        let s:active_popup_sig = l:sig
        return
    endif
    let l:ids = []
    let l:eligible = 0
    for l:lnum in range(l:lo, l:hi)
        let l:s = getline(l:lnum)
        if l:s =~# '^\s*$'
            continue
        endif
        let l:bidx = 0
        if &l:expandtab
            " Guard: a:col byte đầu toàn SPACE -> ô cần vẽ là ô trống trong phần
            " thụt, popup chỉ che đúng ô space đó.
            if strlen(l:s) < a:col || strpart(l:s, 0, a:col) !~# '^ \+$'
                continue
            endif
            let l:bidx = a:col
        else
            " noexpandtab: a:col là cột hiển thị (virtual column) -> đổi ra byte
            " index; chỉ nhận khi ký tự ở đó là SPACE nằm trong phần thụt.
            if !exists('*virtcol2col')
                continue
            endif
            let l:bidx = virtcol2col(win_getid(), l:lnum, a:col)
            if l:bidx <= 0 || l:bidx > strlen(l:s)
                continue
            endif
            if strpart(l:s, l:bidx - 1, 1) !=# ' '
                continue
            endif
            if strpart(l:s, 0, l:bidx - 1) !~# '^[ \t]*$'
                continue
            endif
            if indent(l:lnum) < a:col
                continue
            endif
        endif
        let l:eligible += 1
        let l:sp = screenpos(win_getid(), l:lnum, l:bidx)
        if empty(l:sp) || l:sp.row <= 0 || l:sp.col <= 0
            continue
        endif
        let l:id = s:PopupTryCreate(g:indentLine_active_char,
            \ l:sp.row, l:sp.col)
        if l:id > 0
            call add(l:ids, l:id)
        endif
    endfor
    let s:active_popups = l:ids
    let s:active_popup_sig = l:sig
    " (v7.350) Có dòng đủ điều kiện nhưng KHÔNG tạo được popup nào -> dùng
    " fallback ô xanh đặc (matchadd) để chắc chắn vẫn thấy highlight.
    if l:eligible > 0 && empty(l:ids)
        call s:ActiveBarFallback(a:top, a:bot, a:col)
    endif
endfunction

function! s:ActiveClear() abort
    call s:ActivePopupsClose()
    if exists('w:indentLine_activeTimer') && w:indentLine_activeTimer != -1
        silent! call timer_stop(w:indentLine_activeTimer)
        let w:indentLine_activeTimer = -1
    endif
endfunction

function! s:EnsureWidth() abort
    " (v7.326) Nếu shiftwidth/tabstop của buffer đổi (autoindent, ftplugin...)
    " mà OptionSet không kịp/kết nối, các match vạch đã dựng theo bề rộng cũ
    " (vd. vạch 4 trong khi statusline [2sp]) -> dựng lại theo bề rộng hiện tại.
    if !g:indentLine_newVersion || get(w:, 'indentLine_widthChecking', 0)
        return
    endif
    if !exists('w:indentLine_indentLineId') || empty(w:indentLine_indentLineId)
        return
    endif
    let l:sw = &l:shiftwidth == 0 ? &l:tabstop : &l:shiftwidth
    if l:sw <= 0 || get(w:, 'indentLine_space', l:sw) == l:sw
        return
    endif
    let l:enable = get(b:, 'indentLine_enabled',
        \ g:indentLine_enabled ? s:Filter() : 0)
    if l:enable != 1
        return
    endif
    let w:indentLine_widthChecking = 1
    try
        call s:IndentLinesDisable()
        call s:IndentLinesEnable()
    finally
        let w:indentLine_widthChecking = 0
    endtry
endfunction

function! s:ActiveSchedule() abort
    if !g:indentLine_highlight_active || !g:indentLine_newVersion
        return
    endif
    call s:EnsureWidth()
    if !exists('w:indentLine_indentLineId') || empty(w:indentLine_indentLineId)
        return
    endif
    if exists('w:indentLine_activeTimer') && w:indentLine_activeTimer != -1
        silent! call timer_stop(w:indentLine_activeTimer)
    endif
    let w:indentLine_activeTimer = timer_start(g:indentLine_active_delay,
        \ {-> s:ActiveTimerTick()})
endfunction

function! s:ActiveTimerTick(...) abort
    let w:indentLine_activeTimer = -1
    call s:ActiveUpdate()
endfunction

" (v7.330) Cho vimrc gọi refresh active guide ngay sau khi toggle cursorcolumn
" (F4) — OptionSet cursorcolumn không phải lúc nào cũng bắn ngay trong GUI.
function! HaozIndentActiveRefresh() abort
    call s:ActiveSchedule()
endfunction
command! -bar HaozIndentActiveRefresh call s:ActiveSchedule()

" (v7.337) Xoá active overlay NGAY (đồng bộ) trước khi con trỏ di chuyển
" dọc/click chuột để không đáp vào ô space hide 0-width của dòng đích.
function! HaozIndentActiveClearNow() abort
    " (v7.353) Tắt mặc định (g:indentLine_highlight_active = 0) -> không làm gì,
    " khỏi gọi ActiveClear mỗi lần bấm j/k/mũi tên qua HaozBeforeMove.
    if !get(g:, 'indentLine_highlight_active', 0)
        return
    endif
    call s:ActiveClear()
endfunction
command! -bar HaozIndentActiveClearNow call s:ActiveClear()

function! s:ActiveScanBlock(lnum, thresh, col, maxscan) abort
    let l:top = a:lnum
    let l:bot = a:lnum
    let l:deep = (indent(a:lnum) >= a:col) ? 1 : 0
    let l:deepw = l:deep ? indent(a:lnum) : 0
    let l:n = a:lnum - 1
    while l:n >= 1 && a:lnum - l:n <= a:maxscan
        let l:s = getline(l:n)
        if l:s =~# '^\s*$' || indent(l:n) < a:thresh
            break
        endif
        let l:top = l:n
        if indent(l:n) >= a:col
            let l:deep = 1
            if l:deepw == 0
                let l:deepw = indent(l:n)
            endif
        endif
        let l:n -= 1
    endwhile
    let l:n = a:lnum + 1
    let l:last = line('$')
    while l:n <= l:last && l:n - a:lnum <= a:maxscan
        let l:s = getline(l:n)
        if l:s =~# '^\s*$' || indent(l:n) < a:thresh
            break
        endif
        let l:bot = l:n
        if indent(l:n) >= a:col
            let l:deep = 1
            if l:deepw == 0
                let l:deepw = indent(l:n)
            endif
        endif
        let l:n += 1
    endwhile
    return [l:top, l:bot, l:deep, l:deepw]
endfunction

function! s:HasGuideAt(lnum, col, sw) abort
    " (v7.336) Dòng có vạch nền tại cột a:col không? Giống điều kiện regex vạch
    " nền: đủ chỗ trước cột (c-1 >= sw) và phần space sau cột đó
    " (w - col) ≡ sw-1 (mod sw), tối thiểu sw-1 space.
    if getline(a:lnum) =~# '^\s*$'
        return 0
    endif
    let l:w = indent(a:lnum)
    if l:w < a:col + a:sw - 1
        return 0
    endif
    return ((l:w - a:col) % a:sw) == (a:sw - 1)
endfunction

function! s:ActiveScanGuide(lnum, col, sw, maxscan) abort
    " Quét trọn VẠCH DỌC tại cột a:col quanh dòng con trỏ: các dòng liền nhau
    " thực sự có vạch nền ở cột đó (không giới hạn theo indent của dòng con
    " trỏ) -> active xanh phủ cả "line dài" thay vì chỉ block nhỏ.
    let l:top = a:lnum
    let l:bot = a:lnum
    let l:n = a:lnum - 1
    " (v7.339) Dòng TRỐNG không cắt vạch dọc (ảnh 56: dòng trống giữa int i;
    " và phần dưới làm vạch xanh chỉ còn dòng con trỏ). Bỏ qua dòng blank,
    " vẫn dừng ở dòng có nội dung nhưng không còn vạch ở cột này.
    while l:n >= 1 && a:lnum - l:n <= a:maxscan
        if getline(l:n) =~# '^\s*$'
            let l:n -= 1
            continue
        endif
        if !s:HasGuideAt(l:n, a:col, a:sw)
            break
        endif
        let l:top = l:n
        let l:n -= 1
    endwhile
    let l:n = a:lnum + 1
    let l:last = line('$')
    while l:n <= l:last && l:n - a:lnum <= a:maxscan
        if getline(l:n) =~# '^\s*$'
            let l:n += 1
            continue
        endif
        if !s:HasGuideAt(l:n, a:col, a:sw)
            break
        endif
        let l:bot = l:n
        let l:n += 1
    endwhile
    return [l:top, l:bot, 1, 0]
endfunction

function! s:ActiveUpdate() abort
    if !g:indentLine_highlight_active || !g:indentLine_newVersion
        call s:ActiveClear()
        return
    endif
    if !exists('w:indentLine_indentLineId') || empty(w:indentLine_indentLineId)
        call s:ActiveClear()
        return
    endif
    " (v7.321) Đang ở Visual/Select mode (V, v, block, ...) thì TẮT vạch active:
    " popup overlay bật/tắt trong lúc kéo chọn làm GVim 9.1 thoát Visual khi
    " bấm lên/xuống. Chỉ hiện lại sau khi rời Visual (ModeChanged/CursorMoved).
    if mode() =~# '^\%(v\|V\|s\|S\|\%x16\)'
        call s:ActiveClear()
        return
    endif
    let l:lnum = line('.')
    let l:line = getline(l:lnum)
    if l:line =~# '^\s*$'
        call s:ActiveClear()
        return
    endif
    let l:sw = get(g:, 'indentLine_indentSpace',
        \ &l:shiftwidth == 0 ? &l:tabstop : &l:shiftwidth)
    if l:sw <= 0
        let l:sw = 4
    endif
    let l:w_cur = indent(l:lnum)
    if l:w_cur <= 0
        call s:ActiveClear()
        return
    endif
    " (v7.316/v7.317) Cột vạch của CẤP HIỆN TẠI = cột ký tự đầu tiên của dòng
    " con trỏ (indent + 1). Quét block theo mức thụt lề của CHÍNH dòng con trỏ
    " (indent >= w_cur) để lấy cả các dòng ngang cấp (vd. `let` rồi `if` cùng
    " cấp): nếu trong block có dòng con sâu hơn (indent >= col) thì vạch col
    " sáng trên các dòng con đó; nếu dòng con trỏ là dòng lá (không có dòng con
    " nào sâu hơn) thì fallback về vạch sâu nhất ĐANG HIỆN trên dòng con trỏ
    " ((w-1)/sw)*sw+1 để không bị mất vạch.
    let l:maxscan = get(g:, 'indentLine_active_max_scan', 300)
    " (v7.332) w_cur nhỏ hơn 1 cấp sw -> chỉ là phần dư offset đầu block, chưa
    " có vạch nền cùng lưới để tô active.
    if l:w_cur < l:sw
        call s:ActiveClear()
        return
    endif
    " (v7.332) Cột vạch cấp hiện tại = indent + 1 (ký tự đầu tiên của dòng).
    " Với block có offset dư (vd. sw=4, lines 6,10,14 -> offset 2) thì
    " w_cur+1 = 7 trùng đúng lưới vạch nền mới của các dòng con (cũng offset 2).
    let l:col = l:w_cur + 1
    " (v7.334/v7.336) FOLLOW CURSOR COLUMN + GIỮ VẠCH HIỆN TẠI:
    " - Cursor trong phần thụt, cột thuộc lưới vạch của dòng ((c-1)%sw == w%sw,
    "   c > sw, c <= w) -> active guide = đúng cột con trỏ.
    " - Cursor nằm GIỮA 2 vạch (vd. cột 6 giữa vạch 5 và 7 của sw=2) -> GIỮ
    "   vạch vừa rời (last) cho tới khi con trỏ chạm vạch kế tiếp; nếu chưa có
    "   last (hoặc nhảy xa / đổi dòng) thì lấy vạch gần nhất phía trái (floor).
    " - Ngoài phần thụt -> như cũ: cột w_cur+1.
    let l:ccol = &l:expandtab ? col('.') : virtcol('.')
    let l:guide_mode = 0
    let l:grid_r = l:w_cur % l:sw
    if l:ccol <= l:w_cur
        if l:ccol > l:sw && ((l:ccol - 1) % l:sw) == l:grid_r
            let l:col = l:ccol
            let w:indentLine_cursorGuide = l:ccol
            let w:indentLine_cursorGuideLine = l:lnum
            let l:guide_mode = 1
        else
            let l:last = get(w:, 'indentLine_cursorGuide', 0)
            if get(w:, 'indentLine_cursorGuideLine', 0) == l:lnum
                \ && l:last > l:sw && l:last <= l:w_cur
                \ && ((l:last - 1) % l:sw) == l:grid_r
                \ && abs(l:ccol - l:last) < l:sw
                let l:col = l:last
                let l:guide_mode = 1
            else
                let l:k = (l:ccol - 1 - l:grid_r) / l:sw
                if l:k >= 1
                    let l:gc = l:grid_r + l:k * l:sw + 1
                    if l:gc > l:sw && l:gc <= l:w_cur
                        let l:col = l:gc
                        let w:indentLine_cursorGuide = l:gc
                        let w:indentLine_cursorGuideLine = l:lnum
                        let l:guide_mode = 1
                    endif
                endif
            endif
        endif
    endif
    if l:col <= 1 && !g:indentLine_showFirstIndentLevel
        call s:ActiveClear()
        return
    endif
    if l:guide_mode
        " (v7.336) Phủ trọn vạch dọc tại cột đang chọn (các dòng liền nhau thực
        " sự có vạch nền ở cột đó) — không giới hạn theo block indent w_cur.
        let l:r = s:ActiveScanGuide(l:lnum, l:col, l:sw, l:maxscan)
        let l:top = l:r[0]
        let l:bot = l:r[1]
    else
    let l:r = s:ActiveScanBlock(l:lnum, l:w_cur, l:col, l:maxscan)
    let l:top = l:r[0]
    let l:bot = l:r[1]
    " (v7.326) KHÔI PHỤC fallback vạch cấp cha khi block không có dòng sâu hơn
    " (vd. dòng continuation/uvm_error cùng cấp): trước đây bị "không màu" nếu bỏ
    " fallback (v7.325). Kẹt con trỏ 2 lần đã được xử lý bằng cách đặt virtual
    " text ở col+1 thay vì col.
    if !l:r[2]
        " (v7.332) fallback offset-aware: vạch sâu nhất trên dòng = w - sw + 1
        " (với lưới tính từ cuối phần thụt); cần ít nhất 2 cấp (w >= 2*sw) mới
        " có vạch nền, không thì không tô active.
        if l:w_cur < 2 * l:sw
            if !g:indentLine_showFirstIndentLevel
                call s:ActiveClear()
                return
            endif
            let l:col = 1
            let l:r = s:ActiveScanBlock(l:lnum, 1, 1, l:maxscan)
        else
            let l:col = l:w_cur - l:sw + 1
            let l:r = s:ActiveScanBlock(l:lnum, l:col, l:col, l:maxscan)
        endif
        let l:top = l:r[0]
        let l:bot = l:r[1]
    else
        " (v7.329/v7.332) nếu dòng con sâu hơn có phần dư khác dòng con trỏ
        " (vd. shiftwidth bị lệch), snap cột active về lưới vạch của dòng con:
        " cột vạch của dòng thụt W thỏa c ≡ W+1 (mod sw).
        let l:deepw = get(l:r, 3, 0)
        if l:deepw > 0
            let l:diff = ((l:col - (l:deepw + 1)) % l:sw + l:sw) % l:sw
            if l:diff != 0
                let l:col = l:col - l:diff
            endif
        endif
        if l:col <= 1 && !g:indentLine_showFirstIndentLevel
            call s:ActiveClear()
            return
        endif
    endif
    endif

    call s:ActivePopupsShow(l:top, l:bot, l:col)
endfunction

"{{{1 augroup indentLine
augroup indentLine
    autocmd!
    if g:indentLine_newVersion
        autocmd BufRead,BufNewFile,ColorScheme,Syntax * call s:InitColor()
        if exists("##WinNew")
            autocmd WinNew * call s:Setup()
        autocmd CursorMoved,CursorMovedI,WinEnter,BufEnter,TextChanged,InsertLeave,InsertEnter * call s:ActiveSchedule()
        if exists('##TextChangedI')
            autocmd TextChangedI * call s:ActiveSchedule()
        endif
        autocmd BufLeave * call s:ActiveClear()
        autocmd VimResized * call s:ActiveSchedule()
        if exists('##WinScrolled')
            autocmd WinScrolled * call s:ActiveSchedule()
        endif
        if exists('##ModeChanged')
            autocmd ModeChanged * call s:ActiveSchedule()
        endif
        endif
        autocmd BufWinEnter * call s:IndentLinesDisable() | call s:LeadingSpaceDisable() | call s:Setup()
        autocmd FileType * call s:Disable()
        if exists("##OptionSet")
            autocmd OptionSet diff call s:ToggleOnDiff()
            autocmd OptionSet shiftwidth,tabstop noautocmd call s:AutoResetWidth()
            autocmd OptionSet cursorcolumn call s:ActiveSchedule()
        endif
        autocmd VimEnter * call s:VimEnter()
    else
        autocmd BufWinEnter * call s:Setup()
        autocmd User * if exists("b:indentLine_enabled") || exists("b:indentLine_leadingSpaceEnabled") |
                        \ call s:Setup() | endif
        autocmd BufRead,BufNewFile,ColorScheme,Syntax * call s:InitColor()
        autocmd BufUnload * let b:indentLine_enabled = 0 | let b:indentLine_leadingSpaceEnabled = 0
        autocmd SourcePre $VIMRUNTIME/syntax/nosyntax.vim doautocmd indentLine BufUnload
        autocmd FileChangedShellPost * doautocmd indentLine BufUnload | call s:Setup()
        if exists("##OptionSet")
            autocmd OptionSet diff call s:ToggleOnDiff()
            autocmd OptionSet shiftwidth,tabstop noautocmd call s:AutoResetWidth()
        endif
        autocmd VimEnter * call s:VimEnter()
    endif
augroup END

"{{{1 commands
command! -nargs=? IndentLinesReset call s:ResetWidth(<f-args>)
command! -bar IndentLinesToggle call s:IndentLinesToggle()
if g:indentLine_newVersion
    command! -bar IndentLinesEnable let b:indentLine_enabled = 1 | call s:IndentLinesEnable()
    command! -bar IndentLinesDisable let b:indentLine_enabled = 0 | call s:IndentLinesDisable()
    command! -bar LeadingSpaceEnable let b:indentLine_leadingSpaceEnabled = 1 | call s:LeadingSpaceEnable()
    command! -bar LeadingSpaceDisable let b:indentLine_leadingSpaceEnabled = 0 | call s:LeadingSpaceDisable()
else
    command! -bar IndentLinesEnable call s:IndentLinesEnable()
    command! -bar IndentLinesDisable call s:IndentLinesDisable()
    command! -bar LeadingSpaceEnable call s:LeadingSpaceEnable()
    command! -bar LeadingSpaceDisable call s:LeadingSpaceDisable()
endif
command! LeadingSpaceToggle call s:LeadingSpaceToggle()

" (v7.349) dọn prop của cơ chế cũ (nếu plugin được nạp lại trong phiên
" đang mở) + đóng popup active cũ.
if exists('*prop_type_get') && exists('*prop_type_delete')
    \ && !empty(prop_type_get('IndentLineActiveText'))
    silent! call prop_type_delete('IndentLineActiveText')
endif
silent! call s:ActivePopupsClose()

" vim:et:ts=4:sw=4:fdm=marker:fmr={{{,}}}
