// face-unlock colour mockups (items 1-8). window.SHEET picks the panels.
const C = {
  accent: "#7aa2f7", green: "#9ece6a", cyan: "#0db9d7", magenta: "#ad8ee6",
  orange: "#eb927b", yellow: "#e0af68", red: "#f7768e", dim: "#737aa2", grey: "#565f89",
};
// Item 1: one colour per area.
const AREA = { overview: C.accent, unlock: C.green, attention: C.cyan, security: C.orange, system: C.magenta };
const G = {
  face: "\u{F0C7B}", check: "\u{F012C}", checkc: "\u{F05E0}", shield: "\u{F099D}", timer: "\u{F051F}",
  eye: "\u{F0420}", lock: "\u{F033E}", cog: "\u{F0493}", pulse: "\u{F05F6}", camera: "\u{F0100}",
  photo: "\u{F02E9}", key: "\u{F0306}", refresh: "\u{F0450}", close: "\u{F0156}", play: "\u{F040A}",
  plus: "\u{F0415}", monitor: "\u{F0379}", folder: "\u{F024B}", trash: "\u{F0A7A}", test: "\u{F0E1E}",
  warn: "\u{F0026}", up: "\u{F005D}", down: "\u{F0045}", left: "\u{F004D}", right: "\u{F0054}",
  tune: "\u{F062E}", radar: "\u{F0437}", battery: "\u{F0079}", sound: "\u{F057E}", clock: "\u{F0954}",
};
const rgba = (hex, a) => {
  const n = parseInt(hex.slice(1), 16);
  return `rgba(${n >> 16}, ${(n >> 8) & 255}, ${n & 255}, ${a})`;
};
const badge = (text, color) =>
  `<span class="badge" style="color:${color};background:${rgba(color, .15)};border-color:${rgba(color, .35)}">${text}</span>`;
const card = (o) => `
  <div class="card${o.danger ? " danger" : ""}">
    <div class="card-head">
      <span class="card-icon" style="color:${o.color}">${o.icon}</span>
      <span class="card-title" style="color:${o.color}">${o.title}</span>
      ${(o.badges || []).map(([t, c]) => badge(t, c)).join(" ")}
    </div>
    ${o.sub ? `<div class="card-sub">${o.sub}</div>` : ""}
    ${o.body || ""}
  </div>`;
const cb = (on) => `<span class="cb${on ? " on" : ""}">${on ? "✓" : ""}</span>`;
const toggle = (label, note, on) => `<div class="r"><span class="grow">${label}</span>${cb(on)}</div>${note ? `<div class="note" style="margin-top:-4px">${note}</div>` : ""}`;
const btn = (icon, label, color = C.accent) => `<span class="btn"><i style="color:${color}">${icon}</i>${label}</span>`;
const stepper = (label, value) => `<div class="r"><span class="grow">${label}</span><span class="btn">−</span><b style="width:46px;text-align:center">${value}</b><span class="btn">+</span></div>`;
const stat = (v, l, color = "#c0caf5") => `<div class="stat"><b style="color:${color}">${v}</b><span>${l}</span></div>`;

function header(sub, subColor) {
  return `<div class="hdr"><div class="hdr-text"><div class="hdr-title">Face Unlock</div>
    <div class="hdr-sub" style="color:${subColor || C.dim}">${sub}</div></div>
    <span class="ibtn">${G.refresh}</span><span class="ibtn">${G.close}</span></div>`;
}
function tabs(sel) {
  const names = { overview: "Overview", unlock: "Unlock", attention: "Attention", security: "Security", system: "System" };
  return `<div class="tabs">${Object.keys(names).map((k) => `
    <div class="tab${k === sel ? " sel" : ""}" style="${k === sel ? `background:${AREA[k]}` : ""}">
      <span class="tdot" style="color:${AREA[k]}">●</span>${names[k]}</div>`).join("")}</div>`;
}

