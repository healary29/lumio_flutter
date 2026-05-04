# Lumio — Flutter (Dart) App

Same features as the Lumio web app, powered by the same Supabase backend.

---

## 📁 Folder Structure

```
lumio_flutter/
├── lib/
│   ├── main.dart                   ← Entry point, auth gate, navigation
│   ├── supabase_config.dart        ← Supabase client
│   ├── theme.dart                  ← Colors & theme
│   ├── utils.dart                  ← timeAgo, initials helpers
│   ├── widgets/
│   │   └── lumio_avatar.dart       ← Reusable avatar widget
│   └── screens/
│       ├── auth_screen.dart        ← Login & signup
│       ├── feed_screen.dart        ← Home feed, post/video creation, likes, comments
│       ├── search_screen.dart      ← Search & follow users
│       ├── reels_screen.dart       ← TikTok-style vertical video feed
│       ├── messages_screen.dart    ← Conversations list
│       ├── chat_screen.dart        ← Real-time 1-on-1 chat
│       ├── notifications_screen.dart ← Likes, comments, follows
│       ├── profile_screen.dart     ← Own & other users' profiles
│       └── settings_screen.dart    ← Edit profile, avatar, password, logout
├── android/
│   └── app/src/main/
│       └── AndroidManifest.xml    ← Permissions
├── pubspec.yaml                    ← Dependencies
└── README.md
```

---

## 🚀 How to Run (from your phone using GitHub Codespaces)

### Step 1 — Upload code to GitHub
Push the `lumio_flutter` folder to your GitHub repo.

### Step 2 — Open GitHub Codespaces
1. Go to **github.com** → your repo
2. Click the green **Code** button → **Codespaces** tab → **New codespace**
3. Wait for it to load (free tier = 60 hrs/month)

### Step 3 — Install Flutter in Codespaces
Run these commands in the terminal:

```bash
# Install Flutter
git clone https://github.com/flutter/flutter.git -b stable ~/flutter
echo 'export PATH="$PATH:$HOME/flutter/bin"' >> ~/.bashrc
source ~/.bashrc

# Verify
flutter --version
```

### Step 4 — Get dependencies
```bash
cd lumio_flutter
flutter pub get
```

### Step 5 — Build Android APK
```bash
flutter build apk --release
```

The APK will be at:
```
build/app/outputs/flutter-apk/app-release.apk
```

Download it from Codespaces → install on your Android phone!

---

## ⚡ Faster Option — FlutLab (no setup needed)

1. Go to **flutlab.io** in your phone browser
2. Create a free account
3. Create a new project → upload the files
4. Click **Build APK** — download and install

---

## ✅ Features

| Feature | ✓ |
|---|---|
| Sign up / Log in with validation | ✓ |
| Password strength meter | ✓ |
| Home feed with posts & videos | ✓ |
| Photo & video uploads | ✓ |
| Likes & comments | ✓ |
| Follow / Unfollow users | ✓ |
| Search users | ✓ |
| Reels (TikTok-style vertical video) | ✓ |
| Direct messages with real-time updates | ✓ |
| Notifications (likes, comments, follows) | ✓ |
| Profile pages (own & others) | ✓ |
| Edit profile & change avatar | ✓ |
| Change password | ✓ |
| Log out / Delete account | ✓ |

---

## 🔑 Supabase

Same project as the web app:
- **URL:** `https://tuvfjfvqhggpiysuknfp.supabase.co`
- **Tables:** `profiles`, `posts`, `videos`, `likes`, `comments`, `video_likes`, `video_comments`, `follows`, `messages`, `notifications`
- **Storage buckets:** `posts`, `videos`, `avatars`
