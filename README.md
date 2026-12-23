# Paiseva Milk — iOS app (SwiftUI)

Paiseva Android madhle **Milk Tracking** aata native iOS app madhe:
SwiftUI + SwiftData, iOS 17+, app nav **Paiseva Milk**,
bundle id `com.pradeeptarpe.paisevamilk`, version 1.0.

> **Mahatvache, khare sangto:** Ha code Linux machine var lihila ahe.
> Ithe Xcode / Swift compiler naslyamule app **compile karun kinva
> iPhone var test karun pahila NAHI**. Pahila khara build khalchya
> GitHub Actions margane hoil; tithe compile error aala tar to fix
> karava lagel. Mac nasla tari chalel — khali don no-Mac marg ahet.

> Note: GitHub macOS runner kadhi kadhi capacity mule job ghet nahi
> ("job was not acquired by Runner"). Asha veli Actions tab madhun
> **Re-run jobs** kara, kinva navin commit push kara — build parat suru hoil.
> Build run #4, #5, #6, #7 ani #8 (23-12-2026) yach capacity karanamule
> fail zale; code compile paryant pohochlach nahi, mhanun ha navin
> commit build parat suru karnyasathi ahe.

---

## Marg A (Free, Mac nako): GitHub Actions build + Windows varun install

He **shifaras kelela pahila marg** ahe. Kharcha 0, fakt 7 divsani
refresh karava lagto.

1. **GitHub repo banav:** github.com var free account karun navin
   repository banav. Ya zip madhle sagle files repo chya root madhe
   tak (`.github` folder sahit — to laplela folder ahe, visru nako).
   - **Public repo:** macOS build minutes free astat.
   - **Private repo:** macOS minutes paid astat (free quota lavkar
     sampato, macOS minute 10x count hoto).
   - Lakshat thev: public repo madhe code saglyana disto. Ya code
     madhe password/secret kahich nahi, tari nirnay tuza.
2. **Build run kar:** Repo -> **Actions** tab -> **iOS Build
   (unsigned IPA)** -> **Run workflow**. Sadharan 5-15 minute lagtat.
3. **IPA download kar:** Build sampalyavar tya run chya khali
   **Artifacts** madhe `PaisevaMilk-unsigned-ipa` milel. Tyat
   `PaisevaMilk-unsigned.ipa` asel. Windows var download kar.
4. **Windows varun iPhone var install kar** (free Apple ID ne sign
   hoto): **AltStore** (AltServer Windows var), **SideStore**, kinva
   **Sideloadly** — ya paiki ek vaprun IPA install kar.
   - iPhone ani Windows laptop ekach Wi-Fi var / cable ne jodlele
     thev (tool nusar).
   - iPhone var: Settings -> General -> VPN & Device Management
     madhe tuza Apple ID **Trust** karava lagel.
5. **7 divsacha niyam:** Free Apple ID ne sign kelela app **7
   divsani expire** hoto. Mag AltStore/Sideloadly ne parat refresh /
   reinstall karava lagto (data sahasa rahato, tari aadhi backup
   export karun thev). Free Apple ID var ekach veli **3 sideloaded
   apps** chi maryada ahe.

> ⚠️ **Suraksha:** Apple ID cha password fakt official AltServer /
> Sideloadly / SideStore tool madhech tak. **Kunalach password
> sangu nako, chat madhe pan nako.** App-specific password vaprayla
> milel tar to ajun changla.

## Marg B (Paid, proper): Apple Developer + TestFlight, Mac nako

- **Apple Developer Program: sadharan $99/varsh.**
- Mag cloud build (GitHub Actions) madhun signed build **TestFlight**
  var takta yeil, titheun iPhone var install — 7 divsacha refresh
  nahi, 3-app maryada nahi.
- Pudhe **App Store** var pan takta yeil (Apple review lagel).
- Ya margat signing certificate / provisioning profile chi setup
  vegli karavi lagel; ya zip madhe ti ajun nahi.

## Marg C: Kadhi Mac milala tar (Xcode)

