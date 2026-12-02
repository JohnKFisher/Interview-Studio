import CryptoKit
import Foundation

public enum AssemblyIssueSeverity: String, Codable, CaseIterable, Sendable {
    case blocker
    case warning
    case info
}

public struct AssemblyIssue: Codable, Hashable, Sendable, Identifiable {
    public let id: UUID
    public var severity: AssemblyIssueSeverity
    public var code: String
    public var humanMessage: String
    public var aiContext: [String: JSONValue]
    public var suggestedFix: String

    public init(
        severity: AssemblyIssueSeverity,
        code: String,
        humanMessage: String,
        aiContext: [String: JSONValue] = [:],
        suggestedFix: String = ""
    ) {
        let context = aiContext.keys.sorted().map { key in
            "\(key)=\(String(describing: aiContext[key]!))"
        }.joined(separator: "&")
        let identity = [severity.rawValue, code, humanMessage, context, suggestedFix].joined(separator: "|")
        let digest = Array(SHA256.hash(data: Data(identity.utf8)).prefix(16))
        self.id = UUID(uuid: (
            digest[0], digest[1], digest[2], digest[3], digest[4], digest[5],
            (digest[6] & 0x0f) | 0x50, digest[7],
            (digest[8] & 0x3f) | 0x80, digest[9], digest[10], digest[11],
            digest[12], digest[13], digest[14], digest[15]
        ))
        self.severity = severity
        self.code = code
        self.humanMessage = humanMessage
        self.aiContext = aiContext
        self.suggestedFix = suggestedFix
    }
}

public enum ConfidenceLevel: String, Codable, CaseIterable, Sendable {
    case high
    case medium
    case low
}

public struct Confidence: Codable, Hashable, Sendable {
    public var level: ConfidenceLevel
    public var reasons: [String]

    public init(level: ConfidenceLevel, reasons: [String] = []) {
        self.level = level
        self.reasons = reasons
    }
}

public struct ExportProfile: Codable, Hashable, Sendable {
    public var profileID: String
    public var width: Int
    public var height: Int
    public var frameRate: Double
    public var dynamicRange: String
    public var codec: String
    public var colorPrimaries: String
    public var colorTransfer: String
    public var colorMatrix: String
    public var containerExtension: String

    /// An optional average video bitrate used for the final delivery-chunk
    /// encode. Intermediate segments intentionally keep the current quality
    /// recipe so a compact delivery profile does not compress the same media
    /// twice at its lower target.
    public var targetVideoBitrateBitsPerSecond: Int?
    public var filenameSuffix: String

    public init(
        profileID: String,
        width: Int,
        height: Int,
        frameRate: Double,
        dynamicRange: String,
        codec: String,
        colorPrimaries: String,
        colorTransfer: String,
        colorMatrix: String,
        containerExtension: String,
        targetVideoBitrateBitsPerSecond: Int? = nil,
        filenameSuffix: String = ""
    ) {
        self.profileID = profileID
        self.width = width
        self.height = height
        self.frameRate = frameRate
        self.dynamicRange = dynamicRange
        self.codec = codec
        self.colorPrimaries = colorPrimaries
        self.colorTransfer = colorTransfer
        self.colorMatrix = colorMatrix
        self.containerExtension = containerExtension
        self.targetVideoBitrateBitsPerSecond = targetVideoBitrateBitsPerSecond
        self.filenameSuffix = filenameSuffix
    }

    private enum CodingKeys: String, CodingKey {
        case profileID
        case width
        case height
        case frameRate
        case dynamicRange
        case codec
        case colorPrimaries
        case colorTransfer
        case colorMatrix
        case containerExtension
        case targetVideoBitrateBitsPerSecond
        case filenameSuffix
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        profileID = try container.decode(String.self, forKey: .profileID)
        width = try container.decode(Int.self, forKey: .width)
        height = try container.decode(Int.self, forKey: .height)
        frameRate = try container.decode(Double.self, forKey: .frameRate)
        dynamicRange = try container.decode(String.self, forKey: .dynamicRange)
        codec = try container.decode(String.self, forKey: .codec)
        colorPrimaries = try container.decode(String.self, forKey: .colorPrimaries)
        colorTransfer = try container.decode(String.self, forKey: .colorTransfer)
        colorMatrix = try container.decode(String.self, forKey: .colorMatrix)
        containerExtension = try container.decode(String.self, forKey: .containerExtension)
        targetVideoBitrateBitsPerSecond = try container.decodeIfPresent(Int.self, forKey: .targetVideoBitrateBitsPerSecond)
        filenameSuffix = try container.decodeIfPresent(String.self, forKey: .filenameSuffix) ?? ""
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(profileID, forKey: .profileID)
        try container.encode(width, forKey: .width)
        try container.encode(height, forKey: .height)
        try container.encode(frameRate, forKey: .frameRate)
        try container.encode(dynamicRange, forKey: .dynamicRange)
        try container.encode(codec, forKey: .codec)
        try container.encode(colorPrimaries, forKey: .colorPrimaries)
        try container.encode(colorTransfer, forKey: .colorTransfer)
        try container.encode(colorMatrix, forKey: .colorMatrix)
        try container.encode(containerExtension, forKey: .containerExtension)
        try container.encodeIfPresent(targetVideoBitrateBitsPerSecond, forKey: .targetVideoBitrateBitsPerSecond)
        try container.encode(filenameSuffix, forKey: .filenameSuffix)
    }

