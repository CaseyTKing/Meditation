import SwiftUI

/// `CAT_COATS` from `design/pets/pets.py`.
struct CatCoat: Identifiable, Sendable {
    enum Patch: Sendable { case none, calico(Color, Color), tuxedo }

    var id: String
    var name: String
    var base, innerEar, muzzle, nose: Color
    var baseHex: String
    var stripe: Color?
    var outline: Color?
    var faceInk: Color?
    var patch: Patch = .none

    static let all: [CatCoat] = [
        CatCoat(id: "ginger", name: "Ginger", base: Color(hex: "#E8A060"), innerEar: Color(hex: "#F3C9A0"),
                muzzle: Color(hex: "#F8E3CC"), nose: Color(hex: "#C2574A"), baseHex: "#E8A060",
                stripe: Color(hex: "#C97C3E")),
        CatCoat(id: "grey-tabby", name: "Grey tabby", base: Color(hex: "#A9A6AD"), innerEar: Color(hex: "#E6C9CC"),
                muzzle: Color(hex: "#ECE8EC"), nose: Color(hex: "#C98A93"), baseHex: "#A9A6AD",
                stripe: Color(hex: "#7D7A84")),
        CatCoat(id: "black", name: "Black", base: Color(hex: "#3E3633"), innerEar: Color(hex: "#7A5F5A"),
                muzzle: Color(hex: "#5A4F4B"), nose: Color(hex: "#C98A93"), baseHex: "#3E3633",
                faceInk: Color(hex: "#E9DCCD")),
        CatCoat(id: "snow-white", name: "Snow white", base: Color(hex: "#F7F1EA"), innerEar: Color(hex: "#F2CFCF"),
                muzzle: Color(hex: "#FFFFFF"), nose: Color(hex: "#E59AA5"), baseHex: "#F7F1EA",
                outline: Color(hex: "#E3D6C8")),
        CatCoat(id: "calico", name: "Calico", base: Color(hex: "#F7F1EA"), innerEar: Color(hex: "#F2CFCF"),
                muzzle: Color(hex: "#FFFFFF"), nose: Color(hex: "#E59AA5"), baseHex: "#F7F1EA",
                outline: Color(hex: "#E3D6C8"), patch: .calico(Color(hex: "#E8A060"), Color(hex: "#3E3633"))),
        CatCoat(id: "tuxedo", name: "Tuxedo", base: Color(hex: "#3E3633"), innerEar: Color(hex: "#7A5F5A"),
                muzzle: Color(hex: "#F7F1EA"), nose: Color(hex: "#E59AA5"), baseHex: "#3E3633",
                faceInk: Color(hex: "#E9DCCD"), patch: .tuxedo),
    ]
}

/// `DOG_COATS` from `design/pets/pets.py`.
struct DogCoat: Identifiable, Sendable {
    var id: String
    var name: String
    var base, shade, ear, earLine, muzzle, nose: Color
    var baseHex: String
    var outline: Color?
    var faceInk: Color?

    static let all: [DogCoat] = [
        DogCoat(id: "cream-golden", name: "Cream golden", base: Color(hex: "#F5E8CF"), shade: Color(hex: "#EAD7B2"),
                ear: Color(hex: "#E8CFA4"), earLine: Color(hex: "#D9BC8C"), muzzle: Color(hex: "#FCF6EA"),
                nose: Color(hex: "#3B2A20"), baseHex: "#F5E8CF", outline: Color(hex: "#E3CFAE")),
        DogCoat(id: "classic-golden", name: "Golden", base: Color(hex: "#E2AE63"), shade: Color(hex: "#C98F45"),
                ear: Color(hex: "#C98F45"), earLine: Color(hex: "#AE7633"), muzzle: Color(hex: "#F0CB8E"),
                nose: Color(hex: "#3B2A20"), baseHex: "#E2AE63"),
        DogCoat(id: "black-lab", name: "Black lab", base: Color(hex: "#3A3330"), shade: Color(hex: "#2B2523"),
                ear: Color(hex: "#2B2523"), earLine: Color(hex: "#1F1A18"), muzzle: Color(hex: "#4A413D"),
                nose: Color(hex: "#1A1514"), baseHex: "#3A3330", faceInk: Color(hex: "#E9DCCD")),
    ]
}

/// A coat of either species, for pickers.
struct CoatOption: Identifiable, Sendable {
    var id: String
    var name: String
    var swatch: Color

    static func options(for species: Species) -> [CoatOption] {
        switch species {
        case .cat: CatCoat.all.map { CoatOption(id: $0.id, name: $0.name, swatch: $0.base) }
        case .dog: DogCoat.all.map { CoatOption(id: $0.id, name: $0.name, swatch: $0.base) }
        }
    }

    static func name(of id: String, species: Species) -> String {
        options(for: species).first { $0.id == id }?.name ?? id
    }
}
