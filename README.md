# Lectrical Learn

A multiple-choice learning app: written and published on Windows, studied on Android.

See [AGENTS.md](AGENTS.md) for the layout and commands. A full README comes at the end of the v1 build.

## Signing key

Every Android build is signed with one upload key, so updates install over the
existing app without wiping its data. Create it once (you choose the password):

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.lectrical"
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\.lectrical\upload-keystore.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git-ignored):

```
storeFile=C:/Users/<you>/.lectrical/upload-keystore.jks
storePassword=<password>
keyAlias=upload
keyPassword=<password>
```

**Back up the `.jks` file and its password.** Without them, updating the app means
uninstalling it first, which deletes your progress.
