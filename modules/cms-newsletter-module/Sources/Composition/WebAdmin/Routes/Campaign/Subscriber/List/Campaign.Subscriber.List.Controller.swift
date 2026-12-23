import FeatherWebAdmin
import FeatherWebShared
import Hummingbird
import NewsletterModule

extension Campaign.Subscriber.List {
    enum Controller {}
}

extension Campaign.Subscriber.List.Controller {
    protocol Interface: Sendable {
        func get(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> HTMLResponse

        func getExport(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response

        func postStatus(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response

        func postBulkStatus(
            request: Request,
            context: AuthenticatedRequestContext
        ) async throws -> Response
    }
}
