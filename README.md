# 步數補登（StepLogger）— iOS App

讓使用者把 iPhone 或 Apple Watch **沒記錄到的真實步數**（例如跑步機運動、沒帶手機外出）手動寫入「健康」app。

- SwiftUI + HealthKit，最低支援 iOS 17
- 無伺服器；唯一第三方套件為 Google AdMob（底部橫幅廣告）
- 三個分頁：**補登**、**紀錄**（可刪除）、**關於**（內含隱私權政策）

---

## 一、你需要準備

| 項目 | 說明 |
|---|---|
| Mac | 需安裝 **最新版 Xcode**（從 Mac App Store 下載）。Windows 無法編譯 iOS app；沒有 Mac 的話，可以借用、買 Mac mini，或租用雲端 Mac（例如 MacinCloud）。 |
| Apple Developer Program | 每年 USD 99，到 https://developer.apple.com/programs/ 註冊。台灣個人或公司都可以申請，公司需要 D-U-N-S 編號。 |
| iPhone 實機 | 用來測試 HealthKit。 |
| 隱私權政策網址 | 把 `PRIVACY_POLICY.md` 放到公開網頁（GitHub Pages、Notion 公開頁或自己的網站都可以）。 |
| 客服網址或信箱 | App Store Connect 必填的「支援 URL」。 |

## 二、在 Xcode 打開並執行

1. 解壓縮後，在 Mac 上雙擊 `StepLogger.xcodeproj`。
2. 左側點選專案 **StepLogger** → TARGETS **StepLogger** → **Signing & Capabilities**：
   - **Team**：選你的開發者帳號。
   - **Bundle Identifier**：把 `com.example.steplogger` 改成你自己的，例如 `com.niuniutech.steplogger`。
   - 確認下方有 **HealthKit** 這個 capability。如果沒有，按「+ Capability」加入 HealthKit。
4. 用傳輸線接上 iPhone，在上方選擇你的 iPhone，按 ▶ 執行。
5. 第一次在 iPhone 上執行時，可能要到「設定」>「隱私權與安全性」開啟「開發者模式」。

> 如果 Xcode 打不開專案檔（例如版本太舊），可以改用這個方法：File → New → Project → iOS App（Interface 選 SwiftUI，名稱填 StepLogger），把 `StepLogger/` 資料夾裡的檔案拖進去覆蓋，再加入 HealthKit capability，並在 Info 頁加入下列兩個說明字串：
> - `Privacy - Health Share Usage Description`
> - `Privacy - Health Update Usage Description`

## 三、上架步驟

1. **App Store Connect**（https://appstoreconnect.apple.com）→「我的 App」→「＋」新增 App，填入名稱和 Bundle ID。
2. Xcode 上方裝置選 **Any iOS Device (arm64)** → **Product → Archive** → **Distribute App → App Store Connect → Upload**。
3. 回到 App Store Connect，依照下方「四、填寫內容」填好資料。
4. 截圖：至少準備 **6.9 吋 iPhone** 的截圖（1320 × 2868），可以用 iPhone 16 Pro Max 模擬器截取。
5. 送出審核，一般 1～3 天會有結果。

## 四、App Store Connect 填寫內容

**名稱**：步數補登 – 健康步數手動記錄
**副標題**：補上沒帶手機時走的路
**類別**：健康與健身
**分級**：4+（問卷全部選「無」）
**價格**：免費

**描述（建議）**：

> 跑步機上運動、出門忘了帶手機、Apple Watch 沒電……走過的路卻沒被記錄？
> 「步數補登」讓你把真實走過的步數，手動補進 iPhone「健康」app。
>
> ・選擇時間區間與活動類型，一鍵寫入「健康」
> ・所有紀錄都標示為「手動輸入」，清楚可辨
> ・隨時查看、刪除你補登過的紀錄
> ・設有合理上限，確保資料真實
> ・無廣告、無追蹤，資料只存在你的 iPhone
>
> 請只補登你實際走過的步數。

**關鍵字**：步數,計步,健康,補登,跑步機,走路,手動,HealthKit,運動紀錄

**App 隱私權（App Privacy）**：因為有 AdMob 廣告，請選「**會蒐集資料**」並勾選：

| 資料類型 | 用途 | 與使用者身分連結 | 用於追蹤 |
|---|---|---|---|
| 識別碼 → 裝置 ID | 第三方廣告 | 否 | **是** |
| 使用資料 → 廣告資料 | 第三方廣告 | 否 | **是** |
| 使用資料 → 產品互動 | 第三方廣告、分析 | 否 | 否 |
| 位置 → 大略位置 | 第三方廣告 | 否 | 否 |
| 診斷 → 當機資料、效能資料 | 分析 | 否 | 否 |

