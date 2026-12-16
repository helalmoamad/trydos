# Login — test scenarios (new design)

For the tester. Every number below is read from the code, so a stopwatch is
enough to check it. Tick what passes, and for anything that fails write down
**which screen** and **what you did just before**.

Build: the new login is on, `kNewLoginReady = true` in `lib/main.dart`.
Test in **Arabic and in English** — the layout direction is where most of the
recent fixes were.

---

## 1. Opening the app

- [ ] Splash shows the animated wordmark for **3 seconds**, then moves on.
- [ ] No white or blank screen between splash and the first login screen.

**The country gate** (this is before login, not part of it):

- [ ] Phone's country **is supported** → the app goes straight to the home
      page. The country picker must **not** appear at all.
- [ ] Phone's country **is not supported** → the country picker appears.
- [ ] The picker shows **4 countries**.
- [ ] Touching a country turns its outline purple over about **0.7 s**.
- [ ] After choosing, the quick preview slides in **from the right**.

---

## 2. Quick preview

- [ ] The wordmark sits in the middle of the screen for **8 seconds**.
- [ ] Tapping during those 8 seconds does **nothing** — it cannot be skipped.
- [ ] After 8 s the column rises to the top and the wordmark fades out.
- [ ] There are **4 slides**.
- [ ] Swiping, and the dots under the card, both move the slides.
- [ ] **The slides always move leftward** when going forward — in Arabic too.
- [ ] The first dot is always on the **left**, in both languages.
- [ ] On the last slide the button starts the flow ("Start").

---

## 3. Get started

- [ ] Close **×** is at the top of the screen, just under the status bar.
- [ ] The QR button sits **lower** than the × (this is by design, not a bug).
- [ ] "I have an account" → phone screen.
- [ ] "New customer" → terms screen.
- [ ] "Later" → leaves login.
- [ ] Back from here returns to the quick preview (it does not exit).

---

## 4. Terms (new account only)

- [ ] Reached only from "New customer", never from "I have an account".
- [ ] "Agree and continue" → phone screen.
- [ ] Back → get started.

---

## 5. Phone number

- [ ] The field shows **`+`** and then the number. There must be **no second
      country code** — `+9639...` and never `+963 +9639...`.
- [ ] While typing, a space appears **every 3 digits** after the country code:
      `963 999 999 999`.
- [ ] The number is written **left to right in Arabic as well**, and the
      cursor starts on the left.
- [ ] There is a gap between the phone icon and the number (no touching).
- [ ] A too-short or too-long number keeps the continue button inactive.
- [ ] A valid number → method screen.

---

## 6. Choose the method

- [ ] Two buttons: **WhatsApp** and **SMS**.
- [ ] In Arabic the two buttons stay in the **same physical places** as in
      English — they do not swap sides.
- [ ] On tap: the button turns light (`#FCFCFC`), its dashed border turns blue,
      and **its icon bounces** while the code is being sent.
- [ ] The bounce stops when the server answers, success or failure.
- [ ] If sending fails: a message appears and the buttons are blocked for
      **60 seconds**, counting down in the message.
- [ ] Success → code screen.
- [ ] "Change number" → back to the phone screen with the number still there.

---

## 7. Enter the code

- [ ] **The keyboard opens once.** It must not open, close, then open again.
- [ ] 6 boxes. The first digit goes in the **leftmost** box, in Arabic too.
- [ ] The countdown starts at **2:00** and counts down.
- [ ] Typing the 6th digit sends the code by itself — no button needed.
- [ ] **Wrong code** → boxes turn red with a dashed border and a message under
      them; after a moment the boxes empty so you can type again.
- [ ] **5 wrong codes** in one window → input is locked until the timer ends.
- [ ] **When the timer reaches 0:00**: the boxes turn amber, a message says the
      code expired, and a row appears: resend / change number / change method.
- [ ] If digits were already typed when the timer hit 0, they are **not** lost
      and the keyboard does not jump.
- [ ] "Resend" starts a **fresh 2:00** and clears the boxes.
- [ ] Close the screen and come back while the timer is still running → the
      timer **continues** from where it was. It does not restart at 2:00.

---

## 8. What happens after a correct code

| You chose | The number is | What must happen |
|---|---|---|
| I have an account | registered | success screen, then home after **1 s** |
| I have an account | **not** registered | "not registered" screen |
| New customer | **not** registered | name screen |
| New customer | **already** registered | "already registered" screen |

- [ ] "Not registered" → "create a new account" → name screen.
- [ ] "Already registered" → "enter and continue" → home page.
- [ ] Both screens also offer cancel, which leaves login.

---

## 9. Name (new account only)

- [ ] An empty name does nothing — no error, no move.
- [ ] A name that is only spaces also does nothing.
- [ ] Saving → success screen → home page, on the **first** tab.
- [ ] If saving fails, a warning appears and you stay on the screen.

---

## 10. QR sign-in

- [ ] The QR button on "get started" opens the camera sheet.
- [ ] **The app scans** a code shown by the website. It does not show a code
      of its own.
- [ ] A valid code signs in and goes to the home page.
- [ ] An invalid code leaves the sheet open with its error.
- [ ] Closing the sheet returns to "get started" with nothing changed.

---

## 11. Signed out of the account

Open the app after a logout (not a fresh install):

- [ ] There is **no close ×** anywhere in login.
- [ ] The device back button does nothing — login cannot be escaped.

---

## 12. Direction and language (please test all of it in Arabic)

- [ ] Every title, body line and link reads correctly in Arabic — no line
      starting on the wrong side.
- [ ] Switching between screens, the new screen always comes **from the right
      and moves left** — the same in both languages.
- [ ] Nothing is cut off at the screen edge and nothing touches it.
- [ ] Long names and long Arabic words do not overflow their box; they end
      with "…".

---

## 13. Not bugs — do not report these

These are not built yet, on purpose:

- The logo-pattern picker, the device-info window and the sign-in-request
  sheet exist in the design, but are a demo only.
- The e-mail code window belongs to the profile section, not to login.
- The four grey rows at the top of the profile menu (settings, terms, legal,
  about us) have no action — they have none on the website either.

---

## What to send back for anything that fails

1. Screen name from this file, and the step number.
2. App language at the time.
3. Phone number country (not the number itself).
4. A screen recording if the problem is in a movement or a timing.
