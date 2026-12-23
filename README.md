# Verse Feed

An offline, verse-by-verse Bible TikTok-esque feed for Android and iPhone
No accounts, ads, subscriptions, AI, or network access (the app requests no permissions). You can also remove the algorithm.
This is the alternative to BibleScroll that helps you to get back into your bible by appealing to *that* addiction. Frickin' BibleScroll. Fully vibe-coded, if you can forgive that.

**THIS IS NOT A REPLACEMENT FOR YOUR BIBLE, JUST A HEALTHY WAY TO GET BACK INTO IT.**

<img width="244.8" height="598.4" alt="Screenshot_20261124-003506_Verse Feed" src="https://github.com/user-attachments/assets/fca2d181-df01-40fb-a9aa-a0ecdd7ed838" /> <img width="244.8" height="598.4" alt="Screenshot_20261124-003503_Verse Feed" src="https://github.com/user-attachments/assets/53f01df6-570d-406f-aa7c-058da1ff33ec" /> <img width="244.8" height="598.4" alt="Screenshot_20261124-003459_Verse Feed" src="https://github.com/user-attachments/assets/630833cb-f3ea-460c-886c-7fb4a9c2f5dd" />





## Features
- **Bottom bar**: Just like tiktok
- **Today's verse in context**: See the daily verse(just a random one), scroll to see the context without losing your place
- **Read**: swipe up/down through the whole Bible one verse at a time; remembers where you stopped. 
- **Shuffle**: read with a tag-based algorithm/at random
- **Likes**: you can like verses and save them for later
- **Browse**: you can look stuff up
- **Streak**: see how long you spend on the app, which days, and how many days in a row
- **Footnotes**: Tyndale Open Study Notes, WEB footnotes, and BSB footnotes. All human written
- **Notes**: You can take notes
- **Progress Tracker**: Track your progress, down to the very book
- **Settings**: Dark/Light/Colorful(my fav) Mode, change translation, clear/remove algorithm
- **Translation**: WEB or BSB. (NIV ripoffs that are open source)
- Android 8.0+ (API 26), or iPhone with iOS 17+.

## Motion
- Like tiktok, designed by Claude

## Contact me on Discord for any problems or requested changes; my username is *meamdumy1*



## Anything down here is from Claude


## Install
Both files are on the [latest release](../../releases/latest): `VerseFeed.apk` for Android,
`VerseFeed.ipa` for iPhone.

### Android
1. On your phone, download `VerseFeed.apk` from the [latest release](../../releases/latest).
2. Open it, and allow "Install unknown apps" for your browser or file manager when asked.
3. Tap **Install**. Later versions install over it and keep your place and settings.

If you build it yourself, the APK lands in `dist/VerseFeed-<version>.apk`. Or, with USB debugging
on:

    adb install -r dist/VerseFeed-2.6.apk

