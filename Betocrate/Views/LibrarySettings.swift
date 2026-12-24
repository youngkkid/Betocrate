import SwiftUI
struct Achievements:View{
    @EnvironmentObject var model:DeskModel
    var body:some View{
        Folio{
            Chapter(number:"IV / Flourishes",title:"Achievements",subtitle:"Every badge marks a real writing or rehearsal milestone.")
            Text("\(model.notebook.earned.count) of \(Badge.allCases.count) earned").font(.system(.title2,design:.serif,weight:.bold))
            ForEach(Badge.allCases){badge in
                let earned=model.notebook.earned.contains(badge)
                SectionPaper{
                    HStack(alignment:.top,spacing:12){
                        Image(systemName:badge.symbol).font(.title).foregroundStyle(earned ? Ink.accentText:Ink.secondary).frame(width:50,height:50).accessibilityHidden(true)
                        VStack(alignment:.leading,spacing:6){
                            Text(badge.title).font(.system(.title3,design:.serif,weight:.bold))
                            Text(badge.detail).font(.body)
                            Text(earned ? "EARNED":"IN PROGRESS").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                        }
                        Spacer(minLength:0)
                    }
                    ProgressView(value:earned ? 1:badge.progress(model.notebook)).tint(Ink.accentText).accessibilityLabel(badge.title+" progress")
                }
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
struct Settings:View{
    @EnvironmentObject var model:DeskModel
    var body:some View{
        Folio{
            Chapter(number:"V / Marginalia",title:"Settings",subtitle:"Adjust the notebook to suit your own practice.")
            SectionPaper{
                Text("LINE ATLAS").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                Toggle("Show English syllable estimates",isOn:$model.estimates).tint(Ink.accentText)
                Text("Estimates are a heuristic, not pronunciation.").font(.caption)
                Divider()
                Text("MANUSCRIPT PAPER").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                Picker("Paper style",selection:$model.ruled){Text("Ruled").tag(true);Text("Plain").tag(false)}.pickerStyle(.segmented)
                Text("Changes the lines on the saved manuscript folio.").font(.caption)
            }
            SectionPaper {
                Text("PRIVACY").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                NavigationLink { PrivacyPolicyView() } label: { Label("Privacy Policy", systemImage:"doc.text") }.frame(minHeight:44).accessibilityIdentifier("privacyPolicy")
                NavigationLink { PrivacyPolicyView(online:false) } label: { Text("Read policy offline").font(.caption) }.frame(minHeight:44).accessibilityIdentifier("privacyPolicyOffline")
            }
            SectionPaper{
                Text("LOCAL NOTEBOOK").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                Text("Poems and rehearsal takes are stored on this device. Betocrate does not record audio, request microphone access, or send saved records or notes anywhere.")
                Text("Betocrate 1.0").font(.caption.monospaced())
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
#Preview{Achievements().environmentObject(DeskModel())}
#Preview{Settings().environmentObject(DeskModel())}
