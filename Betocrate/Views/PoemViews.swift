import SwiftUI
struct PoemEditor:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.dismiss) var dismiss
    @State var draft:Manuscript
    let editing:Bool
    let original:Manuscript
    @State private var discard=false
    @FocusState private var field:String?
    init(draft:Manuscript,editing:Bool){_draft=State(initialValue:draft);self.original=draft;self.editing=editing}
    var body:some View{
        Folio{
            Chapter(number:"Draft / ink",title:editing ? "Revise your poem":"A new poem",subtitle:"Each stanza breathes. Move and label lines as you revise.")
            SectionPaper{
                Text("TITLE").font(.caption.monospaced().weight(.bold))
                TextField("Poem title",text:$draft.title).font(.system(.title3,design:.serif)).focused($field,equals:"title").submitLabel(.done).onSubmit{field=nil}.accessibilityIdentifier("poemTitle")
                Divider()
                Text("COLLECTION (OPTIONAL)").font(.caption.monospaced().weight(.bold))
                TextField("Collection name",text:$draft.collection).focused($field,equals:"collection").submitLabel(.done).onSubmit{field=nil}.accessibilityIdentifier("collectionName")
                Divider()
                Text("DRAFT NOTES").font(.caption.monospaced().weight(.bold))
                TextField("Notes and revisions",text:$draft.notes,axis:.vertical).lineLimit(2...5).focused($field,equals:"notes")
            }
            ForEach($draft.stanzas){$stanza in
                let sID=stanza.id
                let sIndex=draft.stanzas.firstIndex(where:{$0.id==sID}) ?? 0
                SectionPaper{
                    HStack{
                        Text("STANZA \(sIndex+1)").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                        Spacer()
                        control("arrow.up","Move stanza up",disabled:sIndex==0){field=nil;draft.moveStanza(sID,by:-1)}
                        control("arrow.down","Move stanza down",disabled:sIndex==draft.stanzas.count-1){field=nil;draft.moveStanza(sID,by:1)}
                    }
                    ForEach($stanza.lines){$line in
                        let lID=line.id
                        let lIndex=stanza.lines.firstIndex(where:{$0.id==lID}) ?? 0
                        VStack(alignment:.leading,spacing:5){
                            HStack(alignment:.top,spacing:6){
                                Text(String(format:"%02d",lIndex+1)).font(.caption.monospaced()).foregroundStyle(Ink.accentText).padding(.top,9)
                                TextField("Write a line",text:$line.text,axis:.vertical).font(.system(.body,design:.serif)).lineLimit(1...5)
                                    .padding(8).background(Ink.paper).focused($field,equals:lID.uuidString)
                                    .accessibilityLabel("Stanza \(sIndex+1), line \(lIndex+1)").accessibilityIdentifier("lineText")
                            }
                            HStack{
                                TextField("Rhyme tag",text:$line.rhyme).font(.caption.monospaced()).padding(7)
                                    .background(Ink.paper).focused($field,equals:lID.uuidString+"tag").submitLabel(.done).onSubmit{field=nil}
                                    .accessibilityLabel("Rhyme tag for line \(lIndex+1)")
                                control("arrow.up","Move line up",disabled:lIndex==0){field=nil;draft.moveLine(lID,in:sID,by:-1)}
                                control("arrow.down","Move line down",disabled:lIndex==stanza.lines.count-1){field=nil;draft.moveLine(lID,in:sID,by:1)}
                                control("minus.circle","Remove line",disabled:stanza.lines.count<=1){field=nil;stanza.lines.removeAll{$0.id==lID}}
                            }
                        }
                        Divider()
                    }
                    Button{stanza.lines.append(VerseLine())}label:{Label("Add line",systemImage:"plus")}.frame(minHeight:44).disabled(stanza.lines.count>=20)
                    if draft.stanzas.count>1{Button("Remove stanza",role:.destructive){field=nil;draft.stanzas.removeAll{$0.id==sID}}.frame(minHeight:44)}
                }
            }
            Button{draft.stanzas.append(Stanza())}label:{Label("Add stanza",systemImage:"plus.square")}.frame(minHeight:48).disabled(draft.stanzas.count>=20)
            if field != nil{Button("Done typing"){field=nil}.frame(minHeight:44)}
            Button("Save poem",action:save).buttonStyle(InkButton())
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden()
            .toolbar{
                ToolbarItem(placement:.topBarLeading){Button("Cancel"){if draft != original{discard=true}else{dismiss()}}}
                ToolbarItem(placement:.topBarTrailing){Button("Save",action:save).accessibilityIdentifier("poemSave")}
                if field != nil{ToolbarItem(placement:.topBarTrailing){Button("Done"){field=nil}.accessibilityIdentifier("editorDone")}}
            }
            .confirmationDialog("Discard changes?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep writing",role:.cancel){}}
    }
    func control(_ icon:String,_ label:String,disabled:Bool,action:@escaping()->Void)->some View{
        Button(action:action){Image(systemName:icon).font(.subheadline.weight(.semibold)).frame(width:44,height:44)}
            .buttonStyle(.plain).foregroundStyle(Ink.accentText).opacity(disabled ? 0.35:1).disabled(disabled).accessibilityLabel(label)
    }
    func save(){field=nil;if model.save(draft){dismiss()}}
}
struct PoemFolio:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.dismiss) var dismiss
    let id:UUID
    let navigate:(Destination)->Void
    @State private var deleting=false
    var body:some View{
        Folio{
            if let poem=model.notebook.poems.first(where:{$0.id==id}){
                Chapter(number:poem.collection.isEmpty ? "Loose leaf":poem.collection,title:poem.title,subtitle:"\(countText(poem.stanzas.count,"stanza")) · \(countText(poem.lines.count,"line")) · \(countText(poem.wordCount,"word"))")
                SectionPaper{
                    ForEach(Array(poem.stanzas.enumerated()),id:\.element.id){pair in
                        Text("0\(pair.offset+1)").font(.caption.monospaced()).foregroundStyle(Ink.accentText)
                        ForEach(pair.element.lines){line in
                            VStack(alignment:.leading,spacing:7){
                                Text(line.text.isEmpty ? "—":line.text).font(.system(.title3,design:.serif)).fixedSize(horizontal:false,vertical:true)
                                if model.ruled{Rectangle().fill(Ink.rule).frame(height:1)}
                            }
                        }
                    }
                }
                if !poem.notes.isEmpty{SectionPaper{Text("DRAFT NOTES").font(.caption.monospaced().weight(.bold));Text(poem.notes).font(.body)}}
                Button("Line atlas"){navigate(.atlas(id))}.buttonStyle(InkButton())
                Button("Rehearse reading"){navigate(.rehearse(id))}.buttonStyle(InkButton()).disabled(poem.wordCount==0)
                Button("Edit poem"){navigate(.edit(id))}.frame(maxWidth:.infinity,minHeight:48)
                Button("Delete poem",role:.destructive){deleting=true}.frame(maxWidth:.infinity,minHeight:48)
            }else{Blank(title:"Missing manuscript",description:"This poem is no longer in your notebook.")}
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Delete this poem?",isPresented:$deleting,titleVisibility:.visible){Button("Delete poem",role:.destructive){if model.removePoem(id){dismiss()}};Button("Cancel",role:.cancel){}}
            message:{Text("Earlier reading takes will remain in your archive.")}
    }
}
struct LineAtlas:View{
    @EnvironmentObject var model:DeskModel
    let id:UUID
    var body:some View{
        Folio{
            if let poem=model.notebook.poems.first(where:{$0.id==id}){
                Chapter(number:"II / Line atlas",title:"A map of the verse.",subtitle:poem.title)
                SectionPaper{
                    metric("Lines",poem.lines.count);metric("Words",poem.wordCount);metric("Characters",poem.characterCount)
                    if model.estimates{metric("Estimated English syllables",poem.estimate)}
                    Text("Characters include spaces and punctuation, excluding line breaks. Syllables are an approximate English vowel-group heuristic, not pronunciation.").font(.caption)
                }
                ForEach(Array(poem.stanzas.enumerated()),id:\.element.id){pair in
                    SectionPaper{
                        Text("STANZA \(pair.offset+1)").font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.accentText)
                        ForEach(Array(pair.element.lines.enumerated()),id:\.element.id){item in
                            VStack(alignment:.leading,spacing:5){
                                Text(item.element.text.isEmpty ? "(Blank line)":item.element.text).font(.system(.body,design:.serif))
                                HStack(alignment:.top){
                                    Text("Line \(item.offset+1) · \(VerseMetrics.words(item.element.text)) words · \(item.element.text.count) chars").font(.caption)
                                    Spacer(minLength:3)
                                    if !item.element.rhyme.isEmpty{Text(item.element.rhyme).font(.caption.monospaced().weight(.bold)).padding(6).background(Ink.paper)}
                                }
                                if model.estimates{Text("~\(VerseMetrics.syllables(item.element.text)) syllables").font(.caption).foregroundStyle(Ink.accentText)}
                            }.padding(.vertical,6)
                            Divider()
                        }
                    }
                }
                Text("Rhyme tags are your own labels. Identical tags indicate a family you assigned, not an automatic rhyme prediction.").font(.caption)
            }else{Blank(title:"Poem unavailable",description:"This manuscript was removed.")}
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
    func metric(_ name:String,_ n:Int)->some View{HStack{Text(name).font(.body);Spacer();Text("\(n)").font(.title2.monospacedDigit().weight(.heavy)).foregroundStyle(Ink.accentText)}}
}
struct Collections:View{
    @EnvironmentObject var model:DeskModel
    let select:(String?)->Void
    var body:some View{
        Folio{
            Chapter(number:"II / Shelf index",title:"Collections",subtitle:"Your saved collection labels, grouped by name.")
            if model.collections.isEmpty{Blank(title:"No collections yet",description:"Give one of your poems a collection name in the editor.")}
            ForEach(model.collections,id:\.self){name in
                Button{select(name)}label:{SectionPaper{Text(name).font(.system(.title2,design:.serif,weight:.bold));Text("\(countText(model.poems(query:"",collection:name).count,"manuscript"))").font(.caption)}}.buttonStyle(.plain)
            }
            Button("All manuscripts"){select(nil)}.buttonStyle(InkButton())
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
#Preview{NavigationStack{PoemEditor(draft:Manuscript(),editing:false)}.environmentObject(DeskModel())}

#if DEBUG
#Preview("Poem folio"){
    let model=previewDesk()
    NavigationStack{PoemFolio(id:model.notebook.poems.first?.id ?? UUID()){_ in}}.environmentObject(model)
}
#Preview("Line atlas"){
    let model=previewDesk()
    NavigationStack{LineAtlas(id:model.notebook.poems.first?.id ?? UUID())}.environmentObject(model)
}
#Preview("Collections"){NavigationStack{Collections{_ in}}.environmentObject(previewDesk())}
#endif
