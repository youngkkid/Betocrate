import SwiftUI
enum Ink {
    static let paper=Color(red:0.961,green:0.925,blue:0.851)
    static let fog=Color(red:0.995,green:0.977,blue:0.929)
    static let green=Color(red:0.09,green:0.18,blue:0.137)
    static let copper=Color(red:0.64,green:0.286,blue:0.149)
    static let sage=Color(red:0.40,green:0.46,blue:0.38)
    static let rule=Color(red:0.82,green:0.77,blue:0.67)
}
struct Folio<Content:View>:View{
    @ViewBuilder var content:Content
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:22){content}
                .padding(20).frame(maxWidth:680).frame(maxWidth:.infinity,alignment:.leading)
        }.background(Ink.paper.ignoresSafeArea()).foregroundStyle(Ink.green)
            .scrollDismissesKeyboard(.interactively)
    }
}
struct Chapter:View{
    let number:String;let title:String;let subtitle:String
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            HStack{Text(number.uppercased()).font(.caption.monospaced().weight(.bold)).tracking(2);Rectangle().fill(Ink.copper).frame(height:1)}
                .foregroundStyle(Ink.copper)
            Text(title).font(.system(.largeTitle,design:.serif,weight:.heavy)).accessibilityAddTraits(.isHeader)
            Text(subtitle).font(.subheadline).foregroundStyle(Ink.green.opacity(0.86))
        }
    }
}
struct InkButton:ButtonStyle{
    func makeBody(configuration:Configuration)->some View{
        configuration.label.font(.system(.headline,design:.serif,weight:.bold))
            .padding(14).frame(maxWidth:.infinity,minHeight:48)
            .foregroundStyle(Ink.fog).background(Ink.green.opacity(configuration.isPressed ? 0.82:1))
            .clipShape(.rect(cornerRadius:3))
    }
}
struct SectionPaper<Content:View>:View{
    @ViewBuilder var content:Content
    var body:some View{
        VStack(alignment:.leading,spacing:12){content}
            .padding(16).frame(maxWidth:.infinity,alignment:.leading)
            .background(Ink.fog)
            .overlay(alignment:.leading){Rectangle().fill(Ink.copper).frame(width:3).accessibilityHidden(true)}
            .overlay(Rectangle().strokeBorder(Ink.rule,lineWidth:1).allowsHitTesting(false))
    }
}
struct Blank:View{
    let title:String;let description:String
    var body:some View{
        VStack(alignment:.leading,spacing:10){
            Image(systemName:"text.book.closed").font(.largeTitle).foregroundStyle(Ink.copper).accessibilityHidden(true)
            Text(title).font(.system(.title2,design:.serif,weight:.bold))
            Text(description).font(.body)
        }.padding(20).frame(maxWidth:.infinity,alignment:.leading)
            .overlay(Rectangle().strokeBorder(Ink.rule,style:StrokeStyle(lineWidth:1,dash:[5,4])))
    }
}
struct IndexRow:View{
    let index:String;let title:String;let caption:String;let icon:String
    var body:some View{
        HStack(alignment:.center,spacing:12){
            Text(index).font(.caption.monospaced().weight(.bold)).foregroundStyle(Ink.copper)
            VStack(alignment:.leading,spacing:4){
                Text(title).font(.system(.headline,design:.serif,weight:.bold))
                Text(caption).font(.caption).foregroundStyle(Ink.green.opacity(0.8))
            }
            Spacer(minLength:4)
            Image(systemName:icon).font(.title3).foregroundStyle(Ink.copper).accessibilityHidden(true)
        }.padding(.vertical,10).frame(minHeight:54).contentShape(Rectangle())
    }
}
func countText(_ n:Int,_ noun:String)->String{"\(n) "+noun+(n==1 ? "":"s")}
func timerText(_ s:Double)->String{
    let n=max(0,Int(s))
    return String(format:"%02d:%02d",locale:Locale(identifier:"en_US"),n/60,n%60)
}
#Preview {Folio{Chapter(number:"I",title:"Open your notebook",subtitle:"Write your next line.");SectionPaper{Text("Manuscript")}}}
