import Testing

@testable import TimeTaggerToggle

struct TagsTests {
    @Test(arguments: [
        ("Meeting #work", ["#work"]),
        ("#Client/ACME call #follow-up_2", ["#client/acme", "#follow-up_2"]),
        ("#glued#tags", ["#glued", "#tags"]),
        ("#café, #work.", ["#café", "#work"]),
        ("no tags # here", []),
    ])
    func findsTags(text: String, tags: [String]) {
        #expect(Tags.find(in: text) == tags)
    }

    @Test func recentTagsComeFirstWithoutDuplicates() {
        let records = [
            Record(key: "a", t1: 1, t2: 2, mt: 2, ds: "#old #work"),
            Record(key: "b", t1: 3, t2: 4, mt: 4, ds: "#work #new"),
            Record(key: "c", t1: 5, t2: 6, mt: 6, ds: nil),
        ]

        #expect(Tags.recent(in: records) == ["#work", "#new", "#old"])
    }

    @Test(arguments: [
        ("Meeting #wo", ["#work", "#workshop"]),
        ("Meeting #WO", ["#work", "#workshop"]),
        ("Meeting #work", ["#workshop"]),
        ("#", ["#work", "#workshop", "#home"]),
        ("Meeting #wo ", []),
        ("Meeting", []),
    ])
    func suggestsTagsForTheTypedPrefix(text: String, suggestions: [String]) {
        #expect(Tags.suggestions(for: text, from: ["#work", "#workshop", "#home"]) == suggestions)
    }

    @Test func limitsSuggestions() {
        #expect(Tags.suggestions(for: "#", from: ["#a", "#b", "#c"], limit: 2) == ["#a", "#b"])
    }

    @Test func completesTheTypedTag() {
        #expect(Tags.complete("Meeting #Wo", with: "#work") == "Meeting #work ")
        #expect(Tags.complete("Meeting", with: "#work") == "Meeting")
    }
}
