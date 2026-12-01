// Builds one face-unlock mockup sheet. Each HTML file sets window.DESIGN.
// Colors are the Tokyo Night tokens of the current Omarchy theme.
const G = {
  face: "\u{F0C7B}", check: "\u{F05E0}", cross: "\u{F0159}", timer: "\u{F051F}",
  shield: "\u{F099D}", eye: "\u{F0420}", pause: "\u{F03E4}", test: "\u{F0E1E}",
};
const STATES = {
  scanning: { glyph: G.face, text: "Looking for you", tone: "accent" },
  waiting: { glyph: G.face, text: "Face scan starts in a moment", tone: "muted" },
  matched: { glyph: G.check, text: "Face recognized", tone: "accent" },
  rejected: { glyph: G.cross, text: "Face not recognized", tone: "red" },
  paused: { glyph: G.face, text: "Face scan paused. Press Enter to scan", tone: "muted" },
  lockout: { glyph: G.timer, text: "Face unlock off for 4 minutes. Use your password", tone: "yellow" },
  lockdown: { glyph: G.shield, text: "Lockdown. Password required", tone: "red" },
};
const TILE_STATES = ["waiting", "matched", "rejected", "paused", "lockout", "lockdown"];

function el(tag, cls, html) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (html !== undefined) e.innerHTML = html;
  return e;
}

// ---------------------------------------------------------------- designs
// Each design returns the lock-screen cluster (field + indicator) for a state.

function designA(state, opts = {}) { // Capsule
  const s = STATES[state];
  const wrap = el("div", `a-wrap tone-${s.tone} st-${state}`);
  const field = el("div", "field" + (state === "lockdown" ? " field-err" : ""));
  field.append(el("span", "dots", opts.typed ? "●●●●" : ""));
  if (!opts.typed) field.append(el("span", "placeholder", "Enter password"));
  field.append(el("span", "a-icon", s.glyph));
  const pill = el("div", "a-pill");
  pill.append(el("span", "a-pill-glyph", s.glyph), el("span", "a-pill-text", s.text));
  wrap.append(field, pill);
  return wrap;
}

function designB(state) { // Halo
  const s = STATES[state];
  const wrap = el("div", `b-wrap tone-${s.tone} st-${state}`);
  const halo = el("div", "b-halo");
  halo.append(el("div", "b-ring"), el("div", "b-ring-track"), el("span", "b-glyph", s.glyph));
  const label = el("div", "b-label", s.text);
  const dots = el("div", "b-dots");
  const used = { rejected: 1, paused: 2, lockout: 2 }[state] || 0;
  for (let i = 0; i < 2; i++) dots.append(el("span", i < used ? "b-dot used" : "b-dot"));
  const field = el("div", "field" + (state === "lockdown" ? " field-err" : ""));
  field.append(el("span", "placeholder", state === "lockdown" ? "Password required" : "Enter password"));
  wrap.append(halo, label, dots, field);
  return wrap;
}

function designC(state) { // Scanline
  const s = STATES[state];
  const wrap = el("div", `c-wrap tone-${s.tone} st-${state}`);
  const field = el("div", "field c-field" + (state === "lockdown" || state === "rejected" ? " field-err" : ""));
  field.append(el("span", "placeholder", "Enter password"));
  field.append(el("div", "c-scan"));
  const line = el("div", "c-line");
  const attempts = { scanning: "1/2", rejected: "1/2", paused: "2/2" }[state];
  line.append(el("span", "c-bracket", "["), el("span", "c-glyph", s.glyph),
    el("span", "c-text", s.text.toLowerCase()), el("span", "c-bracket", "]"));
  if (attempts) line.append(el("span", "c-meta", `scan ${attempts}`));
  if (state === "lockout") line.append(el("span", "c-meta", "03:58"));
  const keys = el("div", "c-keys", state === "paused"
    ? "<kbd>Enter</kbd> scan again"
    : state === "lockdown" ? "<kbd>Super</kbd>+<kbd>Alt</kbd>+<kbd>L</kbd> was used" : "<kbd>Enter</kbd> on empty field: scan again");
  wrap.append(field, line, keys);
  return wrap;
}

// ---------------------------------------------------------------- bar popups

const TOGGLES = [
  ["Face unlock", "Off pauses all face scans. The password always works.", true],
  ["Attention mode", "Lock the screen when no face is seen for 60 s. Uses the IR camera every 5 s.", false],
  ["Photos of failed attempts", "Take a photo after 3 wrong passwords. Kept 30 days.", false],
  ["Sounds", "Play a sound on match and on reject. Muted in do-not-disturb.", true],
];