    public static let appleHLG4K60 = ExportProfile(
        profileID: "apple_hlg_4k60",
        width: 3840,
        height: 2160,
        frameRate: 60,
        dynamicRange: "hdr_hlg",
        codec: "hevc_main10",
        colorPrimaries: "bt2020",
        colorTransfer: "arib-std-b67",
        colorMatrix: "bt2020nc",
        containerExtension: "mov"
    )

    public static let compactHLG4K60 = ExportProfile(
        profileID: "compact_hlg_4k60_40mbps",
        width: 3840,
        height: 2160,
        frameRate: 60,
        dynamicRange: "hdr_hlg",
        codec: "hevc_main10",
        colorPrimaries: "bt2020",
        colorTransfer: "arib-std-b67",
        colorMatrix: "bt2020nc",
        containerExtension: "mov",
        targetVideoBitrateBitsPerSecond: 40_000_000,
        filenameSuffix: "compact-4k60"
    )

    public static let shareSDR720p30 = ExportProfile(
        profileID: "share_sdr_720p30",
        width: 1280,
        height: 720,
        frameRate: 30,
        dynamicRange: "sdr",
        codec: "h264_high",
        colorPrimaries: "bt709",
        colorTransfer: "bt709",
        colorMatrix: "bt709",
        containerExtension: "mp4",
        targetVideoBitrateBitsPerSecond: 6_000_000,
        filenameSuffix: "share-720p30"
    )

    public static let rendererTest = ExportProfile(
        profileID: "test_hlg_360p30",
        width: 640,
        height: 360,
        frameRate: 30,
        dynamicRange: "hdr_hlg",
        codec: "hevc_main10",
        colorPrimaries: "bt2020",
        colorTransfer: "arib-std-b67",
        colorMatrix: "bt2020nc",
        containerExtension: "mov"
    )
}

public enum ExportProfileID: String, CaseIterable, Identifiable, Sendable {
    case current4K60 = "apple_hlg_4k60"
    case compact4K60 = "compact_hlg_4k60_40mbps"
    case share720p30 = "share_sdr_720p30"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .current4K60:
            return "Current — 4K / 60 fps"
        case .compact4K60:
            return "Compact — 4K / 60 fps (~40 Mb/s)"
        case .share720p30:
            return "Sharing — 720p / 30 fps"
        }
    }

    public var detail: String {
        switch self {
        case .current4K60:
            return "The existing high-quality 4K/60 HLG HEVC Main10 MOV profile."
        case .compact4K60:
            return "The default 4K/60 HLG HEVC Main10 MOV profile, targeting about 40 Mb/s."
        case .share720p30:
            return "A smaller 720p/30 SDR H.264 MP4 for ordinary sharing."
        }
    }

    public var exportProfile: ExportProfile {
        switch self {
        case .current4K60:
            return .appleHLG4K60
        case .compact4K60:
            return .compactHLG4K60
        case .share720p30:
            return .shareSDR720p30
        }
    }

    public var supportsPlexCompanion: Bool {
        self != .share720p30
    }
}

public struct RenderSettings: Codable, Hashable, Sendable {
    public struct TransitionSettings: Codable, Hashable, Sendable {
        public var style: String
        public var durationFrames: Int
        public var fallback: String

        public init(style: String, durationFrames: Int, fallback: String) {
            self.style = style
            self.durationFrames = durationFrames
            self.fallback = fallback
        }
    }

    public struct AudioSettings: Codable, Hashable, Sendable {
        public var gentleLoudnessMatch: Bool
        public var targetLUFS: Double
        public var truePeakCeilingDBTP: Double

