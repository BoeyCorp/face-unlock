// face-unlock settings mockups, in the style of the Agent Hub plugin.
// One data model (SECTIONS) is drawn by three layouts, so each concept shows
// the same features. window.VIEW picks what a page draws.
const G = {
  face: "\u{F0C7B}", gear: "\u{F0493}", refresh: "\u{F0450}", close: "\u{F0156}", shield: "\u{F099D}",
  test: "\u{F0E1E}", eye: "\u{F0420}", camera: "\u{F0100}", timer: "\u{F051F}", photo: "\u{F02E9}",
  check: "\u{F012C}", warn: "\u{F0026}", cross: "\u{F0156}", lock: "\u{F033E}", cog: "\u{F08BB}",
  play: "\u{F040A}", folder: "\u{F024B}", trash: "\u{F0A7A}", plus: "\u{F0415}", key: "\u{F0306}",
  chevron: "\u{F0142}", chevdown: "\u{F0140}", monitor: "\u{F0379}", pulse: "\u{F0437}",
};
const h = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html !== undefined) e.innerHTML = html; return e; };
const sudo = '<span class="tag">sudo</span>';
const off = '<span class="tag tag-off">off by default</span>';

// ---------------------------------------------------------------- rows
const R = {
  toggle: (label, desc, on, extra = "") => ({ t: "toggle", label, desc, on, extra }),
  check: (label, on, extra = "") => ({ t: "check", label, on, extra }),
  stepper: (label, value, range) => ({ t: "stepper", label, value, range }),
  radio: (options, sel) => ({ t: "radio", options, sel }),
  buttons: (items) => ({ t: "buttons", items }),
  kv: (label, value, tone = "") => ({ t: "kv", label, value, tone }),
  note: (text, tone = "") => ({ t: "note", text, tone }),
  health: (items) => ({ t: "health", items }),
  kpis: (items) => ({ t: "kpis", items }),
  profiles: (items) => ({ t: "profiles", items }),
  chips: (items, sel) => ({ t: "chips", items, sel }),
  thumbs: (n) => ({ t: "thumbs", n }),
  select: (label, value, sub) => ({ t: "select", label, value, sub }),
};

