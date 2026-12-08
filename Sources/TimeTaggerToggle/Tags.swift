/// `#tags` in record descriptions, parsed like TimeTagger does: a `#` followed
/// by ASCII letters, digits, `-`, `_`, `/` or any non-ASCII character.
enum Tags {
    /// The lowercased tags in `text`, e.g. `["#work", "#client/acme"]`.
    static func find(in text: String) -> [String] {
        text.split(separator: "#", omittingEmptySubsequences: false)
            .dropFirst()
            .map { "#" + $0.prefix(while: isTagCharacter).lowercased() }
            .filter { $0 != "#" }
    }

    /// The tags of `records`, most recently used first, without duplicates.
    static func recent(in records: [Record]) -> [String] {
        var seen = Set<String>()
        return records.sorted { $0.t1 > $1.t1 }
            .flatMap { find(in: $0.ds ?? "") }
            .filter { seen.insert($0).inserted }
    }

    /// The tags that complete the tag being typed at the end of `text`.
    static func suggestions(for text: String, from tags: [String], limit: Int = 5) -> [String] {
        guard let typed = typedTag(in: text)?.lowercased() else { return [] }
        return Array(tags.filter { $0.hasPrefix(typed) && $0 != typed }.prefix(limit))
    }

    /// `text` with the tag being typed at its end replaced by `tag`.
    static func complete(_ text: String, with tag: String) -> String {
        guard let typed = typedTag(in: text) else { return text }
        return text.dropLast(typed.count) + tag + " "
    }

    /// The tag at the end of `text`, e.g. `"#wo"` in `"Meeting #wo"`.
    private static func typedTag(in text: String) -> Substring? {
        guard let hash = text.lastIndex(of: "#"),
            text[hash...].dropFirst().allSatisfy(isTagCharacter)
        else { return nil }
        return text[hash...]
    }

    private static func isTagCharacter(_ character: Character) -> Bool {
        !character.isASCII || character.isLetter || character.isNumber || "-_/".contains(character)
    }
}
