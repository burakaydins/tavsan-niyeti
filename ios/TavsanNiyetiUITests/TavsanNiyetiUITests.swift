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

        niyetAc(app)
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

        niyetAc(app)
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

        sekme(app, "Defter")
        ekle(app, "\(onEk)_4_favoriler")

        XCTAssertTrue(app.buttons["Geçmiş"].firstMatch.waitForExistence(timeout: 10), "Defter açılmadı")
        app.buttons["Geçmiş"].firstMatch.tap()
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
        niyetAc(app)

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

    /// Atölye: mani yazma, kafiye önerisi, zarf ekranı, kayıt; ardından Günün Oyunu
    func testAtolye() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode", "-atolye_taslak", "", "-atolye_maniler", "", "-oyun_gun", "-1"]
        app.launch()
        let ilk = app.textFields["dize1"]
        XCTAssertTrue(ilk.waitForExistence(timeout: 20), "Atölye açılmadı")
        sleep(2)
        ekle(app, "atolye_1_bos")

        ilk.tap()
        ilk.typeText("Bahçede yeşil fidan")
        app.textFields["dize2"].tap()
        app.textFields["dize2"].typeText("Gönlümü aldın")
        let oneri = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Kafiye önerisi'")).firstMatch
        XCTAssertTrue(oneri.waitForExistence(timeout: 5), "Kafiye önerisi çıkmadı")
        ekle(app, "atolye_2_oneri")
        oneri.tap()
        app.textFields["dize3"].tap()
        app.textFields["dize3"].typeText("Sensiz geçen her gece")
        app.textFields["dize4"].tap()
        app.textFields["dize4"].typeText("Bitmez bana bir zaman\n")
        let tamam = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Manin tamam'")).firstMatch
        XCTAssertTrue(tamam.waitForExistence(timeout: 5), "Ölçü tamamlanmadı")
        ekle(app, "atolye_3_tamam")

        app.buttons["Kaydet ve zarfa koy"].tap()
        XCTAssertTrue(app.buttons["Zarfı gönder"].waitForExistence(timeout: 5), "Zarf ekranı açılmadı")
        sleep(1)
        ekle(app, "atolye_4_zarf")
        app.swipeUp()
        app.buttons["Önizle"].tap()
        sleep(4)
        app.swipeDown()
        sleep(1)
        ekle(app, "atolye_5_onizleme")
        if app.buttons["Kapat"].exists { app.buttons["Kapat"].tap() }
        sleep(1)
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Manilerim"].waitForExistence(timeout: 5), "Mani kaydedilmedi")
        ekle(app, "atolye_6_manilerim")

        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Günün Oyunu'")).firstMatch.tap()
        for soru in 1...5 {
            let secenek = app.buttons.matching(identifier: "secenek").firstMatch
            XCTAssertTrue(secenek.waitForExistence(timeout: 5), "\(soru). soru gelmedi")
            XCTAssertEqual(app.buttons.matching(identifier: "secenek").count, 3)
            secenek.tap()
            if soru == 1 { sleep(1); ekle(app, "atolye_7_oyun") }
            app.buttons[soru < 5 ? "Sıradaki mani" : "Sonucu gör"].tap()
        }
        XCTAssertTrue(app.buttons["Atölyeye dön"].waitForExistence(timeout: 5), "Sonuç gelmedi")
        ekle(app, "atolye_8_sonuc")
    }

    /// Mağaza görselleri: yeni kurulmuş uygulamada çalıştırılır; görüntüler test sonucundaki "magaza_" ekleridir
    func testMagazaGorselleri() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        app.launch()
        XCTAssertTrue(app.textFields["dize1"].waitForExistence(timeout: 30), "Atölye açılmadı")
        sleep(2)
        func yaz(_ no: Int, _ metin: String) {
            let alan = app.textFields["dize\(no)"]
            alan.tap()
            sleep(1)
            alan.typeText(metin)
        }
        yaz(1, "Bahçede yeşil fidan")
        yaz(2, "Gönlümü aldın")
        sleep(1)
        ekle(app, "magaza_2_kafiye")
        app.textFields["dize2"].typeText(" bir an")
        yaz(3, "Sensiz geçen her gece")
        yaz(4, "Bitmez bana bir zaman\n")
        sleep(3)
        ekle(app, "magaza_1_atolye")

        app.buttons["Kaydet ve zarfa koy"].tap()
        XCTAssertTrue(app.buttons["Önizle"].waitForExistence(timeout: 10), "Zarf ekranı açılmadı")
        app.textFields["Kime"].tap()
        app.textFields["Kime"].typeText("Ayşe\n")
        sleep(3)
        app.buttons["Önizle"].tap()
        sleep(5)
        ekle(app, "magaza_3_zarf")
        app.buttons["Kapat"].tap()
        sleep(1)

        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Günün Oyunu'")).firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(identifier: "secenek").firstMatch.waitForExistence(timeout: 10), "Oyun açılmadı")
        sleep(1)
        ekle(app, "magaza_4_oyun")
        app.buttons["Kapat"].tap()
        sleep(1)

        sekme(app, "Niyet")
        app.buttons["Niyet Çek"].tap()
        XCTAssertTrue(app.buttons["Başka Bir Zarf Çek"].waitForExistence(timeout: 40), "Mani kartı açılmadı")
        sleep(2)
        ekle(app, "magaza_5_niyet")
        sekme(app, "Maniler")
        sleep(2)
        ekle(app, "magaza_6_maniler")
        sekme(app, "Defter")
        sleep(2)
        ekle(app, "defter")

        if app.windows.firstMatch.frame.width > 700 {
            sekme(app, "Atölye")
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(3)
            ekle(app, "ipad_yatay_atolye")
            XCUIDevice.shared.orientation = .portrait
        }
    }

    /// App Review videosu için insan hızında tur (kaydı simctl alır)
    func testIncelemeVideosu() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        app.launch()
        XCTAssertTrue(app.textFields["dize1"].waitForExistence(timeout: 30), "Atölye açılmadı")
        sleep(3)
        let dizeler = ["Bahçede yeşil fidan", "Gönlümü aldın bir an", "Sensiz geçen her gece", "Bitmez bana bir zaman"]
        for (i, dize) in dizeler.enumerated() {
            let alan = app.textFields["dize\(i + 1)"]
            alan.tap()
            sleep(1)
            for kelime in dize.split(separator: " ") {
                alan.typeText(String(kelime) + (kelime == dize.split(separator: " ").last! ? "" : " "))
            }
            sleep(2)
        }
        app.textFields["dize4"].typeText("\n")
        sleep(3)
        app.buttons["Kaydet ve zarfa koy"].tap()
        XCTAssertTrue(app.buttons["Önizle"].waitForExistence(timeout: 10), "Zarf ekranı açılmadı")
        sleep(2)
        app.textFields["Kime"].tap()
        app.textFields["Kime"].typeText("Ayşe\n")
        sleep(2)
        app.buttons["Önizle"].tap()
        sleep(6)
        app.buttons["Kapat"].tap()
        sleep(2)

        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Günün Oyunu'")).firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(identifier: "secenek").firstMatch.waitForExistence(timeout: 10), "Oyun açılmadı")
        sleep(3)
        app.buttons.matching(identifier: "secenek").element(boundBy: 2).tap()
        sleep(3)
        app.buttons["Kapat"].tap()
        sleep(2)

        sekme(app, "Niyet")
        sleep(2)
        app.buttons["Niyet Çek"].tap()
        XCTAssertTrue(app.buttons["Başka Bir Zarf Çek"].waitForExistence(timeout: 40), "Mani kartı açılmadı")
        sleep(5)

        sekme(app, "Maniler")
        sleep(3)
        app.swipeUp()
        sleep(2)
        sekme(app, "Profil")
        sleep(2)
        let paket = app.buttons["Özel mani paketi al"]
        if !paket.isHittable { app.swipeUp() }
        if paket.exists { paket.tap(); sleep(5) }
    }

    /// Uygulama Atölye ile açılır; Niyet sekmesine geçer
    private func niyetAc(_ app: XCUIApplication) {
        XCTAssertTrue(app.textFields["dize1"].waitForExistence(timeout: 20), "Uygulama açılmadı")
        sleep(2) // açılış ekranından geçiş animasyonu bitsin
        ekle(app, "atolye")
        sekme(app, "Niyet")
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
