import PlaylistDomain
import ProcessRunner
import Testing
import YTDLPKit

struct YTDLPEventParserTests {
    @Test func parsesTrackProgress() {
        let parser = YTDLPEventParser()
        let event = parser.parse(.stdout("[download] Downloading item 2 of 14"))
        #expect(event == .progress(.track(index: 2, total: 14)))
    }

    @Test func parsesPercentProgress() {
        let parser = YTDLPEventParser()
        let event = parser.parse(.stdout("[download] 42.1% of 3.21MiB at 1.2MiB/s"))
        #expect(event == .progress(.percent(42.1)))
    }

    @Test func parsesTrackStartedFromDestinationLine() {
        let parser = YTDLPEventParser()
        let event = parser.parse(.stdout("[download] Destination: /tmp/audio/007 - Song Name.webm"))
        #expect(event == .trackStarted(.init(title: "007 - Song Name", artist: nil, album: nil, trackNumber: 7)))
    }

    @Test func parsesRetryEvent() {
        let parser = YTDLPEventParser()
        let event = parser.parse(.stderr("HTTP Error 429. Retrying (3/10)..."))

        if case let .retrying(attempt, reason) = event {
            #expect(attempt == 3)
            #expect(reason?.contains("Retrying") == true)
        } else {
            Issue.record("Expected retrying event")
        }
    }

    @Test func parsesFailureEvent() {
        let parser = YTDLPEventParser()
        let event = parser.parse(.stderr("ERROR: Video unavailable"))

        if case let .failedTrack(title, error) = event {
            #expect(title?.contains("Video unavailable") == true)
            #expect(error.contains("ERROR:"))
        } else {
            Issue.record("Expected failedTrack event")
        }
    }
}
