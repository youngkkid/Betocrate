import Foundation

struct VerseLine: Codable, Identifiable, Equatable {
    var id = UUID()
    var text = ""
    var rhyme = ""
}
struct Stanza: Codable, Identifiable, Equatable {
    var id = UUID()
    var lines = [VerseLine()]
}
struct Manuscript: Codable, Identifiable, Equatable {
    var id = UUID()
    var title = ""
    var collection = ""
    var notes = ""
    var stanzas = [Stanza()]
    var updated = Date()
    var lines: [VerseLine] { stanzas.flatMap(\.lines) }
    var wordCount: Int { lines.map { VerseMetrics.words($0.text) }.reduce(0,+) }
    var characterCount: Int { lines.map { $0.text.count }.reduce(0,+) }
    var estimate: Int { lines.map { VerseMetrics.syllables($0.text) }.reduce(0,+) }
    var error: String? {
        if title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty { return "Give your poem a title." }
        if title.count > 80 || collection.count > 50 || notes.count > 2000 { return "Use at most 80 title, 50 collection and 2,000 note characters." }
        guard (1...20).contains(stanzas.count), stanzas.allSatisfy({ (1...20).contains($0.lines.count) }) else { return "Use 1–20 stanzas and 1–20 lines per stanza." }
        if lines.contains(where: { $0.text.count > 300 || $0.rhyme.count > 12 }) { return "Limit each line to 300 characters and each rhyme tag to 12." }
        if !lines.contains(where:{ !$0.text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }) { return "Write at least one nonblank line." }
        return nil
    }
    mutating func moveStanza(_ id:UUID, by delta:Int) {
        guard let i=stanzas.firstIndex(where:{$0.id==id}),stanzas.indices.contains(i+delta) else{return}
        stanzas.swapAt(i,i+delta)
    }
    mutating func moveLine(_ id:UUID,in stanza:UUID,by delta:Int) {
        guard let s=stanzas.firstIndex(where:{$0.id==stanza}),let i=stanzas[s].lines.firstIndex(where:{$0.id==id}),stanzas[s].lines.indices.contains(i+delta) else{return}
        stanzas[s].lines.swapAt(i,i+delta)
    }
    mutating func normalize() {
        title=title.trimmingCharacters(in:.whitespacesAndNewlines)
        collection=collection.trimmingCharacters(in:.whitespacesAndNewlines)
        for s in stanzas.indices { for i in stanzas[s].lines.indices {
            stanzas[s].lines[i].rhyme=stanzas[s].lines[i].rhyme.trimmingCharacters(in:.whitespacesAndNewlines).uppercased()
        }}
        updated=Date()
    }
}
enum VerseMetrics {
    static func matches(_ text: String, pattern: String) -> [String] {
        guard let regex=try? NSRegularExpression(pattern:pattern) else{return []}
        return regex.matches(in:text,range:NSRange(text.startIndex...,in:text)).compactMap {
            Range($0.range,in:text).map{String(text[$0])}
        }
    }
    static func words(_ text:String)->Int {
        matches(text,pattern:"[\\p{L}\\p{N}]+(?:['’][\\p{L}\\p{N}]+)*").count
    }
    static func syllables(_ text:String)->Int {
        matches(text.lowercased(),pattern:"[a-z]+").reduce(0) { total,word in
            var n=matches(word,pattern:"[aeiouy]+").count
            if word.hasSuffix("e"), n>1 {
                let beforeLE = word.dropLast(2).last
                let consonantLE = word.hasSuffix("le") && beforeLE.map{ !"aeiouy".contains($0) } == true
                if !consonantLE { n-=1 }
            }
            return total+max(1,n)
        }
    }
    static func pace(words:Int,seconds:Double)->Double? {
        guard words>0,seconds>0,seconds.isFinite else{return nil}
        let value=Double(words)*60/seconds
        return value.isFinite ? value.rounded() : nil
    }
}

struct RehearsalTake: Codable, Identifiable, Equatable {
    var id=UUID()
    var title:String
    var words:Int
    var seconds:Double
    var date=Date()
    var notes=""
    var pace:Double? { VerseMetrics.pace(words:words,seconds:seconds) }
}
enum Badge:String,Codable,CaseIterable,Identifiable {
    case ink, three, aloud, minute
    var id:String{rawValue}
    var title:String{switch self{case .ink:"First Ink";case .three:"Three Manuscripts";case .aloud:"Read Aloud";case .minute:"Workshop Hourglass"}}
    var detail:String{switch self{case .ink:"Save your first poem.";case .three:"Save three manuscripts.";case .aloud:"Record one timed rehearsal.";case .minute:"Record sixty active seconds."}}
    var symbol:String{switch self{case .ink:"pencil.tip";case .three:"books.vertical";case .aloud:"text.quote";case .minute:"hourglass"}}
    func progress(_ data:Notebook)->Double {
        switch self {case .ink:min(1,Double(data.poems.count));case .three:min(1,Double(data.poems.count)/3);case .aloud:min(1,Double(data.takes.count));case .minute:min(1,data.takes.map(\.seconds).reduce(0,+)/60)}
    }
}
struct Notebook:Codable,Equatable {
    var poems:[Manuscript]=[]
    var takes:[RehearsalTake]=[]
    var earned:Set<Badge>=[]
    var validForStorage:Bool{
        let stanzaIDs=poems.flatMap(\.stanzas).map(\.id)
        let lineIDs=poems.flatMap(\.lines).map(\.id)
        return Set(poems.map(\.id)).count==poems.count &&
            Set(takes.map(\.id)).count==takes.count &&
            Set(stanzaIDs).count==stanzaIDs.count && Set(lineIDs).count==lineIDs.count &&
            poems.allSatisfy{$0.error==nil && $0.updated.timeIntervalSinceReferenceDate.isFinite} &&
            takes.allSatisfy{ !$0.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty &&
                $0.title.count<=80 && $0.words>0 && $0.seconds>=0.1 && $0.seconds.isFinite &&
                $0.date.timeIntervalSinceReferenceDate.isFinite && $0.notes.count<=1000 }
    }
    mutating func earn(){for badge in Badge.allCases where badge.progress(self)>=1{earned.insert(badge)}}
}
struct ReadingTimer {
    private(set) var accumulated:Double=0
    private(set) var start:Double?
    var running:Bool{start != nil}
    mutating func resume(now:Double){if start==nil{start=now}}
    mutating func pause(now:Double){if let start{accumulated += max(0,now-start);self.start=nil}}
    func elapsed(now:Double)->Double{accumulated + (start.map{max(0,now-$0)} ?? 0)}
}
