# The Android file for Google Play, made on GitHub (S1-E16-86)

The job **Android file for Google Play** (`.github/workflows/android-release.yml`) builds the app in the
cloud, signs it with the upload key and keeps it, locked with a password, for one day. Nobody needs a
computer with the code. Google then signs the app with its own key (Play App Signing), so the upload key
can be replaced if it is ever lost.

This page holds names only. The key and the passwords live in the password manager and on GitHub, never in
the repository, an issue, a pull request or a chat.

## 1. Rules (Sam, 2 January 2027)

- Started by hand, only on main. Never by a pull request, a push or a timer.
- Only Robert approves, himself, on github.com. No agent approves a build or changes the environment.
- The key stands only in the environment `google-play`, never in the secrets of the whole repository.
- The signed file is never kept unlocked. The repository is public, and everybody who is signed in to
  GitHub can download what a job keeps.
- If anything looks wrong, take the key away first (section 5) and look afterwards.

## 2. Set up once, by Robert

Keep this order: the key, the four rules, and only then the secrets. Don't start the job before the four
rules are there: GitHub makes a missing environment by itself, without any rule.

**First, the key.** On a Mac, in Terminal. Each command asks for a password; use the same new one each time
and keep it in the password manager.

```
openssl req -x509 -newkey rsa:4096 -sha256 -days 10000 -subj "/CN=upload" -keyout upload.key -out upload.crt
openssl pkcs12 -export -name upload -inkey upload.key -in upload.crt -out upload.p12
base64 -i upload.p12 | pbcopy
```

The last command copies the key as text, for the first line of the table below. Keep `upload.p12` in the
password manager too, then delete the three files. **After you have pasted the key on GitHub, copy any
other word**, so the key leaves the clipboard. These commands are not tried on a Mac yet.

**Then the four rules.** On GitHub: Settings, Environments, New environment, with the name `google-play`:

| Setting | Value |
| --- | --- |
| Required reviewers | Robert, nobody else |
| Prevent self-review | Off, or Robert can't approve a build started with his own account |
| Allow administrators to bypass | Off |
| Deployment branches and tags | Selected, only `main` |

**After the rules, the secrets.** Environment secrets, in the same place:

| Name | What it is |
| --- | --- |
| `GOOGLE_UPLOAD_KEY` | The key as text, from the last command above |
| `GOOGLE_UPLOAD_KEY_PASSWORD` | The password of the key |
| `ANDROID_FILE_PASSWORD` | A new password of 20 characters or more, made by the password manager. It locks the finished file |

**Last, two public values.** Settings, Secrets and variables, Actions, Variables: `GHEMOTOC_DATABASE_URL`
and `GHEMOTOC_DATABASE_PUBLIC_KEY`. Copy them only from Cloudflare (`VITE_SUPABASE_URL` and
`VITE_SUPABASE_ANON_KEY`), never from Supabase: the website already sends these two to every browser, and
GitHub shows them in the public log. If a secret key was ever put there, tell Quinn and Sam at once, because
that key must be replaced. The job also stops when it finds one.

**Later, for notifications (S1-E16-42b), four more public values** in the same place:
`GHEMOTOC_FIREBASE_PROJECT_ID`, `GHEMOTOC_FIREBASE_APP_ID`, `GHEMOTOC_FIREBASE_API_KEY` and
`GHEMOTOC_FIREBASE_SENDER_ID`, from the Android app in the Firebase project's settings. Limit that key to
the app's ID and a signing fingerprint first, because every copy of the app carries it. Take the fingerprint of
Google's app signing key (Play Console, App signing), not of our upload key: Google signs the app again, so
with only ours the notifications would fail on phones that get the app from the store. Limit it to two services
too, Firebase Installations API and FCM Registration API, and never the Generative Language API. Without all four values
the app is made without notifications. Never put the service account's file here: it belongs to the server.

## 3. Make a file

1. Actions, Android file for Google Play, Run workflow. Branch `main`, and the version people will see, such
   as `1.0.0`. The number that Google counts by goes up by itself.
2. The first job takes up to half an hour. Then GitHub waits for Robert: Review deployments, `google-play`,
   Approve and deploy. Only approve a run that you expected.
3. At the foot of the run, download `ghemotoc-android-locked` within a day and open the zip file.
4. Unlock it in Terminal, in the folder of the download. It asks for `ANDROID_FILE_PASSWORD`:

```
openssl enc -d -aes-256-cbc -md sha256 -pbkdf2 -iter 600000 -in ghemotoc-android.aab.locked -out ghemotoc-android.aab
```

5. To be sure that it is the right file, `shasum -a 256 ghemotoc-android.aab` must give the checksum that
   stands in the step "Sign and lock".
6. In Play Console, upload `ghemotoc-android.aab` to internal testing, with Play App Signing on.

## 4. When it stops

| What it says | What to do |
| --- | --- |
| Set the variables GHEMOTOC_DATABASE_URL … | The two public values of section 2 are missing |
| … holds a secret key | Delete the variable and tell Quinn and Sam at once |
| The setting … is missing | That secret isn't in the environment `google-play` |
| FILE_PASSWORD needs at least 20 characters | Choose a longer `ANDROID_FILE_PASSWORD` |
| keystore password was incorrect | The key and its password don't belong together |
| Google says the version code was used | Run the job again: each new run has a higher number |

## 5. Change the key

Delete the secret `GOOGLE_UPLOAD_KEY` first; from then on nothing can be signed. In Play Console, ask for
an upload key reset, make a new key as in section 2 and give Google its certificate (`upload.crt`).
