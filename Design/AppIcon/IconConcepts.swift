import SwiftUI
import AppKit

let deep = Color(red: 0x12/255, green: 0x6B/255, blue: 0x44/255)
let bright = Color(red: 0x27/255, green: 0xA8/255, blue: 0x6E/255)
let bg = LinearGradient(colors: [bright, deep], startPoint: .top, endPoint: .bottom)

/// A: a 10-minute timer ring closing around a check.
struct ConceptA: View {
    var body: some View {
        ZStack {
            Rectangle().fill(bg)
            Circle()
                .trim(from: 0, to: 0.83)
                .stroke(.white, style: StrokeStyle(lineWidth: 96, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 560, height: 560)
            Path { p in
                p.move(to: CGPoint(x: 395, y: 520))
                p.addLine(to: CGPoint(x: 480, y: 610))
                p.addLine(to: CGPoint(x: 650, y: 420))
            }
            .stroke(.white, style: StrokeStyle(lineWidth: 84, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 1024, height: 1024)
    }
}

/// B: messy -> tidy. Three tilted pieces become a neat stack.
struct ConceptB: View {
    var body: some View {
        ZStack {
            Rectangle().fill(bg)
            // Left: scattered, faded
            Group {
                RoundedRectangle(cornerRadius: 34).frame(width: 230, height: 86).rotationEffect(.degrees(-24)).offset(x: -230, y: -150)
                RoundedRectangle(cornerRadius: 34).frame(width: 200, height: 86).rotationEffect(.degrees(18)).offset(x: -260, y: 20)
                RoundedRectangle(cornerRadius: 34).frame(width: 250, height: 86).rotationEffect(.degrees(-8)).offset(x: -215, y: 185)
            }
            .foregroundStyle(.white.opacity(0.38))
            // Right: neat stack
            VStack(spacing: 28) {
                RoundedRectangle(cornerRadius: 34).frame(width: 300, height: 96)
                RoundedRectangle(cornerRadius: 34).frame(width: 300, height: 96)
                RoundedRectangle(cornerRadius: 34).frame(width: 300, height: 96)
            }
            .foregroundStyle(.white)
            .offset(x: 165)
        }
        .frame(width: 1024, height: 1024)
    }
}

/// C: a reset arrow wrapped around a neat stack.
struct ConceptC: View {
    var body: some View {
        ZStack {
            Rectangle().fill(bg)
            Circle()
                .trim(from: 0.08, to: 0.92)
                .stroke(.white, style: StrokeStyle(lineWidth: 80, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 600, height: 600)
            // Arrow head at the end of the arc (top, slightly left)
            Path { p in
                p.move(to: CGPoint(x: 300, y: 170))
                p.addLine(to: CGPoint(x: 430, y: 225))
                p.addLine(to: CGPoint(x: 330, y: 330))
                p.closeSubpath()
            }
            .fill(.white)
            .opacity(0)
            VStack(spacing: 22) {
                RoundedRectangle(cornerRadius: 26).frame(width: 250, height: 72)
                RoundedRectangle(cornerRadius: 26).frame(width: 250, height: 72)
                RoundedRectangle(cornerRadius: 26).frame(width: 250, height: 72)
            }
            .foregroundStyle(.white)
        }
        .frame(width: 1024, height: 1024)
    }
}

/// B2: scattered pieces become a neat stack of folded things (varied widths).
struct ConceptB2: View {
    var split = false
    var body: some View {
        ZStack {
            Rectangle().fill(bg)
            if split {
                // Before half a little darker.
                Rectangle().fill(.black.opacity(0.14)).frame(width: 512).offset(x: -256)
            }
            Group {
                RoundedRectangle(cornerRadius: 30).frame(width: 210, height: 78).rotationEffect(.degrees(-28)).offset(x: -250, y: -170)
                RoundedRectangle(cornerRadius: 30).frame(width: 170, height: 78).rotationEffect(.degrees(22)).offset(x: -280, y: 10)
                RoundedRectangle(cornerRadius: 30).frame(width: 240, height: 78).rotationEffect(.degrees(-10)).offset(x: -225, y: 190)
            }
            .foregroundStyle(.white.opacity(0.4))
            VStack(spacing: 24) {
                RoundedRectangle(cornerRadius: 32).frame(width: 230, height: 92)
                RoundedRectangle(cornerRadius: 34).frame(width: 290, height: 100)
                RoundedRectangle(cornerRadius: 36).frame(width: 340, height: 108)
            }
            .foregroundStyle(.white)
            .offset(x: 170, y: 30)
        }
        .frame(width: 1024, height: 1024)
    }
}

struct Sheet: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: 60) {
            ForEach(0..<3) { i in
                VStack(spacing: 24) {
                    tile(i).frame(width: 1024, height: 1024).scaleEffect(0.3).frame(width: 307, height: 307)
                        .clipShape(.rect(cornerRadius: 70, style: .continuous))
                    HStack(spacing: 16) {
                        tile(i).frame(width: 1024, height: 1024).scaleEffect(60.0/1024).frame(width: 60, height: 60)
                            .clipShape(.rect(cornerRadius: 14, style: .continuous))
                        tile(i).frame(width: 1024, height: 1024).scaleEffect(40.0/1024).frame(width: 40, height: 40)
                            .clipShape(.rect(cornerRadius: 9, style: .continuous))
                    }
                    Text(["B  Messy → tidy", "B2  Folded stack", "B3  Folded stack, split"][i]).font(.system(size: 22, weight: .semibold))
                }
            }
        }
        .padding(40)
        .background(Color(white: 0.95))
    }
    @ViewBuilder func tile(_ i: Int) -> some View {
        switch i { case 0: ConceptB(); case 1: ConceptB2(); default: ConceptB2(split: true) }
    }
}

@MainActor func save<V: View>(_ view: V, _ path: String, scale: CGFloat = 1) {
    let r = ImageRenderer(content: view); r.scale = scale
    guard let cg = r.cgImage else { print("fail", path); return }
    let rep = NSBitmapImageRep(cgImage: cg)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
MainActor.assumeIsolated {
    save(Sheet(), "/tmp/iconwork/sheet2.png")
    save(ConceptB2(), "/tmp/iconwork/B2.png")
    save(ConceptB2(split: true), "/tmp/iconwork/B3.png")
}
print("ok")
