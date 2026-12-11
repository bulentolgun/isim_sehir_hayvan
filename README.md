# isim_sehir_hayvan

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## İsim Şehir kelime incelemesi

Firebase projesine erişimi olan bir hesapla `firebase login` çalıştır.
Proje dizininde `node tool/isim_sehir_word_review.cjs` komutunu çalıştır
ve [kelime inceleme ekranını](http://127.0.0.1:8765/) aç. Dili ve
kategoriyi seç, kabul edilecek cevapları işaretle ve taslağı kaydet.
Oyun sayımı, kayıtlı oda cevapları ve geçmiş sözlük kontrolleri listede
kaynaklarıyla gösterilir.

Canlıya alırken önce `firebase deploy --only firestore:rules`, ardından
`firebase deploy --only functions:recordIsimSehirSoloWords,functions:recordIsimSehirRoomWords`
komutlarını ve güncel uygulama dağıtımını çalıştır. Kararları uygulamak
için paneli `node tool/isim_sehir_word_review.cjs --publish` ile başlat ve
**Onayları yayınla** düğmesine bas. Oyuncu adları inceleme listesine
eklenmez. Uygulama, onay listesini dil bazında 30 saniyede bir yenileyebilir.

## Tabu kartlarının çevirileri

İngilizce, Almanca ve İspanyolca desteler Türkçe destenin 16 kategorisini
kapsar. Çeviride yerel olarak çalıştırılan Helsinki-NLP OPUS-MT modelleri
kullanıldı. [Türkçe–İngilizce](https://huggingface.co/Helsinki-NLP/opus-mt-tr-en),
[İngilizce–Almanca](https://huggingface.co/Helsinki-NLP/opus-mt-en-de) ve
[İngilizce–İspanyolca](https://huggingface.co/Helsinki-NLP/opus-mt-en-es).
