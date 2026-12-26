# Pending Button

Button pending is a basic Button indicate the different state of the asynchronous action. Give the user feedback on the loading status as well as the result of the action.

![Preview](assets/button_pending.gif)

## Installation

Add `pending_button` to your `pubspec.yaml` as a dependacy

```yaml
dependencies:
  pending_button: ^1.0.1
```

Requires Flutter 3.44 or later.

### Upgrading to 1.0.0

`package:flutter/material.dart` is deprecated, so the button now uses [`material_ui`](https://pub.dev/packages/material_ui). Your app should use it too:

```sh
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets
```

Moving your app to `material_ui` is the long-term solution. If your app still uses `package:flutter/material.dart`, the button finds its theme since version 1.0.1. Only the `theme` parameter must be a `ThemeData` of `material_ui`.

## Usage

Import the package

```dart
import 'package:pending_button/pending_button.dart';
```

Add the PendingButton widget and pass the asynchronous function without waiting for the future

```dart
...
PendingButton(
    asynFunction: myFunction,
    child: const Text('Save'),
),
...

Future<bool> myFunction() =>
    Future.delayed(const Duration(seconds: 2)).then(
        (value) {
          return true;
        },
    );
```

Different type of button is supporeted

- PendingButton
- PendingButton.outlined
- PendingButton.text
- PendingButton.icon

### Error Handling

To show snackbar or toast when error occurred use `onError` method.

```dart
...
PendingButton(
    asynFunction: myFunction,
    onError: (Exception error) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(error.toString()),
            ),
        );
    },
    child: Text('Authentificate'),
),
...

Future<void> myFunction() =>
    Future.delayed(const Duration(seconds: 2)).then(
        (value) {
            throw Exception('Authentification fail');
        },
    );
```

### Success reponse

`onSuccess` method return the response data from the future

```dart
PendingButton(
    asynFunction: myFunction,
    onSuccess: (result) {
        debugPrint(result.toString());
    },
    child: Text('Authentificate'),
),
```

### Before action

the `beforeFunction` can be used to check a condition before fire the main function. It should return boolean.

```dart
PendingButton(
    asynFunction: myFunction,
    beforeFunction: () {
        if (password.length < 8) return false;
        if (login.isEmpty) return false;
        return true;
    },
    child: Text('Authentificate'),
),
```

### PendingButtonController

`PendingButtonController` allows you to trigger the button’s asynchronous action programmatically, without requiring a user click.

- This is useful when you want the button to run automatically after a specific event, such as:
- Form validation success
- Screen initialization
- External state change (auth, deep link, etc.)

#### Basic usage

```dart
// Create it in the State, not in the build method
final controller = PendingButtonController();
...
PendingButton(
    asynFunction: myFunction,
    autoRun: controller,
    child: Text('Authentificate'),
),
...
controller.run();
```

`run()` is ignored while the action is already running. Use one controller per button.

### Decortaion (Optinal)

|                   | Default               | standard | Outline | Text   | Icon |
| ----------------- | --------------------- | -------- | ------- | ------ | ---- |
| child             | -                     | Widget   | Widget  | Widget | Icon |
| width             | widget width          | ✅       | ✅      | ✅     | ✅   |
| height            | widget height         | ✅       | ✅      | ✅     | ✅   |
| backgroundColor   | Primary color         | ✅       | ⛔      | ⛔     | ⛔   |
| foregroundColor   | onPrimary             | ✅       | ✅      | ✅     | ⛔   |
| iconColor         | Primary color         | ⛔       | ⛔      | ⛔     | ✅   |
| successColor      | Green                 | ✅       | ✅      | ✅     | ✅   |
| errorColor        | Error color           | ✅       | ✅      | ✅     | ✅   |
| borderColor       | background or pirmary | ✅       | ✅      | ⛔     | ⛔   |
| borderRadius      | 10.0                  | ✅       | ✅      | ⛔     | ⛔   |
| animationDuration | 200 milliseconds      | ✅       | ✅      | ✅     | ✅   |

## Principle

The button keeps its state (idle, loading, success, error) and changes it when the action starts and ends. The callbacks are called from the action and never from `build`, so a rebuild of the parent cannot call them twice.

```dart
ButtonState state = ButtonState.idle;
Timer? resetTimer;

Future<void> onPressed() async {
    if (state != ButtonState.idle) return;
    setState(() => state = ButtonState.loading);
    final dynamic result;
    try {
        result = await widget.asynFunction();
    } catch (error) {
        if (!mounted) return;
        showResult(ButtonState.error);
        widget.onError?.call(error);
        return;
    }
    if (!mounted) return;
    showResult(ButtonState.success);
    widget.onSuccess?.call(result);
}

// Display the result for 1 second, the timer is cancelled in dispose
void showResult(ButtonState result) {
    setState(() => state = result);
    resetTimer = Timer(const Duration(seconds: 1), () {
        setState(() => state = ButtonState.idle);
    });
}
```

## Real example

For a real example please check authentification example: https://github.com/MoezAyadiDev/pending_button/blob/main/example/lib/main_auth.dart

## Contributing

Pull requests are welcome. For major changes, please open an issue first
to discuss what you would like to change.

## License

[MIT](https://choosealicense.com/licenses/mit/)
