import QtQuick

// A colourful file-type icon drawn from Fluent glyphs, so files look the same
// under any icon theme: red PDFs, green sheets, blue documents, yellow folders.
Item {
  id: fi
  property string path: ""
  property string mime: ""
  property bool folder: false
  property real size: 32
  width: size
  height: size

  readonly property string ext: {
    var n = String(path).toLowerCase()
    var dot = n.lastIndexOf(".")
    return dot > n.lastIndexOf("/") ? n.slice(dot + 1) : ""
  }
  readonly property var kind: {
    var m = String(mime), e = ext
    if (folder) return { glyph: "folder", color: "#F8C13E" }
    if (e === "pdf" || m === "application/pdf") return { glyph: "document_pdf", color: "#D13438" }
    if (/^(xls|xlsx|ods|csv)$/.test(e) || m.indexOf("spreadsheet") >= 0) return { glyph: "document", color: "#107C41" }
    if (/^(ppt|pptx|odp|key)$/.test(e) || m.indexOf("presentation") >= 0) return { glyph: "document", color: "#C43E1C" }
    if (/^(doc|docx|odt|rtf)$/.test(e) || m.indexOf("wordprocessing") >= 0) return { glyph: "document", color: "#185ABD" }
    if (m.indexOf("image/") === 0 || /^(png|jpe?g|gif|webp|svg|heic|bmp|tiff?)$/.test(e)) return { glyph: "image", color: "#0099BC" }
    if (m.indexOf("video/") === 0 || /^(mp4|mkv|mov|webm|avi)$/.test(e)) return { glyph: "video", color: "#8764B8" }
    if (m.indexOf("audio/") === 0 || /^(mp3|flac|wav|ogg|m4a|opus)$/.test(e)) return { glyph: "music_note_2", color: "#E3008C" }
    if (/^(zip|tar|gz|xz|zst|7z|rar)$/.test(e)) return { glyph: "app_folder", color: "#CA8A04" }
    if (/^(js|ts|py|sh|rb|go|rs|c|h|cpp|qml|lua|json|html|css|md|toml|ya?ml)$/.test(e)) return { glyph: "code", color: "#5C2E91" }
    if (m.indexOf("text/") === 0 || e === "txt") return { glyph: "document_text", color: Win.dark ? "#9CB8D6" : "#4A6FA5" }
    return { glyph: "document", color: Win.dark ? "#A0A0A0" : "#7A7A7A" }
  }

  FluentIcon {
    anchors.centerIn: parent
    name: fi.kind.glyph
    filled: true
    size: fi.size
    color: fi.kind.color
  }
}