        public init(gentleLoudnessMatch: Bool, targetLUFS: Double, truePeakCeilingDBTP: Double) {
            self.gentleLoudnessMatch = gentleLoudnessMatch
            self.targetLUFS = targetLUFS
            self.truePeakCeilingDBTP = truePeakCeilingDBTP
        }
    }

    public struct OverlaySettings: Codable, Hashable, Sendable {
        public var showAgeOverlay: Bool
        public var showQuestionOverlay: Bool

        public init(showAgeOverlay: Bool, showQuestionOverlay: Bool) {
            self.showAgeOverlay = showAgeOverlay
            self.showQuestionOverlay = showQuestionOverlay
        }
    }

    public var answerTransition: TransitionSettings
    public var questionCardTransition: TransitionSettings
    public var audio: AudioSettings
    public var overlays: OverlaySettings
    public var selectedCardSetID: String
    public var selectedOverlayStyleID: String
    /// Stored as a string so an unknown future profile can remain intact and
    /// be surfaced as a render-plan blocker instead of silently changing it.
    public var selectedExportProfileID: String

    public static let `default` = RenderSettings(
        answerTransition: .init(style: "soft_crossfade", durationFrames: 12, fallback: "clean_cut"),
        questionCardTransition: .init(style: "fade_through_black", durationFrames: 12, fallback: "cut"),
        audio: .init(gentleLoudnessMatch: true, targetLUFS: -16.0, truePeakCeilingDBTP: -1.0),
        overlays: .init(showAgeOverlay: true, showQuestionOverlay: false),
        selectedCardSetID: "documentary-paper",
        selectedOverlayStyleID: "age-lower-third-soft",
        selectedExportProfileID: ExportProfileID.compact4K60.rawValue
    )

    public init(
        answerTransition: TransitionSettings,
        questionCardTransition: TransitionSettings,
        audio: AudioSettings,
        overlays: OverlaySettings,
        selectedCardSetID: String,
        selectedOverlayStyleID: String,
        selectedExportProfileID: String = ExportProfileID.compact4K60.rawValue
    ) {
        self.answerTransition = answerTransition
        self.questionCardTransition = questionCardTransition
        self.audio = audio
        self.overlays = overlays
        self.selectedCardSetID = selectedCardSetID
        self.selectedOverlayStyleID = selectedOverlayStyleID
        self.selectedExportProfileID = selectedExportProfileID
    }

    private enum CodingKeys: String, CodingKey {
        case answerTransition
        case questionCardTransition
        case audio
        case overlays
        case selectedCardSetID
        case selectedOverlayStyleID
        case selectedExportProfileID
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        answerTransition = try container.decode(TransitionSettings.self, forKey: .answerTransition)
        questionCardTransition = try container.decode(TransitionSettings.self, forKey: .questionCardTransition)
        audio = try container.decode(AudioSettings.self, forKey: .audio)
        overlays = try container.decode(OverlaySettings.self, forKey: .overlays)
        selectedCardSetID = try container.decode(String.self, forKey: .selectedCardSetID)
        selectedOverlayStyleID = try container.decode(String.self, forKey: .selectedOverlayStyleID)
        selectedExportProfileID = try container.decodeIfPresent(String.self, forKey: .selectedExportProfileID)
            ?? ExportProfileID.compact4K60.rawValue
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(answerTransition, forKey: .answerTransition)
        try container.encode(questionCardTransition, forKey: .questionCardTransition)
        try container.encode(audio, forKey: .audio)
        try container.encode(overlays, forKey: .overlays)
        try container.encode(selectedCardSetID, forKey: .selectedCardSetID)
        try container.encode(selectedOverlayStyleID, forKey: .selectedOverlayStyleID)
        try container.encode(selectedExportProfileID, forKey: .selectedExportProfileID)
    }
}

public enum SequenceNodeType: String, Codable, Sendable {
    case openingCard = "opening_card"
    case questionCard = "question_card"
    case answerClip = "answer_clip"
    case closingCard = "closing_card"
}

public struct RenderPlanProjectInfo: Codable, Hashable, Sendable {
    public var projectID: String
    public var projectName: String
    public var manifestPath: String
    public var mediaRoot: String

    public init(projectID: String, projectName: String, manifestPath: String, mediaRoot: String) {
        self.projectID = projectID
        self.projectName = projectName
        self.manifestPath = manifestPath
        self.mediaRoot = mediaRoot
    }
}

public struct RenderPlanText: Codable, Hashable, Sendable {
    public var title: String
    public var subtitle: String
}

public struct RenderPlanTemplate: Codable, Hashable, Sendable {
    public var templateID: String
    public var durationSeconds: Double
    public var durationSource: String
}

