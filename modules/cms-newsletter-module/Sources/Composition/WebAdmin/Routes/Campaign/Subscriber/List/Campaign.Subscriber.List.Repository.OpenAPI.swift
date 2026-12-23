import FeatherWebAdmin
import FeatherWebShared
import Foundation
import NewsletterAdminAPI
import NewsletterModule
import OpenAPIRuntime

extension Campaign.Subscriber.List.Repository {
    struct OpenAPI: Interface {
        let api: API.Client

        func search(
            newsletterId: String,
            search: String?,
            page: Int
        ) async throws -> Campaign.Subscriber.List.Result {
            try await api.withOpenAPIRepositoryErrorMapping { client in
                let dateFormatter = api.adminDateFormatter
                let campaignResponse = try await client.newsletterCampaignGet(
                    path: .init(newsletterCampaignId: newsletterId)
                )
                let campaignKey: String
                switch campaignResponse {
                case .ok(let value):
                    campaignKey = try value.body.json.key
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .notFound:
                    throw OpenAPIRepositoryError.notFound
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }

                let response = try await client.newsletterSubscriberQuery(
                    body: .json(
                        .init(
                            page: .init(
                                size: api.accountSettings.pageSize,
                                number: page
                            ),
                            sort: [.init(field: .email, direction: .asc)],
                            filters: .init(
                                search: search,
                                campaignKey: campaignKey
                            )
                        )
                    )
                )
                switch response {
                case .ok(let value):
                    let result = try value.body.json
                    let items: [Campaign.Subscriber.List.Item] =
                        result.data.items.compactMap { item in
                            guard
                                let membership = item.memberships.first(where: {
                                    $0.campaignKey == campaignKey
                                })
                            else {
                                return nil
                            }
                            return Campaign.Subscriber.List.Item(
                                id: Data(item.email.utf8)
                                    .base64EncodedString()
                                    .replacingOccurrences(of: "+", with: "-")
                                    .replacingOccurrences(of: "/", with: "_")
                                    .replacingOccurrences(of: "=", with: ""),
                                email: item.email,
                                name: item.name,
                                status: membership.status,
                                subscriptionDate: dateFormatter.formatDateTime(
                                    unixTimestamp:
                                        membership.subscriptionDate
                                ),
                                unsubscriptionDate:
                                    membership.unsubscriptionDate.map {
                                        dateFormatter.formatDateTime(
                                            unixTimestamp: $0
                                        )
                                    } ?? "—"
                            )
                        }
                    return .init(items: items, total: result.data.total)
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }
            }
        }

        func updateStatus(
            newsletterId: String,
            subscriberId: String,
            status: String
        ) async throws {
            let email = try await api.withOpenAPIRepositoryErrorMapping {
                client in
                let response = try await client.newsletterSubscriberList(
                    path: .init(newsletterCampaignId: newsletterId)
                )
                switch response {
                case .ok(let value):
                    guard
                        let item = try value.body.json.first(where: {
                            $0.id == subscriberId
                        })
                    else {
                        throw OpenAPIRepositoryError.notFound
                    }
                    return item.email
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }
            }
            try await api.withOpenAPIRepositoryErrorMapping { client in
                let response = try await client.newsletterSubscriberUpdate(
                    path: .init(
                        newsletterCampaignId: newsletterId,
                        email: email
                    ),
                    query: .init(updateMask: "status"),
                    body: .json(
                        .init(status: status)
                    )
                )
                switch response {
                case .ok:
                    return
                case .badRequest(let response):
                    let data = try JSONEncoder()
                        .encode(try response.body.json)
                    throw OpenAPIRepositoryError.parsedFailure(
                        statusCode: 400,
                        responseBody: String(data: data, encoding: .utf8)
                    )
                case .notFound:
                    throw OpenAPIRepositoryError.notFound
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }
            }
        }

        func updateStatuses(
            newsletterId: String,
            subscriberIds: [String],
            status: String
        ) async throws {
            let emails = try await api.withOpenAPIRepositoryErrorMapping {
                client in
                let response = try await client.newsletterSubscriberList(
                    path: .init(newsletterCampaignId: newsletterId)
                )
                switch response {
                case .ok(let value):
                    let items = try value.body.json
                    return try subscriberIds.map { subscriberId in
                        guard let item = items.first(where: { $0.id == subscriberId })
                        else { throw OpenAPIRepositoryError.notFound }
                        return item.email
                    }
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }
            }
            for email in emails {
                try await api.withOpenAPIRepositoryErrorMapping { client in
                    let response = try await client.newsletterSubscriberUpdate(
                        path: .init(
                            newsletterCampaignId: newsletterId,
                            email: email
                        ),
                        query: .init(updateMask: "status"),
                        body: .json(.init(status: status))
                    )
                    switch response {
                    case .ok:
                        return
                    case .badRequest(let response):
                        let data = try JSONEncoder()
                            .encode(try response.body.json)
                        throw OpenAPIRepositoryError.parsedFailure(
                            statusCode: 400,
                            responseBody: String(data: data, encoding: .utf8)
                        )
                    case .notFound:
                        throw OpenAPIRepositoryError.notFound
                    case .unauthorized:
                        throw OpenAPIRepositoryError.unauthorized
                    case .forbidden:
                        throw OpenAPIRepositoryError.forbidden
                    case .undocumented(let statusCode, let response):
                        throw try await api.failure(
                            statusCode: statusCode,
                            responseBody: response.body
                        )
                    }
                }
            }
        }

        func exportSubscribed(
            newsletterId: String
        ) async throws -> [Campaign.Subscriber.List.Item] {
            try await api.withOpenAPIRepositoryErrorMapping { client in
                let dateFormatter = api.adminDateFormatter
                let response = try await client.newsletterSubscriberList(
                    path: .init(newsletterCampaignId: newsletterId)
                )
                switch response {
                case .ok(let value):
                    return try value.body.json
                        .filter { $0.status == "subscribed" }
                        .map { item in
                            Campaign.Subscriber.List.Item(
                                id: item.id,
                                email: item.email,
                                name: [
                                    item.firstName,
                                    item.lastName,
                                ]
                                .compactMap { $0 }
                                .joined(separator: " "),
                                status: item.status,
                                subscriptionDate:
                                    dateFormatter.formatDateTime(
                                        unixTimestamp: item.subscriptionDate
                                    ),
                                unsubscriptionDate: "—"
                            )
                        }
                case .unauthorized:
                    throw OpenAPIRepositoryError.unauthorized
                case .forbidden:
                    throw OpenAPIRepositoryError.forbidden
                case .undocumented(let statusCode, let response):
                    throw try await api.failure(
                        statusCode: statusCode,
                        responseBody: response.body
                    )
                }
            }
        }
    }
}
