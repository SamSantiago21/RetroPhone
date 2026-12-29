# RetroPhone agent notes

## Stack

- Flutter for UI, state and architecture (about 70-80% of the code).
- Kotlin only for Android APIs, called through Flutter platform channels.
- No root.
- Few dependencies; justify each one before adding it.

## Design

- Two-colour LCD palette and a pixel font with an open licence. The current font is Silkscreen Regular (SIL OFL 1.1); its licence is in `assets/fonts/OFL.txt`.
- Softkeys, list menus and, later, a T9 keypad.
- Hard-edged, with no gradients or smooth animations.
- SmarterPhone is a feature reference only. Use an original name, icons, art and code.
- No ads, payments, analytics or network access.

## Rules

- First give a plan: files to change and why. Wait for approval.
- Never block calls, system Settings or changing the Home app.
- Explain each Android manifest change in one or two lines.
- After building, run `flutter analyze` and `flutter test`, and tell the user how to check the result on their phone.
