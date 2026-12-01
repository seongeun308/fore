//
//  SmartListColor.swift
//  fore
//
//  사용자 스마트 목록의 색 — 미리알림 앱의 목록 색상표에서 고르거나, 원하는 색을 직접 고른다
//

import CoreGraphics
import Foundation

nonisolated enum SmartListColor: Hashable {
    case preset(Preset)
    /// 직접 고른 색 (sRGB 0~1)
    case custom(red: Double, green: Double, blue: Double)

    /// 미리알림 앱의 목록 색상표와 비슷한 12색 (시스템 색 값)
    enum Preset: String, CaseIterable {
        case red, orange, yellow, green, mint, cyan, blue, indigo, purple, pink, brown, gray

        var rgb: (red: Double, green: Double, blue: Double) {
            switch self {
            case .red: return (1.0, 0.23, 0.19)
            case .orange: return (1.0, 0.58, 0.0)
            case .yellow: return (1.0, 0.8, 0.0)
            case .green: return (0.2, 0.78, 0.35)
            case .mint: return (0.0, 0.78, 0.75)
            case .cyan: return (0.35, 0.78, 0.98)
            case .blue: return (0.0, 0.48, 1.0)
            case .indigo: return (0.35, 0.34, 0.84)
            case .purple: return (0.69, 0.32, 0.87)
            case .pink: return (1.0, 0.18, 0.33)
            case .brown: return (0.64, 0.52, 0.37)
            case .gray: return (0.56, 0.56, 0.58)
            }
        }

        /// 손쉬운 사용 설명
        var title: String {
            switch self {
            case .red: return "빨간색"
            case .orange: return "주황색"
            case .yellow: return "노란색"
            case .green: return "초록색"
            case .mint: return "민트색"
            case .cyan: return "하늘색"
            case .blue: return "파란색"
            case .indigo: return "남색"
            case .purple: return "보라색"
            case .pink: return "분홍색"
            case .brown: return "갈색"
            case .gray: return "회색"
            }
        }
    }

    var cgColor: CGColor {
        switch self {
        case .preset(let preset):
            let c = preset.rgb
            return CGColor(red: c.red, green: c.green, blue: c.blue, alpha: 1)
        case .custom(let red, let green, let blue):
            return CGColor(red: red, green: green, blue: blue, alpha: 1)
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
            self = .preset(Preset(rawValue: name) ?? .blue)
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
