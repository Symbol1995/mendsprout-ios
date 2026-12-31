import XCTest
import StoreKit
import StoreKitTest
@testable import MendSprout

@MainActor final class AdFreePurchaseTests: XCTestCase {
    func testLocalNonConsumablePurchaseRestoredEntitlementAndRefund() async throws {
        let url = try XCTUnwrap(Bundle(for:type(of:self)).url(forResource:"MendSprout",withExtension:"storekit"))
        let session = try SKTestSession(contentsOf:url)
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }
        let store = AdFreeStore()
        await store.refresh()
        let product = try XCTUnwrap(store.product)
        XCTAssertEqual(product.id,AdFreeStore.productID)
        XCTAssertEqual(product.type,.nonConsumable)
        XCTAssertFalse(product.displayPrice.isEmpty)
        XCTAssertFalse(store.isAdFree)
        XCTAssertTrue(store.checkedEntitlement)
        // Buy through the very same StoreKit path used by the Settings button.
        await store.buy(product)
        XCTAssertTrue(store.isAdFree,"Local purchase should unlock ad-free entitlement")
        let restored = AdFreeStore()
        await restored.check()
        XCTAssertTrue(restored.isAdFree,"A fresh store should recover the verified non-consumable")
        let transaction = try XCTUnwrap(session.allTransactions().first(where:{$0.productIdentifier == AdFreeStore.productID}))
        try session.refundTransaction(identifier:transaction.identifier)
        for _ in 0..<20 {
            await restored.check()
            if !restored.isAdFree { break }
            try await Task.sleep(nanoseconds:200_000_000)
        }
        XCTAssertFalse(restored.isAdFree,"A refunded purchase must not remain an active entitlement")
    }
}
