# CI/CD for a Flutter app — from zero to Google Play

A step-by-step guide for setting up the same pipeline this project uses: you
push to one branch, GitHub runs the tests, builds a signed release, and uploads
it to Google Play. No one touches a laptop to ship.

Written for someone who already has an app live on the store and builds it by
hand today.
/
**What you need before you start**

- The app already published once on Google Play, by hand. The first upload
  **cannot** be automated — Google requires it.
- The keystore you signed that first release with. If you lost it, read
  "Lost your keystore" at the end before anything else.
- A GitHub repository for the code (private is fine).
- Owner or Admin access to the app in Google Play Console.

Read the whole guide once before doing anything. Some steps are hard to undo.

---

## Part 1 — How the pipeline works

One file describes everything: `.github/workflows/deploy.yml`. It runs on
GitHub's machines, not yours.

```
you push to the release branch
        │
        ├─ Job 1: unit tests ──────────── fail → stop. Nothing is built.
        │
        └─ Job 2: build and deploy  (only if job 1 passed)
                  write .env from secrets
                  decode the keystore
                  build a signed .aab
                  upload to Play, internal track
```

Two jobs, not one, and the second `needs` the first. One failing test stops the
release: nothing is built, nothing is signed, nothing reaches Google.

---

## Part 2 — Choose your branches

Decide which branch is the release branch. Here it is `dev_new`: every push to
it goes to the internal track of Play.

A layout that works:

| Branch | What it is | Does it deploy? |
| --- | --- | --- |
| `dev_new` (or `main`) | the one that ships | yes, on every push |
| `ticket/<name>` | one task, one branch | no |
| `production` | what is live for users | no — promoted in Play, not built |

Work on a ticket branch, open a pull request into the release branch, merge.
The merge is the push that deploys.

> Pick the name now and keep it. It appears in the workflow file and in the
> secret-scan file, and changing it later means editing both.

---

## Part 3 — Get the Google Cloud key that uploads to Play

This is the part people get wrong, so every click is written out.

**What you are making.** A *service account*: a robot Google account that
belongs to no person. It gets a key file, and that key lets GitHub upload to
your app. Two systems are involved and both must agree:

```
Google Cloud Console  →  creates the robot and its key file
Google Play Console   →  says this robot may upload to this app
```

Doing only one of the two is the single most common mistake. The key works, and
Play answers "the caller does not have permission".

---

### 3.1 — Open the API access page in Play

1. Go to <https://play.google.com/console> and pick your developer account.
2. Left sidebar, scroll to the bottom → **Setup** → **API access**.
   - If you do not see **Setup**, you are inside one app. Click the account
     name at the top to leave the app and go to the account level.
3. You may be asked to accept the API terms of service. Accept.

You now see **Linked Google Cloud project**.

- **If a project is already linked** — note its name. You will work in that
  project in step 3.3. Go to 3.2.
- **If nothing is linked** — you get two choices:
  - *Create a new Google Cloud project* — choose this if you are unsure. It is
    free and keeps the robot separate from everything else.
  - *Link an existing project* — only if you already have one and you are an
    Owner of it.

  Click, confirm, wait for the page to refresh.

> **Only one Cloud project can be linked to a Play account.** If someone
> already linked one, use it. Do not create a second and wonder why the robot
> is not listed.

---

### 3.2 — Turn on the API

The robot talks to Play through the *Google Play Android Developer API*. It
must be enabled in the linked project.

1. Still on **API access**, look for a line saying the API is enabled. Newer
   consoles enable it for you when the project is linked.
2. If it is not enabled, or you want to be sure, open:

   ```
   https://console.cloud.google.com/apis/library/androidpublisher.googleapis.com
   ```

3. At the top of that page, check the **project selector** says the linked
   project. If not, click it and pick the right one.
4. The page shows **Google Play Android Developer API**.
   - Button says **Enable** → click it, wait.
   - Button says **Manage** → it is already on. Nothing to do.

---

### 3.3 — Create the service account in Google Cloud

1. Open <https://console.cloud.google.com>.
2. **Check the project selector at the top.** It must show the project linked
   in 3.1. This is where people lose an hour: a robot made in the wrong project
   never appears in Play.
3. Left menu (☰) → **IAM & Admin** → **Service Accounts**.
   Or go straight to:

   ```
   https://console.cloud.google.com/iam-admin/serviceaccounts
   ```

