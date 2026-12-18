import Foundation
import Testing
@testable import KiroMcpManager

@Suite struct ServerFormTests {

    @Test func argumentsPreserveCommasAndWhitespace() {
        let input = ["--header", "X-Token: a,b", "{\"a\":1,\"b\":2}", " padded "]
        #expect(AddServerView.normalizedArguments(input) == input)
    }

    @Test func argumentsDropOnlyEmptyRows() {
        #expect(AddServerView.normalizedArguments(["", "first", "", "second", ""]) == ["first", "second"])
        #expect(AddServerView.normalizedArguments(["", ""]) == [])
    }

    @Test func timeoutParsingAcceptsNonNegativeIntegers() {
        #expect(AddServerView.parseTimeout("0") == 0)
        #expect(AddServerView.parseTimeout("1000") == 1000)
        #expect(AddServerView.parseTimeout("  2500  ") == 2500)
    }

    @Test func timeoutParsingRejectsEmptyInvalidAndNegativeValues() {
        #expect(AddServerView.parseTimeout("") == nil)
        #expect(AddServerView.parseTimeout("60s") == nil)
        #expect(AddServerView.parseTimeout("1.5") == nil)
        #expect(AddServerView.parseTimeout("-1") == nil)
    }

    @Test func dictionaryPreservesValueWhitespace() {
        let pairs = [
            (key: " KEY ", value: "  value with spaces  "),
            (key: "", value: "ignored"),
        ]
        let result = AddServerView.buildDictionary(from: pairs)
        #expect(result == ["KEY": "  value with spaces  "])
    }
}
