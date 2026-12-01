// Builds one sudo-prompt mockup sheet. Each HTML file sets window.OPT.
const FACE = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round">
  <path d="M3 8V5a2 2 0 0 1 2-2h3M16 3h3a2 2 0 0 1 2 2v3M21 16v3a2 2 0 0 1-2 2h-3M8 21H5a2 2 0 0 1-2-2v-3"/>
  <circle cx="9" cy="10" r=".9" fill="currentColor"/><circle cx="15" cy="10" r=".9" fill="currentColor"/>
  <path d="M8.5 15c1 1.2 2.2 1.8 3.5 1.8s2.5-.6 3.5-1.8"/></svg>`;
const CHECK = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>`;
const CROSS = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>`;
const KEY = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><circle cx="8" cy="12" r="4"/><path d="M12 12h9M18 12v3"/></svg>`;

const S = {
  scan: { ring: "scan", badge: "", text: "Looking for you…", allow: "off", t: 88 },
  ok:   { ring: "ok", badge: CHECK, text: "Face recognized · Matias", allow: "focus", t: 62 },
  bad:  { ring: "bad", badge: CROSS, text: "Face not recognized · 1 scan left", allow: "off", t: 40 },
  off:  { ring: "pw", badge: KEY, text: "Face for sudo off (lockdown)", allow: "hide", t: 0 },
};
const ring = (st, px) => `<div class="ring ${S[st].ring}" style="width:${px}px;height:${px}px">${FACE}${S[st].badge ? `<span class="badge">${S[st].badge}</span>` : ""}</div>`;
const status = (st) => `<div class="status ${S[st].ring}">${S[st].text}</div>`;
const btns = (st, alt) => {
  const a = S[st].allow;
  const allow = a === "hide" ? `<div class="btn alt">${KEY.replace("<svg", '<svg width="16"')} Use password in terminal</div>`
    : st === "bad" ? `<div class="btn alt">Scan again <kbd>Space</kbd></div>`
    : `<div class="btn allow ${a}">${a === "focus" ? CHECK.replace("<svg", '<svg width="16"') : ""} Allow <kbd>Enter</kbd></div>`;
  return `<div class="btns">${allow}<div class="btn deny">Deny <kbd>Esc</kbd></div></div>`;
};
const timer = (st) => `<div class="timer"><i style="width:${S[st].t}%"></i></div>`;
const CMD = `<div class="cmd"><span class="hash">#</span>pacman -Syu</div>`;
const META = `<div class="meta">from <b>kitty</b> · workspace 2 · pid 4182 · runs as <b>root</b></div>`;

const CARD = {
  A: (st) => `<div class="a-card">
      <div class="a-head"><span class="chip">SUDO</span> Authentication required <span style="flex:1"></span> ${st === "off" ? "" : "auto-deny 24 s"}</div>
      ${ring(st, 104)} ${status(st)} ${CMD} ${META} ${btns(st)} ${timer(st)}</div>`,
  B: (st) => `<div class="b-card"><div class="b-row">${ring(st, 76)}
      <div class="b-mid"><div class="b-title"><span class="chip">SUDO</span>&nbsp; <span class="hash">#</span> pacman -Syu</div>
        ${META} ${status(st)}</div>${btns(st)}</div>${timer(st)}</div>`,
  C: (st) => `<div class="c-card">
      <div class="c-top">${ring(st, 68)}<div><div class="t1"><span class="chip">SUDO</span>&nbsp; request</div>${status(st)}</div></div>
      <div class="tree">kitty <span style="opacity:.6">(workspace 2)</span><br>└ zsh<br>&nbsp;&nbsp;└ <span class="r">sudo</span> <span class="hl">pacman -Syu</span><br>&nbsp;&nbsp;&nbsp;&nbsp;as <span class="r">root</span> · pid 4182</div>
      ${btns(st)} ${timer(st)}</div>`,
  D: (st) => CARD.B(st),
  D1: (st) => CARD.B(st).replace('class="b-card"', 'class="b-card docked"').replace(" · workspace 2", ""),
  D2: (st) => CARD.B(st),
};

const TERM = `<div class="win-t">kitty — ~/</div>
  <span class="p">❯</span> <span class="c">sudo pacman -Syu</span><br>
  <span class="d">[sudo] face check for matias…</span><br><span class="d">▌</span>`;
const OTHER = `<div class="win-t">firefox</div><span class="d">github.com/BoeyCorp/face-unlock</span><br><br>
  <span class="d">████████████ ██████ ████████<br>██████ ██████████████ ████<br>████████ ███████</span>`;