「健康與健身」**不要勾**，因為健康資料沒有離開裝置。

**審核備註（App Review Notes）**，請用英文填寫：

```
This app lets users manually log REAL steps that their iPhone/Apple Watch
did not record (e.g. treadmill workouts or walks without carrying the phone).

- Writes only HKQuantityTypeIdentifierStepCount, flagged with
  HKMetadataKeyWasUserEntered = true, so Health shows them as manually entered.
- Built-in plausibility limits: max 50,000 steps per entry, max 220 steps
  per minute, only the last 30 days, no future dates.
- Users can review and delete every entry the app wrote (History tab).
- Health data never leaves the device, is not stored in iCloud and is
  NEVER shared with the ad SDK. The only third-party SDK is Google AdMob
  (one banner at the bottom). ATT permission is requested before any
  personalized ads; if declined, only non-personalized ads are shown.
- Privacy policy is available in-app (About tab) and at the URL provided.

How to test: tap "授權存取" to grant Health access, enter steps and a time
range on the first tab, tap "寫入「健康」", then check the History tab
or the Health app.
```

## 五、App Store 審核規定對照表

| 審核指南 | 規定 | 本 App 的做法 |
|---|---|---|
| 5.1.3(ii) | 不得把錯誤或不實資料寫入 HealthKit | 只補登真實步數，有步數上限、步頻上限、日期範圍限制，並標記為「手動輸入」 |
| 5.1.3(i) | 健康資料不得用於廣告、行銷或資料探勘，也不得揭露給第三方 | 廣告 SDK 完全接觸不到健康資料，健康資料不離開裝置 |
| 5.1.2 / ATT | 追蹤使用者前要取得同意 | 啟動廣告前先顯示 ATT 視窗；拒絕就只顯示非個人化廣告 |
| 4.5.4 | 推播不得強制、行銷推播須取得同意並可關閉 | 只在使用者開啟提醒或消息時才詢問權限；行銷推播只送 `news` 主題，預設關閉、可隨時關閉 |
| 3.1.1 | App 內打賞必須使用 App 內購買，且不得解鎖功能 | 使用 StoreKit 消耗性項目，頁面註明自願、不解鎖功能；沒有任何外部付款連結 |
| 5.6.1 | 評分須使用系統 API | 使用系統內建 `requestReview`，不自訂評分彈窗 |
| 3.2.2 / 4.0 | 廣告不得干擾主要功能 | 只放底部橫幅，沒有全螢幕或插頁廣告 |
| 5.1.3(iii) | 不得把個人健康資訊存放在 iCloud | 不使用 iCloud |
| 5.1.1(i) | App Store Connect 和 App 內都要有隱私權政策 | 「關於」頁內附隱私權政策，另有 `PRIVACY_POLICY.md` 可以上傳成網頁 |
| 5.1.1(ii) | 權限用途說明要清楚 | 讀寫健康資料的說明字串都寫明用途 |
| 5.1.1(v) | 帳號刪除 | 沒有帳號系統，不適用 |
| 2.5.1 | 要使用公開 API，HealthKit 要用在健康相關功能 | 只使用公開的 HealthKit API，且是核心功能 |
| 2.3 | 中繼資料要正確 | 描述如實說明用途，沒有「刷步數」之類的字眼 |
| 4.2 | 最低功能要求 | 有補登、紀錄、刪除、今日總步數等完整功能 |
| 隱私權清單 | 需要 `PrivacyInfo.xcprivacy` | 已附上，宣告廣告用途的裝置 ID、廣告資料與產品互動 |
| 強制更新 | 版本檢查不得蒐集使用者資料 | 只向 Apple 的 App Store 查詢公開版本號，不傳送使用者資料；沒有網路或尚未上架時不會擋住使用者 |
| 出口加密 | 需要申報 | 已設定 `ITSAppUsesNonExemptEncryption = NO`，上傳時不會再問 |

### ⚠️ 這些事情請不要做，否則很可能被拒或下架

- 不要在 App 名稱、描述、截圖或關鍵字使用「刷步數」「改步數」「步數作弊」「保險步數」等字眼。
- 不要拿掉或放寬步數上限、步頻上限等限制。
- 不要另外加入定位修改、作弊或越獄工具的廣告，也不要加全螢幕或「寫入後跳廣告」的設計。
- 不要引導使用者到 App Store 以外的地方下載軟體。
- 不要把健康資料上傳到伺服器（如果以後要上傳，必須更新隱私權政策與 App Privacy 問卷）。

## 廣告（Google AdMob）

