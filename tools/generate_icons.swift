// Uygulama ikonu ve açılış ekranı (splash) görsellerini üretir (13.7).
// Tasarım lib/core/widgets/app_logo.dart ile aynı: turuncu→kırmızı gradyan + beyaz alev.
//
// Çalıştırma (repo kökünden):  swift tools/generate_icons.swift
// Sonra:                        dart run flutter_launcher_icons && dart run flutter_native_splash:create
//
// Alev: Flutter'ın Material Icons fontundaki local_fire_department (U+E392) glifi.
// Font lisansı: CC BY 4.0 (Google) → ~/Documents/flutter/bin/cache/artifacts/material_fonts/MaterialIcons_LICENSE.txt
// CoreAI logosu: tools/brand/coreAI.jpeg (firmanın kendi logosu).

import AppKit
import CoreGraphics
import CoreText
import Foundation

let flutterFonts = NSString(string: "~/Documents/flutter/bin/cache/artifacts/material_fonts").expandingTildeInPath
let outDir = "assets/icon"

// app_colors.dart'taki brandStart / brandEnd / darkBackground
let brandStart = CGColor(red: 0xFF / 255, green: 0xA7 / 255, blue: 0x26 / 255, alpha: 1)
let brandEnd = CGColor(red: 0xE5 / 255, green: 0x39 / 255, blue: 0x35 / 255, alpha: 1)
let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

func loadFont(_ path: String, size: CGFloat) -> CTFont {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url) as? [CTFontDescriptor],
          let first = descriptors.first else {
        fatalError("Font okunamadı: \(path)")
    }
    return CTFontCreateWithFontDescriptor(first, size, nil)
}

/// Şeffaf zeminli RGBA tuval; çizimden sonra PNG olarak kaydeder
func render(_ name: String, width: Int, height: Int, draw: (CGContext) -> Void) {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(ctx)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    print("✓ \(outDir)/\(name) (\(width)×\(height))")
}

/// Sol üstten sağ alta gradyan (verilen alanın içine; önce clip edilmiş olmalı)
func fillGradient(_ ctx: CGContext, in rect: CGRect) {
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: [brandStart, brandEnd] as CFArray, locations: [0, 1])!
    // CoreGraphics'te y yukarı doğru artar: "sol üst" = (minX, maxY)
    ctx.drawLinearGradient(gradient, start: CGPoint(x: rect.minX, y: rect.maxY),
                           end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
}

/// Alev glifini, yüksekliği [height] olacak şekilde [center]'a ortalayıp beyaz doldurur
let iconFont = loadFont("\(flutterFonts)/MaterialIcons-Regular.otf", size: 1000)
func drawFlame(_ ctx: CGContext, center: CGPoint, height: CGFloat) {
    var char: UniChar = 0xE392
    var glyph: CGGlyph = 0
    guard CTFontGetGlyphsForCharacters(iconFont, &char, &glyph, 1), let path = CTFontCreatePathForGlyph(iconFont, glyph, nil) else {
        fatalError("Alev glifi bulunamadı")
    }
    let box = path.boundingBoxOfPath
    let scale = height / box.height
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -box.midX, y: -box.midY)
    ctx.addPath(path)
    ctx.setFillColor(white)
    ctx.fillPath()
    ctx.restoreGState()
}

/// AppLogo: yuvarlak kare (köşe = kenarın %28'i) + gradyan + alev (kenarın ~%52'si)
func drawLogo(_ ctx: CGContext, rect: CGRect) {
    let radius = rect.width * 0.28
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.clip()
    fillGradient(ctx, in: rect)
    ctx.restoreGState()
    drawFlame(ctx, center: CGPoint(x: rect.midX, y: rect.midY), height: rect.height * 0.52)
}

try! FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

// 1) Eski Android'ler (8 öncesi) ve Play Store için tek parça ikon
render("icon.png", width: 1024, height: 1024) { ctx in
    drawLogo(ctx, rect: CGRect(x: 0, y: 0, width: 1024, height: 1024))
}

