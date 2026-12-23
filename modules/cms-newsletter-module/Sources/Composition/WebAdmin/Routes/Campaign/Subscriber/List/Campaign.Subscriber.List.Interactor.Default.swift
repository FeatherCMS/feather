import FeatherWebAdmin
import NewsletterModule

extension Campaign.Subscriber.List.Interactor {
    struct Default: Interface {
        let repository: any Campaign.Subscriber.List.Repository.Interface

        func list(
            newsletterId: String,
            search: String?,
            page: Int,
            pageSize: Int
        )
            async throws -> AdminListModel<Campaign.Subscriber.List.Item>
        {
            let result = try await repository.search(
                newsletterId: newsletterId,
                search: search,
                page: page
            )
            return .init(
                items: result.items,
                pageState: .init(
                    page: page,
                    pageSize: pageSize,
                    total: result.total
                )
            )
        }

        func updateStatus(
            newsletterId: String,
            subscriberId: String,
            status: String
        ) async throws {
            try await repository.updateStatus(
                newsletterId: newsletterId,
                subscriberId: subscriberId,
                status: status
            )
        }

        func updateStatuses(
            newsletterId: String,
            subscriberIds: [String],
            status: String
        ) async throws {
            try await repository.updateStatuses(
                newsletterId: newsletterId,
                subscriberIds: subscriberIds,
                status: status
            )
        }

        func exportSubscribed(
            newsletterId: String
        ) async throws -> [Campaign.Subscriber.List.Item] {
            try await repository.exportSubscribed(newsletterId: newsletterId)
        }
    }
}
