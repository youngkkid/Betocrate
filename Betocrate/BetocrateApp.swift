import SwiftUI

@main struct BetocrateApp:App{
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model=DeskModel()
    var body:some Scene{
        WindowGroup{Entry().environmentObject(model).preferredColorScheme(.light).environment(\.locale,Locale(identifier:"en_US"))}
    }
}
struct Entry:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.accessibilityReduceMotion) var reduce
    @State private var splash=true
    var body:some View{
        ZStack{
            if splash{Splash()}else if !model.onboarded{Welcome()}else{ManuscriptDesk()}
            if let badge=model.newBadge,!splash,model.onboarded{
                VStack{Spacer();Button{model.newBadge=nil}label:{Label("Earned: \(badge)",systemImage:"leaf.fill").font(.callout.weight(.bold)).padding(14).foregroundStyle(Ink.fog).background(Ink.text,in:.capsule).accessibilityHint("Dismiss achievement notice")}.buttonStyle(.plain).padding(.bottom,12)}
                    .task(id:badge){try? await Task.sleep(for:.seconds(3));if !Task.isCancelled,model.newBadge==badge{model.newBadge=nil}}
                    .transition(.opacity)
            }
        }.animation(reduce ? nil:.easeOut(duration:0.25),value:model.newBadge)
            .task{try? await Task.sleep(for:.milliseconds(600));withAnimation(reduce ? nil:.easeOut(duration:0.22)){splash=false}}
            .alert("Betocrate",isPresented:Binding(get:{model.error != nil},set:{if !$0{model.error=nil}})){Button("OK",role:.cancel){model.error=nil}}message:{Text(model.error ?? "")}
    }
}
struct Splash:View{
    @State private var reveal=false
    @Environment(\.accessibilityReduceMotion) var reduce
    var body:some View{
        VStack(spacing:16){
            Image(systemName:"pencil.tip.crop.circle").font(.system(size:65,weight:.thin)).foregroundStyle(Ink.accent)
            Text("Betocrate").font(.system(.largeTitle,design:.serif,weight:.heavy))
            VStack(alignment:.leading,spacing:6){ForEach(0..<3){i in Rectangle().fill(Ink.accent).frame(width:reveal || reduce ? CGFloat([112,82,97][i]):12,height:2)}}
            Text("WRITE · REVISE · SPEAK").font(.caption.monospaced()).tracking(2)
        }.foregroundStyle(Ink.fog).frame(maxWidth:.infinity,maxHeight:.infinity).background(Ink.text.ignoresSafeArea())
            .onAppear{withAnimation(reduce ? nil:.easeOut(duration:0.45)){reveal=true}}
    }
}
struct Welcome:View{
    @EnvironmentObject var model:DeskModel
    @Environment(\.accessibilityReduceMotion) var reduce
    @State private var page=0
    var body:some View{
        Folio{
            HStack{Text("SAP / CHORUS").font(.caption.monospaced().weight(.bold)).tracking(3);Spacer();Text("0\(page+1) / 02").font(.caption.monospaced())}
            SectionPaper{
                Image(systemName:page==0 ? "pencil.line":"hourglass").font(.system(size:58,weight:.thin)).foregroundStyle(Ink.accentText).accessibilityHidden(true)
                Text(page==0 ? "Give the line room to breathe." : "Read what you have written.").font(.system(.largeTitle,design:.serif,weight:.heavy))
                Text(page==0 ? "Keep a manuscript of movable stanzas. Tag rhyme families yourself and inspect a line-by-line atlas." : "Rehearse aloud at your own pace. A timer logs active reading time, without recording your microphone.").font(.title3)
            }
            Button(page==0 ? "Continue":"Open notebook"){
                if page==0{withAnimation(reduce ? nil:.easeOut){page=1}}else{model.onboarded=true}
            }.buttonStyle(InkButton())
            #if DEBUG
            if page==1{Button("Explore with a sample poem"){model.sample()}.frame(minHeight:44)}
            #endif
            Text("PRIVATE NOTEBOOK · OFFLINE").font(.caption.monospaced()).tracking(1).foregroundStyle(Ink.accentText)
        }
    }
}
enum Destination:Hashable{case new,poem(UUID),edit(UUID),atlas(UUID),rehearse(UUID),collections,archive,take(UUID),achievements,settings}
struct ManuscriptDesk:View{
    @EnvironmentObject var model:DeskModel
    @State private var path=NavigationPath()
    @State private var query=""
    @State private var collection:String?
    var body:some View{
        NavigationStack(path:$path){
            Folio{
                Chapter(number:"I / The writing room",title:"Your manuscripts.",subtitle:"Make a small room for a large feeling.")
                Button{path.append(Destination.new)}label:{Label("New poem",systemImage:"plus")}.buttonStyle(InkButton())
                HStack{
                    TextField("Search poems",text:$query).padding(10).background(Ink.fog).accessibilityLabel("Search poems")
                    Menu{Button("All collections"){collection=nil};ForEach(model.collections,id:\.self){name in Button(name){collection=name}}}label:{Image(systemName:"line.3.horizontal.decrease.circle").font(.title2).frame(width:44,height:44)}
                        .accessibilityLabel("Filter by collection")
                }
                if let collection{Button{self.collection=nil}label:{Label(collection,systemImage:"xmark.circle").font(.caption.weight(.bold))}.accessibilityLabel("Clear collection filter")}
                let results=model.poems(query:query,collection:collection)
                if results.isEmpty{Blank(title:"An unwritten page",description:model.notebook.poems.isEmpty ? "Create a poem to build your own manuscript shelf.":"No manuscripts match this search.")}
                ForEach(results){poem in
                    Button{path.append(Destination.poem(poem.id))}label:{
                        SectionPaper{
                            Text(poem.collection.isEmpty ? "UNCOLLECTED":poem.collection.uppercased()).font(.caption.monospaced()).foregroundStyle(Ink.accentText)
                            Text(poem.title).font(.system(.title2,design:.serif,weight:.bold))
                            if let first=poem.lines.first(where:{!$0.text.isEmpty}){Text(first.text).font(.system(.body,design:.serif)).italic().lineLimit(2)}
                            Text("\(countText(poem.stanzas.count,"stanza")) · \(countText(poem.wordCount,"word"))").font(.caption.monospacedDigit())
                        }
                    }.buttonStyle(.plain).accessibilityLabel(poem.title)
                }
                SectionPaper{
                    Text("THE INDEX").font(.caption.monospaced().weight(.bold)).tracking(2).foregroundStyle(Ink.accentText)
                    Button{path.append(Destination.collections)}label:{IndexRow(index:"II",title:"Collections",caption:"Organize the shelf",icon:"books.vertical")}.buttonStyle(.plain)
                    Divider()
                    Button{path.append(Destination.archive)}label:{IndexRow(index:"III",title:"Rehearsal archive",caption:"Past timed readings",icon:"hourglass")}.buttonStyle(.plain)
                    Divider()
                    Button{path.append(Destination.achievements)}label:{IndexRow(index:"IV",title:"Achievements",caption:"Milestones earned",icon:"leaf")}.buttonStyle(.plain)
                    Divider()
                    Button{path.append(Destination.settings)}label:{IndexRow(index:"V",title:"Settings",caption:"Make the page your own",icon:"slider.horizontal.3")}.buttonStyle(.plain)
                }
            }.toolbar(.hidden,for:.navigationBar)
            .navigationDestination(for:Destination.self){route in
                switch route{
                case .new:PoemEditor(draft:Manuscript(),editing:false)
                case .edit(let id):if let poem=model.notebook.poems.first(where:{$0.id==id}){PoemEditor(draft:poem,editing:true)}
                case .poem(let id):PoemFolio(id:id){path.append($0)}
                case .atlas(let id):LineAtlas(id:id)
                case .rehearse(let id):if let poem=model.notebook.poems.first(where:{$0.id==id}){Rehearsal(poem:poem)}
                case .collections:Collections{selected in collection=selected;path=NavigationPath()}
                case .archive:Archive{path.append(Destination.take($0))}
                case .take(let id):TakeFolio(id:id)
                case .achievements:Achievements()
                case .settings:Settings()
                }
            }
        }.tint(Ink.accentText)
    }
}
#Preview{ManuscriptDesk().environmentObject(DeskModel())}
