# Gemini Usage Meter

![Gemini Usage Meter Icon](assets/icon.png)

![Gemini Usage Meter Widget Preview](assets/widget-preview.png)

**Author:** Fadi Salman  
**License:** MIT (Free & Open Source)

A free, 100% local live meter for **Google AI Pro (Gemini)** that shows your **5-hour usage window** and **weekly limit** percentages (with reset times) without switching tabs.

## Versions Included

### 1. Windows (Microsoft Edge & Google Chrome Extension)
- **Standalone browser extension (Manifest V3)** — no extra apps required.
- Live percentage badge on your toolbar (green `<60%`, orange `60–84%`, red `≥85%`).
- Futuristic HUD popup with both gauges, reset times, and manual refresh.
- **Install:**
  1. Download `GeminiUsage-Windows-Extension.zip` from **Releases** and unzip it.
  2. Open `edge://extensions` (Edge) or `chrome://extensions` (Chrome) and enable **Developer mode**.
  3. Click **Load unpacked** and select the unzipped folder.
  4. Keep a signed-in tab open at `https://gemini.google.com/usage`.

### 2. macOS (Standalone Desktop Widget App)
- Native macOS app (`Gemini Usage.app`) with a translucent futuristic HUD card.
- Sits in the background on your desktop like native Apple widgets, remembers its position when dragged, and includes a `✦` menu bar icon + `↻` / `✕` buttons.
- **Install:**
  1. Download `GeminiUsage-Mac-Standalone.zip` from **Releases** and unzip it.
  2. Move `Gemini Usage.app` to **Applications** (first launch: Right-click > **Open**).
  3. In Safari: **Settings > Advanced > Show features for web developers**, then **Develop > Allow JavaScript from Apple Events**.
  4. Keep a signed-in tab open at `https://gemini.google.com/usage`.

## Privacy & Disclaimer
- **100% Local:** Everything runs locally on your machine. Zero servers, zero analytics, zero external network requests.
- **No Credentials Touched:** Never reads, copies, or stores cookies, passwords, or session tokens.
- **Slow Polling:** Checks your already-open `gemini.google.com/usage` tab at most once every **5 minutes**.
- **Unofficial Tool:** Google provides no official API for Gemini usage limits. Layout changes on `gemini.google.com/usage` may break parsing until updated.