// Item 2: lockout bar. Segments fill green -> yellow -> red.
function failBar(failures, limit) {
  const col = (i) => (i < 2 ? C.green : i < 4 ? C.yellow : C.red);
  let s = "";
  for (let i = 0; i < limit; i++) s += `<div style="${i < failures ? `background:${col(i)}` : ""}"></div>`;
  return `<div class="bar-label"><span class="grow">Failed scans</span><span class="v" style="color:${failures ? col(failures - 1) : C.green}">${failures} / ${limit}</span></div>
    <div class="segs">${s}</div>
    <div class="bar-foot"><span class="grow">Lockout at ${limit}</span><span>resets on a match</span></div>`;
}
function countdownBar(label, left, total, color, foot) {
  const pct = Math.round((left / total) * 100);
  return `<div class="bar-label"><span class="grow">${label}</span><span class="v" style="color:${color}">${foot}</span></div>
    <div class="bar"><div style="width:${pct}%;background:${color}"></div></div>`;
}

// Item 3: hero badge.
function hero(state) {
  const S = {
    ready: [C.green, G.face, "Ready", "Look at the camera after a lock. The password always works."],
    lockout: [C.yellow, G.timer, "Lockout", "5 failed scans. Face unlock is off for 3:58. Use your password."],
  }[state];
  return `<div class="hero">
    <div class="ring" style="color:${S[0]};border:3px solid ${S[0]};background:${rgba(S[0], .12)};border-color:${S[0]}">${S[1]}</div>
    <div class="hero-text"><b style="color:${S[0]}">${S[2]}</b><span>${S[3]}</span></div></div>`;
}

// Item 4: health chips + summary bar.
function health(warn) {
  const checks = [["howdy", "PASS"], ["models", "PASS"], ["hashes", warn ? "WARN" : "PASS"], ["enrolled", "PASS"], ["IR camera", "PASS"],
    ["emitter", "PASS"], ["PAM", "PASS"], ["password", "PASS"], ["lock screen", "PASS"], ["update hook", "PASS"]];
  const color = { PASS: C.green, WARN: C.yellow, FAIL: C.red };
  const icon = { PASS: G.check, WARN: G.warn, FAIL: G.close };
  const ok = checks.filter((c) => c[1] === "PASS").length;
  const chips = checks.map(([n, r]) => `<span class="chip" style="color:${color[r]};background:${rgba(color[r], .12)};border-color:${rgba(color[r], .35)}">${icon[r]} ${n}</span>`).join("");
  return `<div class="bar-label"><span class="grow">Self-test</span><span class="v" style="color:${warn ? C.yellow : C.green}">${ok}/${checks.length} OK</span></div>
    <div class="bar"><div style="width:${ok * 10}%;background:${C.green}"></div><div style="left:${ok * 10}%;width:${(10 - ok) * 10}%;background:${C.yellow}"></div></div>
    <div class="chips">${chips}</div>
    ${warn ? `<div class="note" style="color:${C.yellow}">${G.warn} hashes: not pinned. Run: face-unlock models pin</div>` : ""}`;
}

function overview(state) {
  const lock = state === "lockout";
  return `<div class="panel">
    ${header(lock ? "Lockout · 3:58 left" : "Ready · 5 poses · health 9/10", lock ? C.yellow : null)}
    ${tabs("overview")}
    ${card({ icon: G.face, title: "Status", color: AREA.overview,
      badges: lock ? [["LOCKOUT", C.yellow]] : [["ON", C.green]],
      body: hero(state) + `<div class="stats">
        ${stat("5", "poses enrolled", C.accent)}
        ${stat(lock ? "5 / 5" : "0 / 5", "failed scans", lock ? C.red : C.green)}
        ${stat(lock ? "1" : "Off", lock ? "new photo" : "attention", lock ? C.red : C.dim)}
        ${stat("4 s", "grace", C.cyan)}</div>` })}
    ${card({ icon: G.timer, title: "Lockout", color: AREA.security,
      badges: lock ? [["3:58", C.yellow]] : [["CLEAR", C.green]],
      body: lock
        ? countdownBar("Face unlock off", 238, 300, C.yellow, "3:58 left") + `<div class="bar-foot"><span class="grow">5 min lockout</span><span>password works</span></div><div class="btns">${btn(G.refresh, "Clear lockout")}</div>`
        : failBar(0, 5) })}
    ${card({ icon: G.tune, title: "Quick settings", color: AREA.unlock,
      body: toggle("Face unlock", "Off pauses all face scans.", true) + toggle("Attention mode", "Lock when no face is seen for 60 s.", false) })}
    ${card({ icon: G.pulse, title: "Health", color: C.green, badges: [["9/10", C.yellow]], body: health(true) })}
    ${card({ icon: G.shield, title: "Quick actions", color: AREA.overview,
      body: `<div class="btns">${btn(G.shield, "Lockdown now", C.red)}${btn(G.monitor, "Preview lock screen")}${btn(G.camera, "Test camera · sudo")}</div>` })}
  </div>`;
}

