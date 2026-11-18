#!/usr/bin/env python3
"""Mani denetleyicisi ve birleştirici.

content/maniler/<kategori>.txt dosyalarında her satır bir manidir;
dizeler " / " ile ayrılır. Denetlenenler:
  - 4 dize
  - her dize 7 hece (Türkçede hece sayısı = ünlü sayısı)
  - 1., 2. ve 4. dizelerin son iki harfi aynı (kafiye/redif)
  - yasaklı kelimeler (App Store 4.3 riski için "fal")
  - tekrar eden mani ve tekrar eden ilk dize
  - her kategoride tam 100 mani

Kullanım:
  python3 content/kontrol.py            # yalnızca denetle
  python3 content/kontrol.py --yaz      # denetim temizse content/maniler.json ve
                                        # ios/TavsanNiyeti/Resources/maniler.json yaz
"""
import json
import re
import sys
from pathlib import Path

KATEGORILER = [
    ("ask", "Aşk"), ("cilve", "Cilve"), ("hayat", "Hayat"), ("is", "İş"),
    ("para", "Para"), ("flort", "Flört"), ("tutku", "Tutku"),
    ("ayrilik", "Ayrılık"), ("dostluk", "Dostluk"), ("ihanet", "İhanet"),
    ("dedikodu", "Dedikodu"), ("itiraf", "İtiraf"), ("mizah", "Mizah"),
    ("gece", "Gece"), ("motivasyon", "Motivasyon"),
]
HEDEF = 100
UNLU = set("aeıioöuüâîû")
YASAK = re.compile(r"\b(fal|falı|falın|falcı|falcılık)\b", re.IGNORECASE)
KOK = Path(__file__).resolve().parent


def kucuk(s: str) -> str:
    return s.replace("I", "ı").replace("İ", "i").lower()


def hece(dize: str) -> int:
    return sum(ch in UNLU for ch in kucuk(dize))


def son_iki(dize: str) -> str:
    harfler = re.sub(r"[^a-zçğıöşüâîû]", "", kucuk(dize))
    return harfler[-2:]


SES_ESI = str.maketrans({"t": "d", "ç": "c", "p": "b", "k": "g", "ğ": "g", "â": "a", "î": "i", "û": "u"})


def kafiye_uyar(a: str, b: str) -> bool:
    """Son iki harf aynıysa ya da yalnızca sert/yumuşak ünsüz farkı varsa (yakada / sokakta)."""
    return a == b or a.translate(SES_ESI) == b.translate(SES_ESI)


def noktala(dizeler):
    out = []
    for i, d in enumerate(dizeler):
        d = d.strip().rstrip(",.;")
        if d.endswith(("?", "!")):
            out.append(d)
        else:
            out.append(d + ("." if i == 3 else ","))
    return out


def main() -> int:
    hatalar = []
    gorulen_mani = {}
    gorulen_ilk = {}
    sonuc = []
    for kid, ad in KATEGORILER:
        yol = KOK / "maniler" / f"{kid}.txt"
        if not yol.exists():
            hatalar.append(f"{kid}: dosya yok")
            continue
        satirlar = [s.strip() for s in yol.read_text(encoding="utf-8").splitlines() if s.strip()]
        if len(satirlar) != HEDEF:
            hatalar.append(f"{kid}: {len(satirlar)} mani (hedef {HEDEF})")
        for no, satir in enumerate(satirlar, 1):
            dizeler = [d.strip() for d in satir.split(" / ")]
            yer = f"{kid}:{no}"
            if len(dizeler) != 4:
                hatalar.append(f"{yer}: {len(dizeler)} dize | {satir}")
                continue
            heceler = [hece(d) for d in dizeler]
            if any(h != 7 for h in heceler):
                hatalar.append(f"{yer}: hece {heceler} | {satir}")
            k = [son_iki(dizeler[i]) for i in (0, 1, 3)]
            if not (kafiye_uyar(k[0], k[1]) and kafiye_uyar(k[0], k[2])):
                hatalar.append(f"{yer}: kafiye {k} | {satir}")
            if YASAK.search(satir):
                hatalar.append(f"{yer}: yasaklı kelime | {satir}")
            anahtar = kucuk(re.sub(r"[^\w ]", "", satir))
            if anahtar in gorulen_mani:
                hatalar.append(f"{yer}: tekrar ({gorulen_mani[anahtar]})")
            gorulen_mani[anahtar] = yer
            ilk = kucuk(re.sub(r"[^\w ]", "", dizeler[0]))
            gorulen_ilk.setdefault(ilk, []).append(yer)
            sonuc.append({
                "id": f"{kid}-{no:03d}",
                "category": kid,
                "lines": noktala(dizeler),
            })
    cok_tekrar = {k: v for k, v in gorulen_ilk.items() if len(v) > 3}
    for ilk, yerler in cok_tekrar.items():
        hatalar.append(f"ilk dize {len(yerler)} kez: '{ilk}' ({', '.join(yerler[:6])})")

    for h in hatalar:
        print(h)
    print(f"\nToplam {len(sonuc)} mani, {len(hatalar)} sorun.")
    if "--yaz" in sys.argv:
        if hatalar:
            print("Sorun varken yazılmadı.")
            return 1
        cikti = {
            "kategoriler": [{"id": k, "title": a} for k, a in KATEGORILER],
            "maniler": sonuc,
        }
        metin = json.dumps(cikti, ensure_ascii=False, indent=1)
        (KOK / "maniler.json").write_text(metin, encoding="utf-8")
        print("content/maniler.json yazıldı.")
        uygulama = KOK.parent / "ios" / "TavsanNiyeti" / "Resources" / "maniler.json"
        uygulama.write_text(metin, encoding="utf-8")
        print("ios/TavsanNiyeti/Resources/maniler.json yazıldı.")
    return 1 if hatalar else 0


if __name__ == "__main__":
    sys.exit(main())
