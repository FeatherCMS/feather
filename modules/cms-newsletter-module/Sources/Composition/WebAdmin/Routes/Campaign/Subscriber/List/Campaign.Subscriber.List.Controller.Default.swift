import FeatherWebAdmin
import FeatherWebShared
import FeatherModuleKit
import Foundation
import HTTPTypes
import Hummingbird
import NIOCore
import NewsletterModule

extension Campaign.Subscriber.List.Controller {
    struct Default: Interface {
        let routes: Campaign.Router.Routes
        let buildRuntime:
            @Sendable (Request, AuthenticatedRequestContext) -> WebAdminRuntime<
                any Campaign.Subscriber.List.Interactor.Interface,
                any Campaign.Subscriber.List.Presenter.Interface
            >

        func get(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> HTMLResponse {
            let runtime = buildRuntime(request, context)
            let newsletterId = try context.requiredParameter("newsletterId")
            let search = request.querySearch()
            let page = request.queryPage()
            let permissions = context.currentUserAdminListActions

            guard permissions.allows(Subscriber.Permissions.list) else {
                return try await runtime.presenter.render(
                    newsletterId: newsletterId,
                    model: .init(
                        items: [],
                        pageState: .init(
                            page: 1,
                            pageSize: context.accountSettings.pageSize,
                            total: 0
                        )
                    ),
                    search: search,
                    error: "Your account cannot access campaign subscribers.",
                    permissions: permissions
                )
            }

            do {
                let model = try await runtime.interactor.list(
                    newsletterId: newsletterId,
                    search: search,
                    page: page,
                    pageSize: context.accountSettings.pageSize
                )
                return try await runtime.presenter.render(
                    newsletterId: newsletterId,
                    model: model,
                    search: search,
                    error: nil,
                    permissions: permissions
                )
            }
            catch {
                return try await runtime.presenter.render(
                    newsletterId: newsletterId,
                    model: .init(
                        items: [],
                        pageState: .init(
                            page: page,
                            pageSize: context.accountSettings.pageSize,
                            total: 0
                        )
                    ),
                    search: search,
                    error: error.displayMessage,
                    permissions: permissions
                )
            }
        }

        func getExport(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response {
            let runtime = buildRuntime(request, context)
            let newsletterId = try context.requiredParameter("newsletterId")
            let permissions = context.currentUserAdminListActions
            guard permissions.allows(Subscriber.Permissions.list) else {
                throw HTTPError(.forbidden)
            }
            let items = try await runtime.interactor.exportSubscribed(
                newsletterId: newsletterId
            )
            let csv = (["email,name,subscription_date"] + items.map { item in
                let values = [
                    item.email,
                    item.name,
                    item.subscriptionDate,
                ].map { value in
                    "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
                }
                return values.joined(separator: ",")
            }).joined(separator: "\n") + "\n"
            return Response(
                status: .ok,
                headers: [
                    .contentType: "text/csv; charset=utf-8",
                    .contentDisposition:
                        "attachment; filename=\"newsletter-subscribers.csv\"",
                ],
                body: .init(byteBuffer: ByteBuffer(string: csv))
            )
        }

        func postStatus(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response {
            let runtime = buildRuntime(request, context)
            let newsletterId = try context.requiredParameter("newsletterId")
            let subscriberId = try context.requiredParameter("subscriberId")
            let payload = try await request.decode(
                as: AdminStatusActionFormInput.self,
                context: context
            )
            let status = payload.normalizedStatus
            guard ["subscribed", "unsubscribed"].contains(status) else {
                throw HTTPError(.badRequest)
            }
            try await runtime.interactor.updateStatus(
                newsletterId: newsletterId,
                subscriberId: subscriberId,
                status: status
            )
            return AdminNotification.redirect(
                to: payload.normalizedReturnTo
                    ?? routes.subscribersPath(newsletterId: newsletterId),
                notification: .init(
                    title: status == "subscribed"
                        ? "Subscribed" : "Unsubscribed",
                    message: "Subscriber status updated successfully."
                )
            )
        }

        func postBulkStatus(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response {
            let runtime = buildRuntime(request, context)
            let newsletterId = try context.requiredParameter("newsletterId")
            guard context.isCurrentUserAllowed(to: Subscriber.Permissions.update)
            else { return Response(status: .forbidden) }
            let payload = try await request.decode(
                as: AdminListRemoveFormInput.self,
                context: context
            )
            let status = payload.status?
                .whitespaceTrimmed
                .lowercased() ?? ""
            guard ["subscribed", "unsubscribed"].contains(status) else {
                throw HTTPError(.badRequest)
            }
            guard !payload.normalizedIds.isEmpty else {
                throw HTTPError(.badRequest)
            }
            try await runtime.interactor.updateStatuses(
                newsletterId: newsletterId,
                subscriberIds: payload.normalizedIds,
                status: status
            )
            return AdminNotification.redirect(
                to: payload.normalizedReturnTo
                    ?? routes.subscribersPath(newsletterId: newsletterId),
                notification: .init(
                    title: "Status updated",
                    message:
                        "\(payload.normalizedIds.count) subscriber statuses updated successfully."
                )
            )
        }
    }
}
