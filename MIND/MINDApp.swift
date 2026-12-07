import SwiftUI
import AVKit

@main struct MINDApp: App { var body: some Scene { WindowGroup { Feed() } } }

final class Playback: ObservableObject {
    let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    func load(_ name: String) {
        player.pause(); looper?.disableLooping(); looper = nil; player.removeAllItems()
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp4") else { return }
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url)); player.play()
    }
}
struct Movie: UIViewRepresentable {
    let player: AVPlayer
    class Surface: UIView { override class var layerClass: AnyClass { AVPlayerLayer.self } }
    func makeUIView(context: Context) -> Surface { let v = Surface(); let l = v.layer as! AVPlayerLayer; l.player = player; l.videoGravity = .resizeAspectFill; return v }
    func updateUIView(_ uiView: Surface, context: Context) { (uiView.layer as! AVPlayerLayer).player = player }
}
struct Feed: View {
    let names = ["video-01a0665a", "video-2817c6f4", "video-31d9c1af", "video-9e164025"]
    @StateObject private var playback = Playback()
    @Environment(\.scenePhase) private var phase
    @State private var index = 0
    @State private var muted = false
    @State private var sheet = false
    @State private var draft = ""
    @AppStorage("likes") private var likesData = Data()
    @AppStorage("comments") private var commentsData = Data()
    var likes: [String: Bool] { (try? JSONDecoder().decode([String:Bool].self, from: likesData)) ?? [:] }
    var comments: [String:[String]] { (try? JSONDecoder().decode([String:[String]].self, from: commentsData)) ?? [:] }
    var key: String { names[index] }
    func move(_ delta: Int) { index = (index + delta + names.count) % names.count; playback.load(key) }
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()
                Movie(player: playback.player).frame(width: geo.size.width, height: geo.size.height).clipped().ignoresSafeArea()
                    .gesture(DragGesture(minimumDistance: 35).onEnded { value in if abs(value.translation.height) > abs(value.translation.width) { move(value.translation.height < 0 ? 1 : -1) } })
                    .onTapGesture { if playback.player.timeControlStatus == .playing { playback.player.pause() } else { playback.player.play() } }
                VStack { HStack { Text("MIND").font(.title.bold()).tracking(4); Spacer(); Text("추천").bold(); Spacer(); Text("\(index+1) / \(names.count)").font(.caption) }.padding(); Spacer(); HStack(alignment: .bottom) { VStack(alignment: .leading, spacing: 8) { Text("오늘의 신앙 영상").font(.headline); Text("#기독교 #믿음 #묵상").font(.caption) }; Spacer(); VStack(spacing: 22) {
                    Button { var x = likes; x[key] = !(x[key] ?? false); likesData = (try? JSONEncoder().encode(x)) ?? Data() } label: { VStack { Image(systemName: likes[key] == true ? "heart.fill" : "heart").font(.system(size: 32)).foregroundStyle(likes[key] == true ? Color.red : Color.white); Text(likes[key] == true ? "1" : "0") } }
                    Button { draft = ""; sheet = true } label: { VStack { Image(systemName: "bubble.right").font(.system(size: 30)); Text("\(comments[key]?.count ?? 0)") } }
                    Button { muted.toggle(); playback.player.isMuted = muted } label: { Image(systemName: muted ? "speaker.slash" : "speaker.wave.2").font(.title2) }
                    Button { move(1) } label: { Image(systemName: "chevron.down").font(.title2) }
                }.buttonStyle(.plain) }.padding(24).background(LinearGradient(colors: [.clear,.black.opacity(0.65)], startPoint: .top, endPoint: .bottom)) }
            }.foregroundStyle(.white)
        }.preferredColorScheme(.dark)
        .onAppear { playback.load(key) }
        .onChange(of: phase) { p in if p == .active { if !sheet { playback.player.play() } } else { playback.player.pause() } }
        .sheet(isPresented: $sheet, onDismiss: { playback.player.play() }) {
            VStack(alignment: .leading) { HStack { Text("익명 댓글").font(.headline); Spacer(); Button("닫기") { sheet = false } }; ScrollView { VStack(alignment: .leading, spacing: 12) { ForEach(Array((comments[key] ?? []).enumerated()), id: \.offset) { item in VStack(alignment: .leading) { Text("익명").font(.caption).foregroundStyle(.secondary); Text(item.element) } } } .frame(maxWidth: .infinity, alignment: .leading) }; HStack { TextField("댓글을 남겨주세요", text: $draft).textFieldStyle(.roundedBorder); Button("등록") { let t = String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)); guard !t.isEmpty else { return }; var x = comments; x[key, default: []].append(t); commentsData = (try? JSONEncoder().encode(x)) ?? Data(); draft = "" } } }.padding().presentationDetents([.medium,.large]).onAppear { playback.player.pause() }
        }
    }
}
