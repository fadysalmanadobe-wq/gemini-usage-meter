importScripts("gemini-parse.js");

const ALARM_NAME = "gemini-usage-poll";
const POLL_MINUTES = 5;

function setBadge(text, color) {
  chrome.action.setBadgeText({ text: text });
  chrome.action.setBadgeBackgroundColor({ color: color });
}

function getBadgeColor(val) {
  if (val === null || val === undefined || isNaN(val)) return "#fb923c";
  if (val >= 85) return "#fb7185";
  if (val >= 60) return "#fb923c";
  return "#10b981";
}

async function checkUsage(shouldReloadAfter = true) {
  try {
    const usageTabs = await chrome.tabs.query({ url: "https://gemini.google.com/usage*" });

    if (!usageTabs || usageTabs.length === 0) {
      const anyGemini = await chrome.tabs.query({ url: "https://gemini.google.com/*" });
      const status = anyGemini && anyGemini.length > 0 ? "WRONGTAB" : "NOTAB";
      await chrome.storage.local.set({
        usageData: { status, updatedAt: Date.now() }
      });
      setBadge("?", "#fb923c");
      return;
    }

    const tab = usageTabs[0];
    const results = await chrome.scripting.executeScript({
      target: { tabId: tab.id },
      func: parseGeminiUsage
    });

    const parsed = results && results[0] && results[0].result ? results[0].result : { status: "NONE" };
    parsed.updatedAt = Date.now();

    await chrome.storage.local.set({ usageData: parsed });

    if (parsed.status === "ok" && parsed.cur !== null) {
      setBadge(`${parsed.cur}%`, getBadgeColor(parsed.cur));
    } else {
      setBadge("?", "#fb923c");
    }

    if (shouldReloadAfter) {
      setTimeout(() => {
        chrome.tabs.reload(tab.id).catch(() => {});
      }, 400);
    }
  } catch (err) {
    await chrome.storage.local.set({
      usageData: { status: "ERR", updatedAt: Date.now() }
    });
    setBadge("?", "#fb923c");
  }
}

chrome.runtime.onInstalled.addListener(() => {
  chrome.alarms.create(ALARM_NAME, { periodInMinutes: POLL_MINUTES });
  checkUsage(false);
});

chrome.runtime.onStartup.addListener(() => {
  chrome.alarms.create(ALARM_NAME, { periodInMinutes: POLL_MINUTES });
  checkUsage(false);
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === ALARM_NAME) {
    checkUsage(true);
  }
});

chrome.runtime.onMessage.addListener((msg, sender, sendResponse) => {
  if (msg && msg.type === "REFRESH_NOW") {
    checkUsage(true).then(() => sendResponse({ ok: true }));
    return true;
  }
});