4. Click **+ CREATE SERVICE ACCOUNT** at the top.
5. **Step 1 — Service account details**
   - *Service account name*: `play-publisher`
   - *Service account ID* fills itself in. Leave it.
   - *Description*: `Uploads release builds from GitHub Actions` — optional,
     but you will thank yourself in a year.
   - Click **CREATE AND CONTINUE**.
6. **Step 2 — Grant this service account access to the project**
   - **Skip it.** Click **CONTINUE** without choosing a role.
   - The permission that matters is given in Play, not here. A Cloud role adds
     nothing and widens what a leaked key could reach.
7. **Step 3 — Grant users access to this service account**
   - Skip. Click **DONE**.

The account now appears in the list with an email like:

```
play-publisher@your-project-id.iam.gserviceaccount.com
```

**Copy that email.** You need it in 3.5 and it is how you will recognise the
robot later.

---

### 3.4 — Create and download the JSON key

1. In the service accounts list, click the account you just made.
2. Open the **KEYS** tab.
3. **ADD KEY** → **Create new key**.
4. Key type: **JSON** (not P12).
5. **CREATE**.

A file downloads immediately, named something like
`your-project-id-3f9a2b1c4d5e.json`. The browser will not show it to you again
and Google does not keep a copy — **if you lose it you create another key**,
which is fine and costs nothing.

**Check you got the right file.** Open it in a text editor. It should look
like this (values shortened):

```json
{
  "type": "service_account",
  "project_id": "your-project-id",
  "private_key_id": "3f9a2b1c…",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIEvg…\n-----END PRIVATE KEY-----\n",
  "client_email": "play-publisher@your-project-id.iam.gserviceaccount.com",
  "client_id": "1079…",
  "token_uri": "https://oauth2.googleapis.com/token",
  …
}
```

`"type": "service_account"` and a `private_key` block mean it is the right
file.

> ### Treat this file as a password
>
> Anyone holding it can publish to your app. So:
>
> - **Never** commit it. Not "temporarily", not on a private repo.
> - Do not send it over WhatsApp, email or Slack.
> - Do not leave it in `Downloads`.
> - Put it in the GitHub secret (Part 5), then **delete the local file**.
> - If it ever leaks: Cloud Console → the account → **KEYS** → delete that key,
>   then create a new one. The old key dies the moment you delete it.

---

### 3.5 — Give the robot permission inside Play

The key alone does nothing. Play must be told this robot may touch this app.

1. Back to Play Console → **Setup** → **API access**.
2. Scroll to **Service accounts**. Your `play-publisher@…` is listed.
   - **Not listed?** Then it was created in a different Cloud project than the
     linked one. Go back to 3.3 step 2. The page also has a **Refresh service
     accounts** link worth clicking once.
3. On its row, click **Manage Play Console permissions** (older consoles say
   **Grant access**).
4. **App permissions** tab → **Add app** → tick your app, and only your app.
5. **Account permissions** tab → tick:
   - ✅ **Releases → Release apps to testing tracks**  ← the one you need
   - ✅ **Releases → Release to production, exclude devices, and use Play App
     Signing** — only if you later want CI to publish to production. For the
     internal track, leave it off.
   - ✅ **View app information and download bulk reports (read-only)** — useful
     and harmless.
   - Leave everything financial unticked. The robot never needs it.
6. Click **Invite user** → **Send invite**.

> **Wait a few minutes.** Permissions take time to spread through Google's
> systems. A first run that fails with `The caller does not have permission`
> five minutes after this step is usually just early. Re-run the job before
> changing anything.

---

### 3.6 — Put the key into GitHub

1. Open the JSON file in a plain text editor (VS Code, Notepad — not Word).
2. Select **everything**: the first `{` to the last `}`. Copy.
3. GitHub → your repository → **Settings** → **Secrets and variables** →
   **Actions** → **New repository secret**.
4. Name: `PLAY_STORE_JSON_KEY`
5. Secret: paste the whole thing.
6. **Add secret**.

**What not to do**

- Do not wrap it in quotes.
- Do not flatten it to one line. Multi-line is fine; GitHub keeps it as is.
- Do not base64 it. The keystore is base64'd because it is binary; this is
  already text, and the workflow step
  `serviceAccountJsonPlainText` expects it plain, exactly as the name says.
- Do not remove the `\n` inside `private_key`. They are part of the value.

7. **Now delete the downloaded `.json` file** from your machine, and empty the
   trash.

---

### 3.7 — Check it before the first deploy (optional, 2 minutes)

If you want proof the key and the permission both work, before you trust a real
release, add a throwaway workflow and run it by hand:

```yaml
name: Check Play access
on: workflow_dispatch

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - name: Ask Play who I am
        run: |
          echo '${{ secrets.PLAY_STORE_JSON_KEY }}' > key.json
          pip install --quiet google-auth requests
          python - <<'PY'
          import json, requests
          from google.oauth2 import service_account
          from google.auth.transport.requests import Request

          creds = service_account.Credentials.from_service_account_file(
              "key.json",
              scopes=["https://www.googleapis.com/auth/androidpublisher"],
          )
          creds.refresh(Request())

          PACKAGE = "com.your.app"      # ← your package name
          r = requests.post(
              f"https://androidpublisher.googleapis.com/androidpublisher/v3/"
              f"applications/{PACKAGE}/edits",
              headers={"Authorization": f"Bearer {creds.token}"},
          )
          print(r.status_code, r.text[:400])
          PY
          rm -f key.json
```

Run it from **Actions** → *Check Play access* → **Run workflow**.

| Result | Meaning |
| --- | --- |
| `200` with an `id` | key and permission are both correct. You are ready. |
| `401` | the JSON is wrong or was pasted badly |
| `403` | the key is fine; the permission in 3.5 is missing or still spreading |
| `404` | the package name does not match an app this account can see |

Delete this workflow once it says 200.

---

## Part 4 — Prepare the keystore

Your release must be signed with the **same key** as the version already on
the store. A different key is rejected.

### 4.1 — Turn the keystore into text

GitHub secrets hold text, not files. So the `.jks` is stored base64-encoded.

Linux / macOS:

```bash
base64 -w 0 upload-keystore.jks > keystore.base64.txt
```

Windows PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) |
  Set-Content keystore.base64.txt
```

Open the file and copy the whole line. It is long and has no spaces.

> Delete `keystore.base64.txt` after you paste it in. It is the keystore in
> another shape.

### 4.2 — Know your three values

You need the store password, the key alias, and the key password. If you do not
remember the alias:

```bash
keytool -list -v -keystore upload-keystore.jks
```

It prints `Alias name: ...`.

---

## Part 5 — Put the secrets in GitHub

Repository → **Settings** → **Secrets and variables** → **Actions** →
**New repository secret**.

Create these:

| Secret name | What goes in it |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the long line from 4.1 |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
| `ANDROID_KEY_ALIAS` | the alias from 4.2 |
| `ANDROID_KEY_PASSWORD` | the key password |
| `PLAY_STORE_JSON_KEY` | the **whole contents** of the JSON file — already done in 3.6 |

Then add one secret for every credential your app reads at runtime — API keys,
a Sentry DSN, payment keys. In this project they are `SENTRY_DNS`,
`MEDIA_API_KEY`, `GEMINI_KEY`, `STRIPE_PUBLIC_KEY`, `STRIPE_SECRET_KEY`,
`SMART_LOOK_KEY`.

**Rules that matter**

- A secret cannot be read back after saving. Only replaced. Keep your own copy
  somewhere safe.
- Secrets are hidden in logs automatically — but only if they go through the
  secret. A value you paste into the workflow file as plain text is visible to
  anyone who can read the repository, and stays in git history forever.
- Do not commit the JSON key or the keystore. Add them to `.gitignore` now.

---

## Part 6 — Make the Gradle build read the secrets

Android must sign with the values the workflow passes in, not with values
written in a file.

In `android/app/build.gradle`:

```gradle
android {
    signingConfigs {
        release {
            keyAlias      System.getenv("ANDROID_KEY_ALIAS")      ?: "upload"
            keyPassword   System.getenv("ANDROID_KEY_PASSWORD")   ?: ""
            storePassword System.getenv("ANDROID_KEYSTORE_PASSWORD") ?: ""

            // CI decodes the keystore into <repo>/build/. On a developer's
            // machine that folder is wiped by `flutter clean`, so fall back to
            // the copy next to this file — which is gitignored, as it must be.
            def ciKeystore = rootProject.file("../build/upload-keystore.jks")
            storeFile ciKeystore.exists() ? ciKeystore : file("upload-keystore.jks")
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
        }
    }
}
```

The `?:` fallbacks let a developer still build locally. Without them, a missing
environment variable fails the build with a message that does not say why.

Also confirm `defaultConfig` reads the version from Flutter, so the workflow can
raise the build number:

```gradle
defaultConfig {
    applicationId = "com.your.app"      // must match Play exactly
    versionCode  = flutter.versionCode
    versionName  = flutter.versionName
}
```

---

## Part 7 — Write the workflow

Create `.github/workflows/deploy.yml`:

```yaml
name: Deploy to Play Store Internal

