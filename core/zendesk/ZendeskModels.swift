import Foundation

struct ZendeskUploadResponse: Decodable {
    struct Upload: Decodable { let token: String }
    let upload: Upload
}
struct ZendeskCreatedResponse: Decodable {
    struct CreatedRequest: Decodable { let id: Int64? }
    let request: CreatedRequest?
}
struct ZendeskRequestEnvelope: Encodable {
    let request: ZendeskTicket
}

public struct ZendeskSubmission: Sendable {
    public let requestId: Int64?
    public let statusCode: Int
}

public enum ZendeskError: Error, LocalizedError {
    case invalidInput
    case invalidResponse
    case http(statusCode: Int, retryAfter: String?)
    case torEnabled
    case submissionInProgress

    public var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Invalid support request or attachment."
        case .invalidResponse:
            return "Zendesk returned an invalid response."
        case .http(let statusCode, _):
            return "Zendesk request failed (HTTP \(statusCode))."
        case .torEnabled:
            return "Use the support web form when Tor is enabled."
        case .submissionInProgress:
            return "A support request is already being submitted."
        }
    }
}

public enum ZendeskRequestType: String, Sendable {
    case incident
    case feedback
}

public struct ZendeskUploadFile: Sendable {
    public let filename: String
    public let text: String

    public init(filename: String, text: String) {
        self.filename = filename
        self.text = text
    }
}

public struct ZendeskRequest: Sendable {
    public var email: String
    public var message: String
    public var type: ZendeskRequestType
    public var screenName: String?
    public var appVersion: String
    public var osVersion: String
    public var metadata: String
    public var analyticsId: String
    public var supportId: String
    public var hardware: String?
    public var accountType: String?
    public var shareLogs: Bool
    public var shareSettings: Bool

    public init(email: String, message: String, appVersion: String,
                osVersion: String, metadata: String = "", analyticsId: String = "",
                supportId: String = "", type: ZendeskRequestType = .incident,
                screenName: String? = nil, hardware: String? = nil, accountType: String? = nil,
                shareLogs: Bool = false, shareSettings: Bool = false) {
        self.email = email
        self.message = message
        self.appVersion = appVersion
        self.osVersion = osVersion
        self.metadata = metadata
        self.analyticsId = analyticsId
        self.supportId = supportId
        self.type = type
        self.screenName = screenName
        self.hardware = hardware
        self.accountType = accountType
        self.shareLogs = shareLogs
        self.shareSettings = shareSettings
    }
}

struct ZendeskTicket: Encodable {
    struct Requester: Encodable {
        let name = "Blockstream app user"
        let email: String
    }
    struct Comment: Encodable {
        let body: String
        let uploads: [String]?
    }
    struct Field: Encodable {
        let id: Int64
        let value: String
    }
    let requester: Requester
    let subject: String
    let comment: Comment
    let customFields: [Field]

    enum CodingKeys: String, CodingKey {
        case requester, subject, comment
        case customFields = "custom_fields"
    }

    init(_ request: ZendeskRequest, tokens: [String]) {
        requester = Requester(email: request.email)
        if request.type == .feedback {
            subject = "Feedback from green_ios"
        } else if let screenName = request.screenName {
            subject = "Bug report from green_ios in \(screenName)"
        } else {
            subject = "Bug report from green_ios"
        }
        comment = Comment(body: request.message, uploads: tokens.isEmpty ? nil : tokens)
        var fields = [
            Field(id: 900003758323, value: "green"),
            Field(id: 900009625166, value: request.appVersion),
            Field(id: 900008231623, value: "ios"),
            Field(id: 42657567831833, value: request.osVersion),
            Field(id: 21409433258649, value: request.metadata),
            Field(id: 42306364242073, value: request.analyticsId),
            Field(id: 42575138597145, value: request.type.rawValue),
            Field(id: 23833728377881, value: request.supportId)
        ]
        if let hardware = request.hardware {
            fields.append(Field(id: 900006375926, value: hardware))
        }
        if let accountType = request.accountType {
            fields.append(Field(id: 6167739898649, value: accountType))
        }
        customFields = fields
    }
}