public struct RenderClipRef: Codable, Hashable, Sendable {
    public var clipID: String
    public var clipNumber: String
    public var outputFile: String
    public var resolvedPath: String
}

public struct RenderIdentity: Codable, Hashable, Sendable {
    public var person: String
    public var personKey: String
    public var questionKey: String
    public var questionText: String
    public var age: String
    public var ageKey: String
    public var ageSortKey: Double
}

public struct RenderTiming: Codable, Hashable, Sendable {
    public var answerStartInOutputUS: Int64
    public var answerEndInOutputUS: Int64
    public var realMediaStartInOutputUS: Int64
    public var realMediaEndInOutputUS: Int64
    public var durationUS: Int64
}

public struct RenderHandles: Codable, Hashable, Sendable {
    public var actualHandleBeforeUS: Int64
    public var actualHandleAfterUS: Int64
    public var syntheticHandleBeforeUS: Int64
    public var syntheticHandleAfterUS: Int64
    public var handleBeforeStatus: String
    public var handleAfterStatus: String
    public var syntheticHandleBeforeStatus: String
    public var syntheticHandleAfterStatus: String
}

public struct RenderVideoInfo: Codable, Hashable, Sendable {
    public var sourceIsDolby: Bool
    public var hdrDolbyValidation: String
    public var sourceVideoSignature: ManifestVideoSignature?
    public var outputVideoSignature: ManifestVideoSignature?
}

public struct RenderOverlay: Codable, Hashable, Sendable {
    public var type: String
    public var mode: String
    public var text: String
    public var styleID: String
    public var enabled: Bool?
}

public struct RenderAudioInfo: Codable, Hashable, Sendable {
    public var loudnessMatch: Bool
    public var targetLUFS: Double
    public var truePeakCeilingDBTP: Double
}

public struct RenderSequenceNode: Codable, Hashable, Sendable, Identifiable {
    public var id: String { nodeID }
    public var nodeID: String
    public var type: SequenceNodeType
    public var text: RenderPlanText?
    public var template: RenderPlanTemplate?
    public var questionKey: String?
    public var questionText: String?
    public var clipRef: RenderClipRef?
    public var identity: RenderIdentity?
    public var timing: RenderTiming?
    public var handles: RenderHandles?
    public var video: RenderVideoInfo?
    public var overlays: [RenderOverlay]
    public var audio: RenderAudioInfo?
    public var confidence: Confidence?
    public var issues: [AssemblyIssue]

    public init(
        nodeID: String,
        type: SequenceNodeType,
        text: RenderPlanText?,
        template: RenderPlanTemplate?,
        questionKey: String?,
        questionText: String?,
        clipRef: RenderClipRef?,
        identity: RenderIdentity?,
        timing: RenderTiming?,
        handles: RenderHandles?,
        video: RenderVideoInfo?,
        overlays: [RenderOverlay],
        audio: RenderAudioInfo?,
        confidence: Confidence?,
        issues: [AssemblyIssue]
    ) {
        self.nodeID = nodeID
        self.type = type
        self.text = text
        self.template = template
        self.questionKey = questionKey
        self.questionText = questionText
        self.clipRef = clipRef
        self.identity = identity
        self.timing = timing
        self.handles = handles
        self.video = video
        self.overlays = overlays
        self.audio = audio
        self.confidence = confidence
        self.issues = issues
    }
}

public struct BoundaryTransition: Codable, Hashable, Sendable, Identifiable {
    public struct Requested: Codable, Hashable, Sendable {
        public var style: String
        public var durationFrames: Int
        public var durationUS: Int64
    }

    public struct Resolved: Codable, Hashable, Sendable {
        public var style: String
        public var durationFrames: Int
        public var method: String
        public var fallbackUsed: Bool
    }

    public struct Requirements: Codable, Hashable, Sendable {
        public var outgoingHandleAfterRequiredUS: Int64
        public var incomingHandleBeforeRequiredUS: Int64
    }

    public struct Availability: Codable, Hashable, Sendable {
        public var outgoingRealHandleAfterUS: Int64
        public var incomingRealHandleBeforeUS: Int64
        public var outgoingSyntheticAvailable: Bool
        public var incomingSyntheticAvailable: Bool
    }

    public struct AudioPlan: Codable, Hashable, Sendable {
        public var riskLevel: String
        public var mode: String
        public var quietWindowUS: Int64?
        public var outgoingQuietWindowOffsetUS: Int64?
        public var incomingQuietWindowOffsetUS: Int64?
        public var silenceGapUS: Int64?
        public var reasons: [String]

