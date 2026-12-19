# Further Online sunucu dağıtım rehberi

Bu rehber `further-server` için tek örnekli, Docker tabanlı bir Colyseus sunucusu hazırlar. Sunucu şu anda 1v1 oda/maç MVP'sidir; kalıcı hesap, küresel oda havuzu, çoklu sunucu ölçekleme veya hileye dayanıklı skor doğrulaması sağlamaz. Rekabetçi/ranked skorlar için kullanmayın.

## Gereksinimler

- Docker veya Docker uyumlu bir container sağlayıcısı
- WebSocket Upgrade destekleyen HTTPS/TLS reverse proxy
- Bir genel alan adı (istemcilerin kullanacağı adres `wss://...`)

Sunucu belleğinde oda durumu tutulur. İlk dağıtımda **tek replica / tek process** kullanın; yatay ölçekleme için Colyseus presence/driver ve ortak Redis yapılandırması ayrıca gerekir.

## Yerelde çalıştırma

`further-server` dizininde:

```sh
docker build -t further-online-server .
docker run --rm --name further-online-server -p 2567:2567 -e PORT=2567 further-online-server
```

Kontrol:

```sh
curl http://127.0.0.1:2567/health
curl http://127.0.0.1:2567/api/onlinecount
```

Sağlık denetimi `ok` döndürmeli; ikinci uç nokta oda katılımcılarının sayısını döndürür (15 saniyelik yeniden bağlanma süresince ayrılan oyuncular sayımda kalır).

## Container sağlayıcısına dağıtım

1. Repo kökü olarak `further-server/` klasörünü, Dockerfile olarak `Dockerfile` dosyasını seçin.
2. HTTP servis portunu sağlayıcının verdiği `PORT` değişkeninden dinleyecek şekilde açın. Sunucu `0.0.0.0` üzerine bağlanır.
3. Sağlık kontrolü için `GET /health` yolunu kullanın.
4. Dışarıda TLS etkinleştirin ve WebSocket bağlantılarında `Upgrade`/`Connection` başlıklarının proxy tarafından geçirildiğini doğrulayın.
5. İlk yayında **tek instance** çalıştırın. Oda verileri RAM'dedir; yeniden başlatma açık maçları düşürür.
6. Yayın sonrası `https://alan-adin/health` ve `wss://alan-adin` uç noktalarını gerçek bir ağdan test edin. İstemcilerde TLS nedeniyle `ws://` değil `wss://` adresi kullanılmalıdır.

Container TLS sertifikası yönetmez; TLS sağlayıcı/reverse proxy katmanında sonlandırılmalıdır. `PORT` dışındaki gizli ayarları repoya koymayın. Şu an sunucu ortam değişkeni ile public URL gerektirmez; oyun içindeki **SERVER ADDRESS** alanına son `wss://` adresi girilebilir ve kaydedilir.

## Yayın öncesi doğrulama

- `npm ci`
- `npm test` (TypeScript derlemesi + yerel oda/health smoke testleri)
- `GET /health` yanıtı
- İki istemciyle oda oluşturma/katılma ve maç başlangıcı
- Bağlantı kesilmesi ve sunucu yeniden başlatma davranışı
- Oyun menüsünde gerçek `wss://` adresiyle bağlantı

Dış sunucu hesabına/alan adına erişim bu repodan sağlanmaz; deploy ve DNS/TLS ayarları sahibi tarafından yapılmalıdır.
