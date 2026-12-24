import SwiftUI
import Foundation

@MainActor final class DeskModel:ObservableObject {
    @Published private(set) var notebook=Notebook()
    @Published var error:String?
    @Published var newBadge:String?
    @Published var onboarded:Bool{didSet{prefs.set(onboarded,forKey:"onboarded")}}
    @Published var estimates:Bool{didSet{prefs.set(estimates,forKey:"estimates")}}
    @Published var ruled:Bool{didSet{prefs.set(ruled,forKey:"ruled")}}
    private let store:NotebookStore
    private let prefs:UserDefaults
    private var healthy=true
    init(store:NotebookStore = .main,prefs:UserDefaults = .standard){
        self.store=store;self.prefs=prefs
        onboarded=prefs.bool(forKey:"onboarded")
        estimates=prefs.object(forKey:"estimates") as? Bool ?? true
        ruled=prefs.object(forKey:"ruled") as? Bool ?? true
        do{notebook=try store.load()}catch{healthy=false;self.error="Could not read your notebook. Existing data is unchanged. Relaunch after checking storage."}
    }
    var collections:[String] {
        var names:[String:String]=[:]
        for poem in notebook.poems.sorted(by:{$0.updated>$1.updated}) where !poem.collection.isEmpty {
            names[poem.collection.lowercased()] = names[poem.collection.lowercased()] ?? poem.collection
        }
        return names.values.sorted{ $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
    func poems(query:String,collection:String?)->[Manuscript]{
        notebook.poems.filter { p in
            (collection==nil || p.collection.lowercased()==collection?.lowercased()) &&
            (query.isEmpty || p.title.localizedCaseInsensitiveContains(query) || p.lines.contains{ $0.text.localizedCaseInsensitiveContains(query) })
        }.sorted{$0.updated>$1.updated}
    }
    @discardableResult func change(_ modify:(inout Notebook)->Void)->Bool{
        guard healthy else{error="Notebook unavailable. Your original file is protected.";return false}
        var next=notebook;modify(&next);next.earn()
        do{
            try store.save(next)
            let earned=next.earned.subtracting(notebook.earned)
            notebook=next
            if let badge=Badge.allCases.first(where:{earned.contains($0)}){newBadge=badge.title}
            return true
        }catch{self.error="Could not save. Keep your draft and try again.";return false}
    }
    func save(_ draft:Manuscript)->Bool{
        var poem=draft;poem.normalize()
        guard poem.error==nil else{error=poem.error;return false}
        return change{book in if let index=book.poems.firstIndex(where:{$0.id==poem.id}){book.poems[index]=poem}else{book.poems.append(poem)}}
    }
    func removePoem(_ id:UUID)->Bool{change{$0.poems.removeAll{$0.id==id}}}
    func record(_ take:RehearsalTake)->Bool{
        guard take.words>0,take.seconds>=0.1,take.seconds.isFinite,take.notes.count<=1000 else{error="Read at least one word for 0.1 seconds and keep notes under 1,000 characters.";return false}
        return change{$0.takes.insert(take,at:0)}
    }
    func editTake(_ id:UUID,notes:String)->Bool{
        guard notes.count<=1000 else{error="Keep notes under 1,000 characters.";return false}
        return change{book in if let i=book.takes.firstIndex(where:{$0.id==id}){book.takes[i].notes=notes}}
    }
    func removeTake(_ id:UUID)->Bool{change{$0.takes.removeAll{$0.id==id}}}
    #if DEBUG
    func sample(){
        let verse=Manuscript(title:"The doorway of snow",collection:"Winter notes",notes:"Try a longer pause.",stanzas:[Stanza(lines:[VerseLine(text:"Soft light across the floor",rhyme:"A"),VerseLine(text:"A quiet winter door",rhyme:"A")])])
        if save(verse){onboarded=true}
    }
    #endif
}

#if DEBUG
@MainActor func previewDesk()->DeskModel{
    let id=UUID().uuidString
    let url=FileManager.default.temporaryDirectory.appendingPathComponent("BetocratePreview-"+id).appendingPathComponent("book.json")
    let desk=DeskModel(store:.init(url:url),prefs:UserDefaults(suiteName:"BetocratePreview-"+id) ?? .standard)
    _=desk.save(Manuscript(title:"A lantern in the garden",collection:"Evening",notes:"Read slowly.",stanzas:[Stanza(lines:[VerseLine(text:"The lantern wakes",rhyme:"A"),VerseLine(text:"The branch bends",rhyme:"B")])]))
    _=desk.record(RehearsalTake(title:"A lantern in the garden",words:6,seconds:12))
    desk.newBadge=nil
    return desk
}
#endif
