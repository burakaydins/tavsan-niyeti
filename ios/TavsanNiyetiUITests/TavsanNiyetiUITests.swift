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

        sekme(app, "Maniler")
        ekle(app, "\(onEk)_3_maniler")

        sekme(app, "Favoriler")
        ekle(app, "\(onEk)_4_favoriler")

        sekme(app, "Geçmiş")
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

        sekme(app, "Profil")
        ekle(app, "\(onEk)_7_profil")
        app.swipeUp()
        ekle(app, "\(onEk)_8_profil_alt")
    }

    /// Mani kütüphanesi: arama, kategori sayfası, mani ayrıntısı ve sesli okuma; iPad'de yatay ekran
    func testKutuphane() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        app.launch()
        XCTAssertTrue(app.buttons["Niyet Çek"].waitForExistence(timeout: 20), "Niyet Çek butonu görünmedi")
        sleep(2)

        sekme(app, "Maniler")
        let arama = app.textFields["Manilerde ara: gül, yar, sabır…"]
        XCTAssertTrue(arama.waitForExistence(timeout: 5), "Arama kutusu yok")
        ekle(app, "kutuphane_1_maniler")

        arama.tap()
        if !app.keyboards.firstMatch.waitForExistence(timeout: 3) { arama.tap() }
        sleep(1)
        arama.typeText("gül")
        sleep(1)
        ekle(app, "kutuphane_2_arama")
        app.buttons["Aramayı temizle"].tap()
        if app.keyboards.count > 0 { app.swipeDown() }

        let ask = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Aşk'")).firstMatch
        XCTAssertTrue(ask.waitForExistence(timeout: 5), "Aşk kategorisi yok")
        ask.tap()
        XCTAssertTrue(app.buttons["Bu sandıktan zarf çek"].waitForExistence(timeout: 5), "Kategori sayfası açılmadı")
        sleep(1)
        ekle(app, "kutuphane_3_kategori")

        let kart = app.otherElements.matching(NSPredicate(format: "label CONTAINS 'Kahve fincanı dolu'")).firstMatch
        if kart.waitForExistence(timeout: 3) { kart.tap() } else { app.staticTexts["Kahve fincanı dolu,"].tap() }
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 5), "Mani ayrıntısı açılmadı")
        sleep(1)
        ekle(app, "kutuphane_4_ayrinti")
        let oku = app.buttons["Maniyi sesli oku"].firstMatch
        XCTAssertTrue(oku.exists, "Sesli oku düğmesi yok")
        oku.tap()
        XCTAssertTrue(app.buttons["Okumayı durdur"].firstMatch.waitForExistence(timeout: 5), "Okuma başlamadı")
        ekle(app, "kutuphane_5_okuyor")
        app.buttons["Kapat"].tap()
        sleep(1)
        ekle(app, "kutuphane_6_okundu")

        // iPad: geniş pencerede yatay ekranı da dene
        if app.windows.firstMatch.frame.width > 700 {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(2)
            sekme(app, "Niyet")
            sleep(1)
            ekle(app, "ipad_yatay_niyet")
            app.buttons["Niyet Çek"].tap()
            XCTAssertTrue(app.buttons["Başka Bir Zarf Çek"].waitForExistence(timeout: 40), "Yatayda kart açılmadı")
            sleep(1)
            ekle(app, "ipad_yatay_mani")
            XCUIDevice.shared.orientation = .portrait
        }
    }

    /// iPhone'da alt çubuk, iPad'de üstteki sekme çubuğu
    private func sekme(_ app: XCUIApplication, _ ad: String) {
        let tab = app.tabBars.buttons[ad]
        if tab.exists { tab.tap(); return }
        app.buttons[ad].firstMatch.tap()
    }

    private func ekle(_ app: XCUIApplication, _ ad: String) {
        let ek = XCTAttachment(screenshot: app.screenshot())
        ek.name = ad
        ek.lifetime = .keepAlways
        add(ek)
    }
}