on:
  push:
    branches:
      - dev_new          # ← your release branch

jobs:
  # Every test runs before anything is built. The deploy job needs this one,
  # so one failing test stops the release.
  unit_tests:
    name: Unit tests
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.47.0'    # ← pin it, see Part 9
          channel: 'stable'
          cache: true

      - run: flutter pub get

      # `.env` is a declared asset, so tests will not start without the file.
      # They never read it, so an empty one is enough and no secret is needed.
      - run: touch .env

      # Keep the exit code instead of failing here, so the steps below still
      # run; the last step fails the job with it.
      - name: Run unit tests
        id: tests
        run: |
          set +e
          flutter test --coverage
          echo "exit_code=$?" >> "$GITHUB_OUTPUT"

      - name: Upload coverage
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: coverage-lcov
          path: coverage/lcov.info
          if-no-files-found: ignore

      - name: Stop the release if any test failed
        if: steps.tests.outputs.exit_code != '0'
        run: |
          echo "::error::Unit tests failed. Deployment stopped."
          exit 1

  build_and_deploy:
    needs: unit_tests            # ← this is what makes tests a gate
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: 'zulu'
          java-version: '17'

      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.47.0'
          channel: 'stable'
          cache: true

      - run: flutter pub get

      # Public urls as plain text; every credential from a secret.
      - name: Create .env
        run: |
          cat <<'EOF' > .env
          MARKET_URL="https://api.example.com/"
          SENTRY_DNS="${{ secrets.SENTRY_DNS }}"
          STRIPE_SECRET_KEY="${{ secrets.STRIPE_SECRET_KEY }}"
          EOF

      - name: Decode keystore
        run: |
          mkdir -p build
          echo "${{ secrets.ANDROID_KEYSTORE_BASE64 }}" | base64 --decode > build/upload-keystore.jks

      - name: Build app bundle
        env:
          ANDROID_KEYSTORE_PASSWORD: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
          ANDROID_KEY_ALIAS:         ${{ secrets.ANDROID_KEY_ALIAS }}
          ANDROID_KEY_PASSWORD:      ${{ secrets.ANDROID_KEY_PASSWORD }}
        run: |
          BUILD_NUM=$((${{ github.run_number }} + 7))
          flutter build appbundle --release --build-number=$BUILD_NUM

      - name: Upload to Google Play
        uses: r0adkll/upload-google-play@v1
        with:
          serviceAccountJsonPlainText: ${{ secrets.PLAY_STORE_JSON_KEY }}
          packageName: com.your.app        # ← exactly as in Play
          releaseFiles: build/app/outputs/bundle/release/app-release.aab
          tracks: internal
          status: completed
```

### The build number — read this part twice

Play rejects a build whose `versionCode` is not **higher** than every version
it has ever received. Not higher than the live one — higher than every one.

`github.run_number` counts the runs of this workflow: 1, 2, 3 … The `+ 7` is
an offset, because this project had already uploaded 7 builds by hand before
CI existed. **Set it to your own number**: open Play Console → your app →
**Release** → **App bundle explorer**, find the highest version code ever
uploaded, and use that.

```
BUILD_NUM = github.run_number + <your highest version code so far>
```

Get it wrong downward and every run fails with "Version code N has already
been used". Get it wrong upward and nothing breaks — you just skipped some
numbers. **When unsure, go higher.**

---

## Part 8 — Add the secret scan

Credentials end up in code by accident. Catch them before they are pushed, not
after a stranger finds them.

This project learned that the hard way: a `.env` file sat in a public
repository, someone harvested a Google API key from it, and Google suspended
the whole Firebase project for abuse. Push notifications stopped for every user
at once.

Two layers:

1. **A pre-commit hook** on each developer's machine, which blocks the commit.
2. **A GitHub job** that fails the build. The hook can be skipped; this cannot.

`.github/workflows/gitleaks.yml`:

```yaml
name: Secret scan

on:
  push:
    branches: [dev_new]
  workflow_dispatch:

concurrency:
  group: gitleaks-${{ github.ref }}
  cancel-in-progress: true

permissions:
  contents: read

env:
  GITLEAKS_VERSION: 8.30.1

