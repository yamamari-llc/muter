import Foundation
import SwiftParser
import SwiftSyntax

struct ApplySchemata: MutationStep {
    @Dependency(\.writeFile)
    private var writeFile: WriteFile
    @Dependency(\.notificationCenter)
    private var notificationCenter: NotificationCenter

    func run(
        with state: AnyMutationTestState
    ) async throws -> [MutationTestState.Change] {
        for mutationMap in state.mutationMapping {
            // Rewrite the SAME tree the mapping was built from. Its node keys
            // retain that tree (via `root`), so node-identity lookups in
            // MuterRewriter match. Re-parsing the file produces a fresh tree
            // whose nodes never match the keys, silently inserting zero
            // mutations (every mutant then falsely "survives" → 0% score).
            // Fall back to the cache / a re-parse only if the tree is somehow
            // unavailable.
            let sourceCode: SourceFileSyntax
            if let original = mutationMap.sourceCode {
                sourceCode = original
            } else if let cached = state.sourceCodeByFilePath[mutationMap.filePath] {
                sourceCode = cached
            } else if let parsed = loadSourceCode(from: mutationMap.filePath) {
                sourceCode = parsed
            } else {
                continue
            }

            let rewriter = MuterRewriter(mutationMap)

            let newFile = rewriter.visit(sourceCode)

            do {
                try writeFile(
                    newFile.description,
                    mutationMap.filePath
                )
            } catch {
                throw MuterError.literal(reason: error.localizedDescription)
            }
        }

        return []
    }

    private func loadSourceCode(from path: String) -> SourceFileSyntax? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let source = String(data: data, encoding: .utf8)
        else {
            return nil
        }
        return Parser.parse(source: source)
    }
}
