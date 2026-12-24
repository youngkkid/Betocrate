import Foundation
struct NotebookStore {
    let url:URL
    static var main:Self{
        let base=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("SapChorus",isDirectory:true)
        return .init(url:base.appendingPathComponent("notebook.json"))
    }
    func load() throws->Notebook{
        let bytes:Data
        do{bytes=try Data(contentsOf:url)}
        catch let error as CocoaError where error.code == .fileReadNoSuchFile{return Notebook()}
        let book=try JSONDecoder().decode(Notebook.self,from:bytes)
        guard book.validForStorage else{throw StorageFailure.invalidNotebook}
        return book
    }
    private enum StorageFailure:Error{case invalidNotebook}
    func save(_ value:Notebook)throws{
        guard value.validForStorage else{throw StorageFailure.invalidNotebook}
        try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        try JSONEncoder().encode(value).write(to:url,options:.atomic)
    }
}
