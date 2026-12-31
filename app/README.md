# Same Sheet (Android)

ট্যুরের খরচ সমান ভাগ করার অ্যাপ। Flutter/Dart, সঙ্গে PDF সেভ করার জন্য একটু Kotlin। ইন্টারনেট লাগে না, তথ্য শুধু ফোনেই থাকে।

- নতুন APK বানাতে: `powershell -ExecutionPolicy Bypass -File build-apk.ps1` (ফল: `SameSheet.apk`)
- টেস্ট: `flutter test`
- একই কম্পিউটারে বানানো APK পুরোনোটার উপরে ইনস্টল হয়, তথ্য থাকে। সই হয় এই কম্পিউটারের `~/.android/debug.keystore` দিয়ে।

| ফাইল | কাজ |
| --- | --- |
| `lib/calc.dart` | ভাগ ও লেনদেনের হিসাব |
| `lib/store.dart` | তথ্য রাখা ও সেভ করা |
| `lib/home_page.dart`, `lib/result_page.dart` | দুটো স্ক্রিন |
| `lib/notice_pdf.dart` | PDF নোটিশ |
| `lib/widgets.dart` | বক্স, বাটন, পেছনের দৃশ্য |