// Item 5: pose map. Item 6: strictness slider.
function unlock() {
  const cell = (g, on) => `<div class="pc ${on === null ? "off" : on ? "on" : ""}">${on === null ? "" : g}</div>`;
  const pose = `<div class="posewrap"><div class="pose">
      ${cell("", null)}${cell(G.up, true)}${cell("", null)}
      ${cell(G.left, true)}${cell(G.face, true)}${cell(G.right, true)}
      ${cell("", null)}${cell(G.down, true)}${cell("", null)}</div>
    <div class="pose-list">
      ${["centre", "left", "right", "up", "down"].map((p, i) => `<div><span style="color:${C.accent}">●</span><span>boeyadmin-${p}</span><span class="d">#${i} · 01 Dec</span></div>`).join("")}
    </div></div>`;
  const pos = (v) => ((v - 0.5) / 0.45) * 100;
  const slider = `<div class="slider"><div class="marker" style="left:${pos(0.6942)}%"></div><div class="marker-tag" style="left:${pos(0.6942)}%">0.6942</div></div>
    <div class="ticks"><span style="left:${pos(0.5)}%;transform:none">0.50</span><span style="left:${pos(0.64)}%">Lenient</span><span style="left:${pos(0.6942)}%;top:0;opacity:0">.</span><span style="left:${pos(0.75)}%">Strict</span><span style="left:auto;right:0;transform:none">0.95</span></div>
    <div class="note">Higher is stricter. More false rejects, fewer false matches.</div>`;
  return `<div class="panel">
    ${header("Ready · 5 poses · health 9/10")}
    ${tabs("unlock")}
    ${card({ icon: G.face, title: "Face unlock", color: AREA.unlock, badges: [["ON", C.green]],
      body: toggle("Face unlock", "Off is privacy mode: no face scans. Your face models stay.", true) })}
    ${card({ icon: G.clock, title: "Timing", color: AREA.unlock, badges: [["4 s · 2 scans", C.cyan]],
      body: stepper("Grace period after a lock", "4 s") + stepper("Scans per wake", "2") })}
    ${card({ icon: G.tune, title: "Recognition strictness", color: AREA.unlock, badges: [["BALANCED", C.yellow], ["sudo", C.yellow]],
      body: slider + `<div class="btns">${btn("○", "Strict")}${btn("◉", "Balanced", C.yellow)}${btn("○", "Lenient")}${btn("○", "Custom…")}</div>` })}
    ${card({ icon: G.face, title: "Enrolled faces", color: AREA.unlock, badges: [["5/5 POSES", C.accent]],
      body: pose + `<div class="btns">${btn(G.plus, "Enroll 5 poses · sudo")}${btn(G.refresh, "Refresh list · sudo")}</div>` })}
    ${card({ icon: G.sound, title: "Feedback", color: AREA.unlock, badges: [["SOUND ON", C.green]],
      body: toggle("Sounds", "Muted in do-not-disturb.", true) + `<div class="btns">${btn(G.play, "Test match", C.green)}${btn(G.play, "Test reject", C.red)}</div>` })}
  </div>`;
}

// Item 7: presence light + countdown to the auto-lock.
function attention() {
  return `<div class="panel">
    ${header("Ready · attention watching")}
    ${tabs("attention")}
    ${card({ icon: G.eye, title: "Attention mode", color: AREA.attention, badges: [["ON", C.green], ["WATCHING", C.cyan]],
      sub: "Lock the screen when no face is seen. One frame at a time. No frame is saved.",
      body: toggle("Attention mode", "Uses the IR camera every 5 s.", true) +
        `<div class="presence"><span class="light"></span><div style="flex:1"><div class="r"><b style="color:${C.green}">Face seen</b><span class="grow"></span><span class="note">3 s ago</span></div></div></div>` +
        countdownBar("Auto-lock if away", 60, 60, C.cyan, "60 s") +
        `<div class="bar-foot"><span class="grow">Counts down when no face is seen</span><span>resets on a face</span></div>` })}
    ${card({ icon: G.eye, title: "Away example", color: AREA.attention, badges: [["AWAY", C.yellow]],
      body: `<div class="presence"><span class="light off"></span><div style="flex:1"><div class="r"><b style="color:${C.yellow}">No face</b><span class="grow"></span><span class="note">for 42 s</span></div></div></div>` +
        countdownBar("Auto-lock if away", 18, 60, C.yellow, "18 s left") })}
    ${card({ icon: G.radar, title: "Behavior", color: AREA.attention, badges: [["60 s · 5 s", C.cyan]],
      body: stepper("Lock after no face for", "60 s") + stepper("Check every", "5 s") + toggle("Run on battery power", "Off: sleeps on battery.", false) })}
  </div>`;
}

function security() {
  return `<div class="panel">
    ${header("Ready · 5 poses · health 9/10")}
    ${tabs("security")}
    ${card({ icon: G.timer, title: "Lockout", color: AREA.security, badges: [["5 → 5 min", C.orange]],
      sub: "Stop face scans after repeated failures. The password still works.",
      body: failBar(2, 5) + stepper("Failed scans before a lockout", "5") + stepper("Lockout length", "5 min") })}
    ${card({ icon: G.shield, title: "Lockdown", color: AREA.security, badges: [["READY", C.green]],
      sub: "Password only until the next unlock. Also clears cached sudo.",
      body: `<div class="kv"><span class="k">Key</span><span>Super + Alt + L</span></div><div class="btns">${btn(G.shield, "Lockdown now", C.red)}</div>` })}
    ${card({ icon: G.photo, title: "Photos of failed attempts", color: AREA.security, badges: [["OFF", C.dim]],
      sub: "This photographs other people. Turn it on only where that is legal and fair.",
      body: toggle("Take photos", "RGB camera. Folder mode 700.", false) + stepper("Wrong passwords before a photo", "3") + stepper("Keep photos for", "30 days") })}
    ${card({ icon: G.key, title: "Face for sudo", color: C.red, danger: true, badges: [["OFF", C.dim], ["sudo", C.yellow]],
      sub: "Not recommended. Anybody who points the open laptop at you can run root commands.",
      body: toggle("Allow face for sudo", "", false) })}
  </div>`;
}

function legend() {
  const items = [
    ["1", "A colour per area: the tab dots, the selected tab and every section title and icon."],
    ["2", "Lockout bar: 5 segments (green, yellow, red). During a lockout, a countdown bar."],
    ["3", "Status hero: a ring in the state colour (green ready, yellow lockout, red lockdown, grey paused)."],
    ["4", "Health: a 9/10 summary bar and one colour chip per check. A warning gets its fix line."],
    ["5", "Pose map: 3 × 3 grid, filled cells for enrolled poses, next to the list."],
    ["6", "Strictness slider: green (lenient) to red (strict), marker at the current value."],
    ["7", "Presence light: green glow when a face is seen, grey when away, plus a countdown to the auto-lock."],
    ["8", "Tinted badges in the section headers: ON, OFF, LOCKOUT, 5/5 POSES, BALANCED, sudo."],
  ];
  const sw = Object.entries(AREA).map(([k, c]) => `<span class="sw"><i style="background:${c}"></i>${k}</span>`).join("");
  return `<div class="legend"><div class="hdr-title">Items 1–8</div>
    ${items.map(([n, t]) => `<div class="lg"><b>${n}</b><span>${t}</span></div>`).join("")}
    <div class="note" style="margin-top:4px">Area colours (from the theme palette):</div><div class="swatches">${sw}</div>
    <div class="note">All colours come from the theme palette, so a theme change recolours the panel.</div></div>`;
}

function page() {
  const S = window.SHEET;
  const panels = { "overview-ready": () => overview("ready"), "overview-lockout": () => overview("lockout"),
    unlock, attention, security, legend };
  const labels = { "overview-ready": "Overview · ready", "overview-lockout": "Overview · lockout", unlock: "Unlock",
    attention: "Attention (shown on)", security: "Security", legend: "Legend" };
  document.body.innerHTML = `<div class="sheet"><div class="sheet-head"><span class="sheet-title">${S.title}</span><span class="sheet-desc">${S.desc}</span></div>
    <div class="row">${S.panels.map((p) => `<div><div class="lab">${labels[p]}</div>${panels[p]()}</div>`).join("")}</div></div>`;
}
document.addEventListener("DOMContentLoaded", page);
