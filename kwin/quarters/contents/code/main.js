function snapQuarter(index) {
    const win = workspace.activeWindow;
    if (!win || !win.moveable || !win.resizeable) return;

    const area = workspace.clientArea(KWin.MaximizeArea, win.output, workspace.currentDesktop);
    const left = Math.round(area.x + area.width * index / 4);
    const right = Math.round(area.x + area.width * (index + 1) / 4);

    win.setMaximize(false, false);
    win.frameGeometry = { x: left, y: area.y, width: right - left, height: area.height };
}

// KWinはUS配列のShift+1〜4を記号として受け取るので、Ctrl+Shift+1ではなくCtrl+!で登録する
["!", "@", "#", "$"].forEach((key, i) => {
    registerShortcut(`quarters-${i + 1}`, `quarters: Quarter ${i + 1}`, `Ctrl+${key}`, () => snapQuarter(i));
});
