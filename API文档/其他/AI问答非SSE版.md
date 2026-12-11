# AI问答接口使用文档

## 📖 接口概述

AI问答接口提供智能对话功能，支持文本和视觉理解模型，可处理文字、图片、音频、视频等多种输入形式。

### 接口列表

| 接口名称 | 请求方式 | 说明 |
| --- | --- | --- |
| **[AI提问](#1-ai提问)** | POST | 提交问题并获取问题ID |
| **[获取AI回答](#2-获取ai回答)** | POST | 根据问题ID获取AI的回答内容 |

---

## 🔗 API 接口信息

### Host 配置

| 环境 | Host 地址 |
| --- | --- |
| **接口地址** | `${API接口域名}:8110` |

---

## 📋 接口列表

### 1. AI提问

提交用户问题到AI模型，返回问题ID用于后续查询回答。

#### 接口信息

| 项目 | 内容 |
| --- | --- |
| **请求方式** | `POST` |
| **接口地址** | `/ai/question` |
| **认证方式** | 无需认证 |

#### 请求参数

**Query 参数**

| 参数名 | 类型 | 必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `ttss` | String | ⭕ | 调试标记 | `"1"` (调试时使用，生产环境禁用) |

**Body 参数 (form-data)**

| 参数名 | 类型 | 必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `guid` | String | ✅ | 唯一标识符 | 自动在实际App内获取 |
| `bid` | String | ✅ | 业务ID | 自动在实际App内获取 |
| `msg` | String | ✅ | 问题描述 | `"图片中讲了什么"` |
| `model` | String | ✅ | 模型名称 | `"gpt4o"` |
| `imageData` | File[] | ⭕ | 图片文件数组 | 二进制文件 |
| `locale` | String | ✅ | 地区语言 | `"zh-Hans"` / `"CN"` |
| `is_stream` | String | ⭕ | 流式读取 | `"1"` (流式) / `"0"` (同步) |
| `qid` | String | ⭕ | 问题ID | `"Q123456"` |

#### 支持的模型列表

| 模型名称 | 模型类型 | 功能说明 |
| --- | --- | --- |
| `deepseek1` | 文本模型 | 解决文本问题，不支持图片 |
| `doubao` | 文本模型 | 解决文本问题，不支持图片 |
| `gpt35` | 文本模型 | 解决文本问题，不支持图片 |
| `gpt4` | 文本模型 | 解决文本问题，不支持图片 |
| `gpt4o` | 文本模型 | 解决文本问题，不支持图片 |
| `gpt4omini` | 文本模型 | 解决文本问题，不支持图片 |
| `doubao-1.5-vision-pro-32k` | 视觉理解 | 支持图片理解和文本处理 |
| `doubao-seed-1.6` | 多模态 | 支持文字/图片/视频理解 |
| `tongyi-qianwen-omni-turbo` | 多模态 | 支持文字/图片/音频/视频理解 |

#### 请求示例（注意`API接口域名`需要替换为传入的）

**URL**: `${API接口域名}:8110/ai/question?ttss=1`

**Body (form-data)**:
- guid: `899889`
- bid: `58996`
- msg: `图片中讲了什么`
- model: `doubao-1.5-vision-pro-32k`
- locale: `CN`
- is_stream: `1`
- imageData: [图片文件]

#### 响应示例

**成功响应 (HTTP 200)**

```json
{
  "code": 0,
  "data": 499,
  "msg": "创建成功"
}
```

**失败响应 (HTTP 404)**

```json
{
  "code": -1,
  "data": null,
  "msg": "资源未找到"
}
```

#### 响应参数说明

| 参数名 | 类型 | 说明 |
| --- | --- | --- |
| `code` | Int | 响应状态码，0表示成功 |
| `data` | Int | 返回的问题ID |
| `msg` | String | 响应消息描述 |

---

### 2. 获取AI回答

根据问题ID查询AI的回答内容。

#### 接口信息

| 项目 | 内容 |
| --- | --- |
| **请求方式** | `POST` |
| **接口地址** | `/ai/answer` |
| **认证方式** | 无需认证 |

#### 请求参数

**Body 参数 (raw JSON)**

| 参数名 | 类型 | 必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `id` | Int | ✅ | 问题的唯一标识 | `499` |

#### 请求示例

```json
{
  "id": 499
}
```

#### 响应示例

**成功响应 (HTTP 200)**

```json
{
  "code": 0,
  "msg": "查询成功",
  "data": {
    "answer": "由于你仅提供了这样一段文字信息，并没有实际附上对应的图片，所以无法确切说出图片中讲了什么呢。请你补充相关图片，以便进一步明确其具体内容。",
    "status": 1
  }
}
```

**失败响应 (HTTP 404)**

```json
{
  "code": 404,
  "msg": "未找到对应的问题 ID"
}
```

#### 响应参数说明

| 参数名 | 类型 | 说明 |
| --- | --- | --- |
| `code` | Int | 状态码，0表示成功 |
| `msg` | String | 返回的消息 |
| `data` | Object | 数据对象 |
| `data.answer` | String | AI的回答内容 |
| `data.status` | Int | 状态标识：<br>0 - 正在获取AI回复<br>1 - 获取到完整的AI回复<br>2 - 错误 |

---

## 📌 使用流程

1. **提交问题**：通过 `/ai/question` 接口提交问题，获取问题ID
2. **查询回答**：使用返回的问题ID，调用 `/ai/answer` 接口获取AI回答
3. **轮询处理**：
   - 当 `is_stream=0` 时，需要轮询调用回答接口
   - 当 `status=0` 时，持续将获取的内容追加到 answer
   - 当 `status=1` 时，表示获取到完整数据

---

## 💻 Swift 调用示例

### 数据解密扩展

接口返回的数据需要进行 AES-CBC 解密处理：

```swift
import Foundation
import CryptoSwift  // 需要导入 CryptoSwift 库

extension Data {
    var customDecoding: Data? {
        let content = String(data: self, encoding: .utf8)
        if let newContent = content, newContent.count > 16 {
            let prefix: String = String(newContent.prefix(16)) // 截取头16位作为Key和IV
            let ciphertext: String = String(newContent.dropFirst(16)) // 截取后剩余的密文
            let result = Data.decodingDecrypt(encryptText: ciphertext, key: prefix)
            let newData = result?.data(using: .utf8)
            return newData ?? self
        } else {
            return nil
        }
    }
    
    static func decodingDecrypt(encryptText: String, key: String) -> String? {
        guard let data = Data(base64Encoded: encryptText, options: .ignoreUnknownCharacters) else { return nil }
        var decrypted: [UInt8] = []
        do {
            decrypted = try AES(key: key.bytes, blockMode: CBC(iv: key.bytes)).decrypt(data.bytes)
        } catch {
            return nil
        }
        return String(bytes: Data(decrypted).bytes, encoding: .utf8)
    }
}
```

### 1. AI提问接口调用（注意`API接口域名`需要替换为传入的）

```swift
import Foundation

// 提交AI问题（包含解密处理）
func submitAIQuestion(message: String, 
                     model: String = "gpt4o",
                     images: [Data]? = nil,
                     completion: @escaping (Result<Int, Error>) -> Void) {
    
    let url = URL(string: "${API接口域名}:8110/ai/question")!
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    
    // 创建 multipart/form-data
    let boundary = UUID().uuidString
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
    
    var body = Data()
    
    // 添加文本参数
    let parameters: [String: String] = [
        "guid": "899889",
        "bid": "58996",
        "msg": message,
        "model": model,
        "locale": "zh-Hans",
        "is_stream": "0"  // 0-同步返回, 1-流式返回
    ]
    
    for (key, value) in parameters {
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(value)\r\n".data(using: .utf8)!)
    }
    
    // 添加图片文件（如果有）
    if let imageDataArray = images {
        for (index, imageData) in imageDataArray.enumerated() {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"imageData\"; filename=\"image_\(index).jpg\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(imageData)
            body.append("\r\n".data(using: .utf8)!)
        }
    }
    
    body.append("--\(boundary)--\r\n".data(using: .utf8)!)
    request.httpBody = body
    
    // 发送请求
    URLSession.shared.dataTask(with: request) { data, response, error in
        if let error = error {
            completion(.failure(error))
            return
        }
        
        guard let encryptedData = data else {
            completion(.failure(NSError(domain: "No Data", code: -1)))
            return
        }
        
        // 解密数据
        guard let decryptedData = encryptedData.customDecoding else {
            completion(.failure(NSError(domain: "Decrypt Error", code: -1)))
            return
        }
        
        // 解析解密后的 JSON
        guard let json = try? JSONSerialization.jsonObject(with: decryptedData) as? [String: Any],
              let code = json["code"] as? Int else {
            completion(.failure(NSError(domain: "Parse Error", code: -1)))
            return
        }
        
        if code == 0, let questionId = json["data"] as? Int {
            completion(.success(questionId))
        } else {
            let msg = json["msg"] as? String ?? "Unknown error"
            completion(.failure(NSError(domain: "API Error", code: code, userInfo: [NSLocalizedDescriptionKey: msg])))
        }
    }.resume()
}

// 使用示例 - 纯文本问题
submitAIQuestion(message: "什么是人工智能？", model: "gpt4o") { result in
    switch result {
    case .success(let questionId):
        print("问题ID: \(questionId)")
    case .failure(let error):
        print("错误: \(error)")
    }
}

// 使用示例 - 带图片的问题
if let image = UIImage(named: "example.jpg"),
   let imageData = image.jpegData(compressionQuality: 0.8) {
    submitAIQuestion(
        message: "这张图片中有什么？",
        model: "doubao-1.5-vision-pro-32k",
        images: [imageData]
    ) { result in
        // 处理结果
    }
}
```

### 2. 获取AI回答接口调用（注意`API接口域名`需要替换为传入的）

```swift
import Foundation

// 获取AI回答（包含解密处理）
func getAIAnswer(questionId: Int, completion: @escaping (Result<(answer: String, status: Int), Error>) -> Void) {
    
    let url = URL(string: "${API接口域名}:8110/ai/answer")!
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    // 创建请求体
    let requestBody = ["id": questionId]
    request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
    
    // 发送请求
    URLSession.shared.dataTask(with: request) { data, response, error in
        if let error = error {
            completion(.failure(error))
            return
        }
        
        guard let encryptedData = data else {
            completion(.failure(NSError(domain: "No Data", code: -1)))
            return
        }
        
        // 解密数据
        guard let decryptedData = encryptedData.customDecoding else {
            completion(.failure(NSError(domain: "Decrypt Error", code: -1)))
            return
        }
        
        // 解析解密后的 JSON
        guard let json = try? JSONSerialization.jsonObject(with: decryptedData) as? [String: Any],
              let code = json["code"] as? Int else {
            completion(.failure(NSError(domain: "Parse Error", code: -1)))
            return
        }
        
        if code == 0,
           let dataDict = json["data"] as? [String: Any],
           let answer = dataDict["answer"] as? String,
           let status = dataDict["status"] as? Int {
            completion(.success((answer: answer, status: status)))
        } else {
            let msg = json["msg"] as? String ?? "Unknown error"
            completion(.failure(NSError(domain: "API Error", code: code, userInfo: [NSLocalizedDescriptionKey: msg])))
        }
    }.resume()
}

// 使用示例
getAIAnswer(questionId: 499) { result in
    switch result {
    case .success(let response):
        print("回答: \(response.answer)")
        print("状态: \(response.status)") // 0-进行中, 1-完成, 2-错误
    case .failure(let error):
        print("错误: \(error)")
    }
}
```

### 3. 轮询获取完整回答

```swift
import Foundation

// 轮询获取完整的AI回答
func pollForCompleteAnswer(questionId: Int,
                          interval: TimeInterval = 2.0,
                          maxAttempts: Int = 30,
                          completion: @escaping (Result<String, Error>) -> Void) {
    
    var attempts = 0
    var timer: Timer?
    
    timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
        attempts += 1
        
        getAIAnswer(questionId: questionId) { result in
            switch result {
            case .success(let response):
                // status: 0-进行中, 1-完成, 2-错误
                if response.status == 1 {
                    // 回答完成
                    timer?.invalidate()
                    completion(.success(response.answer))
                } else if response.status == 2 {
                    // 发生错误
                    timer?.invalidate()
                    completion(.failure(NSError(domain: "AI Error", code: -1, userInfo: [NSLocalizedDescriptionKey: "AI处理错误"])))
                } else if attempts >= maxAttempts {
                    // 超时
                    timer?.invalidate()
                    completion(.failure(NSError(domain: "Timeout", code: -1, userInfo: [NSLocalizedDescriptionKey: "获取回答超时"])))
                }
                // status == 0 继续轮询
                
            case .failure(let error):
                timer?.invalidate()
                completion(.failure(error))
            }
        }
    }
}

// 使用示例
pollForCompleteAnswer(questionId: 499) { result in
    switch result {
    case .success(let answer):
        print("完整回答: \(answer)")
    case .failure(let error):
        print("获取失败: \(error)")
    }
}
```

### 4. 完整调用流程示例

```swift
// 完整的问答流程
func askAIQuestion() {
    // 步骤1: 提交问题
    submitAIQuestion(message: "解释一下量子计算", model: "gpt4o") { result in
        switch result {
        case .success(let questionId):
            print("问题已提交，ID: \(questionId)")
            
            // 步骤2: 轮询获取回答
            pollForCompleteAnswer(questionId: questionId) { answerResult in
                switch answerResult {
                case .success(let finalAnswer):
                    print("AI回答: \(finalAnswer)")
                case .failure(let error):
                    print("获取回答失败: \(error.localizedDescription)")
                }
            }
            
        case .failure(let error):
            print("提交问题失败: \(error.localizedDescription)")
        }
    }
}

// 带图片的完整流程
func analyzeImage(imageData: Data) {
    // 步骤1: 提交带图片的问题
    submitAIQuestion(
        message: "分析这张图片的内容",
        model: "doubao-1.5-vision-pro-32k",
        images: [imageData]
    ) { result in
        switch result {
        case .success(let questionId):
            print("图片分析请求已提交，ID: \(questionId)")
            
            // 步骤2: 获取分析结果
            pollForCompleteAnswer(questionId: questionId) { answerResult in
                switch answerResult {
                case .success(let analysis):
                    print("图片分析结果: \(analysis)")
                case .failure(let error):
                    print("分析失败: \(error.localizedDescription)")
                }
            }
            
        case .failure(let error):
            print("提交图片失败: \(error.localizedDescription)")
        }
    }
}
```

---

## ⚠️ 注意事项

1. **图片上传**：
   - `imageData` 参数支持单张或多张图片上传（数组形式）
   - 仅视觉理解和多模态模型支持图片输入

2. **流式读取**：
   - `is_stream=1`：服务端以流方式调用模型
   - `is_stream=0`：同步调用，需客户端轮询获取结果

3. **请求格式**：
   - 提问接口使用 `form-data` 格式
   - 回答接口使用 `raw JSON` 格式

4. **数据加密**：
   - 所有接口返回的数据都是**加密的**
   - 需要使用 AES-CBC 解密后才能正常解析 JSON
   - 解密流程：
     1. 获取响应的原始 Data
     2. 转换为 UTF-8 字符串
     3. 前16位为 AES Key 和 IV
     4. 后续内容为 Base64 编码的密文
     5. 使用 AES-CBC 解密（Key 和 IV 都是前16位）

5. **错误处理**：
   - 根据返回的 `code` 和 `msg` 进行排查
   - 如果请求中的 `id` 不存在或无效，将返回 404 错误

6. **调试参数**：
   - `ttss` 参数仅供调试使用，生产环境禁止使用

7. **Swift 开发注意**：
   - 需要导入 CryptoSwift 库进行数据解密
   - 使用 `multipart/form-data` 上传图片时需正确设置 boundary
   - 轮询获取回答时建议设置最大尝试次数避免无限循环
   - 建议对网络请求进行适当的错误处理和重试机制
   - Timer 需要在主线程创建或使用 RunLoop 确保正常运行