已設定正式 ID：

- App ID：`ca-app-pub-3251573420828105~1391438750`（在 `Info.plist`）
- 橫幅廣告單元 ID：`ca-app-pub-3251573420828105/6619327664`（在 `StepLogger/AdsManager.swift`；Debug 編譯時自動改用 Google 測試廣告）

如果要換帳號或新增廣告單元，步驟如下：

1. 到 https://admob.google.com 註冊，填好付款與稅務資料。
2. 新增應用程式（iOS，可以先選「尚未上架」），取得 **App ID**（`ca-app-pub-xxxxxxxx~yyyyyyyy`）。
3. 新增「橫幅」廣告單元，取得 **廣告單元 ID**（`ca-app-pub-xxxxxxxx/zzzzzzzz`）。
4. 把 App ID 填進專案根目錄的 `Info.plist` 裡的 `GADApplicationIdentifier`。
5. 把廣告單元 ID 填進 `StepLogger/AdsManager.swift` 裡的 `AdConfig.bannerUnitID`。
6. App 上架後，回到 AdMob 把應用程式連結到 App Store 頁面，並依照 AdMob 的指示設定 **app-ads.txt**（需要放在你的開發者網站上）。

注意：
- **不要點自己的正式廣告**，否則 AdMob 可能會停用帳號。測試時請用測試 ID，或在 AdMob 後台把自己的 iPhone 加為測試裝置。
- 如果要在歐洲或英國上架，還需要在 AdMob 後台設定「隱私權與訊息」的 GDPR 同意視窗。只在台灣上架可以先略過。
- AdMob 累積滿 US$100 才會付款。

## 支持作者（打賞）與意見回饋

主畫面下方有醒目的「☕️ 支持作者」按鈕，另有「意見回饋」（寄信到 jkfhahaha@gmail.com，自動附上 App 與 iOS 版本）和「評分」（使用 Apple 系統內建的評分視窗）。

**蘋果規定（審核指南 3.1.1）**：App 內打賞必須使用 Apple 的 App 內購買，**不能**放街口、PayPal、綠界、銀行帳號等外部付款方式；打賞不能解鎖任何功能。本 App 已照此設計。

**上架前要在 App Store Connect 建立打賞項目：**

1. App Store Connect →「我的 App」→ 步數補登 →「營利」→「App 內購買項目」→「＋」。
2. 類型選「**消耗性項目**」，依序建立三個，產品 ID 要完全一致：

| 產品 ID | 參考名稱 | 建議價格 | 顯示名稱（繁中） | 描述 |
|---|---|---|---|---|
| `steplogger.tip.small` | 小額打賞 | NT$30 | 請喝咖啡 ☕️ | 請作者喝杯咖啡 |
| `steplogger.tip.medium` | 中額打賞 | NT$90 | 請吃午餐 🍱 | 請作者吃頓午餐 |
| `steplogger.tip.large` | 大額打賞 | NT$300 | 大力支持 🎉 | 大力支持作者持續開發 |

3. 每個項目都要上傳一張「審核用截圖」（打賞頁的截圖即可），並在第一次送審時一起勾選送審。
4. 在 App Store Connect「協議、稅務和銀行業務」簽署**付費 App 協議**並填好銀行資料，否則打賞項目不會生效。

注意：用 Sideloadly 安裝的測試版沒辦法載入打賞項目，會顯示「目前無法載入打賞項目」，這是正常的。要測試打賞，請用 TestFlight（使用沙盒帳號，不會真的扣款）。

## 每日補登提醒與遠端推播

**每日補登提醒（本機通知）**：主畫面左上角 🔔 →「每日補登提醒」，設定時間與常用步數。時間到會通知「今天有沒有沒帶手機去運動？」，按「補登 3,000 步」才會寫入（會開啟 App 並顯示結果），按「今天沒有」就略過。不需要伺服器，測試版也能用。

**遠端推播（Firebase Cloud Messaging）**：程式已做好，加入設定檔前會自動停用。啟用步驟（需付費 Apple 開發者帳號）：

1. 到 https://console.firebase.google.com 用你的 Google 帳號建立專案（可與 AdMob 同一帳號）。
2. 新增 iOS 應用程式，Bundle ID 填你正式的 Bundle ID，下載 **GoogleService-Info.plist**，放到 `StepLogger/` 資料夾。
3. 到 Apple 開發者網站 → Certificates, IDs & Profiles → Keys → 建立一把勾選 **Apple Push Notifications service (APNs)** 的金鑰，下載 .p8 檔（**只能下載一次，請妥善保存，不要上傳到 GitHub**）。
4. Firebase 專案設定 → 雲端通訊 → Apple 應用程式設定 → 上傳 APNs 驗證金鑰（填 Key ID 與 Team ID）。
5. Xcode → Signing & Capabilities → 「+ Capability」加入 **Push Notifications**。

