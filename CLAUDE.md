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
- Xiaomi (HyperOS): uygulamanın **Otomatik başlatma** izni açık ve pil tasarrufu **"Kısıtlama yok"** olmalı
  (Ayarlar → Uygulamalar → Uygulamaları yönet → Wildfire; otomatik başlatma bulunamazsa Güvenlik uygulaması → Otomatik başlatma).
  Aynı sayfada **"Kullanılmıyorsa uygulama etkinliğini duraklat" kapalı** olmalı (Android app hibernation: aylarca açılmayan
  uygulamanın bildirimlerini durdurur). Hasan'ın telefonunda üçü de 12 Aralık'ta ayarlandı. Debug'da `LogInterceptor` açık.
- Sunucu adresi uygulama içinden ayarlanıyor (giriş ekranındaki "Server" kartı; `shared_preferences`).
  Mac IP'si değişirse: `ipconfig getifaddr en0` → `http://IP:8080`. Düz HTTP sadece debug'da (`src/debug/AndroidManifest.xml`).

## Yapı

```
lib/
  main.dart                       Firebase + LocalNotifications.init (runApp'ten önce) → ProviderScope (override'lar) → AuthGate
  core/                           (features'ı tanımaz; bağımlılık hep features → core)
    api/api_client.dart           tek HTTP istemcisi (dio): getJson/postJson/putJson/patchJson/deleteJson/getBytes, friendlyErrorMessage
    api/auth_interceptors.dart    AuthHeaderInterceptor (Bearer) + AuthRetryInterceptor (QueuedInterceptor, 401 → refresh → retry)
    api/page_response.dart        PageResponse<T>
    auth/token_storage.dart       TokenStorage (refresh token, flutter_secure_storage) + AccessTokenHolder (bellekte)
    auth/token_refresher.dart     TokenRefresher (single-flight refresh) + sessionExpiredProvider (sinyal)
    config/server_config.dart     serverUrlProvider, normalizeServerUrl
    format/time_format.dart
  features/
    auth/   auth_api, auth_notifier (AuthState: SignedIn/SignedOut), auth_gate, login_screen (+ ServerAddressTile)
    alerts/ alert_api, alert_models, alert_providers, alert_list_notifier, alert_tile, alert_detail_screen, alert_status_actions
    home/   home_screen (filtre + liste + hesap menüsü), summary_card
    settings/ server_address_dialog
    notifications/ push_token_service (FCM token kaydı), notification_permission (izin + uyarı kartı),
                   local_notifications (fire_alerts kanalı, ön plan bildirimi), foreground_messages (onMessage),
                   notification_taps (dokunuş → pendingAlertId → NotificationTapHandler → detay)
test/  alert_models_test, api_client_test, auth_interceptors_test (FakeServer adapter ile), pending_alert_test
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
  - Token: girişten sonra `PUT /api/devices` (`pushRegistrationProvider`, HomeScreen ile yaşar; `onTokenRefresh`'te tekrar).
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
- Liste: "Load more" butonu, sayfa 20, id ile tekrar ayıklama; filtre `alertFilterProvider`'da.
- **Log'a token düşmez:** `LogInterceptor(request: false, requestHeader: false)` (`extra` içinde gönderilen token var).
- Release'de: sunucu adresi sadece `https://`, hata ayrıntısı gösterilmez ("Something went wrong.").

## Test

- Her değişiklikten sonra `flutter analyze` (temiz olmalı) ve `flutter test`.
- Token süresi testlerinde: backend `.env`'ine geçici `security.jwt.access-token-ttl=1m` + Spring restart;
  Spring 60 sn tolerans tanıdığı için token ~2 dk geçerli kalır. Test bitince satırı sil.
- Oturumu kapatma testi için DB'de `refresh_tokens.revoked_at` doldurulabilir.