// 2) Adaptive ikon ARKA katmanı: kenardan kenara gradyan (maskeyi telefon uygular: daire, squircle…)
render("icon_background.png", width: 1024, height: 1024) { ctx in
    let rect = CGRect(x: 0, y: 0, width: 1024, height: 1024)
    fillGradient(ctx, in: rect)
}

// 3) Adaptive ikon ÖN katmanı: şeffaf zemin + beyaz alev.
//    108 dp'lik tuvalin sadece ortadaki 66 dp'lik dairesi her maskede görünür (güvenli alan).
//    flutter_launcher_icons bu katmana her kenardan %16 boşluk (inset) ekliyor → görsel %68'e küçülür;
//    alev burada %60 → ikonda ~%41 (güvenli dairenin içinde, ama küçük de kalmıyor).
render("icon_foreground.png", width: 1024, height: 1024) { ctx in
    drawFlame(ctx, center: CGPoint(x: 512, y: 512), height: 1024 * 0.60)
}

// 4) Android 13+ "temalı ikon" (monochrome): sadece şekil; rengi sistem duvar kağıdından verir
render("icon_monochrome.png", width: 1024, height: 1024) { ctx in
    drawFlame(ctx, center: CGPoint(x: 512, y: 512), height: 1024 * 0.60)
}

// --- CoreAI logosu (üretici markası) ---
// Kaynak: tools/brand/coreAI.jpeg (1254×1254, koyu lacivert zemin, şeffaflık yok).
// Zemin parlaklığa göre şeffaflaştırılır: koyu lacivert → şeffaf, parlak "C" ve yazı → opak.
// Kenarlardaki parlama yayları kırpılarak dışarıda bırakılır.

struct Rgba { var r, g, b, a: Double }

/// JPEG'i okuyup belirtilen bölgeyi (sol üst köşeye göre piksel) şeffaf zeminli piksellere çevirir
func extractLogo(darkText: Bool) -> (pixels: [Rgba], width: Int, height: Int) {
    guard let image = NSImage(contentsOfFile: "tools/brand/coreAI.jpeg"),
          let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("tools/brand/coreAI.jpeg okunamadı")
    }
    let w = cg.width, h = cg.height
    var raw = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &raw, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

    // "C" + "coreAI" bloğu (1254 px'lik kaynağa göre); köşelerdeki parlama yayları bu kutunun dışında
    let crop = (x: 225, y: 295, w: 800, h: 605)
    // Zemin rengi: logonun solundaki boş alandan örnek
    func px(_ x: Int, _ y: Int) -> (Double, Double, Double) {
        let i = (y * w + x) * 4 // CGContext satırları üstten başlıyor (raw buffer)
        return (Double(raw[i]) / 255, Double(raw[i + 1]) / 255, Double(raw[i + 2]) / 255)
    }
    let bg = px(260, 600)
    let darkInk = (r: 0x1F / 255.0, g: 0x29 / 255.0, b: 0x33 / 255.0) // AppColors.cameraHeader tonu

    var out: [Rgba] = []
    out.reserveCapacity(crop.w * crop.h)
    for y in crop.y..<(crop.y + crop.h) {
        for x in crop.x..<(crop.x + crop.w) {
            let (r, g, b) = px(x, y)
            let m = max(r, g, b)
            // Parlaklık eşiği: zemin (~0.10) şeffaf, üstü opak, arası yumuşak geçiş (parlama kenarı).
            // Açık zeminde mavi parlama "kir" gibi görünüyor → açık varyantta eşik daha sert, parlama atılır.
            let (low, span) = darkText ? (0.30, 0.20) : (0.14, 0.31)
            let a = min(max((m - low) / span, 0), 1)
            if a == 0 { out.append(Rgba(r: 0, g: 0, b: 0, a: 0)); continue }
            // Zeminin katkısını çıkar: piksel = renk·a + zemin·(1−a)  →  renk = (piksel − zemin·(1−a)) / a
            var c = (r: min(max((r - bg.0 * (1 - a)) / a, 0), 1),
                     g: min(max((g - bg.1 * (1 - a)) / a, 0), 1),
                     b: min(max((b - bg.2 * (1 - a)) / a, 0), 1))
            // Açık tema varyantı: beyaz/grimsi "core" yazısını koyu yap (renkli "C" ve "AI" aynen kalır)
            let mn = min(c.r, c.g, c.b), mx = max(c.r, c.g, c.b)
            let saturation = mx == 0 ? 0 : (mx - mn) / mx
            // Sadece yazı satırında (C'nin altında, kaynakta y ≥ 745): C'nin kenarındaki soluk pikseller boyanmasın
            if darkText && y >= 745 && saturation < 0.25 && mx > 0.5 { c = darkInk }
            out.append(Rgba(r: c.r, g: c.g, b: c.b, a: a))
        }
    }
    return (out, crop.w, crop.h)
}

