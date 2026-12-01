import Cocoa
import WebKit

let PARSE_JS = #"""
(function(){
  var t = (document.body && document.body.innerText) || "";
  t = t.replace(/[٠-٩]/g, function(d){ return String("٠١٢٣٤٥٦٧٨٩".indexOf(d)); })
       .replace(/٪/g, "%")
       .replace(/(\d{1,3})\s*\n+\s*%/g, "$1%");

  var lines = t.split(/\n+/).map(function(s){ return s.trim(); }).filter(Boolean);
  var pcts = [];

  for (var i = 0; i < lines.length; i++) {
    var re = /(\d{1,3}(?:\.\d+)?)\s*%/g;
    var m;
    while ((m = re.exec(lines[i])) !== null) {
      var num = Math.round(parseFloat(m[1]));
      if (num >= 0 && num <= 100) {
        var nextLine = (lines[i+1] && !/\d\s*%/.test(lines[i+1])) ? lines[i+1] : "";
        var ctx = [lines[i-2] || "", lines[i-1] || "", lines[i], nextLine].join(" ");
        pcts.push({ v: num, ctx: ctx });
      }
    }
  }

  if (pcts.length === 0) {
    var bars = document.querySelectorAll('[role="progressbar"][aria-valuenow]');
    for (var b = 0; b < bars.length; b++) {
      var val = Math.round(parseFloat(bars[b].getAttribute("aria-valuenow")));
      if (!isNaN(val) && val >= 0 && val <= 100) {
        var label = (bars[b].getAttribute("aria-label") || (bars[b].parentElement && bars[b].parentElement.innerText) || "");
        pcts.push({ v: val, ctx: label });
      }
    }
  }

  if (pcts.length < 1) return "NONE";

  var curIdx = -1, wkIdx = -1;
  for (var j = 0; j < pcts.length; j++) {
    var c = pcts[j].ctx;
    if (wkIdx === -1 && /week|weekly|7\s*day|أسبوع|الأسبوع|أسبوعي/i.test(c)) {
      wkIdx = j;
    } else if (curIdx === -1 && /current|session|window|5\s*h|5-hour|hour|daily|حالي|الحالي|ساعات|اليومي/i.test(c)) {
      curIdx = j;
    }
  }

  for (var k = 0; k < pcts.length; k++) {
    if (curIdx === -1 && k !== wkIdx) { curIdx = k; }
    else if (wkIdx === -1 && k !== curIdx) { wkIdx = k; }
  }
  if (curIdx === -1 && pcts.length > 0) curIdx = 0;

  var cur = curIdx !== -1 ? pcts[curIdx].v : null;
  var wk = wkIdx !== -1 ? pcts[wkIdx].v : null;

  var rs = lines.filter(function(l){
    return /reset|resets|refresh|refreshes|إعادة\s*تعيين|يتجدد|التجديد|يعاد/i.test(l);
  }).slice(0, 2);

  return JSON.stringify({
    status: "ok",
    cur: cur,
    wk: wk,
    resetCur: rs[0] || "",
    resetWk: rs[1] || ""
  });
})()
"""#

let WIDGET_HTML = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body {
    width: 376px;
    height: 248px;
    background: transparent !important;
    overflow: hidden;
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif;
    user-select: none;
    cursor: grab;
  }
  body:active { cursor: grabbing; }
  .hud-card {
    width: 372px;
    margin: 2px;
    padding: 16px 20px 13px;
    border-radius: 22px;
    background: linear-gradient(155deg, rgba(14, 20, 38, 0.88), rgba(8, 11, 24, 0.92));
    border: 1px solid rgba(56, 189, 248, 0.35);
    box-shadow: 0 14px 36px rgba(0,0,0,0.45), inset 0 1px 0 rgba(255,255,255,0.14);
    color: #f8fafc;
    position: relative;
  }
  .hud-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: 12px;
  }
  .hud-title-wrap {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .hud-title {
    font-size: 13px;
    font-weight: 700;
    letter-spacing: 1.4px;
    text-transform: uppercase;
    color: #e2e8f0;
  }
  .hud-right {
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .hud-badge {
    font-size: 10px;
    font-weight: 700;
    letter-spacing: 0.9px;
    padding: 3px 9px;
    border-radius: 999px;
    color: #a5f3fc;
    background: rgba(34, 211, 238, 0.12);
    border: 1px solid rgba(168, 85, 247, 0.6);
  }
  .icon-btn {
    width: 22px;
    height: 22px;
    border-radius: 999px;
    border: 1px solid rgba(148, 163, 184, 0.3);
    background: rgba(30, 41, 59, 0.6);
    color: #cbd5e1;
    font-size: 11px;
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .icon-btn:hover { background: rgba(56, 189, 248, 0.25); color: #fff; }
  .close-btn:hover { background: rgba(244, 63, 94, 0.35); border-color: rgba(251, 113, 133, 0.6); color: #fff; }
  .hud-gauges {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 12px;
    align-items: center;
  }
  .gauge-box { display: flex; flex-direction: column; align-items: center; text-align: center; }
  .gauge-svg-wrap { position: relative; width: 132px; height: 132px; }
  .gauge-center {
    position: absolute; inset: 0;
    display: flex; flex-direction: column; align-items: center; justify-content: center;
    padding: 0 14px;
  }
  .gauge-label {
    font-size: 8.5px; font-weight: 600; letter-spacing: 0.8px;
    text-transform: uppercase; color: #94a3b8; margin-bottom: 2px;
  }
  .gauge-value { font-size: 27px; font-weight: 700; line-height: 1.05; color: #ffffff; }
  .gauge-reset {
    margin-top: 4px; font-size: 8.5px; line-height: 1.25; color: #94a3b8;
    max-width: 90px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
  }
  .hud-status {
    padding: 18px 12px; text-align: center; border-radius: 14px;
    background: rgba(15, 23, 42, 0.65); border: 1px solid rgba(251, 146, 60, 0.4);
    height: 132px; display: flex; flex-direction: column; justify-content: center;
  }
  .hud-status-title { font-size: 13px; font-weight: 600; color: #fdba74; margin-bottom: 6px; }
  .hud-status-hint { font-size: 11px; line-height: 1.4; color: #cbd5e1; }
  .hud-footer {
    margin-top: 10px; padding-top: 7px;
    border-top: 1px solid rgba(255, 255, 255, 0.08);
    display: flex; justify-content: space-between;
    font-size: 9.5px; color: rgba(203, 213, 225, 0.65);
  }
</style>
</head>
<body>
  <div class="hud-card">
    <div class="hud-header">
      <div class="hud-title-wrap">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none">
          <defs>
            <linearGradient id="gemSpark" x1="0%" y1="0%" x2="100%" y2="100%">
              <stop offset="0%" stop-color="#22d3ee" />
              <stop offset="100%" stop-color="#a855f7" />
            </linearGradient>
          </defs>
          <path d="M12 2L14.6 9.4L22 12L14.6 14.6L12 22L9.4 14.6L2 12L9.4 9.4L12 2Z"
                stroke="url(#gemSpark)" stroke-width="1.8" fill="rgba(34,211,238,0.16)" />
        </svg>
        <span class="hud-title">Gemini Usage</span>
      </div>
      <div class="hud-right">
        <span class="hud-badge">AI PRO</span>
        <button class="icon-btn" title="Refresh now" onclick="event.stopPropagation(); window.webkit.messageHandlers.bridge.postMessage('refresh')">↻</button>
        <button class="icon-btn close-btn" title="Close widget" onclick="event.stopPropagation(); window.webkit.messageHandlers.bridge.postMessage('quit')">✕</button>
      </div>
    </div>
    <div id="content">
      <div class="hud-status">
        <div class="hud-status-title">Starting up…</div>
        <div class="hud-status-hint">Checking Safari for gemini.google.com/usage</div>
      </div>
    </div>
    <div class="hud-footer">
      <span>by Fadi Salman</span>
      <span id="updatedAt">Updated --:--</span>
    </div>
  </div>

<script>
function getStrokeColor(val, defaultColor) {
  if (val === null || val === undefined || isNaN(val)) return "#64748b";
  if (val >= 85) return "#fb7185";
  if (val >= 60) return "#fb923c";
  return defaultColor;
}

function renderGauge(label, value, resetText, defaultColor) {
  var num = typeof value === "number" && !isNaN(value) ? Math.max(0, Math.min(100, value)) : null;
  var stroke = getStrokeColor(num, defaultColor);
  var r = 51, c = 2 * Math.PI * r;
  var pct = num !== null ? num : 0;
  var offset = c - (pct / 100) * c;
  return '<div class="gauge-box"><div class="gauge-svg-wrap">' +
    '<svg width="132" height="132" viewBox="0 0 132 132">' +
    '<circle cx="66" cy="66" r="60" fill="none" stroke="rgba(148,163,184,0.25)" stroke-width="4" stroke-dasharray="1.5 6.5" />' +
    '<circle cx="66" cy="66" r="' + r + '" fill="none" stroke="rgba(148,163,184,0.14)" stroke-width="7" />' +
    '<circle cx="66" cy="66" r="' + r + '" fill="none" stroke="' + stroke + '" stroke-width="7" stroke-linecap="round" stroke-dasharray="' + c + '" stroke-dashoffset="' + offset + '" transform="rotate(-90 66 66)" />' +
    '</svg>' +
    '<div class="gauge-center">' +
      '<div class="gauge-label">' + label + '</div>' +
      '<div class="gauge-value">' + (num !== null ? num + '%' : '?') + '</div>' +
      (resetText ? '<div class="gauge-reset" title="' + resetText.replace(/"/g, '&quot;') + '">' + resetText + '</div>' : '') +
    '</div></div></div>';
}

function statusMsg(status) {
  switch (status) {
    case "NOSAFARI": return ["Safari is not running", "Open Safari and keep gemini.google.com/usage open."];
    case "NOAUTH": return ["Automation permission needed", "System Settings > Privacy & Security > Automation > Gemini Usage > Safari"];
    case "JSBLOCKED": return ["Safari JavaScript blocked", "Safari > Develop > Allow JavaScript from Apple Events"];
    case "WRONGTAB": return ["Open the Usage page", "Gemini tab found, please open gemini.google.com/usage."];
    case "NOTAB": return ["No Gemini Usage tab", "Open https://gemini.google.com/usage in a signed-in Safari tab."];
    case "NONE": return ["No usage % detected yet", "Make sure you are signed in on gemini.google.com/usage."];
    default: return ["Waiting for data", "Checking Safari every 5 minutes."];
  }
}

window.updateWidget = function(data) {
  var content = document.getElementById("content");
  var now = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  document.getElementById("updatedAt").textContent = "Updated " + now;

  if (data && data.status === "ok") {
    content.innerHTML = '<div class="hud-gauges">' +
      renderGauge("5-Hour Window", data.cur, data.resetCur, "#2dd4bf") +
      renderGauge("Weekly Limit", data.wk, data.resetWk, "#7dd3fc") +
      '</div>';
  } else {
    var msg = statusMsg(data && data.status);
    content.innerHTML = '<div class="hud-status">' +
      '<div class="hud-status-title">' + msg[0] + '</div>' +
      '<div class="hud-status-hint">' + msg[1] + '</div>' +
      '</div>';
  }
};
</script>
</body>
</html>
"""#

class DraggablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

class FirstClickButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

class DraggableWebView: WKWebView {
    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKScriptMessageHandler {
    var window: DraggablePanel!
    var webView: DraggableWebView!
    var statusItem: NSStatusItem!
    var desktopModeItem: NSMenuItem!
    var timer: Timer?

    let width: CGFloat = 376
    let height: CGFloat = 248

    var isDesktopMode: Bool {
        get {
            if UserDefaults.standard.object(forKey: "desktopMode") == nil { return true }
            return UserDefaults.standard.bool(forKey: "desktopMode")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "desktopMode")
            applyWindowLevel()
        }
    }

    func applyWindowLevel() {
        if isDesktopMode {
            let desktopLevel = Int(CGWindowLevelForKey(.desktopIconWindow)) + 1
            window.level = NSWindow.Level(rawValue: desktopLevel)
            desktopModeItem?.state = .on
        } else {
            window.level = .floating
            desktopModeItem?.state = .off
        }
    }

    func defaultOrigin() -> NSPoint {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSPoint(x: screenFrame.maxX - width - 24, y: screenFrame.maxY - height - 24)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        var origin = defaultOrigin()
        if UserDefaults.standard.object(forKey: "widgetX") != nil && UserDefaults.standard.object(forKey: "widgetY") != nil {
            origin = NSPoint(
                x: UserDefaults.standard.double(forKey: "widgetX"),
                y: UserDefaults.standard.double(forKey: "widgetY")
            )
        }

        let rect = NSRect(origin: origin, size: NSSize(width: width, height: height))

        window = DraggablePanel(
            contentRect: rect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.delegate = self
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.isMovableByWindowBackground = true

        let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))

        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "bridge")
        webView = DraggableWebView(frame: NSRect(x: 0, y: 0, width: width, height: height), configuration: config)
        webView.setValue(false, forKey: "drawsBackground")
        webView.loadHTMLString(WIDGET_HTML, baseURL: nil)
        container.addSubview(webView)

        let refreshBtn = FirstClickButton(frame: NSRect(x: 300, y: 204, width: 28, height: 28))
        refreshBtn.isBordered = false
        refreshBtn.isTransparent = true
        refreshBtn.title = ""
        refreshBtn.toolTip = "Refresh now"
        refreshBtn.target = self
        refreshBtn.action = #selector(refreshNow)
        container.addSubview(refreshBtn)

        let closeBtn = FirstClickButton(frame: NSRect(x: 328, y: 204, width: 28, height: 28))
        closeBtn.isBordered = false
        closeBtn.isTransparent = true
        closeBtn.title = ""
        closeBtn.toolTip = "Close widget"
        closeBtn.target = self
        closeBtn.action = #selector(quitApp)
        container.addSubview(closeBtn)

        window.contentView = container
        setupMenuBar()
        applyWindowLevel()
        window.orderFront(nil)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.pollSafari()
        }
        timer = Timer.scheduledTimer(withTimeInterval: 300.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollSafari()
            }
        }
    }

    func windowDidMove(_ notification: Notification) {
        let o = window.frame.origin
        UserDefaults.standard.set(Double(o.x), forKey: "widgetX")
        UserDefaults.standard.set(Double(o.y), forKey: "widgetY")
    }

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.title = "✦"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show / Hide Widget", action: #selector(toggleWidget), keyEquivalent: ""))

        desktopModeItem = NSMenuItem(title: "Keep on Desktop (Background)", action: #selector(toggleDesktopMode), keyEquivalent: "")
        desktopModeItem.state = isDesktopMode ? .on : .off
        menu.addItem(desktopModeItem)

        menu.addItem(NSMenuItem(title: "Reset Position", action: #selector(resetPosition), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Refresh Now", action: #selector(refreshNow), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(title: "Open gemini.google.com/usage", action: #selector(openUsagePage), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Gemini Usage", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    @objc func toggleWidget() {
        if window.isVisible { window.orderOut(nil) }
        else { window.orderFront(nil) }
    }

    @objc func toggleDesktopMode() {
        isDesktopMode = !isDesktopMode
    }

    @objc func resetPosition() {
        let origin = defaultOrigin()
        window.setFrameOrigin(origin)
        UserDefaults.standard.set(Double(origin.x), forKey: "widgetX")
        UserDefaults.standard.set(Double(origin.y), forKey: "widgetY")
    }

    @objc func refreshNow() {
        pollSafari()
    }

    @objc func openUsagePage() {
        if let url = URL(string: "https://gemini.google.com/usage") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if let body = message.body as? String {
            if body == "refresh" { pollSafari() }
            else if body == "quit" { NSApp.terminate(nil) }
        }
    }

    func pollSafari() {
        let escapedJS = PARSE_JS
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")

        let appleScriptSource = """
        set js to "\(escapedJS)"
        set foundAnyGemini to false
        try
          tell application "Safari"
            if not running then return "{\\"status\\":\\"NOSAFARI\\"}"
            repeat with w in windows
              repeat with t in tabs of w
                try
                  set u to URL of t
                  if u contains "gemini.google.com/usage" then
                    try
                      set r to do JavaScript js in t
                      try
                        do JavaScript "setTimeout(function(){location.reload();},300);" in t
                      end try
                      if r is not "NONE" and r is not missing value and r is not "" then
                        return r
                      end if
                      return "{\\"status\\":\\"NONE\\"}"
                    on error errMsg number errNum
                      if errNum is -1743 or errMsg contains "not authorized" then
                        return "{\\"status\\":\\"NOAUTH\\"}"
                      else if errMsg contains "Allow JavaScript from Apple Events" or errNum is -1728 or errNum is -10000 then
                        return "{\\"status\\":\\"JSBLOCKED\\"}"
                      else
                        return "{\\"status\\":\\"JSERR\\"}"
                      end if
                    end try
                  else if u contains "gemini.google.com" then
                    set foundAnyGemini to true
                  end if
                end try
              end repeat
            end repeat
          end tell
        on error errMsg number errNum
          if errNum is -1743 or errMsg contains "not authorized" then
            return "{\\"status\\":\\"NOAUTH\\"}"
          end if
          return "{\\"status\\":\\"JSERR\\"}"
        end try
        if foundAnyGemini then return "{\\"status\\":\\"WRONGTAB\\"}"
        return "{\\"status\\":\\"NOTAB\\"}"
        """

        DispatchQueue.global(qos: .userInitiated).async {
            var errorInfo: NSDictionary?
            let script = NSAppleScript(source: appleScriptSource)
            let result = script?.executeAndReturnError(&errorInfo)
            var jsonStr = result?.stringValue ?? ""
            if jsonStr.isEmpty {
                if let errNum = errorInfo?[NSAppleScript.errorNumber] as? Int, errNum == -1743 {
                    jsonStr = "{\"status\":\"NOAUTH\"}"
                } else {
                    jsonStr = "{\"status\":\"ERR\"}"
                }
            }
            DispatchQueue.main.async {
                self.webView.evaluateJavaScript("window.updateWidget(\(jsonStr));", completionHandler: nil)
            }
        }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
