# vplan: apb_i2c

DUT: PULP `apb_i2c` (`dut/apb_i2c/`, commit `84855413`).
Referans spec: Richard Herveille, *I2C-Master Core Specification* (OpenCores). Çekirdek (`i2c_master_byte_ctrl`, `i2c_master_bit_ctrl`) aynı; bus arayüzü Wishbone yerine APB.
Aşağıdaki özet o spec'ten ve RTL okumasından çıkarıldı. Spec'ten sapan noktalar **[RTL]** ile işaretli.

## 1. Spec özeti

### S1: Arayüzler

| Sinyal | Yön | Açıklama |
|---|---|---|
| `HCLK`, `HRESETn` | in | Sistem saati, asenkron aktif-low reset |
| `PADDR[11:0]`, `PWDATA[31:0]`, `PWRITE`, `PSEL`, `PENABLE` | in | APB slave girişleri |
| `PRDATA[31:0]` | out | Okuma verisi (kombinasyonel) |
| `PREADY`, `PSLVERR` | out | **[RTL]** Sabit `1` / `0`: wait state yok, hata yanıtı yok |
| `interrupt_o` | out | Kesme çıkışı |
| `scl_pad_i/o`, `scl_padoen_o` | in/out | SCL pad'i; `padoen = 1` → çıkış kapalı (hat bırakılmış) |
| `sda_pad_i/o`, `sda_padoen_o` | in/out | SDA pad'i; aynı kural |

### S2: APB erişimi

- Yazma, `PSEL && PENABLE && PWRITE` olan cycle'da gerçekleşir. Okuma verisi her zaman `PADDR`'den kombinasyonel üretilir.
- Register seçimi `PADDR[5:2]` ile yapılır. `PADDR[1:0]` ve `PADDR[11:6]` yok sayılır. **[RTL]** Bu yüzden ör. `0x40`, `0x00`'ın aynası olur.
- Tanımsız ofsetler (`0x18`–`0x3C`) okumada `0` döner, yazmalar etkisizdir.
- Register'lar 8 bit (`PRE` 16 bit), üst bitler okumada `0` döner.

### S3: Register haritası

| Ofset | İsim | Erişim | Reset | Alanlar |
|---|---|---|---|---|
| `0x00` | `PRE` | RW | `0x0000` | `[15:0]` prescale |
| `0x04` | `CTRL` | RW | `0x00` | `[7] EN` core enable, `[6] IEN` interrupt enable, `[5:0]` rezerve |
| `0x08` | `RX` | RO | `0x00` | Son alınan byte |
| `0x0C` | `STATUS` | RO | `0x00` | `[7] RXACK`, `[6] BUSY`, `[5] AL`, `[4:2]` rezerve (0), `[1] TIP`, `[0] IF` |
| `0x10` | `TX` | RW | `0x00` | Gönderilecek byte (adres fazında `{addr[6:0], R/W}`) |
| `0x14` | `CMD` | RW* | `0x00` | `[7] STA`, `[6] STO`, `[5] RD`, `[4] WR`, `[3] ACK`, `[2:1]` rezerve, `[0] IACK` |

**[RTL]** Spec'ten farklar:
- `CTRL[5:0]` rezerve olmasına rağmen yazılıp geri okunabiliyor.
- Spec'te `TX`/`RX` ve `CMD`/`STATUS` aynı adresi paylaşıyor. Burada hepsinin ayrı adresi var ve `TX` ile `CMD` geri okunabiliyor.
- `CMD[2:1]` yazılabiliyor ama bir cycle sonra `0`'a dönüyor.

### S4: Saat bölme

- SCL frekansı: `f_SCL = f_HCLK / (5 × (PRE + 1))`.
- `PRE` yalnızca `EN = 0` iken değiştirilmeli (spec kuralı; RTL engellemiyor).
- Giriş filtresi `PRE >> 2` periyotla örnekliyor, yani `PRE` çok küçükse filtre pratikte devre dışı kalır.

### S5: Core enable (`CTRL.EN`)

