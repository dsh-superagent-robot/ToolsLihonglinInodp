// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

enum AppTLIError: Error, LocalizedError, Equatable {
    case emptyTLIName
    case duplicateTLIID
    case notTLIFound
    case conflictTLIValue
    case corruptTLIData
    case operationTLIBusy
    case invalidTLINumber
    case invalidTLIAmount
    case invalidTLIEmail
    case missingTLIClient
    case missingTLIItems
    case invalidTLIDueDate
    case paymentTLITooLarge
    case storageTLIWriteFailed

    var errorDescription: String? {
        switch self {
        case .emptyTLIName: "请填写名称"
        case .duplicateTLIID: "数据标识重复"
        case .notTLIFound: "记录已不存在"
        case .conflictTLIValue: "数据已更新，请刷新后重试"
        case .corruptTLIData: "无法读取保存的数据"
        case .operationTLIBusy: "操作进行中，请稍后重试"
        case .invalidTLINumber: "发票编号应为字母后跟数字"
        case .invalidTLIAmount: "金额必须是有效的数字"
        case .invalidTLIEmail: "请填写有效的邮箱地址"
        case .missingTLIClient: "请先选择客户并提供客户邮箱"
        case .missingTLIItems: "请先添加至少一个行项目"
        case .invalidTLIDueDate: "到期日必须晚于发票日"
        case .paymentTLITooLarge: "付款金额不能超过应付余额"
        case .storageTLIWriteFailed: "保存失败，请稍后重试"
        }
    }
}
