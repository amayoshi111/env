#!/bin/zsh
# KDE Plasma 6向けの設定(Konsoleとウィンドウ操作キー)。set.zshから呼ばれるが、単独でも実行できる

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
KRECT_VERSION="1.1.1"
KRECT_SHA256="584bc87d76abfad1cc2c55dc69fe0ee182c54a08caeb6e8e5e78c94cf81e4e98"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

error() {
    echo "[ERROR] $1" >&2
    exit 1
}

setup_konsole() {
    log "Setting up Konsole"

    local data=~/.local/share/konsole ui=~/.local/share/kxmlgui5/konsole f
    mkdir -p "$data" "$ui"
    for f in gruvbox-dark-soft.colorscheme Warp.profile; do
        [[ -e "$data/$f" && ! -L "$data/$f" ]] && error "$data/$f already exists and is not a symlink"
        ln -sfn "$SCRIPT_DIR/konsole/$f" "$data/$f"
    done

    # Konsoleが起動時に書き換えるので、リンクではなくコピーにする
    for f in konsoleui.rc sessionui.rc; do
        if [[ -e "$ui/$f" ]]; then
            log "Keeping existing $ui/$f (delete it and rerun to reapply)"
        else
            cp "$SCRIPT_DIR/konsole/$f" "$ui/$f"
        fi
    done

    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Warp.profile
    kwriteconfig6 --file konsolerc --group "Notification Messages" --key CloseAllEmptyTabs true
    kwriteconfig6 --file konsolerc --group "Notification Messages" --key CloseAllTabs true
    kwriteconfig6 --file konsolerc --group "Notification Messages" --key CloseSingleTab true
}

install_kwin_script() {
    local id="$1" package="$2" action=--install
    [[ -d ~/.local/share/kwin/scripts/"$id" ]] && action=--upgrade
    kpackagetool6 --type=KWin/Script "$action" "$package"
    kwriteconfig6 --file kwinrc --group Plugins --key "${id}Enabled" --type bool true
}

# $1: krectのアクション名, $2: 表示名, $3: Qtのキーコード(省略すると割り当てを外す)
set_krect_key() {
    local keys="@a(ai) []"
    [[ -n "$3" ]] && keys="[([$(($3)), 0, 0, 0],)]"
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
        --method org.kde.KGlobalAccel.setForeignShortcutKeys \
        "['kwin', 'krect-$1', 'KWin', 'krect: $2']" "$keys" > /dev/null
}

setup_window_keys() {
    log "Setting up window management shortcuts"

    local tmp
    tmp="$(mktemp -d)"
    trap "rm -rf '$tmp'" EXIT
    curl -fsSL -o "$tmp/krect.kwinscript" \
        "https://github.com/rogueserenity/krect/releases/download/v$KRECT_VERSION/krect-v$KRECT_VERSION.kwinscript"
    echo "$KRECT_SHA256  $tmp/krect.kwinscript" | sha256sum --check --quiet || error "krect checksum mismatch"

    install_kwin_script krect "$tmp/krect.kwinscript"
    install_kwin_script quarters "$SCRIPT_DIR/kwin/quarters"
    gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure > /dev/null

    local id i
    for id in krect quarters; do
        for i in {1..20}; do
            [[ "$(gdbus call --session --dest org.kde.KWin --object-path /Scripting \
                --method org.kde.kwin.Scripting.isScriptLoaded "$id")" == "(true,)" ]] && continue 2
            sleep 0.25
        done
        error "KWin did not load $id"
    done

    # Raycastで使っていた操作だけに割り当てる。数字はUS配列のShift+5/6が%/^になるためCtrl+記号で登録する
    local ctrl=0x04000000 ctrl_shift=0x06000000
    set_krect_key left                 "Left"                 "$ctrl_shift | 0x48"
    set_krect_key center               "Center"               "$ctrl_shift | 0x4b"
    set_krect_key right                "Right"                "$ctrl_shift | 0x4c"
    set_krect_key maximize             "Maximize"             "$ctrl_shift | 0x4d"
    set_krect_key left-three-quarters  "Left Three Quarters"  "$ctrl | 0x25"
    set_krect_key right-three-quarters "Right Three Quarters" "$ctrl | 0x5e"
    set_krect_key prev-display         "Prev Display"         "$ctrl_shift | 0x01000012"
    set_krect_key next-display         "Next Display"         "$ctrl_shift | 0x01000014"

    local name
    for name in "Top" "Bottom" "Left Two Thirds" "Right Two Thirds" "Left Third" "Right Third" \
        "Center Two Thirds" "Center Third" "Center Three Quarters" \
        "Top Left" "Top Right" "Bottom Left" "Bottom Right" "Sixth "{1..6}; do
        set_krect_key "${${(L)name}// /-}" "$name"
    done
}

setup_konsole
setup_window_keys
log "KDE setup completed"