- `EN = 0` iken `CMD` yazmaları yok sayılır **[RTL]**. Bit controller saat sayacı ve filtre sürekli yeniden yüklenir.
- Spec: transfer sürerken `EN` temizlenmemeli (tanımsız davranış, out of scope adayı).

### S6: Komutlar (`CMD`)

- `STA`: START (bus meşgulse repeated START) üretir. Tek başına bir işlem başlatmaz, `WR` ya da `RD` ile birlikte yazılmalı. **[RTL]** `STA|STO` (RD/WR yok) yazılırsa START'tan sonra write fazına geçer.
- `WR`: `TX` içeriğini MSB önce gönderir, ardından slave'in ACK bitini okuyup `STATUS.RXACK`'e yazar.
- `RD`: 8 bit okuyup `RX`'e yazar, ardından `CMD.ACK` değerini sürer: `ACK = 0` → ACK, `ACK = 1` → NACK.
- `STO`: Tek başına STOP üretir. `WR`/`RD` ile birlikte yazılırsa byte'tan sonra STOP üretilir.
- `IACK`: `STATUS.IF`'i temizler.
- Öncelik (aynı anda yazılırsa): `STA` → `RD` → `WR` → `STO`.

### S7: Komutların kendini temizlemesi

- `CMD[7:4]` (`STA`, `STO`, `RD`, `WR`) komut tamamlanınca ya da `AL` oluşunca otomatik `0` olur.
- `IACK` ve `CMD[2:1]` yazıldıktan bir cycle sonra `0` olur.
- `ACK` biti kendini temizlemez.

### S8: Durum bitleri (`STATUS`)

- `TIP`: `RD` ya da `WR` aktifken `1`. Tek başına `STO` `TIP`'i set etmez **[RTL]**.
- `RXACK`: son ACK fazında SDA'dan okunan değer. `1` = NACK alındı.
- `BUSY`: bus'ta START görüldükten STOP görülene kadar `1`. Diğer master'ların trafiğini de gösterir.
- `AL` (arbitration lost): master SDA'yı `1` bırakırken hat `0` okunursa, ya da istenmemiş bir STOP görülürse set edilir. Bir sonraki `STA` yazmasıyla temizlenir. `AL` olunca byte controller IDLE'a döner ve `CMD[7:4]` temizlenir.
- `IF`: her komut tamamlanınca ya da `AL`'de `1` olur, `IACK` ile temizlenir.

### S9: Kesme

- `interrupt_o = IF & IEN`, bir `HCLK` gecikmeli (registered).
- `IEN = 0` iken `IF` yine set olur, sadece `interrupt_o` üretilmez.

### S10: I2C bus davranışı

- Open-drain: master hattı yalnızca `0`'a çeker ya da bırakır. Pull-up dışarıda (testbench'te).
- Sadece 7-bit adresleme yazılımla yapılır (adres byte'ı `TX` üzerinden normal bir byte olarak gider).
- Clock stretching desteklenir: master SCL'yi bıraktığında hat `0` kalırsa sayaç durur, slave bırakana kadar beklenir.
- Clock synchronization (çok master'lı) desteklenir.
- Giriş sinyalleri 2 flop senkronize edilip 3 örneklik majority filtresinden geçer.

### S11: Tipik yazılım akışları (spec'ten)

**Write:** `TX ← {addr, 0}`, `CMD ← STA|WR` → `TIP` (ya da `IF`) bekle → `RXACK` kontrol → her data byte için `TX ← data`, `CMD ← WR` → son byte'ta `CMD ← WR|STO`.

**Read:** `TX ← {addr, 1}`, `CMD ← STA|WR` → bekle → her byte için `CMD ← RD` (son byte'ta `RD|ACK|STO`, yani NACK + STOP) → bekle → `RX` oku.

**Register-pointer okuma (repeated START):** `STA|WR` ile adres+W, `WR` ile pointer byte'ı, ardından STO'suz `STA|WR` ile adres+R, sonra read akışı.
