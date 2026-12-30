#!/bin/zsh
# ログイン画面(SDDM)をWaylandで動かし、KDEの主モニターだけに表示する。
# KDEで主モニターを変えたら再実行する。X11に戻すには /etc/sddm.conf.d/50-wayland.conf を消す

set -e

OUTPUT_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/kwinoutputconfig.json"
SDDM_CONFIG_DIR=/var/lib/sddm/.config

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

# 主モニターが無効な構成があれば、画面が全部消えないように中断する
jq '(.[] | select(.name == "setups").data[].outputs[] | select(.priority != 1).enabled) = false
    | if all(.[] | select(.name == "setups").data[]; any(.outputs[]; .enabled)) then .
      else error("no enabled primary display") end' "$OUTPUT_CONFIG" > "$tmp"

# --dry-run: 書き込まずに、作成する画面設定だけを表示する
if [[ "$1" == --dry-run ]]; then
    cat "$tmp"
    exit
fi

sudo install -d -o sddm -g sddm -m 700 "$SDDM_CONFIG_DIR"
sudo install -o sddm -g sddm -m 600 "$tmp" "$SDDM_CONFIG_DIR/kwinoutputconfig.json"
sudo /usr/sbin/restorecon -R "$SDDM_CONFIG_DIR"

sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nDisplayServer=wayland\n' | sudo tee /etc/sddm.conf.d/50-wayland.conf > /dev/null

# openSUSE既定のdisplay-manager-legacy.serviceはgetty@tty1を止めないため、tty1を取り合ってSDDMが起動に失敗する
sudo systemctl enable --force sddm.service

echo "Done. Reboot to apply."
