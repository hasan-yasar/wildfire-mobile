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
- adb ile **dokunma gönderilemiyor** (`input tap` → INJECT_EVENTS reddi, Xiaomi güvenliği): ekranı Claude
  `adb exec-out screencap -p` ile görür, dokunmaları Hasan yapar. Kurulu uygulamayı yeniden açmak:
  `adb shell am force-stop com.coreai.wildfire` + `adb shell monkey -p com.coreai.wildfire -c android.intent.category.LAUNCHER 1`.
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
    format/time_format.dart       formatTime, formatDayHeader (Today/Yesterday), formatAgoShort, formatDurationShort ("6.9 d")…
    theme/                        app_colors (bütün renk sabitleri), status_colors (ThemeExtension: context.status),
                                  app_theme (AppTheme.dark/light), app_spacing (AppSpacing + Gap), theme_mode (themeModeProvider)
    widgets/                      status_view (hata/boş ekran, compact), skeleton (SkeletonPulse/SkeletonBox),
                                  section_label, app_logo (AppLogo alev + CoreAiLogo)
  features/
    auth/   auth_api, auth_notifier (AuthState: SignedIn/SignedOut), auth_gate, login_screen, register_screen (davet koduyla kayıt)
    shell/  app_shell (alt NavigationBar: Cameras | Alerts | Account; IndexedStack + TickerMode; Alerts'te NEW rozeti)
    cameras/ camera_api (Camera, camerasProvider), cameras_tab (2 sütunlu ızgara + altında StatsSection), camera_tile (+ CameraHeader),
             mjpeg_view (canlı oynatıcı), camera_fullscreen_page (yatay PageView), camera_status_polling (5 sn mixin)
    alerts/ alerts_tab (filtre + özet + liste), summary_card, alert_api, alert_models, alert_providers, alert_list_notifier,
            alert_tile, alert_detail_screen, alert_status_actions
    account/ account_tab (kullanıcı, sunucu, bildirim izni, ADMIN'e Users, tema, çıkış)
    admin/  admin_models (AppUser, Invite), admin_api (usersProvider, invitesProvider), users_screen (15.4)
    stats/  stats_models (AlertStats), stats_providers (statsRangeProvider 7/30, alertStatsProvider), stats_section (kartlar + grafikler)
    settings/ server_address_dialog (+ "Test connection", ServerSettingsLink)
    notifications/ push_token_service (FCM token kaydı), notification_permission (izin + uyarı kartı),
                   local_notifications (fire_alerts kanalı, ön plan bildirimi), foreground_messages (onMessage),
                   notification_taps (dokunuş → pendingAlertId → NotificationTapHandler → detay)
test/  alert_models_test, api_client_test, auth_interceptors_test (FakeServer adapter ile), pending_alert_test, mjpeg_parser_test,
       status_view_test, time_format_test, alert_grouping_test, summary_card_test, stats_test, register_screen_test, users_screen_test
assets/ fonts/ (Inter, SIL OFL), icon/ (ikon + splash kaynakları), brand/ (CoreAI logosu, koyu/açık varyant)
tools/ adb_reverse.sh (localhost:8080 tüneli; --watch), generate_icons.swift (ikon/splash PNG üreticisi), brand/coreAI.jpeg (kaynak logo)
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
    başlık şeridi (← , "2 / 4") 3 sn sonra kayarak gizlenir, tek dokunuş gösterir/gizler, kamera değişince geri gelir,
    **kamera alarmdaysa hiç gizlenmez** (13.8). Çıkış: geri, ← ya da çift dokunma; çıkınca yön serbest + `edgeToEdge`.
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
- **Arayüz (13. adım):**
  - **Renk/stil tek yerde:** widget'larda sabit renk yok; `AppColors` → `AppTheme` (ColorScheme + bileşen temaları) ve
    durum renkleri `context.status` (alarm kırmızı `#D32F2F`, duman kehribar `#FFA000`, ok yeşil). Ana renk mavi.
    **Varsayılan tema koyu**; Account → Appearance'tan System/Light/Dark (`shared_preferences` `theme_mode`).
  - Yazı tipi **Inter** gömülü (`assets/fonts`), rakamlar `tabularFigures` (sayılar zıplamasın). Boşluklar `AppSpacing` (4/8/12/16/24/32).
  - Edge-to-edge + şeffaf sistem gezinme çubuğu (`main()`, `systemNavigationBarContrastEnforced: false`).
  - Yükleniyor = kendi iskelet taslağımız (paket yok); hata/boş = `StatusView` (liste içinde `compact`).
  - Alerts: üç özet kutusu (Active dokununca New filtresi), güne göre gruplu liste (`groupByDay`), NEW satırında kırmızı şerit.
    Detay: AppBar = kamera adı, güven çubuğu, fotoğrafa dokununca Hero + `InteractiveViewer` (5× yakınlaştırma).
  - Giriş: alev logosu (`AppLogo`, gradyan), sunucu adresi altta küçük bağlantı (`ServerSettingsLink`, dialogda "Test connection").
  - **İkon ve açılış:** uygulama adı "Wildfire Alerts", ikon alev (adaptive + monochrome). Splash her zaman koyu (`#0E1217`),
    ortada **sadece CoreAI logosu**; ardından "Signing in…" ekranı aynı logoyu aynı yerde/boyutta gösterir (`CoreAiLogo.splashHeight`).
    Giriş ekranında CoreAI yok (Hasan'ın kararı). PNG'leri `swift tools/generate_icons.swift` üretir (alev: Flutter'ın Material
    Icons fontu, CC BY 4.0; CoreAI: `tools/brand/coreAI.jpeg`, zemin parlaklığa göre şeffaflaştırılır), sonra
    `dart run flutter_launcher_icons && dart run flutter_native_splash:create`. Değişiklikten sonra **Stop + Run** gerekir.
  - **İstatistikler** (Cameras sekmesinde ızgaranın altı): `GET /api/alerts/stats?days=7|30&tz=Europe/Istanbul` (saat dilimi
    sabit, paket yok). 4 kart (tespit, yanlış alarm oranı, ort. tespit/müdahale süresi), `fl_chart` ile günlük yığılmış çubuk,
    kamera başına yatay çubuklar. Aşağı çekince ve açık alarm toplamı değişince yenilenir.
  - ⚠️ Row içindeki içi boş `ColoredBox`/`Container` yükseklik seçemez → `crossAxisAlignment: stretch` (yoksa 0 px, görünmez).
- **Kayıt ve kullanıcı yönetimi (15. adım):**
  - Giriş ekranında "Have an invite code? Create account" → `RegisterScreen` (ad, soyad, kod, şifre + tekrar; kurallar backend'le
    aynı). Kayıt iki aşamalı: `AuthNotifier.register` token'ları kaydedip üretilen kullanıcı adını döner → "Account created" penceresi
    (dışına dokunarak kapanmaz) → `finishSignIn` ile ana ekran. Tek aşama olsaydı AuthGate ana ekrana geçer, ad görünmeden kaybolurdu.
  - `SignedIn.displayName` (ad soyad, yoksa kullanıcı adı); Account başlığında ad + altında kullanıcı adı.
  - Account → ADMINISTRATION → **Users** (sadece ADMIN): kullanıcılar (anahtar = aktif/pasif, kapatırken onay; çöp kutusu = kalıcı
    silme, kırmızı onay; kendi satırında "You"), davet kodları (durum + aktifse iptal), sağ altta **Invite** → rol seçici (varsayılan
    Operator) → kod penceresi (büyük kod + Copy, "will not be shown again"). Paylaşım için paket yok, panoya kopyalama.
- **Rozet/liste yenileme (14. adım):** `alerts/alert_polling.dart` (AppShell ile yaşar) özeti 5 sn'de bir sorar, değişince
  `AlertListNotifier.refreshTop()` çağırır (sadece ilk sayfa; "Load more" ile açılan sayfalar korunur). Yenilemeyi **bildirime bağlama**:
  backend yağmur korumasında bildirim atlıyor, o alarmlar ekranda görünmüyordu. `alert_polling_test`.
- **Alarm silme (sadece ADMIN):** `alerts/alert_delete.dart` (`confirmAndDeleteAlerts`, `alertSelectionProvider`). Detayda çöp kutusu;
  listede uzun basınca çoklu seçim + üstte sabit çubuk ("hepsini seç" = yüklenmiş olanlar). Onay penceresi bakılmamış (NEW)
  alarm sayısını söyler. Filtre değişince ve geri tuşunda seçim sıfırlanır. `alert_delete_test`.
- Liste: "Load more" butonu, sayfa 20, id ile tekrar ayıklama; filtre `alertFilterProvider`'da.
- **Log'a token düşmez:** `LogInterceptor(request: false, requestHeader: false)` (`extra` içinde gönderilen token var).
- Release'de: sunucu adresi sadece `https://`, hata ayrıntısı gösterilmez ("Something went wrong.").

## Test

- Her değişiklikten sonra `flutter analyze` (temiz olmalı) ve `flutter test`.
- Token süresi testlerinde: backend `.env`'ine geçici `security.jwt.access-token-ttl=1m` + Spring restart;
  Spring 60 sn tolerans tanıdığı için token ~2 dk geçerli kalır. Test bitince satırı sil.
- Oturumu kapatma testi için DB'de `refresh_tokens.revoked_at` doldurulabilir.
