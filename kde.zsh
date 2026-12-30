#!/bin/zsh
# KDE Plasma 6向けの設定(Konsole、ウィンドウ操作キー、入力メソッド)。set.zshから呼ばれるが、単独でも実行できる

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

# $1: コンポーネント名, $2: アクション名, $3: Qtのキーコード(省略すると割り当てを外す)
set_global_key() {
    local keys="@a(ai) []"
    [[ -n "$3" ]] && keys="[([$(($3)), 0, 0, 0],)]"
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
        --method org.kde.KGlobalAccel.setForeignShortcutKeys \
        "['$1', '$2', '', '']" "$keys" > /dev/null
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
    set_global_key kwin krect-left                 "$ctrl_shift | 0x48"
    set_global_key kwin krect-center               "$ctrl_shift | 0x4b"
    set_global_key kwin krect-right                "$ctrl_shift | 0x4c"
    set_global_key kwin krect-maximize             "$ctrl_shift | 0x4d"
    set_global_key kwin krect-left-three-quarters  "$ctrl | 0x25"
    set_global_key kwin krect-right-three-quarters "$ctrl | 0x5e"
    set_global_key kwin krect-prev-display         "$ctrl_shift | 0x01000012"
    set_global_key kwin krect-next-display         "$ctrl_shift | 0x01000014"

    local name
    for name in top bottom {left,right,center}-{two-thirds,third} center-three-quarters \
        {top,bottom}-{left,right} sixth-{1..6}; do
        set_global_key kwin "krect-$name"
    done

    # Meta+Qは既定でアクティビティスイッチャーが使っているので、先に外す
    set_global_key plasmashell "manage activities"
    set_global_key kwin "Window Close" "0x10000000 | 0x51"
}

setup_input_method() {
    (( $+commands[ibus] )) || return 0
    log "Setting up input method"

    # mozc-jpは直接入力で始まるため、切り替えるたびにひらがなになるmozc-onを使う
    local engines="['xkb:us::eng', 'mozc-on']"
    gsettings set org.freedesktop.ibus.general preload-engines "$engines"
    gsettings set org.freedesktop.ibus.general engines-order "$engines"
}

setup_konsole
setup_window_keys
setup_input_method
log "KDE setup completed"