const SECTIONS = {
  overview: { name: "Overview", icon: G.face, cards: [
    { title: "Status", desc: "Face unlock is ready. The password always works.", rows: [
      R.kpis([["Ready", "status", "accent"], ["5", "poses enrolled", ""], ["0 / 5", "failed scans", ""], ["Off", "attention mode", "dim"]]),
      R.note("Since the last unlock: 0 wrong passwords · 0 photos", "dim"),
    ] },
    { title: "Health", desc: "Result of face-unlock selftest · 2 min ago", rows: [
      R.health([
        ["PASS", "Howdy", "howdy-next 3.5.0"],
        ["PASS", "IR camera", "/dev/video2 · GREY 600×600"],
        ["PASS", "IR emitter", "service active"],
        ["PASS", "PAM include", "/etc/pam.d/face-unlock"],
        ["PASS", "Password stack", "password only"],
        ["PASS", "Lock screen", "boeycorp.lock matches upstream"],
        ["WARN", "Model hashes", "not pinned"],
        ["PASS", "Update hook", "installed"],
      ]),
      R.buttons([[G.test, "Run self-test"], [G.check, "Fix warnings"]]),
    ] },
    { title: "Quick actions", rows: [
      R.buttons([[G.shield, "Lockdown now", "red"], [G.monitor, "Preview lock screen"], [G.camera, "Test camera", "sudo"]]),
    ] },
  ] },

  unlock: { name: "Unlock", icon: G.lock, cards: [
    { title: "Face unlock", rows: [
      R.toggle("Face unlock", "Off is privacy mode: no face scans. Your face models stay.", true),
    ] },
    { title: "Timing", desc: "When the camera scans after a lock", rows: [
      R.stepper("Grace period after a lock", "4 s", "0–10 s"),
      R.stepper("Scans per wake", "2", "1–10 · then press Enter to scan again"),
    ] },
    { title: "Recognition strictness " + sudo, desc: "Howdy certainty. A lower value is stricter.", rows: [
      R.radio(["Strict · 2.8", "Balanced · 3.5 (default)", "Lenient · 4.2", "Custom…"], 1),
    ] },
    { title: "Enrolled faces", desc: "5 head poses. Enroll again with glasses if you need to.", rows: [
      R.profiles([[0, "boey-centre", "2026-12-01"], [1, "boey-left", "2026-12-01"], [2, "boey-right", "2026-12-01"], [3, "boey-up", "2026-12-01"], [4, "boey-down", "2026-12-01"]]),
      R.check("Use the pose guide (needs python-opencv)", true),
      R.buttons([[G.plus, "Enroll 5 poses"], [G.refresh, "Refresh list", "sudo"]]),
    ] },
    { title: "Feedback", rows: [
      R.toggle("Sounds", "Match and reject sounds. Muted in do-not-disturb.", true),
      R.buttons([[G.play, "Test match"], [G.play, "Test reject"]]),
    ] },
    { title: "Lock screen preview", desc: "Show a state without a lock", rows: [
      R.chips(["waiting", "scanning", "matched", "rejected", "paused", "lockout", "lockdown"], 1),
    ] },
  ] },

  attention: { name: "Attention", icon: G.eye, cards: [
    { title: "Attention mode " + off, desc: "Lock the screen when no face is seen. The camera opens for one frame, then closes. No frame is saved.", rows: [
      R.toggle("Attention mode", "Uses the IR camera every few seconds.", false),
      R.kv("Now", "Off", "dim"),
    ] },
    { title: "Behavior", rows: [
      R.stepper("Lock after no face for", "60 s", "15–1800 s"),
      R.stepper("Check every", "5 s", "2–60 s"),
      R.check("Run on battery power", false),
    ] },
    { title: "Safety rules", rows: [
      R.note("Camera busy (a video call) or broken: it never locks.", "dim"),
      R.note("While the screen is locked, the camera stays free for Howdy.", "dim"),
    ] },
  ] },

  security: { name: "Security", icon: G.shield, cards: [
    { title: "Lockout", desc: "Stop face scans after repeated failures. The password still works.", rows: [
      R.stepper("Failed scans before a lockout", "5", "1–20"),
      R.stepper("Lockout length", "5 min", "30 s–60 min"),
      R.kv("Now", "No lockout · 0 failed scans", ""),
      R.buttons([[G.refresh, "Clear lockout"]]),
    ] },
    { title: "Lockdown", desc: "Password only until the next unlock. Also clears cached sudo.", rows: [
      R.kv("Key", "Super + Alt + L", ""),
      R.buttons([[G.shield, "Lockdown now", "red"]]),
    ] },
    { title: "Photos of failed attempts " + off, desc: "This photographs other people. Turn it on only where that is legal and fair.", rows: [
      R.toggle("Take photos", "RGB camera. Folder mode 700.", false),
      R.stepper("Wrong passwords before a photo", "3", "1–20"),
      R.stepper("Keep photos for", "30 days", "1–365"),
      R.thumbs(3),
      R.buttons([[G.folder, "Open folder"], [G.trash, "Delete all", "red"]]),
    ] },
    { title: "Face for sudo " + sudo, desc: "Not recommended. Anybody who points the open laptop at you can run root commands.", danger: true, rows: [
      R.toggle("Allow face for sudo", "Lid check, lockdown and lockout still apply.", false),
    ] },
  ] },

  system: { name: "System", icon: G.cog, cards: [
    { title: "Cameras", rows: [
      R.select("IR camera", "Surface Camera Front · IR", "…usb-0:2:1.2-video-index0 → /dev/video2 · GREY"),
      R.select("RGB camera", "Surface Camera Front · RGB", "…usb-0:2:1.0-video-index0 → /dev/video0 · MJPG"),
      R.kv("IR emitter", "linux-enable-ir-emitter · active", "accent"),
      R.buttons([[G.camera, "Test camera", "sudo"]]),
    ] },
    { title: "PAM " + sudo, rows: [
      R.kv("Include", "/etc/pam.d/face-unlock · installed", "accent"),
      R.kv("Lock screen stack", "omarchy-lock-fingerprint · uses include", "accent"),
      R.kv("Password stack", "omarchy-lock-password · unchanged", "accent"),
      R.buttons([[G.check, "Install"], [G.trash, "Remove", "red"]]),
    ] },
    { title: "Lock screen", desc: "boeycorp.lock = upstream omarchy.lock + face-unlock.patch", rows: [
      R.kv("Built from", "upstream 3f9c2a1e7b4d0c55 · matches", "accent"),
      R.kv("Update hook", "post-update.d/face-unlock.hook · installed", "accent"),
      R.buttons([[G.refresh, "Rebuild"], [G.lock, "Use stock lock screen"]]),
    ] },
    { title: "Model pins " + sudo, rows: [
      R.kv("SHA-256 pins", "not pinned", "warn"),
      R.buttons([[G.key, "Pin now"], [G.check, "Verify"]]),
    ] },
    { title: "Config", rows: [
      R.kv("File", "~/.config/face-unlock/config", ""),
      R.buttons([[G.folder, "Open in editor"], [G.refresh, "Reset to defaults", "red"]]),
      R.note("face-unlock 2.0.0 · Threat model: docs/THREAT-MODEL.md", "dim"),
    ] },
  ] },
};
const ORDER = ["overview", "unlock", "attention", "security", "system"];