### iPhone (iOS 17+)
Verse Feed isn't on the App Store, so you install the `.ipa` yourself ("sideloading") with your
own Apple ID. A free Apple ID works. You need a Windows PC or a Mac and a USB cable.
No computer? See [the next section](#iphone-without-a-computer-ios-27).

1. Download `VerseFeed.ipa` from the [latest release](../../releases/latest) to your computer.
2. Install [Plume Impactor](https://impactor.claration.dev/).
3. 3. Plug in your iPhone, unlock it, and tap **Trust** when it asks about this computer.
4. Open Plume Impactor. Pick your iPhone, drag `VerseFeed.ipa` into the window, type your Apple ID
   email, and click **Start**. Enter your Apple ID password, and the verification code if asked.
   Plume Impactor uses them to sign in to Apple and sign the app for your phone. Its privacy policy states that it does not collect your Apple ID. However, it does log your ip, device os, and Sideloadly version.  If it refuses to start, then restart it(make sure you stop the background process)
5. On the iPhone, turn on Developer Mode: **Settings > Privacy & Security > Developer Mode**,
   then restart and confirm. (The option appears after the first install attempt.)
6. Trust your Apple ID: **Settings > General > VPN & Device Management**, tap your Apple ID,
   then **Trust**.
7. Open Verse Feed from the home screen.

With a free Apple ID the app stops opening after **7 days**. Plug the phone in and run
Sideloadly again with the same `.ipa` to renew it; your place and settings are kept. A free
Apple ID can have up to 3 sideloaded apps at a time. A paid Apple Developer account signs it
for a year. [AltStore](https://altstore.io) works too, and can renew the app over Wi-Fi.

### iPhone, without a computer (iOS 27+)
From iOS 27 an iPhone can pair with itself, so it can install the `.ipa` on its own. This uses
[siboot](https://github.com/FrizzleM/siboot), a free, open-source tool that signs the app with your
Apple ID (a free one works). You need Wi-Fi.

1. From the App Store, install [a-Shell mini](https://apps.apple.com/app/id1543537943) and
   [WireGuard](https://apps.apple.com/app/id1441195209). Both are free.
2. In Safari, download [Loopback.conf](https://sideinstaller.net/loopback). In WireGuard, tap **+**,
   then **Create from file or archive**, pick that file, and turn **Loopback** on. It connects the
   iPhone to itself, so siboot can install apps on it.
3. Open a-Shell mini, paste this line, and press Return. Tap **Allow** if it asks for the local
   network.

       curl -fsSL https://raw.githubusercontent.com/FrizzleM/siboot/main/ashell/install.sh | sh

4. siboot opens a page. On its **Install** tab pick **Custom .ipa**, paste this link, and tap **Get**:

       https://github.com/meamdumy/verse-feed/releases/latest/download/VerseFeed.ipa

5. Tap **Install**, then **Start pairing**. A small floating window shows a 6-digit code. Open
   **Settings > Privacy & Security > Developer Mode**, scroll to the bottom, tap **Pair with
   siboot**, and enter your passcode and the code. If Developer Mode is off, turn it on there first;
   the iPhone restarts, so turn Loopback back on, type `siboot` in a-Shell mini, and carry on.
6. Go back to a-Shell mini and sign in with your Apple ID. Keep it open until the install finishes.
7. Trust your Apple ID: **Settings > General > VPN & Device Management**, tap your Apple ID, then
   **Trust**. Open Verse Feed from the home screen.

**Every 7 days** (with a free Apple ID), renew it: turn Loopback on, type `siboot` in a-Shell mini,
and refresh Verse Feed under **My apps**. To update to a new version, do steps 4 to 6 again. The
3-app limit applies here too.

**Before you sign in:** siboot isn't made by Verse Feed or Apple. Its author says your password goes
only to Apple and is never saved. You can use a second Apple ID if you'd rather not use your main one.
Only use the line above: copies from other sites could steal your password. Skip sites that offer
free "enterprise" certificates too; those belong to other companies, and apps signed with them stop
opening when Apple revokes them.

**On iOS 26 or older** the iPhone can't pair with itself, so you need a computer at least once (use
the steps above this section). With no computer at all, use the web version: open
[meamdumy.github.io/verse-feed](https://meamdumy.github.io/verse-feed/) in Safari, tap **Share**, then
**Add to Home Screen**. It needs internet to open.

## Gestures
- **Swipe up or down** in a feed for the next or last verse.
- **Swipe left or right** to move between Home, Read, Shuffle and Go to. The screens follow your
  finger, and letting go early puts you back.
- **Double-tap** a verse to save it.
- **Saved verses:** swipe right to go back (to the list, then Home).
- **iPhone:** swiping in from the left edge also goes back from chapters and verses. On Android, the
  phone's own back gesture does that.

## Streak and progress
- **Streak:** the flame beside the settings gear counts the days in a row you've opened the app. Tap
  it for a calendar of every day you opened it, with your current and longest streak. Tap a day for
  the verses you read that day, how far through the Bible you were by then, and your time in the app.
- **Time in the app** is worked out from when the app opens and closes: each stretch is added to that
  day's total and then forgotten, so only the daily totals are kept.
- **Progress:** the bar under Continue reading shows how much of the Bible you've read. A verse
  counts once it's on screen in any feed. Tap it to see each book. Both translations share it.
- **Clear progress** in settings starts the reading count over. The streak, daily times and saved verses stay.
- Everything stays on your device, like the rest of the app.

## Notes on a verse
- **The info button** (next to each verse's heart and Share) opens notes on the verse inside its box,
  below a line: the translation's own footnotes (WEB or BSB), then the
  [Tyndale Open Study Notes](https://tyndaleopenresources.com). Each part is headed by where it comes
  from. Tap the button again to close them (Back works too on Android and the web).
- Past six lines the notes scroll like a page, fading out at the bottom while there's more. A swipe on
  them scrolls them; a swipe anywhere else goes to the next verse.
- **Verses mentioned in the notes are links**: tap one to read it in Read.
- A verse without a note of its own shows the note on its passage (John 11:35 shows the one on
  11:1–57). The notes work offline; they add about 2 MB to the apps.
- How the notes file is made, and what was changed: [notes/README.md](notes/README.md).

## How the algorithm works
Shuffle learns from the verses you like. It all happens on your device: no account, nothing sent
anywhere, and no AI running in the app.

**Tags.** Every verse has at least 3 tags (usually 3 to 6): what it's about, who is speaking, and Old
or New Testament. John 3:16, for example, is *God's Love*, *Eternal Life*, *Jesus* and
*New Testament*. Both translations share the same tags,
and the full list is in [`tags/verse-tags.csv`](tags/verse-tags.csv). It's a fixed list, made ahead
of time from an outline of every chapter (written by Claude) and the words of each verse, so some
tags won't be perfect. [`tags/README.md`](tags/README.md) says how.

**Points.** Liking a verse gives one point to each of its tags. Un-liking it takes them back.

- **Under 20 points** (about 4 to 6 likes), Shuffle is completely random.
- **From 20 points on**, it leans towards the tags you have the most points in.
- **At most 150 points count.** When a new like would go over that, the likes you made longest ago
  drop out, so your feed keeps changing with you.

**Picking a verse.** Shuffle takes one of your likes that still counts and looks for verses with
similar tags. The closest matches come up most, but not only the perfect ones. It also watches what
it showed lately: tags that fell behind their points come up more, and ones that got ahead come up
less, so the tags with the most points show the most.

- **Every fifth verse is random**, so it notices when your interests change.
- **No verse comes up twice within 20 verses.**
- Verses you've already saved, verses it showed recently, and books you just saw come up less often.
- When you like something, the verses ahead are picked again. The ones you've already seen stay put,
  so swiping back still works.

**Turning it off.** Settings has an On/Off switch (Off is completely random) and **Clear
algorithm**, which makes it start over from your next likes. Neither one touches your saved verses.

## Build

### Android
Needs the Android SDK (build-tools + a platform) and a JDK 17+ (`JAVA_HOME`). No Gradle.

    powershell -ExecutionPolicy Bypass -File build.ps1 -VersionName 2.7 -VersionCode 18

The first build creates `signing/release.jks` (password in `signing/keystore-password.txt`).
Keep that folder, and keep it private (it is git-ignored): updates must be signed with the same
key, or Android will refuse to install them over the existing app. A fresh clone has no key, so
its first build makes a new one; its APKs can't update an install signed with a different key.
Raise `-VersionCode` for each update.

For the Play Store, add `-Bundletool <path to bundletool-all-*.jar>` (from
[bundletool's releases](https://github.com/google/bundletool/releases)): the build then also makes
`dist/VerseFeed-<version>.aab`, an Android App Bundle signed with the same key (your upload key on Play).
On Play the app is `com.meamdumy.versefeed` (`-BundleId` changes it); the APK stays `com.versefeed`, so
copies installed from GitHub keep updating. The two are separate apps: they can sit side by side, and
they don't share saved verses or progress (Export and Import in Saved move likes between them).

### iPhone
The iOS app is a native SwiftUI version in `ios/`, with its Xcode project described by
`ios/project.yml` ([XcodeGen](https://github.com/yonaskolb/XcodeGen)). It reads the same
`assets/*.txt` texts as the Android app.

- **No Mac:** every push that touches `ios/` runs the **iOS build** workflow on GitHub's macOS
  runners (`.github/workflows/ios.yml`). The unsigned `.ipa` is in the run's `VerseFeed-ipa`
  artifact. You can also start it by hand from the Actions tab.
- **On a Mac** with Xcode 16+:

      brew install xcodegen
      cd ios && xcodegen generate && open VerseFeed.xcodeproj

  Pick your team under Signing & Capabilities to run it on your own iPhone.

## Layout
- `src/com/versefeed/Bible.java`: loads a translation and handles lookups and verse-text search.
- `src/com/versefeed/RefSearch.java`: turns typed references ("jn 3:16") into results.
- `src/com/versefeed/VersePager.java`: the full-screen vertical swipe pager.
- `src/com/versefeed/SwipeFrame.java`: spots sideways swipes between the tabs.
- `src/com/versefeed/PullScroll.java`: the home page's swipe-past-the-bottom gesture.
- `src/com/versefeed/Paginator.java`: splits long verses into 6-line pages.
- `src/com/versefeed/WordReveal.java`: the word-by-word fade-in.
- `src/com/versefeed/FeedBackground.java`: the gradients and blurred bubbles behind every screen.
- `src/com/versefeed/Likes.java`: the saved verses, with export and import (the same file on every platform).
- `src/com/versefeed/Progress.java`, `MonthView.java`, `Meter.java`: the streak, the verses read, the calendar and the bars
  (iPhone: `Tracker.swift` and `StatsScreens.swift`).
- `src/com/versefeed/Algorithm.java`, `ShuffleFeed.java`, `Tags.java`: what Shuffle shows. Each like gives its verse's tags
  a point; from 20 points on, Shuffle leans towards the tags with the most (the newest 150 points count),
  and every fifth verse stays random.
- `src/com/versefeed/Notes.java`, `NotesScroll.java`: the notes behind the info button, and their scrolling
  area (iPhone: `Notes.swift`).
- `src/com/versefeed/HeartDrawable.java`, `BlurBar.java`: the heart, and the frosted bottom bar.
- `src/com/versefeed/MainActivity.java`: home, feed, browse and search screens, transitions.
- `ios/VerseFeed/`: the iPhone app (SwiftUI). `Swipe.swift` and `Strip.swift` are swiping between tabs, `Feed.swift` is the swipe pager (a port of
  `VersePager`), `AppState.swift` holds navigation and settings, `Background.swift` the
  backdrops, and `Bible.swift`, `RefSearch.swift`, `Paginator.swift` and `Likes.swift` match their
  Java counterparts.
- `web/`: the browser trial. `node web/serve.mjs` previews it, `node web/build.mjs` builds it.
- `tags/`: what every verse is about (messages, speakers, testament), and how the tags were made.
- `assets/web.txt`: WEB text from eBible.org (`engwebp_vpl`), unmodified; see `assets/web_about.htm`.
- `assets/bsb.txt`: BSB text from eBible.org (`engbsb_vpl`); see `assets/bsb_about.htm`. Two
  conversion artifacts were tidied: 29 stray spaces left before punctuation where footnote
  markers had been removed, and a missing space in `EPH 3:14`.
- `assets/notes.txt`: the notes on each verse, made by `notes/make-notes.mjs` (see `notes/README.md`).

## License
The app's code is under the [MIT License](LICENSE). The Home, Read, Search and Settings icons are
Material Icons by Google (Apache License 2.0).

The study notes are adapted from Tyndale Open Study Notes. The original work by Tyndale House
Publishers is available for free at http://www.tyndaleopenresources.com. They are © 2022 Tyndale
House Publishers and, as changed here, stay under the
[CC BY-SA 4.0 license](https://creativecommons.org/licenses/by-sa/4.0/) (the `T` lines of
`assets/notes.txt`); the changes are listed in [notes/README.md](notes/README.md).

## Text
Both translations are in the public domain. "World English Bible" is a trademark of eBible.org;
the WEB text is included unchanged, as their terms ask. The Berean Standard Bible is published
by BSB Publishing, LLC and was dedicated to the public domain in 2023.
