// Architecture: PortsAndAdapters
// Layer: Network / object storage adapter
import Foundation
import CryptoKit
@preconcurrency import AliyunOSSiOS

enum ObjectStorageTLIError: Error, LocalizedError {
    case notConfigured
    case tokenRejected(String)
    case uploadFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured: "对象存储尚未配置，照片仅保存在本机。"
        case .tokenRejected(let message): "对象存储凭证获取失败：\(message)"
        case .uploadFailed(let message): "照片上传失败：\(message)"
        }
    }
}

struct ObjectStorageTLIClient: Sendable {
    let checkKeyTLI: String
    let bucketTLI: String
    let endpointTLI: String
    let tokenURLTLI: URL
    let anonymousIDTLI: String

    init(
        checkKeyTLI: String = TLIAppEnvironment.ossCheckKey,
        bucketTLI: String = (Bundle.main.object(forInfoDictionaryKey: "OSS_BUCKET") as? String) ?? "",
        endpointTLI: String = (Bundle.main.object(forInfoDictionaryKey: "OSS_ENDPOINT") as? String) ?? "",
        tokenURLTLI: URL = TLIAppEnvironment.ossTokenURL,
        anonymousIDTLI: String
    ) {
        self.checkKeyTLI = checkKeyTLI
        self.bucketTLI = bucketTLI
        self.endpointTLI = endpointTLI
        self.tokenURLTLI = tokenURLTLI
        self.anonymousIDTLI = anonymousIDTLI
    }

    var isConfiguredTLI: Bool {
        !checkKeyTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !bucketTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !endpointTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func uploadTLI(data: Data, objectKey: String) async throws -> String {
        guard isConfiguredTLI else { throw ObjectStorageTLIError.notConfigured }
        let token = try await requestTokenTLI()
        let credential = OSSStsTokenCredentialProvider(
            accessKeyId: token.accessKeyID,
            secretKeyId: token.accessKeySecret,
            securityToken: token.securityToken
        )
        let configuration = OSSClientConfiguration()
        configuration.maxRetryCount = 2
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 90
        let endpoint = endpointTLI.contains("://") ? endpointTLI : "https://\(endpointTLI)"
        let client = OSSClient(
            endpoint: endpoint,
            credentialProvider: credential,
            clientConfiguration: configuration
        )
        let request = OSSPutObjectRequest()
        request.bucketName = bucketTLI
        request.objectKey = objectKey
        request.uploadingData = data
        request.contentType = "image/jpeg"

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let task = client.putObject(request)
            let block: (OSSTask<AnyObject>) -> Any? = { finished in
                if let error = finished.error {
                    continuation.resume(throwing: ObjectStorageTLIError.uploadFailed(error.localizedDescription))
                } else {
                    continuation.resume(returning: ())
                }
                return nil
            }
            task.continue(block)
        }
        let host = endpoint.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "")
        return "https://\(bucketTLI).\(host)/\(objectKey)"
    }

    private func requestTokenTLI() async throws -> OSSTLIToken {
        let timestamp = String(Int(Date().timeIntervalSince1970 * 1000))
        let sign = (anonymousIDTLI + timestamp + checkKeyTLI).tliMD5
        let body: [String: String] = ["guid": anonymousIDTLI, "ts": timestamp, "sign": sign]
        var request = URLRequest(url: tokenURLTLI)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw ObjectStorageTLIError.tokenRejected("HTTP 状态异常")
        }
        let decodedData: Data
        if let text = String(data: data, encoding: .utf8), let base64 = Data(base64Encoded: text) {
            decodedData = base64
        } else {
            decodedData = data
        }
        let envelope = try JSONDecoder().decode(OSSTLIResponse.self, from: decodedData)
        guard envelope.code == 0, let token = envelope.data else {
            throw ObjectStorageTLIError.tokenRejected(envelope.msg)
        }
        return token
    }
}

struct OSSTLIToken: Codable, Sendable {
    let AccessKeyId: String
    let AccessKeySecret: String
    let SecurityToken: String
    let Expiration: String

    var accessKeyID: String { AccessKeyId }
    var accessKeySecret: String { AccessKeySecret }
    var securityToken: String { SecurityToken }
}

private struct OSSTLIResponse: Codable, Sendable {
    let code: Int
    let data: OSSTLIToken?
    let msg: String
}

extension String {
    var tliMD5: String {
        let digest = Insecure.MD5.hash(data: Data(utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
