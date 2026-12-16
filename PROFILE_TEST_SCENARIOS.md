# Profile — test scenarios (new design)

For the tester. Same idea as the login file: tick what passes, and for
anything that fails write down **which screen** and **what you did just
before**.

Test in **Arabic and in English**. The spacing of the boxes was fixed only in
Arabic, so Arabic is where to look first.

Test with **two accounts**: one whose phone is verified, and one guest whose
phone is not. Several things only differ between those two.

---

## 1. The profile tab — what must be on it

From top to bottom:

- [ ] The wordmark, with the web and lock switches to its right.
- [ ] **The client card**: QR code, client id, name, phone, address, and the
      photo box on the right of the card.
- [ ] **Three offer cards** that scroll sideways.
- [ ] **Orders** and **Trydos wallet**, side by side.
- [ ] **Eight menu rows**: settings, terms, legal information, about us,
      share app, language, login history, logout.

Spacing (this was wrong in Arabic until recently):

- [ ] In Arabic, the client card, the orders/wallet row and all eight menu
      rows keep **the same gap on the left and on the right**.
- [ ] None of them touches the screen edge.
- [ ] The offer card lines up with the boxes above and below it.
- [ ] The same again in English.

---

## 2. The client card

- [ ] Tapping the card (anywhere that is not the QR or the photo) opens the
      profile menu.
- [ ] **Guest, phone not verified** → tapping the card opens the phone
      verification window instead, and opens the menu after verifying.
- [ ] Tapping the **QR code** opens the client id screen.
- [ ] Tapping the **photo box** opens the photo screen. For a guest it asks to
      verify first.
- [ ] No name saved → the card shows "enter your name !" in grey, and tapping
      that line opens personal info.
- [ ] No address saved → the card shows "add an address !", and tapping that
      line opens the address list.
- [ ] A long name does not overflow the card; it ends with "…" before the
      photo box.

---

## 3. The profile menu (opened from the card)

- [ ] Four rows: client info, personal info, body measurements, address.
- [ ] Each one opens its screen.
- [ ] Back returns to the profile tab, not to the home page.

---

## 4. The three offer cards

- [ ] They scroll sideways by dragging, and settle on one card — they do not
      stop halfway.
- [ ] A quick flick moves one card forward.
- [ ] Dragging past the first or last card pulls back with a rubber feel.
- [ ] Tapping a card during a drag must **not** open it; only a clean tap does.

What each opens:

- [ ] **"Set up your size profile"** → the body measurements screen.
- [ ] **"Unverified account"** → the personal info screen.
- [ ] **"Get Trydos for business"** → the become-a-seller sheet. For a guest it
      asks to verify the phone first.

And:

- [ ] On a **verified** account, only **one** card is left — "set up your size
      profile". The other two disappear. This is correct, not a bug.
- [ ] After the two disappear, the remaining card is still aligned and the
      strip does not scroll to nothing.

---

## 5. Orders and wallet

- [ ] **Orders** opens the orders page.
- [ ] **Guest** → it asks to verify the phone first.
- [ ] The orders card shows a count that matches the orders page.
- [ ] **The wallet card does nothing on tap.** It presses in and goes nowhere.
      **This is on purpose for now** — it will be switched on later. Do not
      report it.

---

## 6. The eight menu rows

| Row | What must happen |
|---|---|
| Settings | nothing |
| Terms and conditions | nothing |
| Legal information | nothing |
| About us | nothing |
| Share app | opens the share sheet with the invite link |
| Language | opens the language screen |
| Login history | **nothing** |
| Logout | **nothing** |

- [ ] The first four do nothing — they do nothing on the website either.
- [ ] **Login history** and **logout** also do nothing yet. They are drawn
      because the design has them; their screens are not decided. Do not
      report them.
- [ ] Share app really opens the system share sheet, and the shared link
      carries the user's country and language.
- [ ] The language row shows the **current language in its own language**
      (العربية, English …), and changing it changes the app at once.
- [ ] After changing the language, the profile is still laid out correctly —
      the boxes keep equal gaps on both sides.

---

## 7. Personal info

- [ ] Name, e-mail and gender are shown as saved.
- [ ] Saving with a changed name updates the name on the profile card.
- [ ] While saving, the button shows it is working, and it confirms after.
- [ ] An invalid e-mail is refused.
- [ ] Back without saving changes nothing.

---

## 8. Addresses

- [ ] The list shows the saved addresses, the default one first.
- [ ] Adding an address opens the form.
- [ ] The form opens the map picker, and the chosen point comes back into the
      form.
- [ ] Saving adds the address to the list.
- [ ] Editing an existing address opens the form already filled in.
- [ ] A new default address replaces the old default, and the profile card
      shows the new one.

---

## 9. Photo

- [ ] With no photo, the box shows the user mark and a dark strip saying
      "add a photo".
- [ ] Choosing a photo uploads it and it appears on the profile card.
- [ ] A very large photo does not freeze the screen.
- [ ] Cancelling the picker leaves the old photo as it was.

---

## 10. Client id

- [ ] Opens from the QR code on the card.
- [ ] Shows the client id and its code.
- [ ] The id matches the one written on the profile card.

---

## 11. Body measurements

- [ ] Opens from the profile menu and from the first offer card.
- [ ] Saved measurements come back when the screen is reopened.

---

## 12. The guest account (phone not verified)

Do a full pass with a guest. Each of these must open the verification window
**before** anything else:

- [ ] Tapping the client card.
- [ ] Tapping the photo box.
- [ ] Opening personal info.
- [ ] Opening orders.
- [ ] The "Get Trydos for business" card.

And:

- [ ] After verifying inside the window, the screen you asked for opens by
      itself — you should not have to tap again.
- [ ] Closing the window without verifying returns you to the profile with
      nothing changed.

---

## 13. Images on the profile

- [ ] The user photo, the QR and the row icons all appear — no grey box with
      a refresh arrow.
- [ ] Opening the profile does not show broken images for a second before
      they appear.
- [ ] Leaving the profile and coming back shows the images at once, from the
      cache, with no second wait.

---

## 14. Not bugs — do not report these

- The wallet card going nowhere (section 5).
- Login history and logout doing nothing (section 6).
- Settings, terms, legal and about us doing nothing (section 6).
- Four screens that the old profile had are not in the new board on purpose:
  shop selection, the checklist, product comparison, and the country row —
  the new board keeps language only. "Become a seller" did not go: it is now
  the third offer card.

---

## What to send back for anything that fails

1. Section name and number from this file.
2. App language at the time.
3. Verified account or guest.
4. A screen recording if the problem is in a movement, a gap, or a timing.
