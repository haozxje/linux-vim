#!/bin/sh
# ime-telex-setup.sh - cai bo go Telex (engine IBus rieng) vao $HOME
# KHONG can root, KHONG can internet. Tren may ao chay:  sh ~/ime-telex-setup.sh
set -u

say() { printf '%s\n' "$*"; }
die() { printf '\nLOI: %s\n' "$*" >&2; exit 1; }

say "== 1. kiem tra python3 + IBus"
command -v python3 >/dev/null 2>&1 || die "khong co python3"
python3 - <<'PYCHK' || die "thieu python3-gi hoac typelib IBus-1.0 (goi he thong, can root) -> dung keymap Vim: :set keymap=vietnamese-telex"
import gi
gi.require_version("IBus", "1.0")
from gi.repository import IBus
print("   python3-gi + IBus-1.0 : OK")
PYCHK
command -v ibus-daemon >/dev/null 2>&1 || die "khong co ibus-daemon"

mkdir -p "$HOME/.local/bin" "$HOME/.local/share/ibus/component" || die "khong tao duoc thu muc trong HOME"

say "== 2. ghi engine -> ~/.local/bin/ibus-engine-telex"
cat > "$HOME/.local/bin/ibus-engine-telex" <<'PYEOF'
#!/usr/bin/env python3
# ibus-engine-telex - engine Telex toi gian, cai trong $HOME, khong can root
import gi

gi.require_version("IBus", "1.0")
from gi.repository import IBus, GLib  # noqa: E402

VOW = {
    "a": "a á à ả ã ạ", "â": "â ấ ầ ẩ ẫ ậ", "ă": "ă ắ ằ ẳ ẵ ặ",
    "e": "e é è ẻ ẽ ẹ", "ê": "ê ế ề ể ễ ệ", "i": "i í ì ỉ ĩ ị",
    "o": "o ó ò ỏ õ ọ", "ô": "ô ố ồ ổ ỗ ộ", "ơ": "ơ ớ ờ ở ỡ ợ",
    "u": "u ú ù ủ ũ ụ", "ư": "ư ứ ừ ử ữ ự", "y": "y ý ỳ ỷ ỹ ỵ",
}
FORMS = {k: v.split() for k, v in VOW.items()}
BACK = {}
for base, forms in FORMS.items():
    for t, ch in enumerate(forms):
        BACK[ch] = (base, t)
        BACK[ch.upper()] = (base, t)

TONE_KEYS = {"s": 1, "f": 2, "r": 3, "x": 4, "j": 5}
VOWELS = set("aăâeêioôơuưy")


def is_vowel(c):
    return c.lower() in VOWELS


def pick_tone_slot(chars):
    idx = [i for i, c in enumerate(chars) if is_vowel(c)]
    if not idx:
        return -1
    for i in idx:
        if chars[i].lower() in "êơ":
            return i
    mod = [i for i in idx if chars[i].lower() in "âăôư"]
    if mod:
        return mod[-1]
    if len(idx) == 1:
        return idx[0]
    if is_vowel(chars[-1]):
        return idx[-2]
    return idx[-1]


def apply_tone(ch, tone):
    if ch not in BACK:
        return None
    base, _ = BACK[ch]
    out = FORMS[base][tone]
    return out.upper() if ch.isupper() else out


def render(raw):
    out, i = [], 0
    while i < len(raw):
        ch, low = raw[i], raw[i].lower()
        if low == "d" and i + 1 < len(raw) and raw[i + 1].lower() == "d":
            out.append("đ" if ch.islower() else "Đ")
            i += 2
            continue
        if low == "w":
            if out and out[-1].lower() in "aou":
                prev = out[-1].lower()
                if prev == "o" and len(out) >= 2 and out[-2].lower() == "u":
                    out[-2] = "ư" if out[-2].islower() else "Ư"
                    out[-1] = "ơ" if out[-1].islower() else "Ơ"
                else:
                    rep = {"a": "ă", "o": "ơ", "u": "ư"}[prev]
                    out[-1] = rep.upper() if out[-1].isupper() else rep
            elif out and out[-1].lower() == "ư":
                out.append(ch)
            else:
                out.append("ư" if ch.islower() else "Ư")
            i += 1
            continue
        if out and low == out[-1].lower():
            rep = {"a": "â", "e": "ê", "o": "ô"}.get(low)
            if rep:
                out[-1] = rep.upper() if out[-1].isupper() else rep
                i += 1
                continue
        out.append(ch)
        i += 1

    if out and out[-1].lower() in TONE_KEYS and len(out) >= 2 and out[-2] == out[-1]:
        out = out[:-1]
    elif out and out[-1].lower() in TONE_KEYS:
        body = out[:-1]
        if body and any(is_vowel(c) for c in body):
            slot = pick_tone_slot(body)
            if slot >= 0:
                toned = apply_tone(body[slot], TONE_KEYS[out[-1].lower()])
                if toned:
                    body[slot] = toned
                    return "".join(body)
    return "".join(out)


