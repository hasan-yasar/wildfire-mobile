# Wildfire Alerts — Mobil uygulama (Flutter)

Early Wildfire Smoke and Flame Detection bitirme projesinin Android uygulaması (Hasan Yaşar).
Backend: `~/Downloads/wildfire-detection` (Spring Boot). **Projenin genel resmi, çalışma kuralları, API, güvenlik
kararları ve yol haritası oradaki `CLAUDE.md`'de — önce onu oku.** Bu dosya sadece mobil tarafa özel bilgileri içerir.

## Çalışma kuralları (kısaca; tamamı backend CLAUDE.md'de)

- Adım adım; önce kavram + neden, seçenek + öneri, kararı Hasan verir; test sonucunu önceden tahmin et; çalışmadan geçme.
- Hasan Flutter'ı biliyor (widget, hot reload, pubspec anlatmaya gerek yok). **Riverpod'u tam oturtmamış:** yeni bir
  Riverpod kavramını ilk kullanıldığı yerde **Spring benzetmesiyle** anlat (`Provider` ≈ `@Bean`, `ProviderScope` ≈
  `ApplicationContext`, `ref.read` vs `ref.watch`).
- Kod/arayüz/log İngilizce, yorumlar ve açıklamalar Türkçe. `main` dalı; push'tan önce sor.
- Claude dosyaları düzenler, `flutter analyze` + `flutter test` çalıştırır; Hasan Android Studio'dan telefona yükler
  (Run ▶ / ⌃R, hot restart ⇧⌘\\) ve ekranda gördüğünü bildirir.

## Ortam

- Flutter **3.50.1**, Dart **3.14** (SDK `~/Documents/flutter`). Sadece **Android** hedefleniyor. Paket adı `com.coreai.wildfire`.
- Material widget'ları `package:material_ui/material_ui.dart`'tan geliyor (bu Flutter sürümünde ayrı paket).
- Dart 3.14: özel alanlar named parametreyle doldurulabiliyor (`required this._x`, dışarıdan `x:`) — lint `prefer_initializing_formals` bunu istiyor.
- Telefon: **Xiaomi**, Android 15 (API 35), **kablosuz adb** (`adb devices`; bağlantı portu her açılışta değişir,
  "Kablosuz hata ayıklama" ekranındaki IP:PORT ile `adb connect`). Kopuksa logcat komutları **takılır** → önce `adb devices`.
- Uygulama logları: `adb logcat -d -v time -s flutter` (`[API]`, `[AUTH]`, `[PUSH]` satırları; her istek iki satır görünür, normal).
  Bildirimler: `adb shell dumpsys notification --noredact | grep -A3 "pkg=com.coreai.wildfire"`.
- ⚠️ **Hot restart APK'yı değiştirmez.** Uygulama kapatılıp açılınca telefonda **kurulu** sürüm çalışır. Native eklenti,
  Gradle/manifest değişikliği ya da "uygulama kapalıyken" testi öncesinde **Stop ■ + Run ▶** ile tam kurulum yap;
  `adb shell dumpsys package com.coreai.wildfire | grep lastUpdateTime` ile doğrula.
- ⚠️ **Hot restart açık HTTP bağlantılarını da kapatmaz** (süreç aynı kalır). Yayın/ağ kodu değiştiyse eski kodun açık bıraktığı
  yayınlar backend'de izleyici sayısını doldurabilir (429 "Too many streams open") → `adb shell am force-stop com.coreai.wildfire` + Run ▶.
- Xiaomi (HyperOS): uygulamanın **Otomatik başlatma** izni açık ve pil tasarrufu **"Kısıtlama yok"** olmalı
  (Ayarlar → Uygulamalar → Uygulamaları yönet → Wildfire; otomatik başlatma bulunamazsa Güvenlik uygulaması → Otomatik başlatma).
  Aynı sayfada **"Kullanılmıyorsa uygulama etkinliğini duraklat" kapalı** olmalı (Android app hibernation: aylarca açılmayan
  uygulamanın bildirimlerini durdurur). Hasan'ın telefonunda üçü de 12 Aralık'ta ayarlandı. Debug'da `LogInterceptor` açık.
