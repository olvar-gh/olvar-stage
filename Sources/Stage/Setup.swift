import AppKit
import SwiftUI

struct Setup: View {
  @ObservedObject var show: Show
  private let accent = Color(red: 0.77, green: 0.87, blue: 0.64)
  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        Spacer()
        Text("Olvar").font(.system(size: 62, weight: .medium)).tracking(-2).padding(.bottom, 10)
        Text("종합설계2  /  최종 제품 발표").foregroundStyle(.secondary).font(.system(size: 15))
        Spacer()
        Group {
          hint("도입부 넘기기", "←   →")
          hint("시연 중 다음 장면", "⌘  Return")
          hint("시연 중 이전 장면", "⇧  ⌘  Return")
          hint("발표 준비로 돌아오기", "Esc")
        }
        Spacer().frame(height: 39)
      }.padding(.horizontal, 31).frame(width: 326).background {
        GeometryReader { g in
          Image(nsImage: NSImage(contentsOf: Show.assets.appendingPathComponent("media/leaf.png"))!)
            .resizable().scaledToFill().frame(
              width: g.size.width, height: g.size.height, alignment: .trailing
            )
            .overlay(
              LinearGradient(
                colors: [.black.opacity(0.33), .black.opacity(0.87), .black], startPoint: .top,
                endPoint: .bottom)
            ).clipped()
        }
      }
      VStack(alignment: .leading, spacing: 15) {
        Text("발표 준비").font(.system(size: 25, weight: .bold))
        HStack {
          Text("웹").font(.headline)
          Spacer()
          Button("웹 미리보기") { show.showScene(6) }.disabled(!show.webOK)
        }.padding(.top, 6)
        Picker("표시할 웹", selection: $show.useURL) {
          Text("리허설용 예제 데이터").tag(false)
          Text("직접 연결").tag(true)
        }.labelsHidden().pickerStyle(.segmented)
        if show.useURL {
          HStack {
            TextField("웹 주소", text: $show.address, prompt: Text("http://localhost:8081")).onSubmit {
              show.loadWeb()
            }
            Button("열기") { show.loadWeb() }
          }
        }
        status(show.webMessage, show.webOK)
        Divider()
        HStack {
          Text("iOS Simulator").font(.headline)
          Spacer()
          Button("iOS 미리보기") { show.showScene(7) }.disabled(!show.phoneOK)
        }
        HStack {
          Picker("iPhone", selection: $show.choice) {
            if show.devices.isEmpty { Text("기기 없음").tag("") }
            ForEach(show.devices) { d in
              Text("\(d.name)  ·  iOS \(d.system)").tag(d.id)
            }
          }.labelsHidden().disabled(show.busy)
          Button {
            show.refresh()
          } label: {
            Image(systemName: "arrow.clockwise")
          }.help("기기 목록 새로 고침").disabled(show.busy)
        }
        HStack {
          TextField("앱 ID", text: $show.bundle, prompt: Text("현재 기기 화면 사용")).disabled(show.busy)
          Button(show.busy ? "연결 중" : (show.phoneOK ? "다시 연결" : "연결")) { show.connect() }.disabled(
            show.busy || show.choice.isEmpty)
        }
        status(show.phoneMessage, show.phoneOK)
        Spacer(minLength: 2)
        Divider()
        HStack {
          Button("도입부만 보기") { show.showScene(0, review: true) }.disabled(!show.deckOK)
          Spacer()
          Button {
            show.showScene(0)
          } label: {
            Label("발표 시작", systemImage: "play.fill").frame(minWidth: 94)
          }
          .buttonStyle(.borderedProminent).controlSize(.large).tint(accent).foregroundColor(.black)
          .disabled(!show.allReady)
        }
      }.padding(.horizontal, 34).padding(.vertical, 30).frame(width: 484)
    }.frame(width: 810, height: 536).background(Color(white: 0.103)).preferredColorScheme(.dark)
  }
  func status(_ caption: String, _ ok: Bool) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 7) {
      Image(systemName: ok ? "checkmark.circle.fill" : "circle").foregroundStyle(
        ok ? accent : .secondary)
      Text(caption).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2).fixedSize(
        horizontal: false, vertical: true)
    }
  }
  func hint(_ label: String, _ key: String) -> some View {
    HStack {
      Text(label).foregroundStyle(.secondary)
      Spacer()
      Text(key).fontWeight(.medium)
    }
    .font(.system(size: 13)).padding(.vertical, 6)
  }
}
