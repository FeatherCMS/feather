import NewsletterApplication
import NewsletterModule

extension Campaign.Subscriber.List {
    enum Repository {}
}

extension Campaign.Subscriber.List.Repository {
    protocol Interface: Sendable {
        func search(
            newsletterId: String,
            search: String?,
            page: Int
        ) async throws -> Campaign.Subscriber.List.Result

        func updateStatus(
            newsletterId: String,
            subscriberId: String,
            status: String
        ) async throws

        func updateStatuses(
            newsletterId: String,
            subscriberIds: [String],
            status: String
        ) async throws

        func exportSubscribed(
            newsletterId: String
        ) async throws -> [Campaign.Subscriber.List.Item]
    }
}
