part of 'pending_button.dart';

class PendingButtonController {
  VoidCallback? _run;

  void _attach(VoidCallback run) {
    _run = run;
  }

  //Ignored if another button has been attached since
  void _detach(VoidCallback run) {
    if (_run == run) _run = null;
  }

  void run() {
    _run?.call();
  }
}