const TERM2 = `<div class="win-t">kitty — ~/</div><div>
  <span class="d">:: Synchronizing package databases…<br> core is up to date<br> extra is up to date<br>
  <span class="p">❯</span> git pull<br>Already up to date.</span><br>
  <span class="p">❯</span> <span class="c">sudo pacman -Syu</span><br>
  <span class="d">[sudo] face check for matias…</span> <span class="d">▌</span></div>`;
const EDIT = `<div class="win-t">nvim — pam-gate</div><span class="d">1  #!/bin/bash<br>2  # face-unlock PAM gate<br>3  set -euo pipefail<br>4<br>5  ████████ ██████████<br>6  ██████ ████ ███████████</span>`;
const LAYOUT3 = (lit) => `
    <div class="win" style="left:70px;top:50px;width:700px;height:240px">${OTHER}</div>
    <div class="win" style="left:790px;top:50px;width:676px;height:530px">${EDIT}</div>
    <div class="dim"></div>
    <div class="win tethered" style="left:70px;top:310px;width:700px;height:270px;display:flex;flex-direction:column;justify-content:flex-end">${TERM2}</div>`;
const BAR = `<div class="bar"><span>1</span><span class="on">2</span><span>3</span><span class="sp"></span><span>🔊 82%</span><span class="on">${FACE.replace("<svg", '<svg width="16" style="vertical-align:-3px"')}</span><span>Wed 2 Dec 10:04</span></div>`;

const DESK = {
  A: () => `${BAR}
    <div class="win focus" style="left:70px;top:70px;width:700px;height:500px">${TERM}</div>
    <div class="win" style="left:790px;top:70px;width:676px;height:500px">${OTHER}</div>
    <div class="dim"></div>
    <div style="position:absolute;inset:28px 0 0;display:grid;place-items:center">${CARD.A("ok")}</div>`,
  B: () => `${BAR}
    <div class="win focus" style="left:70px;top:70px;width:700px;height:500px">${TERM}</div>
    <div class="win" style="left:790px;top:70px;width:676px;height:500px">${OTHER}</div>
    <div class="dim light"></div>
    <div style="position:absolute;top:28px;left:0;right:0;display:flex;justify-content:center">${CARD.B("ok")}</div>`,
  C: () => `${BAR}
    <div class="win" style="left:790px;top:70px;width:676px;height:500px">${OTHER}</div>
    <div class="dim"></div>
    <div class="win tethered" style="left:70px;top:70px;width:700px;height:500px">${TERM}</div>
    <div class="c-link" style="left:772px;top:200px;width:46px"></div>
    <div style="position:absolute;left:818px;top:96px">${CARD.C("ok")}</div>`,
  D: () => `${BAR}
    <div class="win" style="left:790px;top:70px;width:676px;height:500px">${OTHER}</div>
    <div class="dim"></div>
    <div class="win tethered" style="left:70px;top:70px;width:700px;height:500px">${TERM}</div>
    <div style="position:absolute;top:28px;left:0;right:0;display:flex;justify-content:center">${CARD.B("ok")}</div>`,
  D1: () => `${BAR}${LAYOUT3()}
    <div style="position:absolute;left:70px;top:310px;width:700px">${CARD.D1("ok")}</div>`,
  D2: () => `${BAR}${LAYOUT3()}
    <div style="position:absolute;top:28px;left:0;right:0;display:flex;justify-content:center">${CARD.D2("ok")}</div>
    <div class="v-link" style="left:430px;top:150px;height:160px"></div>`,
};

const NOTES = {
  scan: "Allow stays disabled until the face matches. Enter does nothing yet.",
  ok: "Allow gets keyboard focus. Enter accepts. Esc or a click outside declines.",
  bad: "Allow never shows. Space scans again. After the last miss, sudo falls back to the password.",
  off: "Lockdown or lockout. No camera. The prompt points you to the password in the terminal.",
};

window.addEventListener("DOMContentLoaded", () => {
  const o = window.OPT;
  const tiles = ["scan", "ok", "bad", "off"].map((st) =>
    `<div class="tile"><div class="tag">${{ scan: "Scanning", ok: "Matched", bad: "Not recognized", off: "Face off" }[st]}</div>
     <div class="tile-in" style="--s:${o.scale}">${CARD[o.id](st)}</div><div class="note">${NOTES[st]}</div></div>`).join("");
  document.body.innerHTML = `<div class="sheet">
    <div class="sheet-head"><div class="sheet-name">${o.id} · ${o.name}</div><div class="sheet-desc">${o.desc}</div></div>
    <div class="desk"><div class="tag">Desktop · matched, Allow focused</div>${DESK[o.id]()}</div>
    <div class="tiles${o.id !== "A" && o.id !== "C" ? " wide" : ""}">${tiles}</div></div>`;
});
