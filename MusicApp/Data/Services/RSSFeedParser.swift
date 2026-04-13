import Foundation

class RSSFeedParser: FeedParsingServiceProtocol {
    enum Node {
        case channel
    }

    func parseFeed(from url: URL) async throws -> (podcast: Podcast, episodes: [Episode]) {
        let (data, _) = try await URLSession.shared.data(from: url)
        let parser = XMLParser(data: data)
        let delegate = RSSParserDelegate(feedURL: url)
        parser.delegate = delegate
        if parser.parse() {
            let podcast = delegate.podcast
            let episodes = delegate.episodes
            return (podcast, episodes)
        } else {
            throw AppError.parseError
        }
    }
}

private class RSSParserDelegate: NSObject, XMLParserDelegate {
    private let feedURL: URL
    var currentElement = ""
    var foundCharacters = ""

    // initialize podcast in init so feedURL is correct
    var podcast: Podcast
    var episodes: [Episode] = []

    // temp storage
    private var currentItem: [String: String] = [:]

    init(feedURL: URL) {
        self.feedURL = feedURL
        // create podcast with provided feedURL
        self.podcast = Podcast(title: "Unknown", author: nil, description: nil, artworkURL: nil, feedURL: feedURL, categories: [], lastUpdated: nil)
        super.init()
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        currentElement = elementName
        foundCharacters = ""
        if elementName == "item" || elementName == "entry" {
            currentItem = [:]
        }
        if elementName == "enclosure" {
            if let url = attributeDict["url"] {
                currentItem["enclosure_url"] = url
            }
        }
        if elementName == "itunes:image" || elementName == "image" {
            if let href = attributeDict["href"] ?? attributeDict["url"] {
                podcast.artworkURL = URL(string: href)
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        foundCharacters += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let text = foundCharacters.trimmingCharacters(in: .whitespacesAndNewlines)
        if elementName == "title" {
            if currentItem.isEmpty {
                podcast.title = text
            } else {
                currentItem["title"] = text
            }
        } else if elementName == "description" || elementName == "summary" {
            if currentItem.isEmpty {
                podcast.description = text
            } else {
                currentItem["description"] = text
            }
        } else if elementName == "link" {
            if currentItem.isEmpty {
                // feed link — we already have feedURL from init; ignore
            } else {
                currentItem["link"] = text
            }
        } else if elementName == "pubDate" || elementName == "published" {
            currentItem["pubDate"] = text
        } else if elementName == "guid" {
            currentItem["guid"] = text
        } else if elementName == "itunes:duration" {
            currentItem["duration"] = text
        } else if elementName == "author" || elementName == "itunes:author" {
            if currentItem.isEmpty {
                podcast.author = text
            } else {
                currentItem["author"] = text
            }
        } else if elementName == "image" && currentItem.isEmpty {
            // handle <image><url>... cases where the channel image is provided as nested <url>
            if let possibleURL = URL(string: text), podcast.artworkURL == nil {
                podcast.artworkURL = possibleURL
            }
        }

        if elementName == "item" || elementName == "entry" {
            // build episode
            guard let enclosure = currentItem["enclosure_url"], let audioURL = URL(string: enclosure) else {
                currentItem = [:]
                return
            }
            let guid = currentItem["guid"] ?? currentItem["link"] ?? UUID().uuidString
            let title = currentItem["title"] ?? "(untitled)"
            let author = currentItem["author"]
            let summary = currentItem["description"]
            var pubDate: Date? = nil
            if let pd = currentItem["pubDate"] { pubDate = Date.rssDateFormatter.date(from: pd) }
            var duration: TimeInterval? = nil
            if let d = currentItem["duration"] {
                duration = Self.parseDuration(d)
            }
            let episode = Episode(id: guid, podcastID: feedURL.absoluteString, title: title, author: author, summary: summary, publishedDate: pubDate, duration: duration, audioURL: audioURL, artworkURL: nil)
            episodes.append(episode)
            currentItem = [:]
        }
    }

    static func parseDuration(_ s: String) -> TimeInterval? {
        let parts = s.split(separator: ":").map { Int($0) ?? 0 }
        if parts.count == 3 {
            return TimeInterval(parts[0]*3600 + parts[1]*60 + parts[2])
        } else if parts.count == 2 {
            return TimeInterval(parts[0]*60 + parts[1])
        } else if let single = Int(s) {
            return TimeInterval(single)
        }
        return nil
    }
}