class TelexEngine(IBus.Engine):
    def __init__(self):
        super().__init__()
        self.raw = ""

    def _preedit(self):
        text = render(self.raw) if self.raw else ""
        if text:
            self.update_preedit_text(IBus.Text.new_from_string(text), len(text), True)
        else:
            self.hide_preedit_text()

    def _commit(self):
        if self.raw:
            self.commit_text(IBus.Text.new_from_string(render(self.raw)))
            self.raw = ""
            self.hide_preedit_text()

    def do_process_key_event(self, keyval, keycode, state):
        if state & (IBus.ModifierType.CONTROL_MASK | IBus.ModifierType.MOD1_MASK):
            self._commit()
            return False
        if keyval == IBus.BackSpace:
            if self.raw:
                self.raw = self.raw[:-1]
                self._preedit()
                return True
            return False
        uni = IBus.keyval_to_unicode(keyval)
        if not uni:
            self._commit()
            return False
        ch = chr(uni)
        if ch.isalpha():
            self.raw += ch
            self._preedit()
            return True
        self._commit()
        return False

    def do_focus_out(self):
        self._commit()

    def do_reset(self):
        self.raw = ""
        self.hide_preedit_text()


def main():
    bus = IBus.Bus()
    factory = IBus.Factory.new(bus.get_connection())
    factory.add_engine("telex", TelexEngine)
    bus.request_name("org.freedesktop.IBus.Telex", 0)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
PYEOF
chmod +x "$HOME/.local/bin/ibus-engine-telex"

say "== 3. ghi component -> ~/.local/share/ibus/component/telex.xml"
cat > "$HOME/.local/share/ibus/component/telex.xml" <<XEOF
<?xml version="1.0" encoding="utf-8"?>
<component>
  <name>org.freedesktop.IBus.Telex</name>
  <description>Vietnamese Telex (local)</description>
  <exec>$HOME/.local/bin/ibus-engine-telex</exec>
  <version>1.0</version>
  <author>haozxje</author>
  <license>GPL</license>
  <textdomain></textdomain>
  <layout>us</layout>
  <engines>
    <engine>
      <name>telex</name>
      <language>vi</language>
      <license>GPL</license>
      <author>haozxje</author>
      <layout>us</layout>
      <longname>Vietnamese Telex</longname>
      <description>Go tieng Viet Telex</description>
      <rank>1</rank>
    </engine>
  </engines>
</component>
XEOF

ibus write-cache >/dev/null 2>&1 || true

say "== 4. ket qua"
[ -x "$HOME/.local/bin/ibus-engine-telex" ] && say "   OK  ~/.local/bin/ibus-engine-telex" || say "   THIEU engine"
[ -f "$HOME/.local/share/ibus/component/telex.xml" ] && say "   OK  ~/.local/share/ibus/component/telex.xml" || say "   THIEU component"

cat <<'MSG'

== 5. THEM 5 DONG NAY VAO ~/.cshrc ==

setenv GTK_IM_MODULE ibus
setenv QT_IM_MODULE ibus
setenv XMODIFIERS @im=ibus
setenv IBUS_COMPONENT_PATH $HOME/.local/share/ibus/component
set path = ($HOME/.local/bin $path)

== 6. MOI PHIEN VNC ==

ibus-daemon -drx
ibus-setup        # Input Method > Add > "Vietnamese Telex"; chuyen bo go: Ctrl+Space

== 7. THU ==

gvim : insert mode, go vieetj nam  ->  viet nam (co dau)
  aa->a^  aw->a(  ow->o+  uow->uo+  dd->d-  as->a'  vieetj->viet
MSG
