import SwiftUI

struct PurchaseDetailsSection: View {
    let details: PurchaseDetails
    let transactionAmount: Int
    @Binding var selectedPhoto: PurchasePhoto?
    static let loadImagesKey = "purchaseDetailsLoadImages"
    @AppStorage(loadImagesKey) private var loadsImages = false
    @EnvironmentObject private var budgetStore: BudgetStore
    @Environment(\.locale) private var locale

    var body: some View {
        Section("Order details") {
            ForEach(details.orders.indices, id: \.self) { index in
                let order = details.orders[index]
                if details.orders.count > 1, let id = order.id {
                    Text(verbatim: id).font(.headline)
                }
                ForEach(order.items.indices, id: \.self) { index in
                    let item = order.items[index]
                    // Not LabeledContent: with a thumbnail in its label it drops the price onto its own line.
                    HStack(spacing: 12) {
                        thumbnail(for: item)
                        VStack(alignment: .leading) {
                            Text(verbatim: item.title).lineLimit(3)
                            if let qty = item.qty, qty > 1 {
                                Text(verbatim: "× \(qty.formatted(.number.locale(locale)))")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                        if let total = item.totalMinor { amount(total).foregroundStyle(.secondary) }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("purchaseDetails.item")
                }
                if let tax = order.taxMinor, tax != 0 {
                    LabeledContent("Tax") { amount(tax) }
                }
                if let shipping = order.shippingMinor, shipping != 0 {
                    LabeledContent("Shipping") { amount(shipping) }
                }
                if let discount = order.discountMinor, discount != 0 {
                    LabeledContent("Discount") { amount(-abs(discount)) }
                }
                if !details.isVerified, let total = order.totalMinor {
                    LabeledContent("Total") { amount(total) }.bold()
                }
                if let url = PurchaseDetails.httpsURL(order.url), let host = url.host() {
                    let merchant = details.merchant?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    Link(destination: url) {
                        Label("View order on \(merchant.isEmpty ? host : merchant)", systemImage: "arrow.up.right.square")
                    }
                    .accessibilityIdentifier("purchaseDetails.orderLink")
                }
            }
            if let more = details.moreItems, more > 0 {
                Text("…and \(more) more").foregroundStyle(.secondary)
            }
            if details.isVerified {
                let charge = details.chargeMinor ?? transactionAmount
                LabeledContent {
                    amount(Int(clamping: charge.magnitude))
                } label: {
                    if charge > 0 { Text("Total refunded") } else { Text("Total") }
                }
                .bold()
                .accessibilityIdentifier("purchaseDetails.total")
            }
        }
    }

    @ViewBuilder
    private func thumbnail(for item: PurchaseDetails.Item) -> some View {
        if let url = item.photoURL(enabled: loadsImages) {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    Button {
                        selectedPhoto = PurchasePhoto(image: image, title: item.title)
                    } label: {
                        image.resizable().scaledToFit()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("View photo")
                    .accessibilityValue(Text(verbatim: item.title))
                    .accessibilityIdentifier("purchaseDetails.photo")
                } else if phase.error == nil {
                    ProgressView().frame(width: 44, height: 44)
                }
            }
        }
    }

    private func amount(_ cents: Int) -> Text {
        Text(verbatim: budgetStore.displayBalance(cents, locale: locale)).monospacedDigit()
    }
}

struct PurchasePhoto: Identifiable {
    let id = UUID()
    let image: Image
    let title: String
}
