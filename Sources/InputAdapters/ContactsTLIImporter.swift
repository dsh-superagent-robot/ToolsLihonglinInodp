// Architecture: PortsAndAdapters
// Layer: Input adapter
import Foundation
import Contacts

enum ContactsTLIError: Error, LocalizedError {
    case denied

    var errorDescription: String? {
        "请在系统设置中允许访问通讯录后再导入客户。"
    }
}

enum ContactsTLIImporter {
    static func importTLIClients() async throws -> [ClientTLIRecord] {
        let storeTLI = CNContactStore()
        let granted = try await requestTLIAccess(storeTLI)
        guard granted else { throw ContactsTLIError.denied }

        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactOrganizationNameKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactPostalAddressesKey as CNKeyDescriptor,
            CNContactJobTitleKey as CNKeyDescriptor
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        var results: [ClientTLIRecord] = []
        try storeTLI.enumerateContacts(with: request) { contact, _ in
            let name = [contact.givenName, contact.familyName]
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            let finalName = name.isEmpty ? contact.organizationName : name
            guard !finalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            let emails = contact.emailAddresses.map { $0.value as String }
            let phones = contact.phoneNumbers.map { $0.value.stringValue }
            let postal = contact.postalAddresses.first?.value
            let address1 = postal?.street ?? ""
            let address2 = [postal?.city, postal?.state].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
            let address3 = [postal?.postalCode, postal?.country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
            results.append(
                ClientTLIRecord(
                    name: finalName,
                    email: emails.first ?? "",
                    secondaryEmail: emails.dropFirst().first ?? "",
                    phone: phones.first ?? "",
                    mobile: phones.dropFirst().first ?? "",
                    contact: contact.jobTitle,
                    address1: address1,
                    address2: address2,
                    address3: address3,
                    businessNumber: ""
                )
            )
        }
        return results
    }

    private static func requestTLIAccess(_ store: CNContactStore) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            store.requestAccess(for: .contacts) { granted, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: granted)
                }
            }
        }
    }
}