// ---------------------------------------------------------------- drawing
function drawRow(r) {
  switch (r.t) {
    case "toggle": {
      const e = h("div", "row row-toggle");
      const tx = h("div", "row-text"); tx.append(h("div", "row-label", r.label), h("div", "row-desc", r.desc));
      e.append(tx, h("div", "cb" + (r.on ? " on" : ""), r.on ? G.check : ""));
      return e;
    }
    case "check": {
      const e = h("div", "row"); e.append(h("div", "row-label", r.label), h("div", "cb" + (r.on ? " on" : ""), r.on ? G.check : "")); return e;
    }
    case "stepper": {
      const e = h("div", "row");
      const tx = h("div", "row-text"); tx.append(h("div", "row-label", r.label), h("div", "row-desc", r.range));
      const st = h("div", "stepper"); st.append(h("span", "st-btn", "−"), h("span", "st-val", r.value), h("span", "st-btn", "+"));
      e.append(tx, st); return e;
    }
    case "radio": {
      const e = h("div", "radios");
      r.options.forEach((o, i) => { const ro = h("div", "radio" + (i === r.sel ? " sel" : "")); ro.append(h("span", "dot"), h("span", "", o)); e.append(ro); });
      return e;
    }
    case "buttons": {
      const e = h("div", "btns");
      for (const [icon, label, kind] of r.items) {
        e.append(h("div", "btn" + (kind === "red" ? " btn-red" : ""), `<span class="bi">${icon}</span>${label}${kind === "sudo" ? sudo : ""}`));
      }
      return e;
    }
    case "kv": {
      const e = h("div", "row kv"); e.append(h("div", "row-label dimlabel", r.label), h("div", "kv-val " + r.tone, r.value)); return e;
    }
    case "note": return h("div", "note " + r.tone, r.text);
    case "health": {
      const e = h("div", "health");
      for (const [res, name, det] of r.items) {
        const row = h("div", "hrow");
        row.append(h("span", "res res-" + res.toLowerCase(), res === "PASS" ? G.check : res === "WARN" ? G.warn : G.cross),
          h("span", "hname", name), h("span", "hdet", det));
        e.append(row);
      }
      return e;
    }
    case "kpis": {
      const e = h("div", "kpis");
      for (const [v, l, tone] of r.items) { const k = h("div", "kpi"); k.append(h("div", "kpi-v " + tone, v), h("div", "kpi-l", l)); e.append(k); }
      return e;
    }
    case "profiles": {
      const e = h("div", "profiles");
      for (const [id, label, date] of r.items) {
        const p = h("div", "prof"); p.append(h("span", "pid", "#" + id), h("span", "plabel", label), h("span", "pdate", date), h("span", "px", G.close)); e.append(p);
      }
      return e;
    }
    case "chips": {
      const e = h("div", "chips");
      r.items.forEach((c, i) => e.append(h("span", "chip" + (i === r.sel ? " sel" : ""), c)));
      return e;
    }
    case "thumbs": {
      const e = h("div", "thumbs");
      for (let i = 0; i < r.n; i++) e.append(h("div", "thumb", `<span>${G.photo}</span><small>none yet</small>`));
      return e;
    }
    case "select": {
      const e = h("div", "row");
      const tx = h("div", "row-text"); tx.append(h("div", "row-label", r.label), h("div", "row-desc", r.sub));
      e.append(tx, h("div", "select", `${r.value}<span>${G.chevdown}</span>`)); return e;
    }
  }
  return h("div");
}