**發送推播**：Firebase 主控台 → Messaging → 新增廣告活動 → 通知 → 目標選「主題」：

| 主題 | 誰會收到 | 適合發送 |
|---|---|---|
| `updates` | 所有允許通知的使用者 | 新版本、重要公告 |
| `news` | 只有在設定中**主動開啟**「最新消息與活動」的人 | 新功能介紹、活動 |

依審核指南 4.5.4，行銷、宣傳類推播只能發給 `news` 主題。推播內容不得推廣定位修改等違反服務條款的工具，也不要引導使用者到 App Store 以外下載軟體。

**App 隱私權問卷**：使用推播後，在「識別碼 → 裝置 ID」的用途中再勾選「App 功能」。

## 強制更新怎麼運作

App 每次開啟或回到前景時，會向 App Store 查詢最新版本。只要 App Store 上的版本號比手機上的新，就會顯示一個無法關閉的畫面，要求使用者前往 App Store 更新。

- 發布新版本時，記得在 Xcode 把 **MARKETING_VERSION** 調高（例如 1.0 → 1.1）。
- 新版本通過審核、在 App Store 上線後（可能要等幾小時讓快取更新），舊版使用者就會被要求更新。
- 測試版 IPA 的 Bundle ID 沒有上架，所以不會跳出更新畫面。
- 如果你的 App 不在台灣區上架，請修改 `UpdateChecker.swift` 裡的 `storeCountry`。

## 檔案結構

```
StepLogger/
├── StepLogger.xcodeproj/          Xcode 專案
├── StepLogger.entitlements        HealthKit 權限
├── Info.plist                     AdMob App ID、追蹤授權說明
├── StepLogger/
│   ├── StepLoggerApp.swift        App 進入點
│   ├── HealthKitManager.swift     HealthKit 讀寫、驗證規則
│   ├── ContentView.swift          分頁與授權提示
│   ├── AddEntryView.swift         補登頁
│   ├── HistoryView.swift          紀錄頁（可刪除）
│   ├── AboutView.swift            關於與隱私權政策
│   ├── UpdateChecker.swift        強制更新
│   ├── AdsManager.swift           AdMob 橫幅廣告與追蹤授權
│   ├── SupportViews.swift         支持作者（打賞）、意見回饋、評分
│   ├── NotificationManager.swift  每日提醒、推播（Firebase）、通知按鈕處理
│   ├── SettingsView.swift         提醒與通知設定
│   ├── PrivacyInfo.xcprivacy      隱私權清單
│   └── Assets.xcassets/           App 圖示
├── PRIVACY_POLICY.md              隱私權政策（請放到公開網頁）
└── README.md
```

---

## 附錄：沒有 Mac，先在 Windows 產生 IPA 測試

這個方法用 GitHub 提供的免費 macOS 雲端主機編譯，再用 Windows 上的 Sideloadly 安裝到 iPhone。

1. 註冊 GitHub，建立一個新的 repository（設成 Public 可以免費使用 macOS 主機；設成 Private 會扣免費額度）。
2. 把整個 `StepLogger` 資料夾的內容上傳到 repository，**包含 `.github` 資料夾**。
3. 打開 repository 的 **Actions** 分頁 → 點 **Build test IPA** → **Run workflow**。大約 5～10 分鐘後完成。
4. 點進完成的執行紀錄，在最下方 **Artifacts** 下載 `StepLogger-test-ipa`，解壓縮後就是 `StepLogger-test.ipa`。
5. 在 Windows 安裝 iTunes（從 Apple 官網下載的版本）和 **Sideloadly**（https://sideloadly.io）。
6. 用傳輸線接上 iPhone，打開 Sideloadly，拖入 IPA，輸入你的 Apple ID，按 Start。
7. 到 iPhone 的「設定」>「一般」>「VPN 與裝置管理」信任你的 Apple ID，然後開啟「設定」>「隱私權與安全性」>「開發者模式」。

注意：
- 用免費 Apple ID 安裝的 app **7 天後會失效**，需要重新安裝。
- 免費 Apple ID 的簽章可能不支援 HealthKit。如果按「授權存取」沒有反應或出現錯誤，代表需要付費開發者帳號；有付費帳號的話，建議直接用 **TestFlight** 測試。
- 這個 IPA 只能用來自己測試。正式上架一定要在 Xcode 用你的開發者帳號 Archive 並上傳。
