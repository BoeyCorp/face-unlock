import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// The cameras of one kind (ir or rgb) in rank order. Rank 1 is used when it
// is connected; udev moves to the next rank when it is gone.
// The up and down buttons change only a pending order on screen. The parent
// sends all pending orders at one time (Apply), so sudo asks one time only.
// Backed by a stable ListModel, so a status refresh does not rebuild the rows.
ColumnLayout {
  id: list
  property var fu: null
  property string kind: "ir"
  property string label: ""
  property color accent: t.accent
  signal closeRequested()

  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }
  Layout.fillWidth: true
  spacing: 4

  readonly property string rankKey: kind === "ir" ? "irRank" : "rgbRank"
  // The udev rule matches on these names: only accept the plain by-path form.
  readonly property var safePath: /^\/dev\/v4l\/by-path\/[A-Za-z0-9._:-]+-video-index[0-9]{1,2}$/

  // The order on screen before Apply, as paths. Empty: the saved order.
  property var pending: []

  // Saved order: ranked cameras first, in rank order. Without a list, the
  // camera in use comes first, so the numbers show what happens now.
  readonly property var savedEntries: {
    var cams = ((fu && fu.system && fu.system.cameras) || []).filter(function(c) { return c.kind === list.kind })
    var ranked = cams.some(function(c) { return (c[list.rankKey] || 0) > 0 })
    function key(c) {
      if (ranked) return (c[list.rankKey] || 0) > 0 ? c[list.rankKey] : 99
      return c.active === list.kind ? 1 : 99
    }
    cams.sort(function(a, b) {
      var d = key(a) - key(b)
      return d !== 0 ? d : (String(a.path) < String(b.path) ? -1 : 1)
    })
    return cams.map(function(c) {
      var name = String(c.path).substring(String(c.path).lastIndexOf("/") + 1)
      var dev = String(c.device || "")
      return {
        path: String(c.path),
        // A camera that is not connected keeps its last known name.
        title: String(c.card || name).split(":")[0],
        detail: c.present ? (c.format + " · " + dev.substring(dev.lastIndexOf("/") + 1)) : strings.t("camera.missing"),
        ranked: (c[list.rankKey] || 0) > 0,
        active: c.active === list.kind,
        present: c.present === true,
        enrolled: c.enrolled === true
      }
    })
  }
  readonly property var savedPaths: savedEntries.map(function(e) { return e.path })
  readonly property bool hasOrder: savedEntries.some(function(e) { return e.ranked })
  readonly property bool dirty: pending.length > 0 && pending.join(",") !== savedPaths.join(",")

  // The order on screen: the pending order, else the saved order. Cameras
  // that are not in the pending order (plugged in meanwhile) go last.
  readonly property var entries: {
    var base = savedEntries
    var saved = base.map(function(e) { return e.path })
    var changed = pending.length > 0 && pending.join(",") !== saved.join(",")
    var order = changed ? pending : saved
    var byPath = {}
    base.forEach(function(e) { byPath[e.path] = e })
    var out = []
    order.forEach(function(p) { if (byPath[p]) { out.push(byPath[p]); delete byPath[p] } })
    base.forEach(function(e) { if (byPath[e.path]) out.push(e) })
    return out.map(function(e, i) {
      return Object.assign({}, e, { moved: changed && saved[i] !== e.path })
    })
  }

  // After Apply, the saved order catches up: forget the pending order.
  // Compare the paths here: `dirty` can still hold the old value while the
  // camera data changes.
  onSavedPathsChanged: {
    if (pending.length > 0 && pending.join(",") === savedPaths.join(",")) pending = []
  }

  ListModel { id: rowModel }

  function sync() {
    var rows = entries
    var same = rowModel.count === rows.length
    for (var i = 0; same && i < rows.length; i++) {
      var r = rowModel.get(i)
      same = r.path === rows[i].path && r.title === rows[i].title && r.detail === rows[i].detail
        && r.ranked === rows[i].ranked && r.active === rows[i].active && r.moved === rows[i].moved
        && r.present === rows[i].present && r.enrolled === rows[i].enrolled
    }
    if (same) return
    rowModel.clear()
    for (var j = 0; j < rows.length; j++) rowModel.append(rows[j])
  }
  onEntriesChanged: sync()
  Component.onCompleted: sync()

  // Swap two rows in the pending order. Nothing is sent until Apply.
  function move(from, to) {
    var paths = entries.map(function(e) { return e.path })
    if (to < 0 || to >= paths.length) return
    var tmp = paths[from]; paths[from] = paths[to]; paths[to] = tmp
    pending = paths
  }

  function discard() { pending = [] }

  // The command for the pending order (at most 4 cameras), or "".
  function applyCommand() {
    if (!dirty) return ""
    var args = pending.slice(0, 4).filter(function(p) { return list.safePath.test(p) })
      .map(function(p) { return "'" + p + "'" })
    return args.length > 0 ? "face-unlock camera priority " + list.kind + " " + args.join(" ") : ""
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: 6
    PlainText { Layout.fillWidth: true; text: list.label; bold: true; color: t.dim; font.pixelSize: t.sizeNote }
    PlainText {
      visible: list.entries.length > 1
      text: list.dirty ? strings.t("camera.pending")
        : (list.hasOrder ? strings.t("camera.ordered") : strings.t("camera.unordered"))
      color: list.dirty ? t.warning : (list.hasOrder ? list.accent : t.dim)
      font.pixelSize: t.sizeLabel
    }
  }

  PlainText {
    visible: list.entries.length === 0
    text: strings.t("camera.none")
    color: t.dim
    font.pixelSize: t.sizeNote
  }

  Repeater {
    model: rowModel
    delegate: Rectangle {
      id: row
      required property int index
      required property string path
      required property string title
      required property string detail
      required property bool ranked
      required property bool active
      required property bool moved
      required property bool present
      required property bool enrolled

      // A pending order ranks every row.
      readonly property bool numbered: row.ranked || list.dirty
      readonly property color rankTone: row.moved ? t.warning : list.accent

      Layout.fillWidth: true
      implicitHeight: 34
      radius: 3
      color: row.active ? t.alpha(list.accent, 0.10) : t.card
      border.width: 1
      border.color: row.moved ? t.alpha(t.warning, 0.45)
        : (row.active ? t.alpha(list.accent, 0.35) : t.cardBorder)

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        spacing: 6

        // Rank number: filled for a ranked camera, outline without a list,
        // warning color for a rank that Apply will change.
        Rectangle {
          implicitWidth: 18
          implicitHeight: 18
          radius: 9
          color: row.numbered ? t.alpha(row.rankTone, 0.22) : "transparent"
          border.width: 1
          border.color: t.alpha(row.numbered ? row.rankTone : t.fg, row.numbered ? 0.55 : 0.25)
          PlainText {
            anchors.centerIn: parent
            text: String(row.index + 1)
            bold: true
            color: row.numbered ? row.rankTone : t.dim
            font.pixelSize: t.sizeLabel + 1
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 0
          PlainText { Layout.fillWidth: true; text: row.title; color: row.present ? t.fg : t.dim; elide: Text.ElideRight }
          PlainText { Layout.fillWidth: true; text: row.detail; color: t.dim; font.pixelSize: t.sizeLabel; elide: Text.ElideMiddle }
        }

        Badge { visible: row.active; text: strings.t("camera.active"); tone: t.green }
        Badge {
          visible: list.kind === "ir" && row.present && !row.active && row.enrolled
          text: strings.t("camera.enrolled"); tone: t.green
        }
        Badge {
          visible: list.kind === "ir" && row.present && !row.enrolled
          text: strings.t("camera.noModels"); tone: t.warning
        }
        ActionButton {
          visible: list.kind === "ir" && row.present && !row.enrolled && list.safePath.test(row.path)
          iconText: "\u{F0C99}"
          label: strings.t("action.enroll")
          tooltipText: strings.t("tip.cameraEnroll").arg("face-unlock enroll --camera " + row.path)
          onClicked: { list.closeRequested(); list.fu.runInTerminal("face-unlock enroll --camera '" + row.path + "'") }
        }
        IconButton {
          visible: list.entries.length > 1
          icon: "\u{F0143}"
          enabled: row.index > 0
          opacity: enabled ? 1 : 0.3
          onClicked: list.move(row.index, row.index - 1)
        }
        IconButton {
          visible: list.entries.length > 1
          icon: "\u{F0140}"
          enabled: row.index < list.entries.length - 1
          opacity: enabled ? 1 : 0.3
          onClicked: list.move(row.index, row.index + 1)
        }
      }
    }
  }
}
