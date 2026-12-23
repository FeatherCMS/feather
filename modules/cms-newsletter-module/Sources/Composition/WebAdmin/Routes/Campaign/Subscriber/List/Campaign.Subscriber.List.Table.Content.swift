import CSS
import FeatherWebAdmin
import HTML
import Hummingbird
import NewsletterModule
import SGML
import WebBuilders
import WebComponents

extension Campaign.Subscriber.List {
    struct Content: Component {
        let newsletterId: String
        let items: [Item]
        let pageState: AdminListPageState
        let search: String?
        let permissions: AdminListActions
        let routes: Campaign.Router.Routes

        private var path: String {
            routes.subscribersPath(newsletterId: newsletterId)
        }

        private var searchValue: String { search ?? "" }

        private var returnTo: String {
            AdminLocation.url(path: path, page: pageState.page, search: search)
        }

        func rules() -> [any Rule] {
            Media {
                Custom(".newsletter-subscriber-list-actions") {
                    Display(.flex)
                    AlignItems(.center)
                    Gap(8.px)
                    FlexWrap(.wrap)
                }
            }
        }

        func html(context: inout BuilderContext) -> Div {
            let canDelete = permissions.allows(Subscriber.Permissions.delete)
            let canCreate = permissions.allows(Subscriber.Permissions.create)
            let canEdit = permissions.allows(Subscriber.Permissions.update)
            let canList = permissions.allows(Subscriber.Permissions.list)
            let canSelect = canDelete || canEdit
            let hasActiveQuery = !searchValue.isEmpty

            return context.build(
                AdminList(
                    table: {
                        if pageState.isPageOutOfRange {
                            context.build(
                                AdminListInvalidPageState(
                                    pageState: pageState,
                                    path: path
                                )
                            )
                        }
                        else if items.isEmpty {
                            if hasActiveQuery {
                                context.build(
                                    AdminListNoResultsState(
                                        message:
                                            "No subscribers match your search.",
                                        icon: FeatherIcons.inbox(),
                                        action: {
                                            context.build(
                                                AdminButton(
                                                    "Reset search",
                                                    href: path,
                                                    style: .secondary
                                                )
                                            )
                                        }
                                    )
                                )
                            }
                            else {
                                context.build(
                                    AdminListEmptyState(
                                        message: "No subscribers yet.",
                                        icon: FeatherIcons.inbox(),
                                        action: {
                                            if canCreate {
                                                context.build(
                                                    AdminButton(
                                                        "Add new",
                                                        href:
                                                            routes
                                                            .subscriberAddPath(
                                                                newsletterId:
                                                                    newsletterId
                                                            )
                                                    )
                                                )
                                            }
                                        }
                                    )
                                )
                            }
                        }
                        else {
                            if canEdit {
                                for item in items {
                                    context.build(
                                        AdminStatusSelectFormDefinition(
                                            id: statusFormID(item.id),
                                            action: routes.subscriberStatusPath(
                                                newsletterId: newsletterId,
                                                subscriberId: item.id
                                            ),
                                            returnTo: returnTo
                                        )
                                    )
                                }
                            }
                            context.build(
                                AdminListSelectionForm(
                                    state: .init(
                                        action: AdminLocation.remove(
                                            path: routes.subscriberRemovePath(
                                                newsletterId: newsletterId
                                            ),
                                            ids: [],
                                            returnTo: returnTo
                                        ),
                                        pageState: pageState,
                                        search: searchValue,
                                        button: .init(
                                            "Remove selected",
                                            style: canDelete
                                                ? .destructive : .disabled
                                        ),
                                        isEnabled: canSelect,
                                        statusAction: canEdit
                                            ? .init(
                                                action:
                                                    routes.subscriberBulkStatusPath(
                                                        newsletterId: newsletterId
                                                    ),
                                                options: [
                                                    "subscribed",
                                                    "unsubscribed",
                                                ],
                                                label: "Update status",
                                                style: .secondary
                                            )
                                            : nil
                                    ),
                                    table: context.build(
                                        AdminListShell(
                                            layout: .init(
                                                name:
                                                    "newsletter-campaign-subscribers",
                                                columns: [
                                                    .fraction(2), .fraction(2),
                                                    .fraction(1), .fraction(1),
                                                    .fraction(1), .actions,
                                                ]
                                            ),
                                            hasSelection: canSelect,
                                            table:
                                                Table {
                                                    Thead {
                                                        Tr {
                                                            if canSelect {
                                                                context.build(
                                                                    AdminListSelectAllCheckbox()
                                                                )
                                                            }
                                                            Th("Email")
                                                            Th("Name")
                                                            Th("Status")
                                                            Th("Subscribed")
                                                            Th("Unsubscribed")
                                                            Th("Actions")
                                                        }
                                                    }
                                                    Tbody {
                                                        for item in items {
                                                            context.build(
                                                                Row(
                                                                    newsletterId:
                                                                        newsletterId,
                                                                    item: item,
                                                                    permissions:
                                                                        permissions,
                                                                    routes:
                                                                        routes
                                                                )
                                                            )
                                                        }
                                                    }
                                                }
                                                .class(
                                                    "cms-table",
                                                    "action-table"
                                                )
                                                .if(canSelect) {
                                                    $0.class("select-table")
                                                }
                                        )
                                    )
                                )
                            )
                        }
                    },
                    search: {
                        context.build(
                            AdminListSearch(
                                state: .init(
                                    action: path,
                                    placeholder: "Quick search subscribers",
                                    search: searchValue
                                )
                            )
                        )
                    },
                    toolbar: {
                        if canList {
                            context.build(
                                AdminListToolbar {
                                    Div {
                                        if canCreate {
                                            context.build(
                                                AdminButton(
                                                    "Add new",
                                                    href: routes.subscriberAddPath(
                                                        newsletterId: newsletterId
                                                    )
                                                )
                                            )
                                            context.build(
                                                AdminButton(
                                                    "Import CSV",
                                                    href:
                                                        routes
                                                        .subscriberImportPath(
                                                            newsletterId:
                                                                newsletterId
                                                        ),
                                                    style: .secondary
                                                )
                                            )
                                        }
                                        context.build(
                                            AdminButton(
                                                "Export CSV",
                                                href:
                                                    routes
                                                    .subscriberExportPath(
                                                        newsletterId: newsletterId
                                                    ),
                                                style: .secondary
                                            )
                                        )
                                    }
                                    .class("newsletter-subscriber-list-actions")
                                }
                            )
                        }
                    },
                    pagination: {
                        context.build(
                            AdminListPagination(
                                state: .init(
                                    path: path,
                                    pageState: pageState,
                                    search: searchValue
                                )
                            )
                        )
                    }
                )
            )
        }

        private func statusFormID(_ id: String) -> String {
            "newsletter-subscriber-status-\(id)"
        }
    }
}