- **Sunucu adresi: `http://localhost:8080` (adb reverse tüneli; 12. adım kararı).** Telefondaki localhost:8080 adb üzerinden
  Mac'teki Spring'e gider → Mac'in IP'si/ağı değişse de adres değişmez. Tünel adb **bağlantısına** ait: kablosuz adb yeniden
  bağlanınca kaybolur. Çözüm: bir terminalde `./tools/adb_reverse.sh --watch` açık kalsın (5 sn'de bir kontrol, kopunca yeniden
  kurar; tek sefer için `--watch`'sız). adb "offline" ise betik bir şey yapamaz → Android Studio'dan yeniden bağlan.
  Doğrulama: `adb shell "toybox nc -z -w 3 127.0.0.1 8080"`. (Tailscale denendi, macOS sistem uzantısı kurulamadı.)
  Adres yine uygulama içinden değiştirilebilir (giriş ekranındaki "Server" kartı; `shared_preferences`); IP ile kullanmak
  için `ipconfig getifaddr en0` → `http://IP:8080`. Düz HTTP sadece debug'da (`src/debug/AndroidManifest.xml`).

## Yapı

```
lib/
  main.dart                       Firebase + LocalNotifications.init (runApp'ten önce) → ProviderScope (override'lar) → AuthGate
  core/                           (features'ı tanımaz; bağımlılık hep features → core)
    api/api_client.dart           tek HTTP istemcisi (dio): getJson/getJsonList/postJson/putJson/patchJson/deleteJson/getBytes/getStream, friendlyErrorMessage
    api/mjpeg_parser.dart         MJPEG ayrıştırıcı (backend'in Content-Length'li parçaları) + mjpegFrames(stream)
    api/auth_interceptors.dart    AuthHeaderInterceptor (Bearer) + AuthRetryInterceptor (QueuedInterceptor, 401 → refresh → retry)
    api/page_response.dart        PageResponse<T>
    auth/token_storage.dart       TokenStorage (refresh token, flutter_secure_storage) + AccessTokenHolder (bellekte)
    auth/token_refresher.dart     TokenRefresher (single-flight refresh) + sessionExpiredProvider (sinyal)
    config/server_config.dart     serverUrlProvider, normalizeServerUrl
    format/time_format.dart
  features/
    auth/   auth_api, auth_notifier (AuthState: SignedIn/SignedOut), auth_gate, login_screen (+ ServerAddressTile)
    shell/  app_shell (alt NavigationBar: Cameras | Alerts | Account; IndexedStack + TickerMode; Alerts'te NEW rozeti)
    cameras/ camera_api (Camera, camerasProvider), cameras_tab (2 sütunlu ızgara), camera_tile (+ CameraHeader),
             mjpeg_view (canlı oynatıcı), camera_fullscreen_page (yatay PageView), camera_status_polling (5 sn mixin)
    alerts/ alerts_tab (filtre + özet + liste), summary_card, alert_api, alert_models, alert_providers, alert_list_notifier,
            alert_tile, alert_detail_screen, alert_status_actions
    account/ account_tab (kullanıcı, sunucu, bildirim izni, çıkış)
    settings/ server_address_dialog
    notifications/ push_token_service (FCM token kaydı), notification_permission (izin + uyarı kartı),
                   local_notifications (fire_alerts kanalı, ön plan bildirimi), foreground_messages (onMessage),
                   notification_taps (dokunuş → pendingAlertId → NotificationTapHandler → detay)
test/  alert_models_test, api_client_test, auth_interceptors_test (FakeServer adapter ile), pending_alert_test, mjpeg_parser_test
tools/ adb_reverse.sh (localhost:8080 tüneli; --watch)
```

## Önemli kararlar

- **State:** Riverpod 3, **kod üretimi yok** (provider'lar elle). Uygulama geneli veri Riverpod'da; tek widget'a ait
  geçici durum (form, "gönderiliyor") `setState`'te. Modeller elle `fromJson` (json_serializable/freezed yok);
  enum'larda backend adı `wire`; zamanlar modelde yerel saat.
- **Bütün istekler `ApiClient`'tan geçer** (fotoğraf dahil: `getBytes` → `Image.memory`; `Image.network` token yenileyemez).
- **Oturum (10. adım):**
  - Access token **sadece bellekte** (`AccessTokenHolder`), refresh token `flutter_secure_storage`'da. `android:allowBackup="false"`.
  - Açılışta `AuthNotifier.build()` kayıtlı refresh token ile yeni access token alır → `/me` → SignedIn. Ağ hatasında
    token silinmez, hata ekranı + Retry.
  - 401 gelince `AuthRetryInterceptor` **bir kez** refresh yapıp isteği **ayrı bir Dio** (`_retryDio`) ile tekrarlar
    (aynı Dio'da kuyruk kilitlenirdi). Paralel 401'ler tek refresh paylaşır (QueuedInterceptor + single-flight) —
    kritik, çünkü backend aynı refresh token iki kez gelirse bütün oturumu iptal ediyor.
  - Refresh reddedilirse `sessionExpiredProvider` sinyali → `SignedOut(message: 'Your session has expired…')` → giriş ekranı.
  - login/refresh/logout isteklerine Bearer eklenmez. Çıkış: önce yerel token'lar silinir, sonra sunucuya haber (hata önemsiz).
- **Detay ekranı alt çubuğu** (`AlertStatusActions`): NEW → False alarm + Acknowledge; işaretliyse sadece ADMIN'e Reopen.
  **Her işlemde onay penceresi** (Hasan'ın kararı). Sonrasında detay, bütün liste filtreleri ve özet `ref.invalidate` edilir;
  409/403/404'te backend mesajı gösterilip ekran yenilenir. Buton gizlemek güvenlik değil, kontrol backend'de.
- **Detay ekranı alarmı id ile ister** (`alertDetailProvider(id)`) → bildirimden açılabiliyor.
- **Anlık bildirim (11. adım):**
  - `firebase_core` + `firebase_messaging` 17, `google-services.json` commit'li (gizli değil). FCM'nin yeni FID API'si
    (`register`/`onRegistered`) Admin SDK'da desteklenmediği için klasik `getToken`/`onTokenRefresh`/`deleteToken`
    kullanılıyor (`// ignore: deprecated_member_use` gerekçesiyle).
  - Token: girişten sonra `PUT /api/devices` (`pushRegistrationProvider`, AppShell ile yaşar; `onTokenRefresh`'te tekrar).
    Çıkışta önce `DELETE /api/devices` (3 sn zaman aşımı, hata önemsiz) sonra `deleteToken`. Oturum düşerse sadece yerel `deleteToken`.
  - İzin: `permission_handler` ile girişten hemen sonra `POST_NOTIFICATIONS`; reddedilirse ana ekranda "Notifications are off"
    kartı + Enable (kalıcı redde uygulama ayarlarını açar), uygulamaya dönünce yeniden kontrol (`AppLifecycleListener`). `compileSdk = 37`.
  - Kanal `fire_alerts` (`flutter_local_notifications` 23): IMPORTANCE_HIGH, titreşim deseni, kırmızı ışık. **Uygulama
    açılırken `main()`'de oluşturulur** (kapalıyken gelen bildirim için kanal önceden var olmalı). Kanal ayarları oluşturulduktan
    sonra değişmez → değiştirmek için yeni kanal id'si gerekir. Manifest'te `default_notification_channel_id` = `fire_alerts`.
    Eklenti için core library desugaring açık.
  - Arka plan/kapalı: bildirimi Android gösterir (notification mesajı; Dart çalışmaz, `onBackgroundMessage` yok — gerek yok).
    Ön plan: `onMessage` → yerel bildirim (aynı `tag camera-{id}`) + özet ve liste `invalidate`.
  - **Dokunuş:** üç yol (yerel bildirim `payload`'ı, `onMessageOpenedApp`, `getInitialMessage` + yerel `launchAlertId`)
    → `pendingAlertIdProvider` ("posta kutusu") → `NotificationTapHandler` (AuthGate'te sadece **SignedIn** iken,
    `listenManual(fireImmediately: true)`) detayı açar. Böylece kapalı uygulamada önce oturum açılır, sonra detay istenir.
    Global `navigatorKey` kullanılmadı.
- **Canlı yayın ve ana ekran (12. adım):**
  - Açılış sekmesi **Cameras**: ofis kamera uygulaması örnek alındı, 2 sütunlu ızgara, her hücrede koyu başlık (durum noktası,
    ad, NEW rozeti) + 16:9 görüntü. Canlı alarmda başlık kırmızı + 3 px kırmızı çerçeve (`foregroundDecoration`, hücre kaymaz).
    Durum `GET /api/cameras`'tan; ekran görünürken **5 sn'de bir** + ön plan bildiriminde yenilenir (`CameraStatusPolling` mixin).
  - **Çift dokunma → tam ekran** (`CameraFullscreenPage`): yatay yön zorlanır, `immersiveSticky`; `PageView` ile yana kaydırma,
    başlık şeridi hep görünür (← , "2 / 4"). Çıkış: geri, ← ya da çift dokunma; çıkınca yön serbest + `edgeToEdge`.
    Kamera sırası açılıştaki gibi sabit kalır, durum canlı güncellenir.
  - **Görünürlük sinyali = `TickerMode`:** Navigator örtülen sayfayı, AppShell gizli sekmeleri, PageView ekrandaki dışındaki
    sayfaları `TickerMode(enabled: false)` ile susturur; + `AppLifecycleListener` (arka plan). `MjpegView` ve yoklama buna göre
    açılıp kapanır → ızgarada en fazla 4, tam ekranda 1 yayın (kaydırırken ~1 sn 2).
  - `MjpegView`: kendi oynatıcımız (paket yok). `getStream` (Bearer + 401 yenileme ApiClient'tan) → `mjpegFrames` → kareyi
    `ui.instantiateImageCodec` ile çözer, `RawImage` ile çizer (ImageCache yok), çözülürken gelenlerden sadece en yenisini tutar.
    3 sn kare gelmezse "Reconnecting…", hata/503'te "Camera unavailable", 429'da "Too many streams open" (ortada, büyük,
    son kare karartılır — Hasan'ın isteği). Akış bitince (backend 5 dk sınırı) hemen, hatada 2 sn (503/429'da 5 sn) sonra yeniden bağlanır.
  - ⚠️ **Yayını kapatmak için isteği İPTAL et** (`CancelToken.cancel()`); dio'da sadece aboneliği bırakmak bağlantıyı açık tutuyor
    (backend'de izleyici birikti → 429). İptal hatası akışın `onError`'ına düşer, orada yok sayılır.
  - ⚠️ `didChangeDependencies`/build sırasında `ref.invalidate` **yapma** (Riverpod izin vermiyor, sessizce düşüyordu ve sonraki
    satırlar çalışmıyordu) → `addPostFrameCallback`.
- Liste: "Load more" butonu, sayfa 20, id ile tekrar ayıklama; filtre `alertFilterProvider`'da.
- **Log'a token düşmez:** `LogInterceptor(request: false, requestHeader: false)` (`extra` içinde gönderilen token var).
- Release'de: sunucu adresi sadece `https://`, hata ayrıntısı gösterilmez ("Something went wrong.").

## Test

- Her değişiklikten sonra `flutter analyze` (temiz olmalı) ve `flutter test`.
- Token süresi testlerinde: backend `.env`'ine geçici `security.jwt.access-token-ttl=1m` + Spring restart;
  Spring 60 sn tolerans tanıdığı için token ~2 dk geçerli kalır. Test bitince satırı sil.
- Oturumu kapatma testi için DB'de `refresh_tokens.revoked_at` doldurulabilir.
