import Foundation

extension NodeShape {
    public static let kindColors: [String: (fill: UInt32, stroke: UInt32)] = [
        "TimeEnd": (0xfff3e0, 0x7f0000),
        "Time": (0xfff3e0, 0xe65100),
        "Input": (0xe0e0e0, 0x666666),
        "Pulse": (0xe1f5fe, 0x2196f3),
        "SelectRight": (0xfce4ec, 0xf06292),
        "SelectLeft": (0xfce4ec, 0x880e4f),
        "PulseLeft": (0xe1f5fe, 0x90caf9),
        "PulseRight": (0xe1f5fe, 0x01579b),
        "TimeStart": (0xfff3e0, 0xffc400),
        "PhiTheta": (0xe3f2fd, 0x1565c0),
    ]

    static func colors(_ kind: String) -> (fill: UInt32, stroke: UInt32) {
        kindColors[kind] ?? (fill, stroke)
    }
}
