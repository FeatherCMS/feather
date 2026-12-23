public import HTML
import Foundation
import SGML
import WebBuilders
public import WebComponents

public struct AdminListSelectionForm<Table: FlowContent>: Component {

    public struct StatusAction: Sendable {
        public let action: String
        public let options: [String]
        public let label: String
        public let style: AdminButtonStyle

        public init(
            action: String,
            options: [String],
            label: String,
            style: AdminButtonStyle
        ) {
            self.action = action
            self.options = options
            self.label = label
            self.style = style
        }
    }

    public struct State: Sendable {
        public let action: String
        public let pageState: AdminListPageState
        public let search: String
        public let returnTo: String?
        public let button: AdminSubmitButton
        public let isEnabled: Bool
        public let statusAction: StatusAction?

        public init(
            action: String,
            pageState: AdminListPageState,
            search: String,
            returnTo: String? = nil,
            button: AdminSubmitButton,
            isEnabled: Bool = true,
            statusAction: StatusAction? = nil
        ) {
            self.action = action
            self.pageState = pageState
            self.search = search
            self.returnTo = returnTo
            self.button = button
            self.isEnabled = isEnabled
            self.statusAction = statusAction
        }
    }

    public let state: State
    public let table: Table

    public init(state: State, table: Table) {
        self.state = state
        self.table = table
    }

    public func html(context: inout BuilderContext) -> Div {
        Div {
            if state.isEnabled {
                Form {
                    table

                    Div {
                        if let statusAction = state.statusAction {
                            Select {
                                for option in statusAction.options {
                                    Option(option.capitalized)
                                        .value(option)
                                }
                            }
                            .name("status")
                            .class("admin-status-select")
                            Button(statusAction.label)
                                .type(.submit)
                                .class(
                                    "button",
                                    statusAction.style.className,
                                    "status-submit"
                                )
                                .onClick(
                                    "this.form.action='\(statusAction.action)';"
                                )
                                .setAttribute(
                                    name: "formaction",
                                    value: statusAction.action
                                )
                                .setAttribute(
                                    name: "data-admin-status-submit",
                                    value: "true"
                                )
                        }
                        context.build(state.button)
                            .disabled()
                            .class("remove-submit")
                    }
                    .class("table-actions")

                    Input()
                        .type(.hidden)
                        .name("page")
                        .value("\(state.pageState.page)")

                    if !state.search.isEmpty {
                        Input()
                            .type(.hidden)
                            .name("search")
                            .value(state.search)
                    }

                    if let returnTo = state.returnTo {
                        Input()
                            .type(.hidden)
                            .name("returnTo")
                            .value(returnTo)
                    }

                    Script(script())
                }
                .method(.post)
                .action(state.action)
                .class("table-remove-form")
            }
            else {
                table
            }
        }
    }

    private func script() -> String {
        """
        (function () {
            function updateFormState(form) {
                var button = form.querySelector(".remove-submit");
                var statusButton = form.querySelector(".status-submit");
                var rows = form.querySelectorAll("input.select-row");
                var selectAll = form.querySelector(".select-all");
                if (!button) { return; }
                var checkedCount = 0;
                rows.forEach(function (input) {
                    if (input.checked) { checkedCount += 1; }
                });
                button.disabled = checkedCount === 0;
                if (statusButton) { statusButton.disabled = checkedCount === 0; }
                if (selectAll) {
                    selectAll.checked = rows.length > 0 && checkedCount === rows.length;
                    selectAll.indeterminate = checkedCount > 0 && checkedCount < rows.length;
                }
            }

            function initForm(form) {
                if (!form || form.dataset.removeInitialized === "true") { return; }
                form.dataset.removeInitialized = "true";
                form.querySelectorAll("input.select-row, input.select-all").forEach(function (input) {
                    input.addEventListener("change", function () { updateFormState(form); });
                });
                updateFormState(form);
            }

            function initAll() {
                document.querySelectorAll(".table-remove-form").forEach(initForm);
            }

            if (document.readyState === "loading") {
                document.addEventListener("DOMContentLoaded", initAll, { once: true });
            } else {
                initAll();
            }
        })();
        """
    }
}
