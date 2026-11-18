import XCTest

final class TavsanNiyetiUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Niyet Çek'e basınca video oynar ve mani kartı açılır
    func testNiyetCekmeAkisi() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        app.launch()

        let pullButton = app.buttons["Niyet Çek"]
        XCTAssertTrue(pullButton.waitForExistence(timeout: 20), "Niyet Çek butonu görünmedi")
        pullButton.tap()

        // Özel mani sunucudan geç gelebilir; kart açılınca buton adı değişir
        let pullAgainButton = app.buttons["Başka Bir Zarf Çek"]
        XCTAssertTrue(pullAgainButton.waitForExistence(timeout: 40), "Mani kartı açılmadı")
        XCTAssertTrue(app.buttons["Favorilere ekle"].exists, "Favori butonu görünmedi")
    }

    /// Bütün sekmeleri gezer, her ekranın görüntüsünü test sonucuna ekler ve Geçmiş'i temizler.
    /// Farklı cihazlarda (iPhone SE, Pro Max) ve büyük yazı boyutunda düzeni gözle kontrol etmek için.
    func testEkranTuru() {
        ekranTuru(buyukYazi: false)
    }

    /// Aynı tur, erişilebilirlik için en büyük yazı boyutlarından biriyle
    func testEkranTuruBuyukYazi() {
        ekranTuru(buyukYazi: true)
    }

    private func ekranTuru(buyukYazi: Bool) {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        if buyukYazi {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        }
        app.launch()
        let onEk = buyukYazi ? "buyuk" : "normal"

        let pullButton = app.buttons["Niyet Çek"]
        XCTAssertTrue(pullButton.waitForExistence(timeout: 20), "Niyet Çek butonu görünmedi")
        sleep(2) // açılış ekranından geçiş animasyonu bitsin
        ekle(app, "\(onEk)_1_niyet")

        pullButton.tap()
        XCTAssertTrue(app.buttons["Başka Bir Zarf Çek"].waitForExistence(timeout: 40), "Mani kartı açılmadı")
        sleep(1)
        ekle(app, "\(onEk)_2_mani")
        let pull = app.buttons["Başka Bir Zarf Çek"]
        XCTAssertTrue(pull.isHittable, "Başka Bir Zarf Çek düğmesi görünür değil")
        let favori = app.buttons["Favorilere ekle"]
        if favori.exists { favori.tap() }

        let sekmeler = app.tabBars.buttons
        sekmeler["Maniler"].tap()
        ekle(app, "\(onEk)_3_maniler")

        sekmeler["Favoriler"].tap()
        ekle(app, "\(onEk)_4_favoriler")

        sekmeler["Geçmiş"].tap()
        ekle(app, "\(onEk)_5_gecmis")
        let temizle = app.buttons["Temizle"]
        if temizle.waitForExistence(timeout: 3) {
            sleep(1) // sekme geçişi bitsin
            temizle.tap()
            let onay = app.buttons["Geçmişi temizle"]
            if !onay.waitForExistence(timeout: 5) { ekle(app, "\(onEk)_hata_onay") }
            XCTAssertTrue(onay.exists, "Temizleme onayı çıkmadı")
            onay.tap()
            let bitti = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.buttons["Temizle"])
            wait(for: [bitti], timeout: 5)
            ekle(app, "\(onEk)_6_gecmis_bos")
        }

        sekmeler["Profil"].tap()
        ekle(app, "\(onEk)_7_profil")
        app.swipeUp()
        ekle(app, "\(onEk)_8_profil_alt")
    }

    private func ekle(_ app: XCUIApplication, _ ad: String) {
        let ek = XCTAttachment(screenshot: app.screenshot())
        ek.name = ad
        ek.lifetime = .keepAlways
        add(ek)
    }
}