/// Piksel dizisini CGImage'e çevirir (premultiplied RGBA)
func makeImage(_ logo: (pixels: [Rgba], width: Int, height: Int)) -> CGImage {
    var bytes = [UInt8](repeating: 0, count: logo.width * logo.height * 4)
    for (i, p) in logo.pixels.enumerated() {
        bytes[i * 4] = UInt8((p.r * p.a * 255).rounded())
        bytes[i * 4 + 1] = UInt8((p.g * p.a * 255).rounded())
        bytes[i * 4 + 2] = UInt8((p.b * p.a * 255).rounded())
        bytes[i * 4 + 3] = UInt8((p.a * 255).rounded())
    }
    let provider = CGDataProvider(data: Data(bytes) as CFData)!
    return CGImage(width: logo.width, height: logo.height, bitsPerComponent: 8, bitsPerPixel: 32,
                   bytesPerRow: logo.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                   provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
}

let logoOnDark = makeImage(extractLogo(darkText: false)) // beyaz "core": koyu zeminler için
let logoOnLight = makeImage(extractLogo(darkText: true))  // koyu "core": açık tema için

func drawFitted(_ ctx: CGContext, _ image: CGImage, in box: CGRect) {
    let scale = min(box.width / CGFloat(image.width), box.height / CGFloat(image.height))
    let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: box.midX - size.width / 2, y: box.midY - size.height / 2,
                               width: size.width, height: size.height))
}

// 5) Android 12+ splash ikonu: 1152 px tuval; sadece ortadaki 768 px'lik DAİRE görünür (13.7: ortada CoreAI).
//    Logo (800×605) dairenin içine sığsın diye köşegeni 768'i geçmeyecek boyutta: ~580×440.
//    Splash her zaman koyu → beyaz yazılı varyant.
render("splash_icon.png", width: 1152, height: 1152) { ctx in
    let diagonal = (800.0 * 800.0 + 605.0 * 605.0).squareRoot()
    let scale = 760 / diagonal // 768'den biraz küçük: kenar pikselleri maskeye değmesin
    let size = CGSize(width: 800 * scale, height: 605 * scale)
    drawFitted(ctx, logoOnDark, in: CGRect(x: (1152 - size.width) / 2, y: (1152 - size.height) / 2,
                                           width: size.width, height: size.height))
}

// 6) Android 11 ve öncesi splash: ortada ~160 dp genişliğinde logo (xxxhdpi = 4× → 640 px)
render("splash_logo.png", width: 640, height: 484) { ctx in
    drawFitted(ctx, logoOnDark, in: CGRect(x: 0, y: 0, width: 640, height: 484))
}

// 7) "Signing in" ekranı için (uygulamaya gömülür; temaya göre biri seçilir)
try! FileManager.default.createDirectory(atPath: "assets/brand", withIntermediateDirectories: true)
for (name, image) in [("coreai_logo_on_dark.png", logoOnDark), ("coreai_logo_on_light.png", logoOnLight)] {
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "assets/brand/\(name)"))
    print("✓ assets/brand/\(name) (\(image.width)×\(image.height))")
}