function drawCard(c) {
  const e = h("div", "card" + (c.danger ? " danger" : ""));
  e.append(h("div", "card-title", c.title));
  if (c.desc) e.append(h("div", "card-desc", c.desc));
  for (const r of c.rows) e.append(drawRow(r));
  return e;
}

function header(title, sub, buttons) {
  const e = h("div", "card hdr");
  const tx = h("div"); tx.append(h("div", "hdr-title", title), h("div", "hdr-sub", sub));
  const bs = h("div", "hdr-btns"); for (const b of buttons) bs.append(h("div", "ibtn", b));
  e.append(tx, bs); return e;
}

function tabs(sel) {
  const e = h("div", "tabs");
  for (const k of ORDER) e.append(h("div", "tab" + (k === sel ? " sel" : ""), SECTIONS[k].name));
  return e;
}

// Concept 1: Agent Hub tabs. One tall window per tab.
function tabWindow(key) {
  const w = h("div", "win win-tabs");
  w.append(header("Face Unlock Settings", "Changes apply as you make them", [G.refresh, G.close]), tabs(key));
  for (const c of SECTIONS[key].cards) w.append(drawCard(c));
  return w;
}

// Concept 2: sidebar window.
function sidebarWindow(key) {
  const w = h("div", "win win-side");
  const nav = h("div", "nav");
  nav.append(h("div", "nav-head", `<span class="nav-face">${G.face}</span><div><b>Face Unlock</b><small>Ready · 2.0.0</small></div>`));
  for (const k of ORDER) nav.append(h("div", "nav-item" + (k === key ? " sel" : ""), `<span>${SECTIONS[k].icon}</span>${SECTIONS[k].name}`));
  nav.append(h("div", "nav-foot", `<div class="btn btn-red"><span class="bi">${G.shield}</span>Lockdown</div>`));
  const main = h("div", "main");
  main.append(h("div", "main-head", `<div><div class="hdr-title">${SECTIONS[key].name}</div><div class="hdr-sub">Changes apply as you make them</div></div><div class="hdr-btns"><div class="ibtn">${G.refresh}</div><div class="ibtn">${G.close}</div></div>`));
  const grid = h("div", "main-grid");
  for (const c of SECTIONS[key].cards) grid.append(drawCard(c));
  main.append(grid);
  w.append(nav, main);
  return w;
}