        public static let notApplicable = AudioPlan(
            riskLevel: "not_applicable",
            mode: "not_applicable",
            quietWindowUS: nil,
            outgoingQuietWindowOffsetUS: nil,
            incomingQuietWindowOffsetUS: nil,
            silenceGapUS: nil,
            reasons: []
        )
    }

    public var id: String { boundaryID }
    public var boundaryID: String
    public var fromNodeID: String
    public var toNodeID: String
    public var boundaryType: String
    public var requested: Requested
    public var resolved: Resolved
    public var requirements: Requirements
    public var availability: Availability
    public var audio: AudioPlan
    public var issues: [AssemblyIssue]
}

public struct RenderPlanSummary: Codable, Hashable, Sendable {
    public struct ConfidenceCounts: Codable, Hashable, Sendable {
        public var high: Int
        public var medium: Int
        public var low: Int

        public init(high: Int, medium: Int, low: Int) {
            self.high = high
            self.medium = medium
            self.low = low
        }
    }

    public struct TransitionCounts: Codable, Hashable, Sendable {
        public var realHandleCrossfade: Int
        public var syntheticCrossfade: Int
        public var cleanCutFallback: Int

        public init(realHandleCrossfade: Int, syntheticCrossfade: Int, cleanCutFallback: Int) {
            self.realHandleCrossfade = realHandleCrossfade
            self.syntheticCrossfade = syntheticCrossfade
            self.cleanCutFallback = cleanCutFallback
        }
    }

    public var questionCount: Int
    public var answerClipCount: Int
    public var estimatedRuntimeSeconds: Double
    public var blockerCount: Int
    public var warningCount: Int
    public var infoCount: Int
    public var confidenceCounts: ConfidenceCounts
    public var transitionCounts: TransitionCounts
    public var exportAllowed: Bool

    public init(
        questionCount: Int,
        answerClipCount: Int,
        estimatedRuntimeSeconds: Double,
        blockerCount: Int,
        warningCount: Int,
        infoCount: Int,
        confidenceCounts: ConfidenceCounts,
        transitionCounts: TransitionCounts,
        exportAllowed: Bool
    ) {
        self.questionCount = questionCount
        self.answerClipCount = answerClipCount
        self.estimatedRuntimeSeconds = estimatedRuntimeSeconds
        self.blockerCount = blockerCount
        self.warningCount = warningCount
        self.infoCount = infoCount
        self.confidenceCounts = confidenceCounts
        self.transitionCounts = transitionCounts
        self.exportAllowed = exportAllowed
    }
}

public struct RenderChapter: Codable, Hashable, Sendable, Identifiable {
    public var id: String { title + "@" + String(startUS) }
    public var title: String
    public var startUS: Int64
    public var endUS: Int64

    public init(title: String, startUS: Int64, endUS: Int64) {
        self.title = title
        self.startUS = startUS
        self.endUS = endUS
    }
}

public struct PlexMetadataPlan: Codable, Hashable, Sendable {
    public var show: String
    public var seasonNumber: Int
    public var episodeNumber: Int
    public var episodeTitle: String
    public var summary: String
    public var chapters: [RenderChapter]

    public init(
        show: String,
        seasonNumber: Int,
        episodeNumber: Int,
        episodeTitle: String,
        summary: String,
        chapters: [RenderChapter]
    ) {
        self.show = show
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.episodeTitle = episodeTitle
        self.summary = summary
        self.chapters = chapters
    }

    public var episodeID: String {
        String(format: "S%02dE%02d", seasonNumber, episodeNumber)
    }
}

public struct RenderPlan: Codable, Hashable, Sendable {
    public var schemaVersion: String
    public var appName: String
    public var project: RenderPlanProjectInfo
    public var exportProfile: ExportProfile
    public var settings: RenderSettings
    public var plexMetadata: PlexMetadataPlan?
    public var sequence: [RenderSequenceNode]
    public var boundaries: [BoundaryTransition]
    public var issues: [AssemblyIssue]
    public var summary: RenderPlanSummary

    public init(
        schemaVersion: String,
        appName: String,
        project: RenderPlanProjectInfo,
        exportProfile: ExportProfile,
        settings: RenderSettings,
        plexMetadata: PlexMetadataPlan?,
        sequence: [RenderSequenceNode],
        boundaries: [BoundaryTransition],
        issues: [AssemblyIssue],
        summary: RenderPlanSummary
    ) {
        self.schemaVersion = schemaVersion
        self.appName = appName
        self.project = project
        self.exportProfile = exportProfile
        self.settings = settings
        self.plexMetadata = plexMetadata
        self.sequence = sequence
        self.boundaries = boundaries
        self.issues = issues
        self.summary = summary
    }
}
