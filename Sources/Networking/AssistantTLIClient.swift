// Architecture: PortsAndAdapters
// Layer: Network
import Foundation
import CryptoSwift

enum AssistantTLITone: String, CaseIterable, Codable, Sendable {
    case urgent, friendly, professional

    var displayName: String {
        switch self {
        case .urgent: "紧急"
        case .friendly: "友好"
        case .professional: "专业"
        }
    }

    var instruction: String {
        switch self {
        case .urgent: "语气明确、紧迫，提醒对方尽快付款，但保持礼貌。"
        case .friendly: "语气温和友好，表达理解并礼貌提醒付款。"
        case .professional: "语气正式、专业、简洁，适合商务往来。"
        }
    }
}

struct AssistantTLIClient: Sendable {
    let baseURLTLI: URL
    let guidTLI: String
    let bidTLI: String
    let sessionTLI: URLSession

    init(
        baseURLTLI: URL = TLIAppEnvironment.aiBaseURL,
        guidTLI: String = AnonymousTLIIdentity.identifier,
        bidTLI: String = TLIAppEnvironment.aiBid,
        sessionTLI: URLSession = .shared
    ) {
        self.baseURLTLI = baseURLTLI
        self.guidTLI = guidTLI
        self.bidTLI = bidTLI
        self.sessionTLI = sessionTLI
    }

    func generateTLIReminder(
        documentTLI: RecordsTLIRecord,
        settingsTLI: SettingsTLIValue,
        toneTLI: AssistantTLITone,
        extraInstructionTLI: String = ""
    ) async throws -> String {
        let prompt = reminderPromptTLI(
            documentTLI: documentTLI,
            settingsTLI: settingsTLI,
            toneTLI: toneTLI,
            extraInstructionTLI: extraInstructionTLI
        )
        let questionID = try await submitTLIQuestion(prompt)
        let answer = try await pollTLIAnswer(questionID: questionID)
        let cleaned = sanitizeTLI(answer)
        guard !cleaned.isEmpty else { throw URLError(.cannotParseResponse) }
        return String(cleaned.prefix(320))
    }