// Concept 3: one scroll, collapsible sections, sticky summary on top.
function scrollWindow(openKey) {
  const w = h("div", "win win-scroll");
  w.append(header("Face Unlock", "Ready · 5 poses · health 7/8", [G.test, G.refresh, G.close]));
  const sum = h("div", "card summary");
  sum.append(drawRow(R.kpis([["Ready", "status", "accent"], ["0 / 5", "failed scans", ""], ["Off", "attention", "dim"], ["Off", "photos", "dim"]])));
  w.append(sum);
  const summaries = {
    overview: "Health 7/8 · 1 warning: model hashes not pinned",
    unlock: "On · grace 4 s · 2 scans · balanced · 5 poses · sounds on",
    attention: "Off",
    security: "Lockout 5 → 5 min · photos off · sudo password only",
    system: "IR /dev/video2 · PAM installed · lock screen matches · pins missing",
  };
  for (const k of ORDER) {
    const open = k === openKey;
    const sec = h("div", "acc" + (open ? " open" : ""));
    sec.append(h("div", "acc-head", `<span class="acc-icon">${SECTIONS[k].icon}</span><span class="acc-name">${SECTIONS[k].name}</span><span class="acc-sum">${open ? "" : summaries[k]}</span><span class="acc-chev">${open ? G.chevdown : G.chevron}</span>`));
    if (open) { const body = h("div", "acc-body"); for (const c of SECTIONS[k].cards) body.append(drawCard(c)); sec.append(body); }
    w.append(sec);
  }
  return w;
}

// The bar card: only the most used parts, and a button for the full window.
function quickCard(alert) {
  const w = h("div", "win win-quick");
  w.append(header("Face Unlock", alert ? "Lockout · 3:58 left" : "Ready · 5 poses enrolled", [G.test, G.gear]));
  const k = h("div", "card");
  k.append(drawRow(R.kpis(alert
    ? [["3:58", "lockout", "warn"], ["5 / 5", "failed scans", "red"], ["1", "new photo", "red"]]
    : [["Ready", "status", "accent"], ["0 / 5", "failed scans", ""], ["Off", "attention", "dim"]])));
  w.append(k);
  if (alert) {
    const a = h("div", "card alert");
    a.append(h("div", "alert-row", `<span class="res res-warn">${G.timer}</span><span>Face lockout · 3:58 left</span><div class="btn sm">Clear</div>`));
    a.append(h("div", "alert-row", `<span class="res res-fail">${G.photo}</span><span>1 photo of a failed attempt</span><div class="btn sm">View</div>`));
    a.append(h("div", "alert-row", `<span class="res res-warn">${G.refresh}</span><span>Omarchy updated the lock screen</span><div class="btn sm">Rebuild</div>`));
    w.append(a);
  }
  const t = h("div", "card");
  t.append(drawRow(R.toggle("Face unlock", "Off pauses all face scans.", true)));
  t.append(drawRow(R.toggle("Attention mode", "Lock when no face is seen for 60 s.", false)));
  w.append(t);
  const b = h("div", "card");
  b.append(drawRow(R.buttons([[G.shield, "Lockdown", "red"], [G.monitor, "Preview"], [G.gear, "All settings…"]])));
  w.append(b);
  return w;
}

function page() {
  const V = window.VIEW;
  document.body.classList.add("view-" + V.id);
  const sheet = h("div", "sheet");
  sheet.append(h("div", "sheet-head", `<div class="sheet-name">${V.title}</div><div class="sheet-desc">${V.desc}</div>`));
  const row = h("div", "sheet-row");
  if (V.id === "quick") {
    const bar = h("div", "barstrip", `<span>1 2 3</span><span class="sp"></span><span>${G.lock}</span><span class="barface">${G.face}</span><span>Mon 1 Dec 10:04</span>`);
    sheet.append(bar);
    row.append(labelled("Normal", quickCard(false)), labelled("With alerts", quickCard(true)));
  } else if (V.id === "tabs") {
    for (const k of V.keys) row.append(labelled(SECTIONS[k].name + " tab", tabWindow(k)));
  } else if (V.id === "side") {
    row.append(sidebarWindow(V.key));
  } else if (V.id === "scroll") {
    row.append(scrollWindow(V.key));
  }
  sheet.append(row);
  document.body.append(sheet);
}
function labelled(label, el) { const e = h("div", "lab"); e.append(h("div", "lab-tag", label), el); return e; }
document.addEventListener("DOMContentLoaded", page);
