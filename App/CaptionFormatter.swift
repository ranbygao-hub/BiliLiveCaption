import Foundation
import Speech

enum CaptionFormatter {
    static func liveText(from transcription: SFTranscription, maximumCharacters: Int = 72) -> String {
        let raw = transcription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
        let currentSentence = latestSentenceLikeChunk(from: raw)
        guard currentSentence.count > maximumCharacters else { return currentSentence }

        let suffix = String(currentSentence.suffix(maximumCharacters))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return suffix.isEmpty ? currentSentence : "…" + suffix
    }

    private static func latestSentenceLikeChunk(from text: String) -> String {
        let breaks = CharacterSet(charactersIn: "。！？!?；;\n")
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        let breakRanges = trimmed.rangesOfCharacters(from: breaks)
        guard let lastBreak = breakRanges.last else {
            return trimmed
        }

        let afterLastBreak = trimmed[lastBreak.upperBound...]
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !afterLastBreak.isEmpty {
            return String(afterLastBreak)
        }

        guard breakRanges.count >= 2 else {
            return trimmed
        }

        let previousBreak = breakRanges[breakRanges.count - 2]
        return String(trimmed[previousBreak.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private extension String {
    func rangesOfCharacters(from characterSet: CharacterSet) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var searchRange = startIndex..<endIndex

        while let range = rangeOfCharacter(from: characterSet, range: searchRange) {
            ranges.append(range)
            searchRange = range.upperBound..<endIndex
        }

        return ranges
    }
}
