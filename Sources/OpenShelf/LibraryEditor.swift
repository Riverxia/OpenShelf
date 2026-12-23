import ShelfCore
import SwiftUI

struct LibraryEditor: View {
  @Binding var items: [LauncherEntry]
  @Environment(\.dismiss) var dismiss
  @State private var name = ""
  @State private var keyword = ""
  @State private var content = ""
  @State private var link = false
  @State private var edit: Int?
  var body: some View {
    HStack {
      List(items.indices, id: \.self) { i in
        Button(items[i].name) {
          edit = i
          name = items[i].name
          keyword = items[i].keyword ?? ""
          content = items[i].text ?? items[i].link ?? ""
          link = items[i].link != nil
        }.buttonStyle(.plain)
      }.frame(width: 160)
      VStack {
        Picker("Type", selection: $link) {
          Text("Snippet").tag(false)
          Text("Quicklink").tag(true)
        }.pickerStyle(.segmented)
        TextField("Name", text: $name)
        TextField("Keyword", text: $keyword)
        TextEditor(text: $content).frame(height: 100)
        Text(
          link
            ? "Use an HTTPS URL with {argument} for a search."
            : "Use {argument}, {date} or {uuid} in the text."
        ).font(.caption)
        HStack {
          if let edit {
            Button("Delete", role: .destructive) {
              items.remove(at: edit)
              reset()
            }
          }
          Button("New") { reset() }
          Spacer()
          Button("Done") { dismiss() }
          Button("Save") {
            let entry = LauncherEntry(name: name, keyword: keyword, content: content, isLink: link)
            if let edit { items[edit] = entry } else { items.append(entry) }
            reset()
          }.disabled(name.isEmpty || content.isEmpty).buttonStyle(.borderedProminent)
        }
      }
    }.padding(18).frame(width: 560, height: 310)
  }
  func reset() {
    edit = nil
    name = ""
    keyword = ""
    content = ""
  }
}
