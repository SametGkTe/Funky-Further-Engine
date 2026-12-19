# Android imzalama — GitHub Actions Secrets

Further Engine'in Android release anahtarı artık depoda tutulmaz. Workflow, derleme sırasında anahtarı GitHub Secrets'tan geçici olarak oluşturur ve derlemeden sonra siler.

## Gerekli secrets

Depoda **Settings → Secrets and variables → Actions → New repository secret** yolunu açıp şunları ekleyin:

| `ANDROID_KEYSTORE_BASE64` | Play Console'da kayıtlı upload keystore dosyasının Base64 çıktısı |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore parolası |
| `ANDROID_KEY_ALIAS` | Yeni upload keystore içinde tanımlı alias (Project.xml'e parola/anahtar yazılmaz) |
| `ANDROID_KEY_PASSWORD` | Alias'a ait private key parolası |

Android Actions build'i bu dört secret'ın tamamını zorunlu tutar; eksikse imzasız APK üretmek yerine CI başarısız olur. Alias tek başına gizli değildir.

## Base64 üretme

### Linux

```bash
base64 -w 0 upload-key.jks > upload-key.base64.txt
```

### macOS

```bash
base64 < upload-key.jks | tr -d '\n' > upload-key.base64.txt
```

### PowerShell

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-key.jks")) |
  Set-Content -NoNewline upload-key.base64.txt
```

Oluşan metnin tamamını `ANDROID_KEYSTORE_BASE64` yerine yapıştırın.

> [!CAUTION]
> Bu depoda daha önce bir keystore ve parolası commit edildiği için anahtarın açığa çıkmış olduğu kabul edilmelidir. Üretim dağıtımında mümkünse yeni bir keystore oluşturun. Eski dosyayı yalnızca son commit'ten silmek Git geçmişinden kaldırmaz.

## Google Play App Signing kullanılıyorsa

Play Console → **Kurulum → Uygulama bütünlüğü** ekranında *app signing key* ile *upload key* ayrımını kontrol edin. Bu depoda geçmişte bulunan anahtarın hangisi olduğunu varsaymayın ve mevcut `key.keystore` dosyasını GitHub Secrets'a yeniden yüklemeyin.

- Sızan anahtar **upload key** ise Play Console'dan upload key sıfırlama talebi açın; Google yeni anahtarı kabul ettikten sonra Actions secrets'larını yeni upload keystore ile güncelleyin.
- Sızan anahtar **app signing key** ise mevcut kurulumların güncellenmesi etkilenebilir. Play Console'un anahtar yükseltme/rotasyon seçeneklerini izleyin; eski sürümlere güncelleme uyumluluğunu doğrulamadan yeni imzalı APK yayımlamayın.
- Parolaları sohbet/issue/commit içine koymayın. Yalnızca GitHub repository secrets alanına ekleyin.

## Yerel derleme ve 1.7.1 yayını

Yerel geliştirme APK'sı için `lime build android` kullan. Play Store'a gönderilecek imzalı release, `ANDROID_KEYSTORE_BASE64` ve diğer upload-key secrets tanımlandıktan sonra **Actions → Release 1.7.1 (Draft)** üzerinden üretilir. Taslakta APK ile AAB bulunur; Play Console'un internal testing kanalına önce AAB yükleyip kurulum/güncellemeyi doğrula, sonra taslağı yayımla. Play Console'un istediği versionCode eski yayından büyük olmalı.

Anahtar veya parola değerlerini `Project.xml` içine, komut satırına ya da commit'e koyma; `*.keystore`, `*.jks` ve `upload-key.base64.txt` dosyaları `.gitignore` ile dışarıda tutulur.
