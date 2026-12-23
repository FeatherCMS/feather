import FeatherWebAdmin
import NewsletterModule

extension Campaign.Subscriber.List {
    enum Interactor {}
}

extension Campaign.Subscriber.List.Interactor {
    protocol Interface: Sendable {
        func list(
            newsletterId: String,
            search: String?,
            page: Int,
            pageSize: Int
        )
            async throws -> AdminListModel<Campaign.Subscriber.List.Item>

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