function popupA() {
  const p = el("div", "popup popup-a");
  const head = el("div", "pa-head");
  head.append(el("span", "pa-glyph", G.face));
  const t = el("div"); t.append(el("div", "pa-title", "Face unlock"), el("div", "pa-sub", "Ready"));
  head.append(t); p.append(head);
  for (const [label, desc, on] of TOGGLES) {
    const row = el("div", "toggle" + (label === "Attention mode" ? " cursor" : ""));
    const txt = el("div", "toggle-text");
    txt.append(el("div", "toggle-label", label), el("div", "toggle-desc", desc));
    const sw = el("div", "switch" + (on ? " on" : ""));
    sw.append(el("div", "knob"));
    row.append(txt, sw); p.append(row);
  }
  const btns = el("div", "pa-buttons");
  btns.append(el("div", "btn", `<span>${G.test}</span> Run self-test`), el("div", "btn", "Enroll face"),
    el("div", "btn", `<span>${G.shield}</span> Lockdown`));
  p.append(btns);
  return p;
}

function popupB() {
  const p = el("div", "popup popup-b");
  const hero = el("div", "pb-hero");
  const halo = el("div", "pb-halo"); halo.append(el("span", "", G.face));
  const ht = el("div");
  ht.append(el("div", "pb-title", "Face unlock"), el("div", "pb-sub", "Ready · 5 poses enrolled · self-test passed"));
  hero.append(halo, ht); p.append(hero);
  const groups = [["Unlock", [TOGGLES[0], TOGGLES[3]]], ["Presence", [TOGGLES[1]]], ["Security", [TOGGLES[2]]]];
  for (const [name, items] of groups) {
    p.append(el("div", "pb-group", name));
    const card = el("div", "pb-card");
    for (const [label, desc, on] of items) {
      const row = el("div", "toggle" + (label === "Attention mode" ? " cursor" : ""));
      const txt = el("div", "toggle-text");
      txt.append(el("div", "toggle-label", label), el("div", "toggle-desc", desc));
      const sw = el("div", "switch" + (on ? " on" : "")); sw.append(el("div", "knob"));
      row.append(txt, sw); card.append(row);
    }
    p.append(card);
  }
  const btns = el("div", "pa-buttons");
  btns.append(el("div", "btn", `<span>${G.test}</span> Self-test`), el("div", "btn", "Enroll"), el("div", "btn btn-red", `<span>${G.shield}</span> Lockdown`));
  p.append(btns);
  return p;
}

function popupC() {
  const p = el("div", "popup popup-c");
  p.append(el("div", "pc-title", `<span class="pc-glyph">${G.face}</span> face-unlock <span class="pc-state">ready</span>`));
  const keys = ["f", "a", "p", "s"];
  TOGGLES.forEach(([label, desc, on], i) => {
    const row = el("div", "pc-row" + (label === "Attention mode" ? " cursor" : ""));
    row.append(el("span", "pc-key", keys[i]), el("span", "pc-box" + (on ? " on" : ""), on ? "[x]" : "[ ]"));
    const txt = el("div", "pc-text");
    txt.append(el("div", "pc-label", label), el("div", "pc-desc", desc));
    row.append(txt); p.append(row);
  });
  p.append(el("div", "pc-sep"));
  const meta = el("div", "pc-meta");
  meta.innerHTML = "<span>lockout 0/5</span><span>grace 4s</span><span>scans 2</span><span>pins ok</span>";
  p.append(meta);
  p.append(el("div", "pc-actions", "<kbd>t</kbd> self-test &nbsp; <kbd>e</kbd> enroll &nbsp; <kbd>l</kbd> lockdown &nbsp; <kbd>Esc</kbd> close"));
  return p;
}

// ---------------------------------------------------------------- sheet

function build() {
  const D = window.DESIGN;
  const make = { A: designA, B: designB, C: designC }[D.id];
  const popup = { A: popupA, B: popupB, C: popupC }[D.id];
  document.body.classList.add("design-" + D.id);

  const sheet = el("div", "sheet");
  const header = el("div", "sheet-head");
  header.append(el("div", "sheet-name", `${D.id} · ${D.name}`), el("div", "sheet-desc", D.desc));
  sheet.append(header);

  const hero = el("div", "hero");
  hero.append(el("div", "hero-tag", "Lock screen · scanning"));
  hero.append(make("scanning", { typed: false }));
  sheet.append(hero);

  const lower = el("div", "lower");
  const tiles = el("div", "tiles");
  for (const st of TILE_STATES) {
    const tile = el("div", "tile");
    tile.append(el("div", "tile-tag", st));
    const inner = el("div", "tile-inner"); inner.append(make(st));
    tile.append(inner); tiles.append(tile);
  }
  const side = el("div", "side");
  side.append(el("div", "side-tag", "Bar widget · settings card (attention mode off by default)"));
  const bar = el("div", "bar");
  bar.append(el("span", "bar-item", "1 2 3"), el("span", "bar-spacer"), el("span", "bar-item", "\u{F057E} 82%"),
    el("span", "bar-item bar-face", G.face), el("span", "bar-item", "Mon 1 Dec 10:04"));
  side.append(bar, popup());
  lower.append(tiles, side);
  sheet.append(lower);
  document.body.append(sheet);
}
document.addEventListener("DOMContentLoaded", build);
