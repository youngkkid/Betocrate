import SwiftUI
struct Rehearsal:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var phase
    let poem:Manuscript
    @State private var timer=ReadingTimer()
    @State private var elapsed=0.0
    @State private var notes=""
    @State private var discard=false
    @FocusState private var focused:Bool
    private let ticker=Timer.publish(every:0.1,on:.main,in:.common).autoconnect()
    private var now:Double{ProcessInfo.processInfo.systemUptime}
    var body:some View{
        Folio{
            Chapter(number:"III / Reading rehearsal",title:poem.title,subtitle:"Time a reading without recording your voice.")
            SectionPaper{
                Text(timer.running ? "ACTIVE READING":"READING TIMER").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                Text(timerText(elapsed)).font(.system(.largeTitle,design:.monospaced,weight:.heavy)).monospacedDigit().accessibilityLabel("Elapsed reading time "+timerText(elapsed))
                Text("\(countText(poem.wordCount,"word")) in this reading").font(.caption)
                Button(timer.running ? "Pause":(elapsed>0 ? "Resume":"Start reading")){
                    if timer.running{timer.pause(now:now)}else{timer.resume(now:now)}
                    elapsed=timer.elapsed(now:now)
                }.buttonStyle(InkButton())
                Text("Active time excludes pauses and time spent in the background.").font(.caption)
            }
            SectionPaper{
                ForEach(poem.stanzas){stanza in
                    ForEach(stanza.lines){line in Text(line.text.isEmpty ? "—":line.text).font(.system(.title3,design:.serif)).fixedSize(horizontal:false,vertical:true)}
                    Divider()
                }
            }
            SectionPaper{
                Text("TAKE NOTES").font(.caption.monospaced().weight(.bold))
                TextField("How did the reading feel?",text:$notes,axis:.vertical).lineLimit(2...5).focused($focused).accessibilityLabel("Rehearsal notes")
                Text("\(notes.count)/1000").font(.caption.monospacedDigit())
                if focused{Button("Done typing"){focused=false}.frame(minHeight:44)}
            }
            Button("Save rehearsal",action:save).buttonStyle(InkButton()).disabled(elapsed<0.1 || poem.wordCount==0)
                .opacity(elapsed<0.1 ? 0.45:1)
            Button("Discard rehearsal",role:.destructive){discard=true}.frame(maxWidth:.infinity,minHeight:48)
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden()
            .toolbar{
                ToolbarItem(placement:.topBarLeading){Button("Cancel"){discard=true}}
                ToolbarItem(placement:.topBarTrailing){Button("Save",action:save).disabled(elapsed<0.1 || poem.wordCount==0).accessibilityIdentifier("rehearsalSave")}
            }
            .onReceive(ticker){_ in elapsed=timer.elapsed(now:now)}
            .onChange(of:phase){_,p in if p != .active{timer.pause(now:now);elapsed=timer.elapsed(now:now)}}
            .onDisappear{timer.pause(now:now)}
            .confirmationDialog("Discard this reading?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){timer.pause(now:now);dismiss()};Button("Keep reading",role:.cancel){}}
    }
    func save(){
        focused=false;timer.pause(now:now);elapsed=timer.elapsed(now:now)
        if model.record(.init(title:poem.title,words:poem.wordCount,seconds:elapsed,notes:notes)){dismiss()}
    }
}
struct Archive:View{
    @EnvironmentObject var model:DeskModel
    let select:(UUID)->Void
    var body:some View{
        Folio{
            Chapter(number:"III / Archive",title:"Rehearsal archive",subtitle:"Review actual takes and your reading pace.")
            if model.notebook.takes.isEmpty{Blank(title:"No recorded takes",description:"Open a poem and time a reading to begin.")}
            ForEach(model.notebook.takes.sorted(by:{$0.date>$1.date})){take in
                Button{select(take.id)}label:{
                    SectionPaper{
                        Text(take.date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(Locale(identifier:"en_US")))).font(.caption.monospaced()).foregroundStyle(Ink.accentText)
                        Text(take.title).font(.system(.title2,design:.serif,weight:.bold))
                        Text("\(timerText(take.seconds)) · \(countText(take.words,"word")) · \(paceText(take))").font(.caption)
                    }
                }.buttonStyle(.plain).accessibilityLabel("Take: \(take.title)")
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
func paceText(_ take:RehearsalTake)->String{
    guard let pace=take.pace else{return "— WPM"}
    return String(format:"%.0f WPM",locale:Locale(identifier:"en_US"),pace)
}
struct TakeFolio:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.dismiss) var dismiss
    let id:UUID
    @State private var notes=""
    @State private var original=""
    @State private var deletion=false
    @State private var discard=false
    @FocusState private var focused:Bool
    var body:some View{
        Folio{
            if let take=model.notebook.takes.first(where:{$0.id==id}){
                Chapter(number:"Take / annotations",title:take.title,subtitle:take.date.formatted(.dateTime.month(.wide).day().year().locale(Locale(identifier:"en_US"))))
                SectionPaper{
                    Text(paceText(take)).font(.system(.largeTitle,design:.serif,weight:.heavy)).foregroundStyle(Ink.accentText)
                    Text("\(countText(take.words,"word")) in \(timerText(take.seconds)) of active time")
                    Text("Pace uses the poem's word count at the time of this take. It is not speech recognition.").font(.caption)
                }
                SectionPaper{
                    Text("READING NOTES").font(.caption.monospaced().weight(.bold))
                    TextField("Notes",text:$notes,axis:.vertical).lineLimit(3...8).focused($focused).accessibilityLabel("Take notes")
                    if focused{Button("Done typing"){focused=false}.frame(minHeight:44)}
                    Text("\(notes.count)/1000").font(.caption)
                    Button("Save notes",action:save).buttonStyle(InkButton()).disabled(notes==original)
                }
                Button("Delete take",role:.destructive){deletion=true}.frame(maxWidth:.infinity,minHeight:48)
            }else{Blank(title:"Take missing",description:"This reading is no longer in the archive.")}
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden()
            .toolbar{
                ToolbarItem(placement:.topBarLeading){Button("Back"){if original != notes{discard=true}else{dismiss()}}}
                ToolbarItem(placement:.topBarTrailing){Button("Save",action:save).disabled(original==notes)}
            }
            .onAppear{notes=model.notebook.takes.first(where:{$0.id==id})?.notes ?? "";original=notes}
            .confirmationDialog("Delete this take?",isPresented:$deletion,titleVisibility:.visible){Button("Delete take",role:.destructive){if model.removeTake(id){dismiss()}};Button("Cancel",role:.cancel){}}
            .confirmationDialog("Discard note changes?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
    }
    func save(){focused=false;if model.editTake(id,notes:notes){original=notes}}
}
#Preview{NavigationStack{Rehearsal(poem:Manuscript(title:"Morning",stanzas:[Stanza(lines:[VerseLine(text:"A quiet morning")])]))}.environmentObject(DeskModel())}
#Preview{Archive{_ in}.environmentObject(DeskModel())}

#if DEBUG
#Preview("Take folio"){
    let model=previewDesk()
    NavigationStack{TakeFolio(id:model.notebook.takes.first?.id ?? UUID())}.environmentObject(model)
}
#endif
