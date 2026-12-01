function parseGeminiUsage() {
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

  if (pcts.length < 1) return { status: "NONE" };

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

  return {
    status: "ok",
    cur: cur,
    wk: wk,
    resetCur: rs[0] || "",
    resetWk: rs[1] || ""
  };
}
