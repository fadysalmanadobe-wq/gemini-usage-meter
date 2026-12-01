function getStrokeColor(val, defaultColor) {
  if (val === null || val === undefined || isNaN(val)) return "#64748b";
  if (val >= 85) return "#fb7185";
  if (val >= 60) return "#fb923c";
  return defaultColor;
}

function renderGauge(label, value, resetText, defaultColor) {
  const num = typeof value === "number" && !isNaN(value) ? Math.max(0, Math.min(100, value)) : null;
  const stroke = getStrokeColor(num, defaultColor);
  const r = 52;
  const c = 2 * Math.PI * r;
  const pct = num !== null ? num : 0;
  const offset = c - (pct / 100) * c;

  return `
    <div class="gauge-box">
      <div class="gauge-svg-wrap">
        <svg width="134" height="134" viewBox="0 0 134 134">
          <circle cx="67" cy="67" r="61" fill="none" stroke="rgba(148,163,184,0.25)" stroke-width="4" stroke-dasharray="1.5 6.5" />
          <circle cx="67" cy="67" r="${r}" fill="none" stroke="rgba(148,163,184,0.14)" stroke-width="7" />
          <circle cx="67" cy="67" r="${r}" fill="none" stroke="${stroke}" stroke-width="7"
                  stroke-linecap="round" stroke-dasharray="${c}" stroke-dashoffset="${offset}"
                  transform="rotate(-90 67 67)" />
        </svg>
        <div class="gauge-center">
          <div class="gauge-label">${label}</div>
          <div class="gauge-value">${num !== null ? `${num}%` : "?"}</div>
          ${resetText ? `<div class="gauge-reset" title="${resetText}">${resetText}</div>` : ""}
        </div>
      </div>
    </div>
  `;
}

function getStatusText(status) {
  switch (status) {
    case "WRONGTAB":
      return ["Open the Usage page", "Gemini tab found, please open gemini.google.com/usage."];
    case "NOTAB":
      return ["No Gemini Usage tab", "Open https://gemini.google.com/usage in a signed-in tab."];
    case "NONE":
      return ["No usage % detected yet", "Make sure you are signed in on gemini.google.com/usage."];
    default:
      return ["Waiting for data", "Click Refresh Now or wait for the 5-minute check."];
  }
}

function renderData(data) {
  const content = document.getElementById("content");
  const updatedEl = document.getElementById("updatedAt");

  if (data && data.updatedAt) {
    const t = new Date(data.updatedAt).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
    updatedEl.textContent = `Updated ${t}`;
  }

  if (data && data.status === "ok") {
    content.innerHTML = `
      <div class="hud-gauges">
        ${renderGauge("5-Hour Window", data.cur, data.resetCur, "#2dd4bf")}
        ${renderGauge("Weekly Limit", data.wk, data.resetWk, "#7dd3fc")}
      </div>
    `;
  } else {
    const [title, hint] = getStatusText(data && data.status);
    content.innerHTML = `
      <div class="hud-status">
        <div class="hud-status-title">${title}</div>
        <div class="hud-status-hint">${hint}</div>
      </div>
    `;
  }
}

document.addEventListener("DOMContentLoaded", async () => {
  const stored = await chrome.storage.local.get("usageData");
  renderData(stored.usageData || null);

  document.getElementById("openBtn").addEventListener("click", () => {
    chrome.tabs.create({ url: "https://gemini.google.com/usage" });
  });

  document.getElementById("refreshBtn").addEventListener("click", async () => {
    await chrome.runtime.sendMessage({ type: "REFRESH_NOW" });
    const updated = await chrome.storage.local.get("usageData");
    renderData(updated.usageData || null);
  });
});