1. Mac var Xcode (App Store madhun, free) install kar.
2. `PaisevaMilk.xcodeproj` double-click karun ughad.
3. Project -> target **PaisevaMilk** -> **Signing & Capabilities**
   -> Team madhe tuza Apple ID nivad (free Apple ID pan chalto,
   7 divas signing).
4. iPhone cable ne jod, var device nivad, **Run (▶)** dab.

---

## App madhe kay ahe

- **Tracker:** supplier nivad, ya mahinyache litre/bill, outstanding,
  previous due, current due, last 7 days, "Aajchi entry", Payment.
- **History:** mahina pudhe-mage, tya mahinyachya entries ani total,
  entry edit/delete.
- **Suppliers:** add/edit/delete — nav, phone, notes, morning/evening
  delivery on-off, default quantity, vegle morning/evening rates,
  payment frequency/method, default supplier, active/inactive,
  vacation mode (start/end date), daily reminder vel.
- **Reports:** mahinyache morning/evening/extra litre ani amount
  (simple bars), Received / Not received / Pending session counts,
  ya mahinyat payment, outstanding, previous/current due.
- **Payments:** add (amount > 0 ani outstanding peksha jast nahi),
  list, delete; date, amount, mode, note.
- **Rojchi entry:** ek supplier + ek date = ekach entry (duplicate
  nahi, parat save kela tar update hoto). Morning/evening/extra
  quantity + rate, note, pratyek session cha status:
  **Pending / Received / Not received**. Supplier che default
  quantity/rate aadhi bharlele yetat.
- **Vacation:** tya divsat Tracker/entry madhe "paused" disto.
- **Reminder:** supplier nusar roj tharlelya velet local notification
  (permission iPhone vicharel; edit/delete var reminder badalto/
  band hoto).
- **Backup:** Suppliers screen madhe **JSON backup export/import**
  ani **entries CSV export**. Import madhe same supplier/entry/
  payment update hoto, duplicate banat nahi.
- Paiseva cha nilya/hirvya rangacha theme, toch logo icon.

## Bill cha niyam (Android sarkhach, exact)

- Fakt **Received** session bill madhe count hoto.
  Pending / Not received cha paisa count hot nahi.
- **Extra milk:** morning kinva evening paiki ek tari Received asel
  tar purn extra quantity x extra rate count hoto.
- Amount paise paryant (2 decimal) round hoto.
- **Outstanding** = ekun Received bill − ekun payment (0 peksha
  kami nahi).
- **Previous due / current due:** payment aadhi previous due la
  adjust hoto, mag current mahinyala.

## Kay ajun NAHI / maryada

- **Android Paiseva cha junya backup cha import ajun nahi.** Ya app
  cha swatacha JSON backup import/export ahe; Android data halavaycha
  asel tar tyacha format vegla check karun import banavava lagel.
- App **compile/test kelela nahi** (var sangitle tase). Pahila
  GitHub Actions build hech pahile khare test asel.
- `Tests/BillingTests.swift` madhe billing che unit tests ahet,
  pan te **Xcode project madhe wired NAHI**. Xcode madhe Unit
  Testing Bundle target banvun ti file takli tar chaltat.
- iCloud sync, Google/Firebase login, ads — ya version madhe nahi.
  Data fakt iPhone var (SwiftData) rahato, mhanun **JSON backup
  veloveli export karun thev**, visheshata 7-divas refresh aadhi.

## Project structure

```
PaisevaMilk/
  PaisevaMilk.xcodeproj/     Xcode project (scheme: PaisevaMilk)
  PaisevaMilk/
    PaisevaMilkApp.swift     App entry
    Models.swift             Supplier / Entry / Payment (SwiftData)
    Billing.swift            Bill, outstanding, due split niyam
    Formatting.swift         ₹ / litre format, theme, cards
    NotificationManager.swift  Daily reminders
    Backup.swift             JSON backup + CSV export
    Views/                   Tracker, History, Suppliers,
                             Reports, Payments, editors
    Assets.xcassets/         App icon (Paiseva logo, 1024x1024)
  Tests/BillingTests.swift   Unit tests (ajun wired nahi)
  .github/workflows/ios-build.yml  Cloud build (unsigned IPA)
  README.md                  Hi file
```
