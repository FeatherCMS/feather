import FeatherWebAdmin
import HTML
import Hummingbird
import NewsletterModule
import SGML
import WebBuilders
import WebComponents

extension Campaign.Subscriber.List {
    struct Row: Component {
        let newsletterId: String
        let item: Item
        let permissions: AdminListActions
        let routes: Campaign.Router.Routes

        func html(context: inout BuilderContext) -> Tr {
            Tr {
                if permissions.allows(Subscriber.Permissions.delete)
                    || permissions.allows(Subscriber.Permissions.update)
                {
                    context.build(AdminListRowCheckbox(id: item.id))
                }
                Td(item.email)
                    .data("label", "Email")
                    .setAsRemoveConfirmationLabel()
                Td(item.name).data("label", "Name")
                Td {
                    if permissions.allows(Subscriber.Permissions.update) {
                        context.build(
                            AdminStatusSelectField(
                                formID: "newsletter-subscriber-status-\(item.id)",
                                selectedStatus: item.status,
                                options: ["subscribed", "unsubscribed"]
                            )
                        )
                    }
                    else {
                        context.build(statusChip(item.status))
                    }
                }
                .data("label", "Status")
                Td(item.subscriptionDate).data("label", "Subscribed")
                Td(item.unsubscriptionDate).data("label", "Unsubscribed")
                context.build(
                    AdminListRowActions(
                        label: "Actions",
                        actions: [
                            .init(
                                "Edit",
                                href: routes.subscriberEditPath(
                                    newsletterId: newsletterId,
                                    subscriberId: item.id
                                ),
                                style: .ghost(.secondary),
                                permission: Subscriber.Permissions.update
                            )
                        ],
                        permissions: permissions
                    )
                )
            }
        }

        private func statusChip(_ status: String) -> AdminChip {
            switch status.lowercased() {
            case "subscribed": .init(label: "Subscribed", color: .green)
            case "unsubscribed": .init(label: "Unsubscribed", color: .gray)
            default: .init(label: status, color: .yellow)
            }
        }
    }
}
