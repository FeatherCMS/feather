import FeatherWebAdmin
import FeatherWebShared
import Hummingbird
import NewsletterApplication
import NewsletterModule

extension Campaign.Subscriber.List {
    struct Router {
        let controller: any Controller.Interface
        let routes: Campaign.Router.Routes

        init(
            environment: AppEnvironment,
            renderingEngine: any RenderingEngine,
            routes: Campaign.Router.Routes
        ) {
            self.routes = routes
            controller = Controller.Default(
                routes: routes,
                buildRuntime: { request, context in
                    WebAdminRuntime(
                        interactor: Interactor.Default(
                            repository: Repository.OpenAPI(
                                api: API.Client(
                                    environment: environment,
                                    requestContext: context
                                )
                            )
                        ),
                        presenter: Presenter.Default(
                            request: request,
                            context: context,
                            renderingEngine: renderingEngine,
                            routes: routes
                        )
                    )
                }
            )
        }

        func route(on router: any RouterMethods<AuthenticatedRequestContext>) {
            router.get(routes.subscribers.routerPath, use: controller.get)
            router.get(
                routes.subscriberExport.routerPath,
                use: controller.getExport
            )
            router.post(
                routes.subscriberStatus.routerPath,
                use: controller.postStatus
            )
            router.post(
                routes.subscriberBulkStatus.routerPath,
                use: controller.postBulkStatus
            )
        }
    }
}
