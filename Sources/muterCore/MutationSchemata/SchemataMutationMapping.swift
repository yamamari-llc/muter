import Foundation
import SwiftSyntax

typealias MutationSchemata = [MutationSchema]

final class SchemataMutationMapping {
    let filePath: String
    fileprivate var mappings: [CodeBlockItemListSyntax: MutationSchemata]

    var count: Int {
        mappings.count
    }

    var isEmpty: Bool {
        mappings.isEmpty
    }

    var mutationSchemata: MutationSchemata {
        Array(mappings.values).reduce([], +).sorted()
    }

    var codeBlocks: [String] {
        mappings.keys.map(\.description).sorted()
    }

    var fileName: String {
        URL(fileURLWithPath: filePath).lastPathComponent
    }

    convenience init(
        filePath: String = ""
    ) {
        self.init(
            filePath: filePath,
            mappings: [:]
        )
    }

    fileprivate init(
        filePath: String = "",
        mappings: [CodeBlockItemListSyntax: MutationSchemata]
    ) {
        self.filePath = filePath
        self.mappings = mappings
    }

    func add(
        _ codeBlockSyntax: CodeBlockItemListSyntax,
        _ schemata: MutationSchema
    ) {
        mappings[codeBlockSyntax, default: []].append(schemata)
    }

    func add(
        _ codeBlockSyntax: CodeBlockItemListSyntax,
        _ schemata: MutationSchemata
    ) {
        mappings[codeBlockSyntax, default: []].append(contentsOf: schemata)
    }

    func schemata(
        _ codeBlockSyntax: CodeBlockItemListSyntax
    ) -> MutationSchemata? {
        mappings[codeBlockSyntax]
    }

    /// The original source tree these mappings were built from.
    ///
    /// The mapping is keyed by `CodeBlockItemListSyntax` nodes, and SwiftSyntax
    /// nodes equate/hash by identity within their own tree — so `schemata(_:)`
    /// only matches nodes from that exact tree. A freshly re-parsed tree yields
    /// non-matching node identities, which silently inserts zero mutations.
    /// Each key node retains its tree, so `root` recovers the exact tree whose
    /// node identities match the keys. Rewrite *this* tree, never a re-parse.
    var sourceCode: SourceFileSyntax? {
        mappings.keys.first?.root.as(SourceFileSyntax.self)
    }
}

extension SchemataMutationMapping: Codable {
    enum CodingKeys: String, CodingKey {
        case filePath
        case mappings
    }

    convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let schematas = try container.decode([MutationSchema].self, forKey: .mappings)
        let mappings = [CodeBlockItemListSyntax([]): schematas]
        let filePath = try container.decode(String.self, forKey: .filePath)

        self.init(
            filePath: filePath,
            mappings: mappings
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(filePath, forKey: .filePath)
        try container.encode(mutationSchemata, forKey: .mappings)
    }
}

extension SchemataMutationMapping: Equatable {
    static func == (
        lhs: SchemataMutationMapping,
        rhs: SchemataMutationMapping
    ) -> Bool {
        lhs.codeBlocks == rhs.codeBlocks &&
            lhs.mutationSchemata == rhs.mutationSchemata
    }
}

func + (
    lhs: SchemataMutationMapping,
    rhs: SchemataMutationMapping
) -> SchemataMutationMapping {
    let result = SchemataMutationMapping(
        filePath: lhs.filePath
    )

    let mergedMappgins = lhs.mappings.merging(rhs.mappings) { $0 + $1 }

    for (codeBlock, schemata) in mergedMappgins {
        result.add(codeBlock, schemata)
    }

    return result
}

extension [SchemataMutationMapping] {
    func mergeByFileName() -> Self {
        var result = [FileName: SchemataMutationMapping]()

        for map in self {
            if let exists = result[map.fileName] {
                result[map.fileName] = exists + map
            } else {
                result[map.fileName] = map
            }
        }

        return Array(result.values)
    }
}

// Pretty print for testing assertions description
extension SchemataMutationMapping: CustomStringConvertible, CustomDebugStringConvertible {
    var debugDescription: String { description }

    var description: String {
        let description = mappings.keys.sorted().reduce(into: "") { accum, key in
            accum +=
                """
                source: "\(key.escapedDescription)",
                schemata: \(mappings[key]!)
                """
        }
        return """
        SchemataMutationMapping(
            \(description)
        )
        """
    }
}

extension CodeBlockItemListSyntax: @retroactive Comparable {
    public static func < (
        lhs: SwiftSyntax.CodeBlockItemListSyntax,
        rhs: SwiftSyntax.CodeBlockItemListSyntax
    ) -> Bool {
        lhs.description < rhs.description
    }
}
