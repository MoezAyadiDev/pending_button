## 1.0.1

- Fix : The button uses the theme of the app again (light and dark) when the app still uses `package:flutter/material.dart`.
- Fix : `PendingButton.icon` now uses `iconColor`, or the primary color by default. A color set on the `Icon` itself has priority.

## 1.0.0

- **Breaking** : Migrate from `package:flutter/material.dart` (deprecated) to `package:material_ui/material_ui.dart`. The app should use `material_ui` too, otherwise the button does not find the theme of the app. The `theme` parameter is now the `ThemeData` of `material_ui`.
- **Breaking** : Require Flutter 3.44 / Dart 3.12 or later.
- Fix : `onSuccess` and `onError` were called more than once when the parent was rebuilt during the success / error display.
- Fix : A rebuild during the success / error display could cancel the next action, without calling `onSuccess` or `onError`.
- Fix : A double tap, or `PendingButtonController.run()`, could run `asynFunction` twice, for example while an async `beforeFunction` was running.
- Fix : A function declared as `dynamic` that returns a Future is now handled as asynchronous.
- Fix : An exception thrown by `onSuccess` no longer calls `onError`.
- Fix : A function that throws before returning its Future now calls `onError`.
- Fix : `asynFunction` no longer runs if the button is removed while `beforeFunction` is running.
- Fix : `PendingButtonController` keeps working when the parent creates a new one or gives it to another button.
- Add : Tests.

## 0.0.9

- Update : Dart SDK constraints.
- Add : `PendingButtonController` to allow triggering the async action programmatically.
- fix : `onSuccess` and `onError` handling when the provided callback is not asynchronous.

## 0.0.8

- Update : dart sdk 3.6.0
- Fix : snapshat.data has void value
- Update : on color withOpacity to withValue(alpaha : )

## 0.0.7

- Doc : update doc

## 0.0.6

- Fix : inital child position

- Feat : Add theme args due to multiple build by using Theme.of(context)
  issue : https://github.com/flutter/flutter/issues/89127

## 0.0.5

Update dependancy

- SDK version

## 0.0.4

Fix unnecessary import

## 0.0.3

Fix text foreground on switch theme mode

## 0.0.2

Update dependancy

## 0.0.1

Initial Release.
