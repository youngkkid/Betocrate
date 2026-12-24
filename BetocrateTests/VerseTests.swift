import XCTest
@testable import Betocrate
final class VerseTests:XCTestCase{
    func testMetrics(){
        XCTAssertEqual(VerseMetrics.words("A quiet winter door"),4)
        XCTAssertEqual(VerseMetrics.words("Don't stop — 42"),3)
        XCTAssertEqual(VerseMetrics.syllables("silent make table sky"),6)
        XCTAssertEqual(VerseMetrics.syllables("42 !!!"),0)
        XCTAssertEqual(VerseMetrics.pace(words:40,seconds:30),80)
        XCTAssertNil(VerseMetrics.pace(words:40,seconds:0))
    }
    func testOrderAndValidation(){
        var p=Manuscript(title:"")
        XCTAssertNotNil(p.error)
        p.title="Poem";p.stanzas=[Stanza(lines:[VerseLine(text:"First",rhyme:"a"),VerseLine(text:"Second")]),Stanza(lines:[VerseLine(text:"Third")])]
        XCTAssertNil(p.error)
        let id=p.stanzas[0].id, line=p.stanzas[0].lines[0].id
        p.moveLine(line,in:id,by:1)
        XCTAssertEqual(p.lines.map(\.text),["Second","First","Third"])
        p.moveStanza(id,by:1)
        XCTAssertEqual(p.lines.map(\.text),["Third","Second","First"])
        p.normalize();XCTAssertEqual(p.lines.last?.rhyme,"A")
    }
    func testMonotonicPause(){
        var timer=ReadingTimer()
        timer.resume(now:100);timer.pause(now:105);XCTAssertEqual(timer.elapsed(now:110),5)
        timer.resume(now:200);XCTAssertEqual(timer.elapsed(now:203),8)
        timer.pause(now:204);XCTAssertEqual(timer.elapsed(now:900),9)
    }
    func testStoreAndMilestones()throws{
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:folder)}
        let store=NotebookStore(url:folder.appendingPathComponent("book.json"))
        XCTAssertEqual(try store.load(),Notebook())
        var book=Notebook(poems:[Manuscript(title:"A",stanzas:[Stanza(lines:[VerseLine(text:"A poem")])])],takes:[RehearsalTake(title:"A",words:2,seconds:65)])
        book.earn();XCTAssertEqual(book.earned,[.ink,.aloud,.minute])
        try store.save(book);XCTAssertEqual(try store.load(),book)
        book.poems=[];book.takes=[];book.earn();XCTAssertEqual(book.earned,[.ink,.aloud,.minute])
        try Data("not json".utf8).write(to:store.url)
        XCTAssertThrowsError(try store.load())
        let invalid=Notebook(poems:[Manuscript(title:"")])
        let invalidBytes=try JSONEncoder().encode(invalid)
        try invalidBytes.write(to:store.url)
        XCTAssertThrowsError(try store.load())
        XCTAssertEqual(try Data(contentsOf:store.url),invalidBytes)
        let duplicate=Manuscript(title:"Valid",stanzas:[Stanza(lines:[VerseLine(text:"One")])])
        XCTAssertThrowsError(try store.save(Notebook(poems:[duplicate,duplicate])))
        XCTAssertEqual(try Data(contentsOf:store.url),invalidBytes)
        let invalidTake=Notebook(takes:[RehearsalTake(title:"A",words:0,seconds:1)])
        XCTAssertThrowsError(try store.save(invalidTake))
    }
}