jobs:
  gitleaks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Install gitleaks
        run: |
          set -euo pipefail
          url="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz"
          curl -fsSL "$url" -o /tmp/gitleaks.tar.gz
          tar -xzf /tmp/gitleaks.tar.gz -C /tmp gitleaks
          sudo install -m 0755 /tmp/gitleaks /usr/local/bin/gitleaks

      # --redact keeps the value out of the log. A log would leak it a second time.
      - name: Scan
        run: gitleaks dir . --redact --no-banner
```

It scans the checked-out files, not the whole history. History usually already
holds old secrets, and a job that fails on every run teaches everyone to ignore
it. Old secrets are fixed by **rotating them**, which is separate work.

And whatever else you do:

```gitignore
.env
*.jks
*.keystore
key.properties
**/google-services.json      # if your repo is public
```

---

## Part 9 — Three things that will break it

**Pin the Flutter version.** With only `channel: stable`, the runner takes
whatever stable release is newest that morning. This pipeline broke exactly
that way once: Flutter raised its minimum Gradle, AGP and Kotlin versions and
the build started failing with no change on our side. Pin it, keep it equal to
what you build with locally, and treat raising it as its own task — bump,
build locally first, then push.

**Match the Java version to Gradle's.** Java 17 with a recent Gradle and AGP.
A mismatch gives errors that blame your code.

**The package name must match Play exactly.** `packageName` in the workflow,
`applicationId` in `build.gradle`, and the app in Play Console are one string.

---

## Part 10 — The first run

1. Commit the workflow on a ticket branch and open a pull request. The push
   does not deploy — the workflow only listens to the release branch.
2. Merge it.
3. Repository → **Actions** → watch the run.
4. Expect the first one to fail. That is normal. Read the failing step's log
   from the bottom up: the real error is usually the last red line.

**Common first failures**

| Message | What it means |
| --- | --- |
| `Version code N has already been used` | the `+ offset` in Part 7 is too low |
| `The caller does not have permission` | the service account is not granted in Play, or you only just granted it |
| `Keystore was tampered with, or password was incorrect` | wrong `ANDROID_KEYSTORE_PASSWORD`, or the base64 was copied with a line break |
| `Package not found` | `packageName` does not match the app in Play |
| `APK/AAB signed with a different key` | not the keystore the first release used |
| `Error: .env not found` | your `Create .env` step is missing a key the app reads |

When it goes green, the build appears in Play Console → **Testing** →
**Internal testing**, ready for testers. Promoting it to production stays a
human decision in Play — nothing here does that for you.

---

## Part 11 — Day-to-day after it works

- Branch from the release branch, do the work, open a pull request, merge.
- The merge deploys. No one builds by hand again.
- Testers get the internal track. When it looks right, promote in Play Console.
- Rotate a secret by replacing it in GitHub Settings. No code change.
- Never paste a credential into the workflow file to "test quickly". It stays
  in git history even after you delete it.

---

## Lost your keystore

If you cannot sign with the original key, you cannot update the app — **unless**
you enrolled in **Play App Signing**. With it, Google holds the real signing key
and your keystore is only an upload key, which can be reset:

Play Console → **Setup** → **App signing** → request an upload key reset. You
send a new certificate and Google swaps it, usually within a couple of days.

Without Play App Signing and without the key, the app cannot be updated at all.
A new package name and a new listing is the only way, and the installs do not
come with you. If you are still reading this before publishing: enrol in Play
App Signing.

---

## A checklist you can tick

```
[ ] First release published by hand, once
[ ] Release branch chosen and named
[ ] Play linked to a Google Cloud project (3.1)
[ ] Google Play Android Developer API enabled in that project (3.2)
[ ] Service account created IN THAT SAME project, no Cloud role (3.3)
[ ] JSON key downloaded, "type": "service_account" confirmed (3.4)
[ ] Robot granted in Play: the app + Release to testing tracks (3.5)
[ ] JSON pasted whole into PLAY_STORE_JSON_KEY, local file deleted (3.6)
[ ] Access checked and returned 200 (3.7, optional)
[ ] Keystore converted to base64
[ ] 5 secrets added: keystore base64, store password, alias, key password, Play JSON
[ ] Runtime secrets added (api keys, dsn, payment)
[ ] build.gradle reads System.getenv for signing
[ ] applicationId matches Play exactly
[ ] Highest existing version code found in App bundle explorer
[ ] Offset in BUILD_NUM set from it
[ ] Flutter version pinned, same as local
[ ] .gitignore covers .env, *.jks, key.properties
[ ] Secret scan workflow added
[ ] First run green, build visible in Internal testing
```