    func submitTLIQuestion(_ message: String) async throws -> Int {
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: baseURLTLI.appendingPathComponent("ai/question"))
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        let fields: [String: String] = [
            "guid": guidTLI,
            "bid": bidTLI,
            "msg": message,
            "model": "deepseek1",
            "locale": "zh-Hans",
            "is_stream": "0"
        ]
        for (key, value) in fields {
            body.append("--\(boundary)\r\n".data(using: .utf8) ?? Data())
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8) ?? Data())
            body.append("\(value)\r\n".data(using: .utf8) ?? Data())
        }
        body.append("--\(boundary)--\r\n".data(using: .utf8) ?? Data())
        request.httpBody = body

        let (data, response) = try await sessionTLI.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try decryptTLI(data)
        let envelope = try JSONDecoder().decode(AITLIQuestionResponse.self, from: decoded)
        guard envelope.code == 0, let id = envelope.data else {
            throw AITLIError.service(envelope.msg)
        }
        return id
    }

    func pollTLIAnswer(questionID: Int) async throws -> String {
        let deadline = Date().addingTimeInterval(60)
        var latest = ""
        while Date() < deadline {
            try await Task.sleep(nanoseconds: 1_500_000_000)
            let answer = try await fetchTLIAnswer(questionID: questionID)
            latest = answer.answer
            if answer.status == 1 { return answer.answer }
            if answer.status == 2 { throw AITLIError.service("AI 处理错误") }
        }
        if !latest.isEmpty { return latest }
        throw AITLIError.timeout
    }

    func fetchTLIAnswer(questionID: Int) async throws -> (answer: String, status: Int) {
        var request = URLRequest(url: baseURLTLI.appendingPathComponent("ai/answer"))
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["id": questionID])
        let (data, response) = try await sessionTLI.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try decryptTLI(data)
        let envelope = try JSONDecoder().decode(AITLIAnswerResponse.self, from: decoded)
        guard envelope.code == 0, let payload = envelope.data else {
            throw AITLIError.service(envelope.msg)
        }
        return (payload.answer, payload.status)
    }

    func decryptTLI(_ data: Data) throws -> Data {
        guard let text = String(data: data, encoding: .utf8) else { throw AITLIError.decryption }
        if text.trimmingCharacters(in: .whitespaces).hasPrefix("{") {
            return data
        }
        guard text.count > 16 else { throw AITLIError.decryption }
        let key = String(text.prefix(16))
        let ciphertext = String(text.dropFirst(16))
        guard let cipherData = Data(base64Encoded: ciphertext, options: .ignoreUnknownCharacters) else {
            throw AITLIError.decryption
        }
        let keyBytes = Array(key.utf8)
        guard keyBytes.count == 16 else { throw AITLIError.decryption }
        do {
            let decrypted = try AES(key: keyBytes, blockMode: CBC(iv: keyBytes), padding: .pkcs7).decrypt(cipherData.bytes)
            return Data(decrypted)
        } catch {
            throw AITLIError.decryption
        }
    }

    private func reminderPromptTLI(
        documentTLI: RecordsTLIRecord,
        settingsTLI: SettingsTLIValue,
        toneTLI: AssistantTLITone,
        extraInstructionTLI: String
    ) -> String {
        let totals = EditTLIRules.totalsTLI(for: documentTLI)
        let today = Calendar.current.startOfDay(for: Date())
        let due = Calendar.current.startOfDay(for: documentTLI.dueDate)
        let days = Calendar.current.dateComponents([.day], from: today, to: due).day ?? 0
        let amount = TLIMoney.string(totals.balanceDue, code: documentTLI.currencyCode)
        let business = settingsTLI.businessName.isEmpty ? "我的业务" : settingsTLI.businessName
        return """
        你是发票应用的催款文案助手。请只输出一条简体中文催款消息正文，不要标题、不要 Markdown、不要链接、不要表情符号，不超过 160 个汉字。
        语气要求：\(toneTLI.instruction)
        业务名称：\(business)
        客户名称：\(documentTLI.client?.displayName ?? "客户")
        发票编号：\(documentTLI.number)
        应付金额：\(amount)
        到期日：\(TLIDateFormat.string(documentTLI.dueDate, style: settingsTLI.dateStyle))
        状态：\(days < 0 ? "已逾期 \(-days) 天" : (days == 0 ? "今天到期" : "还有 \(days) 天到期"))
        要求：只提醒付款并邀请客户有疑问时回复；不要承诺退款、延期或折扣；不要声称已经发送。
        \(extraInstructionTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : "补充说明（仅用于调整措辞，不得改变事实）：\(extraInstructionTLI.prefix(200))")
        """
    }

    private func sanitizeTLI(_ text: String) -> String {
        var result = text
            .replacingOccurrences(of: "```", with: "")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if result.hasPrefix("\"") && result.hasSuffix("\"") && result.count > 1 {
            result = String(result.dropFirst().dropLast())
        }
        return result
    }
}

enum AITLIError: Error, LocalizedError {
    case service(String)
    case decryption
    case timeout
    case rateLimited

    var errorDescription: String? {
        switch self {
        case .service(let message): message
        case .decryption: "AI 返回数据解析失败"
        case .timeout: "获取 AI 回复超时"
        case .rateLimited: "今日 AI 生成次数已达上限，请明天再试。"
        }
    }
}

private struct AITLIQuestionResponse: Codable {
    let code: Int
    let data: Int?
    let msg: String
}

private struct AITLIAnswerResponse: Codable {
    let code: Int
    let msg: String
    let data: AITLIAnswerPayload?
}

private struct AITLIAnswerPayload: Codable {
    let answer: String
    let status: Int
}

enum AnonymousTLIIdentity {
    static let identifier: String = {
        let key = "tli.anonymous.identifier"
        if let value = UserDefaults.standard.string(forKey: key), !value.isEmpty {
            return value
        }
        let value = UUID().uuidString
        UserDefaults.standard.set(value, forKey: key)
        return value
    }()
}
