# Koto Pabi (কত পাবি): Same Sheet

ট্যুরের খরচ সবার মধ্যে সমান ভাগ করুন, এক চাপে দেখুন কে কত পাবে আর কে কত দেবে।
Split tour costs equally with friends and see who owes whom in one tap.

**লাইভ লিঙ্ক / Live: https://koto-pabi.vercel.app**

**Android অ্যাপ / Android app: [SameSheet.apk](https://github.com/Binoy2003/koto_pabi/raw/main/app/SameSheet.apk)** (30 MB)

<p>
  <img src="docs/home.png" width="240" alt="Home screen: members and expense form">
  <img src="docs/result.png" width="240" alt="Result: who paid more and who paid less">
  <img src="docs/result-end.png" width="240" alt="Who pays whom, with copy and PDF buttons">
</p>

[বাংলা](#বাংলা) | [English](#english)

---

## বাংলা

### কেন
বন্ধুরা মিলে ট্যুরে গেলে একেকজন একেক জায়গায় টাকা দেয়। শেষে হিসাব মেলাতে গিয়ে ঝামেলা বাধে। Same Sheet সব খরচ এক শিটে রাখে আর হিসাবটা নিজেই করে দেয়।

### যা যা করা যায়
- ট্যুরের নাম দেওয়া, বন্ধুদের যোগ করা বা বাদ দেওয়া
- কে, কত টাকা, কিসের জন্য দিয়েছে লেখা; পরে ঠিক করা, মোছা বা ফিরিয়ে আনা
- বাংলা ও ইংরেজি দুই রকম সংখ্যায় টাকা লেখা
- **হিসাব করুন** চাপলে মোট খরচ, জনপ্রতি ভাগ, কে কত পাবে (−) বা দেবে (+), আর কে কাকে কত দেবে
- হিসাব টেক্সট হিসেবে কপি করা, অথবা রঙিন PDF নোটিশ নামানো ও শেয়ার করা

### হিসাব কীভাবে হয়
মোট খরচ সবার মধ্যে সমান ভাগ হয়। যেমন চারজন ২০, ১০, ৫ আর ১০০ টাকা দিলে:

| | দিয়েছে | জনপ্রতি ভাগ | ফল |
| --- | --- | --- | --- |
| ১ম জন | ৳২০ | ৳৩৩.৭৫ | +৳১৩.৭৫ দেবে |
| ২য় জন | ৳১০ | ৳৩৩.৭৫ | +৳২৩.৭৫ দেবে |
| ৩য় জন | ৳৫ | ৳৩৩.৭৫ | +৳২৮.৭৫ দেবে |
| ৪র্থ জন | ৳১০০ | ৳৩৩.৭৫ | −৳৬৬.২৫ পাবে |

### ফোনে ইনস্টল (Android 7 বা নতুন)
1. উপরের APK ফাইলটা ফোনে নামিয়ে খুলুন।
2. অজানা অ্যাপ ইনস্টলের অনুমতি চাইলে দিন। অ্যাপটা Play Store-এর নয়, তাই Play Protect সতর্ক করতে পারে।

### তথ্য কোথায় থাকে
শুধু আপনার ব্রাউজার বা ফোনে। কোনো সার্ভারে যায় না, তাই একজনের হিসাব অন্যের ফোনে নিজে থেকে দেখা যায় না। অ্যাপ বা ব্রাউজারের তথ্য মুছলে হিসাবও মুছে যায়।

### নিজে চালাতে
ওয়েবসাইট (Node.js 20 বা নতুন, আর কিছু লাগে না):

```sh
cd web
npm start      # http://localhost:4321
npm test
```

অ্যাপ (Flutter 3.41 বা নতুন ও Android SDK):

```sh
cd app
flutter pub get
flutter test
flutter build apk --release
```

---

## English

### Why
On a group tour everyone pays for something, and settling up at the end is a mess. Same Sheet keeps every expense on one sheet and does the maths.

### Features
- Name the tour, add or remove friends
- Record who paid, how much and what for; edit, delete or undo later
- Type amounts in Bangla or English digits
- **হিসাব করুন** (Calculate) shows the total, the share per person, who gets money back (−) or still owes (+), and who should pay whom
- Copy the result as text, or download and share it as a colourful PDF notice

The interface is in Bangla.

### How it works
The total is split equally between all members. Money is counted in whole poisha, so nothing is lost to rounding, and a group of *n* people settles up in at most *n* − 1 payments. If four friends pay 20, 10, 5 and 100 taka, each share is ৳33.75: the first three owe ৳13.75, ৳23.75 and ৳28.75, and the fourth gets back ৳66.25.

### Install on a phone (Android 7 or newer)
1. Download the APK above on the phone and open it.
2. Allow installing unknown apps if asked. The app is not from the Play Store, so Play Protect may show a warning.

### Your data
It stays in your browser or on your phone. Nothing is sent to a server, so a sheet does not appear on a friend's phone by itself. Clearing the app or browser data deletes it.

### Run it yourself
Website (Node.js 20 or newer, no dependencies):

```sh
cd web
npm start      # http://localhost:4321
npm test
```

App (Flutter 3.41 or newer and the Android SDK):

```sh
cd app
flutter pub get
flutter test
flutter build apk --release
```

---

## ফোল্ডার / Folders

| | |
| --- | --- |
| `web/` | ওয়েবসাইট: HTML, CSS, JavaScript / Website |
| `app/` | Android অ্যাপ: Flutter, Dart, Kotlin / Android app |
| `docs/` | স্ক্রিনশট / Screenshots |
| `vercel.json` | হোস্টিং সেটিংস / Hosting settings |

ফন্ট / Font: [Anek Bangla](https://github.com/EkType/Anek), SIL Open Font License 1.1.
