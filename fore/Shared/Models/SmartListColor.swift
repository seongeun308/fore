//
//  SmartListColor.swift
//  fore
//
//  사용자 스마트 목록의 색 — 미리알림 앱의 목록 색상표(12색)에서 고르거나, 원하는 색을 직접 고른다
//

import CoreGraphics
import Foundation

nonisolated enum SmartListColor: Hashable {
    case preset(Preset)
    /// 직접 고른 색 (sRGB 0~1)
    case custom(red: Double, green: Double, blue: Double)

    /// 미리알림 앱의 '새로운 목록' 색상표 12색 (iOS 27 순서) — 화면을 픽셀로 잰 값
    /// 앞 7색은 iOS 26.5 시뮬레이터에서도 같았고, 나머지 5색은 iOS 27 실기기 스크린샷 기준
    enum Preset: String, CaseIterable {
        case red, orange, yellow, green, lightBlue, blue
        case indigo, pink, purple, brown, gray, rose

        var rgb: (red: Double, green: Double, blue: Double) {
            switch self {
            case .red: return Self.hex(0xFF3B30)
            case .orange: return Self.hex(0xFF9500)
            case .yellow: return Self.hex(0xFFCC00)
            case .green: return Self.hex(0x19C759)
            case .lightBlue: return Self.hex(0x51AAF2)
            case .blue: return Self.hex(0x007AFF)
            case .indigo: return Self.hex(0x5856D6)
            case .pink: return Self.hex(0xEA4369)
            case .purple: return Self.hex(0xC077DB)
            case .brown: return Self.hex(0x9D8563)
            case .gray: return Self.hex(0x5C6670)
            case .rose: return Self.hex(0xD9A69E)
            }
        }

        /// 손쉬운 사용 설명
        var title: String {
            switch self {
            case .red: return "빨간색"
            case .orange: return "주황색"
            case .yellow: return "노란색"
            case .green: return "초록색"
            case .lightBlue: return "하늘색"
            case .blue: return "파란색"
            case .indigo: return "남색"
            case .pink: return "분홍색"
            case .purple: return "보라색"
            case .brown: return "갈색"
            case .gray: return "회색"
            case .rose: return "장밋빛"
            }
        }

        private static func hex(_ value: Int) -> (red: Double, green: Double, blue: Double) {
            (Double((value >> 16) & 0xFF) / 255, Double((value >> 8) & 0xFF) / 255, Double(value & 0xFF) / 255)
        }
    }

    /// 예전 색상표에만 있던 색 — 저장된 값을 읽을 때 같은 색의 직접 고른 색으로 바꾼다
    /// (indigo·pink·gray는 이름이 같은 미리알림 색으로 이어진다)
    private static let retiredPresets: [String: (red: Double, green: Double, blue: Double)] = [
        "mint": (0.0, 0.78, 0.75),
        "cyan": (0.35, 0.78, 0.98),
    ]

    /// sRGB로 만든다 — `CGColor(red:green:blue:alpha:)`는 Generic RGB라 같은 값이 더 밝게 보였다 (빨강 #FF3B30 → #FF543E)
    var cgColor: CGColor {
        switch self {
        case .preset(let preset):
            let c = preset.rgb
            return CGColor(srgbRed: c.red, green: c.green, blue: c.blue, alpha: 1)
        case .custom(let red, let green, let blue):
            return CGColor(srgbRed: red, green: green, blue: blue, alpha: 1)
        }
    }

    /// CGColor를 sRGB로 바꿔 직접 고른 색으로 — 변환할 수 없으면 nil
    init?(cgColor: CGColor) {
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = cgColor.converted(to: srgb, intent: .defaultIntent, options: nil),
              let components = converted.components, components.count >= 3 else { return nil }
        self = .custom(red: Double(components[0]), green: Double(components[1]), blue: Double(components[2]))
    }
}

// MARK: - 저장 형식
// 색상표 색은 이름 문자열("blue"), 직접 고른 색은 {"red":…,"green":…,"blue":…}.
// 처음 버전이 색 이름 문자열로 저장했으므로 그대로 읽힌다

nonisolated extension SmartListColor: Codable {
    private enum CodingKeys: String, CodingKey { case red, green, blue }

    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let name = try? single.decode(String.self) {
            if let preset = Preset(rawValue: name) {
                self = .preset(preset)
            } else if let retired = Self.retiredPresets[name] {
                self = .custom(red: retired.red, green: retired.green, blue: retired.blue)
            } else {
                self = .preset(.blue)
            }
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self = .custom(
            red: try container.decode(Double.self, forKey: .red),
            green: try container.decode(Double.self, forKey: .green),
            blue: try container.decode(Double.self, forKey: .blue)
        )
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case .preset(let preset):
            var container = encoder.singleValueContainer()
            try container.encode(preset.rawValue)
        case .custom(let red, let green, let blue):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(red, forKey: .red)
            try container.encode(green, forKey: .green)
            try container.encode(blue, forKey: .blue)
        }
    }
}
